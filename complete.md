# VisiScan — Project Audit & Completion Report

Date: 2026-02-01

## Summary
- Project name: `visiscan`
- Status: Core UI flows implemented and functional (auth, upload, OCR, scan history).
- Overall completion estimate: ~85% (UI & flows present; branding and small refinements needed).

## Pages & Status
- Auth: Login ✅ (needs logo top center), Register ✅, OTP ✅, Forgot Password ✅
- Home: Dashboard ✅ (AppBar logo missing), Search ✅
- Upload / OCR: Upload screen ✅ (Pick, Scan, Loading, OCR display → good)
- Saved / Card details: Saved cards ✅, Card detail ✅
- Profile / Settings: Profile & Edit ✅, Settings ✅

## Workflows & Dataflow
- User signs in → `AuthService` communicates with backend (`/auth/login`, `/auth/verify-otp`) → receives JWT access token → token securely stored using device secure storage (`flutter_secure_storage`).
- On app startup, session restoration: if JWT exists, app calls `/auth/me` to validate and restore user session; if invalid/expired, token is cleared and user is redirected to Login.
- All protected API requests (e.g., `/ocr`, `/scans`) require `Authorization: Bearer <token>` header; backend validates JWT and attaches user context.
- User uploads/captures image → `ImagePickerService` → `OcrApiService` sends to `POST /ocr` (with JWT) → backend returns extracted text → parsed via `OcrResult.fromRawText()` → `ScanService.saveScan()` calls `POST /scans` (with JWT) and caches locally.
- Scans shown in Dashboard/Saved, tap navigates to `CardDetailScreen`.

## Issues & Recommendations
1. Branding: Add `assets/images/visiscan_logo.png` in:
   - Login screen (top-center)
   - AppBar leading icon + app name `VisiScan` across app
2. Theme: Update `lib/config/app_theme.dart`:
   - Primary: White background
   - Accent: Light Blue / Soft Blue gradients (replace `primaryEmerald`)
   - Ensure `Inter` font is provided or switch to a bundled font / Google Fonts
3. Remove duplicates:
   - Delete `lib/ml/ocr_model.dart` (unused/conflicting)
   - Delete root `easyocr_models/` (keep `backend/easyocr_models/`)
4. Security / API:
   - All authentication is backend-based using JWT (JSON Web Token) with secure password hashing (bcrypt).
   - JWT is stored in device secure storage and persists across app restarts.
   - All protected endpoints require valid JWT; unauthorized/expired tokens are handled gracefully.
   - User session is restored automatically if token is valid; otherwise, user is prompted to log in again.
   - Error handling improved: user-friendly messages for network, invalid credentials, token expiration, and unauthorized access. No backend/stack traces exposed to user.
5. Polish:
   - Place logo in AppBar, adjust sizes and spacing to match enterprise-style spec.
   - Add subtle gradient accents (soft blue), consistent shadows, and confirm font usage.

## Files to remove (proposed)
- `lib/ml/ocr_model.dart`
- `easyocr_models/` (root folder: `craft_mlt_25k.pth`, `temp.zip`)

## Next steps (suggested)
1. Duplicate files identified for removal (see list above). Confirmed: safe to delete. (User will delete them.)
2. Apply theming changes (color + font inclusion).
3. Add logo to Login & AppBar + minor UI tweaks.
4. Add automated tests & CI checks (optional).

## Authentication & Session Handling (2026-02-01)
- Backend authentication implemented: `/auth/register`, `/auth/login`, `/auth/verify-otp`, `/auth/me` endpoints.
- JWT-based authentication with secure password hashing (bcrypt).
- JWT stored in device secure storage (`flutter_secure_storage`), persists across app restarts.
- On app startup, session is restored if token is valid (via `/auth/me`); otherwise, user is logged out.
- All protected API requests include `Authorization: Bearer <token>` header.
- Logout flow clears JWT and user data from secure storage and redirects to Login.
- All error handling is user-friendly and production-grade.