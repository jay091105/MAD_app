# VisiScan

VisiScan is a Flutter mobile app for scanning business cards, extracting text with OCR, and saving structured contact data per user.

The project has two parts:

- Flutter app (frontend + Firebase Auth + Firestore)
- Flask OCR API (backend + EasyOCR + Firebase token verification)

## Features

- Email/password authentication with Firebase
- Business card capture from camera or gallery
- OCR extraction through Flask API
- Structured parsing from OCR text:
	- shop/company name
	- phone numbers
	- email
	- address
	- other details
- Save, edit, and delete scanned cards in Firestore
- Search/archive UI for saved cards
- Push and local notifications setup (Firebase Messaging + local notifications)
- Light/dark theme support

## Project Structure

- lib/: Flutter app code (screens, services, models, config)
- backend/: Flask OCR server
- assets/: app images/fonts
- android/, ios/, web/, windows/, macos/, linux/: platform runners

## Tech Stack

Frontend:

- Flutter
- Provider
- Firebase Core, Auth, Firestore, Messaging
- http, image_picker, url_launcher

Backend:

- Flask, flask-cors
- EasyOCR
- OpenCV, NumPy, Pillow
- Firebase Admin SDK

## Prerequisites

Install before running:

- Flutter SDK (3.x)
- Dart SDK (comes with Flutter)
- Python 3.10+ recommended
- Firebase project with Auth + Firestore + Cloud Messaging enabled

## Firebase Setup

1. Create a Firebase project.
2. Enable Authentication (Email/Password).
3. Enable Cloud Firestore.
4. Enable Cloud Messaging (for notifications).
5. Android app:
	 - Place google-services.json at android/app/google-services.json.
6. Backend service account:
	 - Download Firebase Admin service account JSON.
	 - Save as backend/firebase_service_account.json.

Important: The backend verifies Firebase ID tokens on protected OCR requests.

## Backend Setup (Flask OCR API)

From project root:

1. Go to backend folder.
2. Create and activate a virtual environment.
3. Install dependencies.
4. Start the server.

Example commands (PowerShell):

```powershell
cd backend
python -m venv .venv
.\.venv\Scripts\Activate.ps1
pip install -r requirements.txt
python app.py
```

Default backend URL: http://0.0.0.0:5000

Health check:

- GET / returns JSON status.

Protected OCR endpoint:

- POST /ocr
- Multipart form-data with image field name image
- Requires header: Authorization: Bearer <firebase_id_token>

## Flutter App Setup

From project root:

```powershell
flutter pub get
flutter run
```

## Required App Configuration

Update API base URL in lib/config/constants.dart:

- AppConstants.baseApiUrl must point to your running backend.
- For physical device testing, use your PC LAN IP, not localhost.

Current value in code is a local network IP example.

## Typical Flow

1. User signs in.
2. User opens scan screen and captures/selects card image.
3. App uploads image to OCR backend with Firebase ID token.
4. Backend runs OCR + structured parsing and returns results.
5. User reviews details and saves card.
6. Card is stored under users/{uid}/scans in Firestore.

## Data Model Notes

Saved scan documents include fields like:

- title
- text/rawText
- shopName
- personName
- phones
- email
- address
- other
- createdAt, updatedAt

## Troubleshooting

- 401 Unauthorized from /ocr:
	- Ensure user is logged in.
	- Ensure backend uses the correct Firebase service account.
- Connection/timeouts from app:
	- Confirm backend is running.
	- Confirm AppConstants.baseApiUrl points to reachable LAN IP.
	- Ensure phone and backend machine are on same network.
- No OCR text detected:
	- Try better lighting.
	- Keep card flat and in focus.
	- Avoid glare and motion blur.

## Security Notes

- Do not commit real secrets in production.
- Restrict Firestore rules and Firebase API access properly.
- Treat backend/firebase_service_account.json as sensitive.

## Current Status

README now reflects the implemented architecture and runtime flow in this repository, replacing the default Flutter template content.
