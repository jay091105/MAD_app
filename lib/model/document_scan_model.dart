class ScanModel {
  final String id;
  final String title;
  final String text;
  final DateTime timestamp;

  ScanModel({
    required this.id,
    required this.title,
    required this.text,
    required this.timestamp,
  });

  factory ScanModel.fromJson(Map<String, dynamic> json) {
    return ScanModel(
      id: json['id'],
      title: json['title'],
      text: json['text'],
      timestamp: DateTime.parse(json['timestamp']),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'text': text,
    'timestamp': timestamp.toIso8601String(),
  };
}
