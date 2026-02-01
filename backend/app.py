from flask import Flask, request, jsonify, g
from flask_cors import CORS
import easyocr
import os
import tempfile
import cv2
import numpy as np
import bcrypt

app = Flask(__name__)
CORS(app) # Enable CORS for all routes

# Initialize EasyOCR reader (English + Hindi)
reader = easyocr.Reader(['en'], model_storage_directory='easyocr_models', gpu=False)

def preprocess_image(image_path):
    # Load image
    img = cv2.imread(image_path)
    if img is None:
        return None
    
    # 1. Resize for performance (Max width 1024 while maintaining aspect ratio)
    height, width = img.shape[:2]
    max_dim = 640
    if width > max_dim or height > max_dim:
        if width > height:
            new_width = max_dim
            new_height = int(height * (max_dim / width))
        else:
            new_height = max_dim
            new_width = int(width * (max_dim / height))
        img = cv2.resize(img, (new_width, new_height), interpolation=cv2.INTER_AREA)
    
    # 2. Convert to grayscale
    gray = cv2.cvtColor(img, cv2.COLOR_BGR2GRAY)
    
    # 3. Increase contrast (Optional but helps OCR)
    # gray = cv2.threshold(gray, 0, 255, cv2.THRESH_BINARY + cv2.THRESH_OTSU)[1]
    
    # Save back to temp file
    processed_path = image_path.replace(".jpg", "_proc.jpg")
    cv2.imwrite(processed_path, gray)
    return processed_path

import time
import random
import smtplib
from email.mime.text import MIMEText
from email.mime.multipart import MIMEMultipart
import jwt
import datetime
from functools import wraps

# In-memory user database (replace with persistent DB in production)
users = {
    "test@visiscan.ai": {
        "name": "Alex Thompson",
        "email": "test@visiscan.ai",
        # Password is bcrypt hash for 'password123'
        "password": bcrypt.hashpw(b"password123", bcrypt.gensalt()).decode(),
        "phone": "+1 234 567 890",
        "bio": "AI enthusiast and document management expert.",
        "id": "test@visiscan.ai",
        "scans": [
            {
                "id": "scan_1",
                "title": "Corporate_Tax_Report.pdf",
                "text": "Extracted text from tax report...",
                "timestamp": "2026-01-27T10:30:00Z"
            },
            {
                "id": "scan_2",
                "title": "Meeting_Notes_Design.png",
                "text": "Extracted text from meeting notes...",
                "timestamp": "2026-01-27T15:45:00Z"
            }
        ]
    }
}

# Temporary storage for OTPs
# Format: { email: { 'login_otp': {'code': '123456', 'expiry': timestamp}, 'reset_otp': {'code': '654321', 'expiry': timestamp} } }
auth_data = {}

# Gmail SMTP configuration
SMTP_SERVER = "smtp.gmail.com"
SMTP_PORT = 587
SENDER_EMAIL = "ariwalajay212530@gmail.com"
SENDER_PASSWORD = "pomx webj fwqq utjk" 

# JWT configuration
SECRET_KEY = os.environ.get('JWT_SECRET', 'visiscan-super-secret')
JWT_EXP_SECONDS = 7 * 24 * 3600  # 7 days

def generate_token(email):
    payload = {
        'email': email,
        'exp': datetime.datetime.utcnow() + datetime.timedelta(seconds=JWT_EXP_SECONDS)
    }
    return jwt.encode(payload, SECRET_KEY, algorithm='HS256')

def decode_token(token):
    try:
        payload = jwt.decode(token, SECRET_KEY, algorithms=['HS256'])
        return payload
    except jwt.ExpiredSignatureError:
        return None
    except Exception:
        return None

def token_required(f):
    @wraps(f)
    def decorated(*args, **kwargs):
        auth_header = request.headers.get('Authorization', None)
        if not auth_header or not auth_header.startswith('Bearer '):
            return jsonify({'message': 'Authorization header missing'}), 401
        token = auth_header.split(' ', 1)[1]
        payload = decode_token(token)
        if not payload or 'email' not in payload:
            return jsonify({'message': 'Invalid or expired token'}), 401
        g.current_user_email = payload['email']
        return f(*args, **kwargs)
    return decorated

def send_otp_email(target_email, otp_code, purpose="Login"):
    try:
        msg = MIMEMultipart()
        msg['From'] = f"VisiScan <{SENDER_EMAIL}>"
        msg['To'] = target_email
        msg['Subject'] = f"VisiScan {purpose} OTP"

        body = f"Hello,\n\nYour OTP for {purpose} is: {otp_code}\nThis code expires in 5 minutes.\n\nBest regards,\nThe VisiScan Team"
        msg.attach(MIMEText(body, 'plain'))

        server = smtplib.SMTP(SMTP_SERVER, SMTP_PORT)
        server.starttls()
        server.login(SENDER_EMAIL, SENDER_PASSWORD)
        server.sendmail(SENDER_EMAIL, target_email, msg.as_string())
        server.quit()
        print(f"--- OTP ({purpose}) sent to {target_email} ---")
        return True
    except Exception as e:
        print(f"--- Failed to send OTP to {target_email}: {str(e)} ---")
        return False

@app.route('/scans', methods=['GET'])
@token_required
def get_scans():
    email = g.current_user_email
    if not email or email not in users:
        return jsonify({'message': 'User not found'}), 404
    return jsonify(users[email].get('scans', [])), 200

@app.route('/scans', methods=['POST'])
@token_required
def save_scan():
    data = request.json
    email = g.current_user_email
    if not email or email not in users:
        return jsonify({'message': 'User not found'}), 404
    
    if 'scans' not in users[email]:
        users[email]['scans'] = []
    
    new_scan = {
        'id': f"scan_{int(time.time())}",
        'title': data.get('title', 'New Scan'),
        'text': data.get('text', ''),
        'timestamp': time.strftime("%Y-%m-%dT%H:%M:%SZ", time.gmtime())
    }
    
    users[email]['scans'].insert(0, new_scan)
    return jsonify(new_scan), 201

@app.route('/profile', methods=['GET'])
@token_required
def get_profile():
    email = g.current_user_email
    if not email or email not in users:
        return jsonify({'message': 'User not found'}), 404
    user = users[email]
    return jsonify({
        'name': user['name'],
        'email': user['email'],
        'phone': user.get('phone', ''),
        'bio': user.get('bio', '')
    }), 200

@app.route('/profile', methods=['PUT'])
@token_required
def update_profile():
    data = request.json
    email = g.current_user_email
    if not email or email not in users:
        return jsonify({'message': 'User not found'}), 404
    users[email]['name'] = data.get('name', users[email]['name'])
    users[email]['phone'] = data.get('phone', users[email].get('phone', ''))
    users[email]['bio'] = data.get('bio', users[email].get('bio', ''))
    return jsonify({'message': 'Profile updated successfully'}), 200

@app.route('/profile/change-password', methods=['POST'])
@token_required
def profile_change_password():
    email = g.current_user_email
    if not email or email not in users:
        return jsonify({'message': 'User not found'}), 404
    otp_code = str(random.randint(100000, 999999))
    expiry = time.time() + 300
    if email not in auth_data: auth_data[email] = {}
    auth_data[email]['profile_reset_otp'] = {'code': otp_code, 'expiry': expiry}
    if send_otp_email(email, otp_code, "Password Change"):
        return jsonify({'message': 'OTP sent to your email'}), 200
    else:
        return jsonify({'message': 'Failed to send OTP email'}), 500

@app.route('/profile/verify-password-otp', methods=['POST'])
def verify_profile_password_otp():
    data = request.json
    email = data.get('email')
    otp = data.get('otp')
    if not email or not otp:
        return jsonify({'message': 'Email and OTP are required'}), 400
    user_auth = auth_data.get(email)
    if not user_auth or 'profile_reset_otp' not in user_auth:
        return jsonify({'message': 'No OTP found'}), 404
    otp_info = user_auth['profile_reset_otp']
    if time.time() > otp_info['expiry']:
        del user_auth['profile_reset_otp']
        return jsonify({'message': 'OTP has expired'}), 401
    if otp_info['code'] != otp:
        return jsonify({'message': 'Invalid OTP'}), 401
    return jsonify({'message': 'OTP verified successfully'}), 200

@app.route('/profile/update-password', methods=['POST'])
def update_profile_password():
    data = request.json
    email = data.get('email')
    otp = data.get('otp')
    new_password = data.get('new_password')
    if not all([email, otp, new_password]):
        return jsonify({'message': 'Missing required fields'}), 400
    user_auth = auth_data.get(email)
    if not user_auth or 'profile_reset_otp' not in user_auth:
        return jsonify({'message': 'Security check failed'}), 403
    if user_auth['profile_reset_otp']['code'] != otp:
        return jsonify({'message': 'Invalid OTP'}), 401
    hashed_pw = bcrypt.hashpw(new_password.encode(), bcrypt.gensalt()).decode()
    users[email]['password'] = hashed_pw
    del user_auth['profile_reset_otp']
    return jsonify({'message': 'Password updated successfully'}), 200

@app.route('/auth/register', methods=['POST'])
def register():
    data = request.json
    name = data.get('name')
    email = data.get('email')
    password = data.get('password')
    if not all([name, email, password]):
        return jsonify({'message': 'All fields are required'}), 400
    if email in users:
        return jsonify({'message': 'Email already exists'}), 400
    hashed_pw = bcrypt.hashpw(password.encode(), bcrypt.gensalt()).decode()
    users[email] = {
        'name': name,
        'email': email,
        'password': hashed_pw,
        'id': email,
        'scans': []
    }
    token = generate_token(email)
    return jsonify({
        'message': 'Registration successful',
        'accessToken': token,
        'user': {'id': users[email]['id'], 'name': name, 'email': email}
    }), 201

@app.route('/auth/login', methods=['POST'])
def login():
    data = request.json
    email = data.get('email')
    password = data.get('password')
    if not email or not password:
        return jsonify({'message': 'Email and password are required'}), 400
    user = users.get(email)
    if not user or not bcrypt.checkpw(password.encode(), user['password'].encode()):
        return jsonify({'message': 'Invalid email or password'}), 401
    otp_code = str(random.randint(100000, 999999))
    expiry = time.time() + 300
    if email not in auth_data: auth_data[email] = {}
    auth_data[email]['login_otp'] = {'code': otp_code, 'expiry': expiry}
    if send_otp_email(email, otp_code, "Login"):
        return jsonify({'message': 'OTP sent to your email', 'step': 'otp_verification'}), 200
    else:
        return jsonify({'message': 'Failed to send OTP email'}), 500

@app.route('/auth/verify-otp', methods=['POST'])
def verify_login_otp():
    data = request.json
    email = data.get('email')
    otp = data.get('otp')
    if not email or not otp:
        return jsonify({'message': 'Email and OTP are required'}), 400
    user_auth = auth_data.get(email)
    if not user_auth or 'login_otp' not in user_auth:
        return jsonify({'message': 'No OTP found for this email'}), 404
    otp_info = user_auth['login_otp']
    if time.time() > otp_info['expiry']:
        del user_auth['login_otp']
        return jsonify({'message': 'OTP has expired'}), 401
    if otp_info['code'] != otp:
        return jsonify({'message': 'Invalid OTP'}), 401
    del user_auth['login_otp']
    user = users.get(email)
    token = generate_token(email)
    return jsonify({
        'message': 'Login successful',
        'accessToken': token,
        'user': {'id': user.get('id', email), 'name': user['name'], 'email': user['email']}
    }), 200

@app.route('/auth/me', methods=['GET'])
@token_required
def auth_me():
    email = g.current_user_email
    if not email or email not in users:
        return jsonify({'message': 'User not found'}), 404
    user = users[email]
    return jsonify({'id': user.get('id', email), 'name': user['name'], 'email': user['email']}), 200

@app.route('/forgot-password', methods=['POST'])
def forgot_password():
    data = request.json
    email = data.get('email')

    if not email:
        return jsonify({'message': 'Email is required'}), 400

    if email not in users:
        return jsonify({'message': 'User not found'}), 404

    # Generate Reset OTP
    otp_code = str(random.randint(100000, 999999))
    expiry = time.time() + 300 # 5 minutes
    
    if email not in auth_data: auth_data[email] = {}
    auth_data[email]['reset_otp'] = {'code': otp_code, 'expiry': expiry}

    if send_otp_email(email, otp_code, "Password Reset"):
        return jsonify({'message': 'Reset OTP sent to your email'}), 200
    else:
        return jsonify({'message': 'Failed to send OTP email'}), 500

@app.route('/verify-reset-otp', methods=['POST'])
def verify_reset_otp():
    data = request.json
    email = data.get('email')
    otp = data.get('otp')

    if not email or not otp:
        return jsonify({'message': 'Email and OTP are required'}), 400

    user_auth = auth_data.get(email)
    if not user_auth or 'reset_otp' not in user_auth:
        return jsonify({'message': 'No reset OTP found for this email'}), 404

    otp_info = user_auth['reset_otp']
    if time.time() > otp_info['expiry']:
        del user_auth['reset_otp']
        return jsonify({'message': 'OTP has expired'}), 401

    if otp_info['code'] != otp:
        return jsonify({'message': 'Invalid OTP'}), 401

    # Success - Keep reset_otp verified status (or use a token)
    # For simplicity, we just check reset_otp existence in reset_password
    return jsonify({'message': 'OTP verified successfully'}), 200

@app.route('/reset-password', methods=['POST'])
def reset_password():
    data = request.json
    email = data.get('email')
    otp = data.get('otp')
    new_password = data.get('new_password')
    if not all([email, otp, new_password]):
        return jsonify({'message': 'All fields are required'}), 400
    user_auth = auth_data.get(email)
    if not user_auth or 'reset_otp' not in user_auth:
        return jsonify({'message': 'Security check failed'}), 403
    otp_info = user_auth['reset_otp']
    if otp_info['code'] != otp:
        return jsonify({'message': 'Invalid OTP'}), 401
    # Success - Update password and clear OTP
    if email in users:
        hashed_pw = bcrypt.hashpw(new_password.encode(), bcrypt.gensalt()).decode()
        users[email]['password'] = hashed_pw
        del user_auth['reset_otp']
        print(f"--- Password updated for {email} ---")
        return jsonify({'message': 'Password reset successful'}), 200
    else:
        return jsonify({'message': 'User not found'}), 404

from concurrent.futures import ThreadPoolExecutor
executor = ThreadPoolExecutor(max_workers=4)

@app.route('/ocr', methods=['POST'])
@token_required
def ocr_image():
    def process_ocr(image_path):
        processed_path = None
        try:
            processed_path = preprocess_image(image_path)
            path_to_scan = processed_path if processed_path else image_path
            result = reader.readtext(path_to_scan, detail=0, paragraph=True)
            extracted_text = "\n".join(result) if result else ""
            return extracted_text
        finally:
            for p in [image_path, processed_path]:
                if p and os.path.exists(p):
                    try: os.remove(p)
                    except: pass

    if 'image' not in request.files:
        return jsonify({'error': 'No image file provided'}), 400

    image_file = request.files['image']
    temp = tempfile.NamedTemporaryFile(delete=False, suffix=".jpg")
    image_path = temp.name
    temp.close()
    image_file.save(image_path)

    try:
        extracted_text = process_ocr(image_path)
        return jsonify({
            'success': True,
            'text': extracted_text,
            'count': len(extracted_text.split('\n')) if extracted_text else 0
        })
    except Exception as e:
        return jsonify({'success': False, 'error': str(e)}), 500

@app.route('/')
def home():
    return "Flask OCR API is running!"

if __name__ == '__main__':
    app.run(host='0.0.0.0', port=5000, debug=True)
