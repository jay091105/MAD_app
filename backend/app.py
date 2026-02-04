from flask import Flask, request, jsonify
from flask_cors import CORS
from functools import wraps
import os
import tempfile
import cv2
import easyocr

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
    if "image" not in request.files:
        return jsonify({"error": "No image file provided"}), 400

    image_file = request.files["image"]

    with tempfile.NamedTemporaryFile(delete=False, suffix=".jpg") as tmp:
        image_path = tmp.name
        image_file.save(image_path)

    try:
        img = cv2.imread(image_path)
        if img is None:
            return jsonify({"error": "Invalid image"}), 400

        results = reader.readtext(image_path, detail=0, paragraph=True)
        text = "\n".join(results) if results else ""

        return jsonify({
            "success": True,
            "text": text,
            "uid": request.user.get("uid")
        }), 200

    except Exception as e:
        return jsonify({"error": str(e)}), 500

    finally:
        if os.path.exists(image_path):
            os.remove(image_path)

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
