class OcrResult {
  final String rawText;
  final String? name;
  final String? company;
  final List<String> phones;
  final String? email;

  OcrResult({
    required this.rawText,
    this.name,
    this.company,
    this.phones = const [],
    this.email,
  });

  String get suggestedTitle {
    if (company != null && company!.isNotEmpty) return company!;
    if (name != null && name!.isNotEmpty) return name!;
    return "Scanned Document";
  }

  factory OcrResult.fromRawText(String text) {
    final lines = text.split('\n').map((l) => l.trim()).where((l) => l.isNotEmpty).toList();
    String? email;
    List<String> phones = [];
    String? name;
    String? company;

    final emailRegex = RegExp(r'[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}');
    final phoneRegex = RegExp(r'(\+?\d{1,4}[\s\-]?)?(\(?\d{2,5}\)?[\s\-]?)?[\d\s\-]{7,15}');

    for (var line in lines) {
      if (email == null) {
        final emailMatch = emailRegex.firstMatch(line);
        if (emailMatch != null) {
          email = emailMatch.group(0);
        }
      }
      
      final phoneMatches = phoneRegex.allMatches(line);
      for (var match in phoneMatches) {
