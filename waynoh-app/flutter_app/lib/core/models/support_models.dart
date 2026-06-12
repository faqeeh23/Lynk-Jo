// lib/core/models/support_models.dart

class SupportFaq {
  final String id;
  final String category;
  final String question;
  final String? questionAr;
  final String answer;
  final String? answerAr;
  final int order;
  final bool isActive;

  SupportFaq({
    required this.id,
    required this.category,
    required this.question,
    this.questionAr,
    required this.answer,
    this.answerAr,
    this.order = 0,
    this.isActive = true,
  });

  factory SupportFaq.fromJson(Map<String, dynamic> json) {
    return SupportFaq(
      id: json['id'] as String? ?? '',
      category: json['category'] as String? ?? 'General',
      question: json['question'] as String? ?? '',
      questionAr: json['question_ar'] as String?,
      answer: json['answer'] as String? ?? '',
      answerAr: json['answer_ar'] as String?,
      order: json['order'] as int? ?? 0,
      isActive: json['is_active'] as bool? ?? true,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'category': category,
      'question': question,
      if (questionAr != null) 'question_ar': questionAr,
      'answer': answer,
      if (answerAr != null) 'answer_ar': answerAr,
      'order': order,
      'is_active': isActive,
    };
  }
}

class AppInfo {
  final String website;
  final String supportEmail;
  final String supportPhone;
  final String? whatsapp;
  final String? facebook;
  final String? instagram;
  final String? twitter;

  AppInfo({
    required this.website,
    required this.supportEmail,
    required this.supportPhone,
    this.whatsapp,
    this.facebook,
    this.instagram,
    this.twitter,
  });

  factory AppInfo.fromJson(Map<String, dynamic> json) {
    return AppInfo(
      website: json['website'] as String? ?? 'www.lynkjo.com',
      supportEmail: json['support_email'] as String? ?? 'support@lynkjo.com',
      supportPhone: json['support_phone'] as String? ?? '',
      whatsapp: json['whatsapp'] as String?,
      facebook: json['facebook'] as String?,
      instagram: json['instagram'] as String?,
      twitter: json['twitter'] as String?,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'website': website,
      'support_email': supportEmail,
      'support_phone': supportPhone,
      if (whatsapp != null) 'whatsapp': whatsapp,
      if (facebook != null) 'facebook': facebook,
      if (instagram != null) 'instagram': instagram,
      if (twitter != null) 'twitter': twitter,
    };
  }
}
