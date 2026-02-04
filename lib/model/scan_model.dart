class ScanModel {
  final String id;
  final String title;
  final String text;
  final DateTime createdAt;

  ScanModel({
    required this.id,
    required this.title,
    required this.text,
    required this.createdAt,
  });

  factory ScanModel.fromJson(Map<String, dynamic> json) {
    return ScanModel(
      id: json['id'],
      title: json['title'],
      text: json['text'],
      createdAt: DateTime.parse(json['createdAt']),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'title': title,
        'text': text,
        'createdAt': createdAt.toIso8601String(),
      };
}
