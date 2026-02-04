class OcrResult {
  final String? name;
  final String? company;
  final List<String> phones;
  final String? email;
  final String rawText;
  final String? suggestedTitle;

  OcrResult({
    this.name,
    this.company,
    this.phones = const [],
    this.email,
    required this.rawText,
    this.suggestedTitle,
  });

  factory OcrResult.fromRawText(String rawText) {
    // Dummy parsing logic for demonstration; replace with real parsing as needed
    return OcrResult(
      name: null,
      company: null,
      phones: [],
      email: null,
      rawText: rawText,
      suggestedTitle: null,
    );
  }
}
