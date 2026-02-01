class AppConstants {
  // 🔹 App Info
  static const String appName = "VisiScan";
  static const String appTagline = "Your personal card manager";

  // 🔹 API
  // Physical phone → use your PC local network IP
  static const String baseApiUrl = "http://10.71.53.144:5000";
  static const String ocrEndpoint = "/ocr";

  // 🔹 Timeouts
  static const int apiTimeoutSeconds = 90;

  // 🔹 UI Spacing
  static const double pagePadding = 24.0;
  static const double cardRadius = 28.0;
  static const double inputRadius = 20.0;
  static const double buttonHeight = 58.0;

  // 🔹 Messages
  static const String noImageSelected =
      "Please select a business card image first";
  static const String ocrFailed =
      "Text extraction failed. Please try again.";
  static const String loadingText = "Extracting text...";

  // 🔹 Storage Keys (for future use)
  static const String savedCardsKey = "saved cards";
  static const String userEmailKey = "user email";
}
