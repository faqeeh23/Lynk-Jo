// lib/core/models/announcement_model.dart

class Announcement {
  final String id;
  final String textAr;
  final String? textEn;
  final String? linkUrl; // Optional action URL
  final bool isActive;

  Announcement({
    required this.id,
    required this.textAr,
    this.textEn,
    this.linkUrl,
    this.isActive = true,
  });

  factory Announcement.fromJson(Map<String, dynamic> json) {
    return Announcement(
      id: json['id']?.toString() ?? '',
      textAr: json['text_ar'] ?? json['text'] ?? '',
      textEn: json['text_en'],
      linkUrl: json['link_url'],
      isActive: json['is_active'] ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'text_ar': textAr,
      'text_en': textEn,
      'link_url': linkUrl,
      'is_active': isActive,
    };
  }
}
