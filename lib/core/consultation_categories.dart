/// يطابق `subtype` في الـ API والوثيقة consultations_flutter_api.md
class ConsultationCategories {
  ConsultationCategories._();

  static const List<String> orderedSlugs = [
    'training_development',
    'sports_psychology',
    'refereeing',
    'physiotherapy',
    'player_marketing',
  ];

  static const Map<String, String> labelsAr = {
    'training_development': 'استشارات التدريب والتطوير',
    'sports_psychology': 'الاستشارات النفسية للرياضيين',
    'refereeing': 'التحكيم',
    'physiotherapy': 'إصابات الملاعب / العلاج الطبيعي',
    'player_marketing': 'تسويق اللاعبين / إدارة الأداء',
  };

  static const Map<String, String> labelsEn = {
    'training_development': 'Training & development',
    'sports_psychology': 'Sports psychology',
    'refereeing': 'Refereeing',
    'physiotherapy': 'Pitch injuries / physiotherapy',
    'player_marketing': 'Player marketing / performance',
  };

  static String labelFor(String? slug, bool isAr) {
    if (slug == null || slug.isEmpty) return '';
    return isAr
        ? (labelsAr[slug] ?? slug)
        : (labelsEn[slug] ?? slug);
  }
}
