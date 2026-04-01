# VisiScan

VisiScan is a Flutter app that converts business card photos into structured, searchable contacts.

It combines:
- a Flutter mobile frontend
- a Flask + EasyOCR backend API
- Firebase services (Authentication, Firestore, Messaging)

## What VisiScan Does

- Authenticates users with Firebase Email/Password
- Scans business cards from camera or gallery
- Sends images to a protected OCR API with Firebase ID token
- Extracts structured fields from OCR text
- Lets users review and edit extracted data before saving
- Stores contacts per user in Firestore
- Supports search and saved-card archive views
- Shows local notifications and supports FCM handling
- Supports light and dark themes

## Core Features

### Authentication and User Isolation
- Firebase Authentication (login, registration, forgot password)
- User-scoped data storage under each user document

### Smart Card Scanning
- Camera and gallery image input
- Multipart image upload to backend endpoint

### OCR and Structured Parsing
- EasyOCR inference on backend
- Multi-variant preprocessing pipeline:
	- CLAHE grayscale
	- original color
	- adaptive threshold fallback
- Smart resize before OCR for faster processing
- Early-exit OCR strategy when enough text is detected
- Regex-based extraction for key fields:
	- shop/company name
	- phone numbers (Indian mobile format)
	- email
	- address
	- additional details

### Review and Editable Results
- Extracted fields are shown in editable form
- Validation before save:
	- phone number format
	- email format
- Save enabled only when meaningful data exists

### Contact Management
- Save, update, and delete contacts
- Firestore writes include timestamps and structured fields
- Recent activity shown on dashboard

### Search, Archive, and UX
- Search screen for saved cards
- Saved cards listing and detail view
- Bottom navigation flow
- Light/dark mode support

### Notifications
- Firebase Cloud Messaging initialization
- Local "card saved" notification
- Scheduled review reminder notification

## Architecture

```text
Flutter App (UI + Auth + Firestore)
						|
						|  Bearer <Firebase ID token>
						v
Flask OCR API (EasyOCR + parsing)
						|
						v
Firebase (Auth verification + Firestore + Messaging)
```

## Application Workflow

1. User signs in with Firebase Authentication.
2. User captures or selects a business card image.
3. App calls POST /ocr with image + Firebase ID token.
4. Backend verifies token, preprocesses image, runs OCR, and parses text.
5. App displays extracted fields for user review/edit.
6. User saves final data.
7. Data is stored in Firestore at users/{uid}/scans/{scanId}.

## Tech Stack

### Frontend
- Flutter (Dart 3)
- Provider (state management)
- Firebase SDKs:
	- firebase_core
	- firebase_auth
	- cloud_firestore
	- firebase_messaging
- flutter_local_notifications
- http
- image_picker
- shared_preferences
- flutter_secure_storage
- url_launcher

### Backend
- Flask
- flask-cors
- EasyOCR
- OpenCV
- NumPy
- Pillow
- Firebase Admin SDK

## Project Structure

```text
MAD_app/
|-- lib/                    # Flutter application code
|   |-- config/             # Theme, routes, constants
|   |-- model/              # OCR and scan models
|   |-- screens/            # Auth, dashboard, upload, card, saved, profile
|   |-- services/           # Auth, Firestore, OCR API, notifications
|   |-- widgets/            # Reusable UI widgets
|   `-- main.dart
|-- backend/                # Flask OCR API
|   |-- app.py
|   |-- requirements.txt
|   |-- easyocr_models/
|   `-- firebase_service_account.json
|-- assets/                 # Images and fonts
|-- android/, ios/, web/, windows/, macos/, linux/
`-- README.md
```

## Firestore Data Shape

Top-level collections:
- users/{uid}

Scans subcollection:
- users/{uid}/scans/{scanId}

Common scan fields:
- title
- text
- rawText
- shopName
- personName
- phones (array)
- email
- address
- other (array)
- imagePath
- createdAt
- updatedAt

## API Contract

Base URL example:
- http://0.0.0.0:5000

### Health Check
- Method: GET
- Path: /
- Response: status JSON

### OCR Endpoint (Protected)
- Method: POST
- Path: /ocr
- Auth header: Authorization: Bearer <firebase_id_token>
- Body: multipart/form-data
	- image: uploaded business card image

Success response includes:
- text
- parsed
- word_count
- variant
- time_s
- uid

## Setup Guide

## 1) Prerequisites

- Flutter SDK (3.x)
- Python 3.10+
- Firebase project with:
	- Authentication (Email/Password)
	- Cloud Firestore
	- Cloud Messaging

## 2) Firebase Configuration

1. Add Android config file:
	 - place google-services.json at android/app/google-services.json
2. Download Firebase Admin service account JSON
3. Save it as:
	 - backend/firebase_service_account.json

## 3) Backend Setup (Flask OCR API)

PowerShell:

```powershell
cd backend
python -m venv .venv
.\.venv\Scripts\Activate.ps1
pip install -r requirements.txt
python app.py
```

## 4) App Configuration

Update backend URL in:
- lib/config/constants.dart

Set AppConstants.baseApiUrl to your machine's LAN IP when testing on a physical phone.

Example:
- http://192.168.x.x:5000

Do not use localhost on a real device.

## 5) Run Flutter App

```powershell
flutter pub get
flutter run
```

## Troubleshooting

### 401 Unauthorized on /ocr
- Ensure the user is logged in
- Ensure Firebase service account JSON is valid in backend/
- Ensure Authorization header is sent as Bearer token

### Connection or Timeout Errors
- Confirm backend server is running
- Confirm base API URL is reachable from device
- Confirm phone and backend machine are on the same Wi-Fi network

### Empty or Weak OCR Output
- Improve lighting and focus
- Avoid glare and motion blur
- Keep business card flat in frame

## Security Considerations

- Treat backend/firebase_service_account.json as sensitive
- Do not commit real production secrets
- Enforce strict Firestore rules
- Use HTTPS and hardened deployment in production
- Validate backend inputs and file upload handling

## Current Limitations

- Backend is designed for local/dev usage by default
- OCR is currently configured with English reader only
- OCR quality depends heavily on image quality
- No full automated test suite for all app/backend flows

## Roadmap Ideas

- Better person-name extraction accuracy
- Multi-language OCR support
- Duplicate contact detection before save
- Cloud-hosted backend with HTTPS
- Contact export and sharing options

## Author

Jay Ariwala

B.Tech IT Student | Machine Learning and AI Enthusiast
