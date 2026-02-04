from flask import Flask, request, jsonify
from flask_cors import CORS
from functools import wraps
import os
import tempfile
import cv2
import easyocr
import numpy as np
from PIL import Image

# Firebase Admin
import firebase_admin
from firebase_admin import credentials, auth

# -------------------------
# Flask setup
# -------------------------
app = Flask(__name__)
CORS(app)

# -------------------------
# Firebase Admin Init
# -------------------------
FIREBASE_CRED_PATH = "firebase_service_account.json"

if not firebase_admin._apps:
    cred = credentials.Certificate(FIREBASE_CRED_PATH)
    firebase_admin.initialize_app(cred)

# -------------------------
# OCR setup
# -------------------------
reader = easyocr.Reader(['en'], gpu=False)

# -------------------------
# Firebase Auth Decorator
# -------------------------
def firebase_token_required(f):
    @wraps(f)
    def decorated(*args, **kwargs):
        auth_header = request.headers.get("Authorization")
        print("Authorization Header:", auth_header)

        if not auth_header or not auth_header.startswith("Bearer "):
            return jsonify({"error": "Missing Authorization header"}), 401

        id_token = auth_header.replace("Bearer ", "").strip()
        print("Token Preview:", id_token[:20])

        try:
            decoded_token = auth.verify_id_token(id_token)
            request.user = decoded_token
            print("Authenticated UID:", decoded_token.get("uid"))
        except Exception as e:
            print("Firebase token verification failed:", str(e))
            return jsonify({"error": "Invalid Firebase token"}), 401

        return f(*args, **kwargs)
    return decorated

# -------------------------
# OCR Endpoint
# -------------------------
@app.route("/ocr", methods=["POST"])
@firebase_token_required
def ocr_image():
    try:
        if "image" not in request.files:
            resp = jsonify({"success": False, "error": "No image file provided"})
            resp.status_code = 400
            return resp

        image_file = request.files["image"]
        print("Received image file:", image_file.filename, "size:", image_file.content_length)

        with tempfile.NamedTemporaryFile(delete=False, suffix=".jpg") as tmp:
            image_path = tmp.name
            image_file.save(image_path)
        print("Saved image to temp path:", image_path)

        try:
            img = cv2.imread(image_path)
            print("cv2.imread shape:", None if img is None else img.shape)
            if img is None:
                resp = jsonify({"success": False, "error": "Invalid image"})
                resp.status_code = 400
                return resp

            # Save original image for debugging
            debug_dir = os.path.join(os.path.dirname(image_path), "debug")
            os.makedirs(debug_dir, exist_ok=True)
            cv2.imwrite(os.path.join(debug_dir, "original.jpg"), img)

            # Preprocessing: grayscale
            gray = cv2.cvtColor(img, cv2.COLOR_BGR2GRAY)
            cv2.imwrite(os.path.join(debug_dir, "gray.jpg"), gray)
            print("Saved grayscale image.")

            # Preprocessing: threshold
            _, thresh = cv2.threshold(gray, 0, 255, cv2.THRESH_BINARY + cv2.THRESH_OTSU)
            cv2.imwrite(os.path.join(debug_dir, "thresh.jpg"), thresh)
            print("Saved threshold image.")

            # Optionally resize if needed
            # resized = cv2.resize(thresh, (img.shape[1], img.shape[0]))
            # cv2.imwrite(os.path.join(debug_dir, "resized.jpg"), resized)

            # OCR on thresholded image
            pil_img = Image.fromarray(thresh)
            pil_img.save(os.path.join(debug_dir, "pil_thresh.jpg"))
            print("Saved PIL threshold image.")

            results = reader.readtext(np.array(pil_img), detail=0, paragraph=True)
            print("EasyOCR results:", results)
            text = "\n".join(results) if results else ""

            resp = jsonify({
                "success": True,
                "text": text,
                "uid": request.user.get("uid")
            })
            resp.status_code = 200
            return resp

        except Exception as e:
            print("OCR processing error:", str(e))
            resp = jsonify({"success": False, "error": str(e)})
            resp.status_code = 500
            return resp

        finally:
            if os.path.exists(image_path):
                os.remove(image_path)
    except Exception as e:
        print("/ocr route error:", str(e))
        resp = jsonify({"success": False, "error": str(e)})
        resp.status_code = 500
        return resp

# -------------------------
# Health Check
# -------------------------
@app.route("/")
def home():
    return "Flask OCR API with Firebase Auth is running"

# -------------------------
# Run server
# -------------------------
if __name__ == "__main__":
    app.run(host="0.0.0.0", port=5000, debug=True)
