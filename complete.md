# What is Complete?

**Complete** is a mobile application that leverages machine learning and cloud services to provide document scanning, OCR (Optical Character Recognition), and secure user authentication. The app is designed to streamline the process of scanning, extracting, and managing document data, making it accessible and secure for users.

## Workflow

1. **User Authentication**
   - Users can sign up or log in using email/password or phone OTP (One-Time Password).
   - Authentication is managed using Firebase Authentication.

2. **Document Scanning & OCR**
   - Users scan documents using the app.
   - The scanned images are processed using OCR models to extract text and relevant data.

3. **Data Management**
   - Extracted data can be saved, viewed, or managed within the app.
   - User data and authentication state are securely managed.

4. **Logout & Session Management**
   - Users can log out, and session tokens are managed securely.

## What is Done Using Firebase

- **User Authentication**: 
  - Email/password sign up and login.
  - Phone number authentication with OTP verification.
  - Authentication state management (login/logout, auth state stream).
  - Token management (force-refresh ID tokens).
- **Session Management**:
  - Securely sign out users.
  - Listen to authentication state changes in real-time.

Firebase provides a secure and scalable backend for user authentication, session management, and token handling, ensuring a seamless and safe user experience in the Complete app.