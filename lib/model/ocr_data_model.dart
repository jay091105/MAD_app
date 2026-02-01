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
        String p = match.group(0)!.trim();
        if (p.replaceAll(RegExp(r'\D'), '').length >= 10) {
          if (!phones.contains(p)) phones.add(p);
        }
      }
    }

    final commonLabels = ['phone', 'email', 'mobile', 'tel', 'fax', 'web', 'website', 'address', 'www', 'p:', 'e:', 'm:'];
    final companySuffixes = ['inc', 'ltd', 'corp', 'llc', 'group', 'solutions', 'technologies', 'services', 'co.'];
    
    for (int i = 0; i < lines.length && i < 8; i++) {
      String line = lines[i];
      String lowerLine = line.toLowerCase();
      
      bool isLabel = commonLabels.any((label) => lowerLine.startsWith(label));
      bool hasNumbers = line.contains(RegExp(r'\d'));
      bool hasAt = line.contains('@');
      
      if (isLabel || hasAt) continue;

      if (company == null) {
        bool hasSuffix = companySuffixes.any((suffix) => lowerLine.contains(suffix));
        if (hasSuffix) {
          company = line;
          continue;
        }
      }

      if (name == null && !hasNumbers && line.length > 3 && line.split(' ').length <= 4) {
        name = line;
      }
    }

    if (company == null && lines.isNotEmpty) {
       String firstLine = lines[0];
       if (!firstLine.contains('@') && !firstLine.contains(RegExp(r'\d')) && firstLine.length > 2) {
         company = firstLine;
         if (name == company) name = lines.length > 1 ? lines[1] : null;
       }
    }

    return OcrResult(
      rawText: text,
      name: name,
      company: company,
      phones: phones,
      email: email,
    );
  }
}
