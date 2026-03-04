class OcrResult {
  final String rawText;
  final String? personName;
  final String? shopName;
  final List<String> phones;
  final String? email;
  final String? address;
  final List<String> otherDetails;

  // Backward-compat surface for existing callers.
  String? get name => personName;
  String? get company => shopName;
  List<String> get names =>
      personName != null && personName!.isNotEmpty ? [personName!] : const [];
  List<String> get other => otherDetails;

  OcrResult({
    required this.rawText,
    this.personName,
    this.shopName,
    this.phones = const [],
    this.email,
    this.address,
    this.otherDetails = const [],
  });

  String get suggestedTitle {
    if (shopName != null && shopName!.isNotEmpty) return shopName!;
    if (personName != null && personName!.isNotEmpty) return personName!;
    return 'Scanned Document';
  }

  /// Preferred path: use backend structured JSON
  factory OcrResult.fromParsed(String rawText, Map<String, dynamic> parsed) {
    final rawPhones = (parsed['phones'] as List?)?.cast<String>() ?? [];
    final rawOther = (parsed['other_details'] as List?)?.cast<String>() ?? [];

    final phones = <String>[];
    for (final p in rawPhones) {
      if (!phones.contains(p)) phones.add(p);
    }

    return OcrResult(
      rawText: parsed['raw_text'] as String? ?? rawText,
      personName: parsed['person_name'] as String?, // will usually be null
      shopName: parsed['shop_name'] as String?,
      phones: phones,
      email: parsed['email'] as String?,
      address: parsed['address'] as String?,
      otherDetails: rawOther,
    );
  }

  /// Fallback path: light client-side parsing when backend structured data
  /// is unavailable. Person name is not auto-detected.
  factory OcrResult.fromRawText(String text) {
    String cleaned = text
        .replaceAll(RegExp(r'[^\w\d@.\-+\s\n,:;()\/\\]'), ' ')
        .replaceAll(RegExp(r'[ \t]{2,}'), ' ')
        .replaceAll(RegExp(r'\n{2,}'), '\n')
        .trim();
    final lines = cleaned
        .split('\n')
        .map((l) => l.trim())
        .where((l) => l.isNotEmpty)
        .toList();

    String? email;
    final List<String> phones = [];
    String? personName;
    String? shopName;
    String? address;
    final List<String> other = [];

    final phoneRe = RegExp(r'(?:\+91[\s-]*|0091[\s-]*|0)?([6-9]\d{9})(?!\d)');
    final emailRe = RegExp(r'[a-zA-Z0-9._%+\-]+@[a-zA-Z0-9.\-]+\.[a-zA-Z]{2,}');
    final addrKw = RegExp(
        r'\b(road|rd|street|market|phase|sector|opp|opposite|near|nagar|colony|block|lane|avenue|marg|vihar|enclave|park|chowk|circle|plot|flat|house|building|bldg|village|city|town|state)\b',
        caseSensitive: false);
    final pinRe = RegExp(r'\b[1-9]\d{5}\b');

    bool isUpper(String line) {
      final letters = line.replaceAll(RegExp(r'[^A-Za-z]'), '');
      if (letters.length < 4) return false;
      final upperCount = letters.split('').where((c) => c == c.toUpperCase()).length;
      return upperCount / letters.length >= 0.7;
    }

    try {
      for (final line in lines) {
        // email
        if (email == null) {
          final em = emailRe.firstMatch(line);
          if (em != null) {
            email = em.group(0);
            continue;
          }
        }

        // phone
        final lineNoLabel = line.replaceAll(
            RegExp(r'\b(mob|mobile|ph|phone|tel|contact)\s*[:.\-]?\s*',
                caseSensitive: false),
            ' ');
        bool hadPhone = false;
        for (final m in phoneRe.allMatches(lineNoLabel)) {
          final p = m.group(1) ?? '';
          if (p.length == 10 && !phones.contains(p)) {
            phones.add(p);
            hadPhone = true;
          }
        }
        if (hadPhone) continue;

        // shop name heuristic (uppercase-heavy line)
        if (shopName == null && isUpper(line) && line.length > 5) {
          shopName = line;
          continue;
        }

        // address
        if (pinRe.hasMatch(line) ||
            (addrKw.hasMatch(line) && RegExp(r'\d').hasMatch(line))) {
          address ??= line;
          continue;
        }

        if (line.length > 2) other.add(line);
      }
    } catch (_) {
      return OcrResult(rawText: cleaned);
    }

    return OcrResult(
      rawText: cleaned,
      personName: personName,
      shopName: shopName,
      phones: phones,
      email: email,
      address: address,
      otherDetails: other,
    );
  }
}
