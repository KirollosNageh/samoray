import 'package:flutter/material.dart';

/// رياضات الأكاديمية — قيمة [apiSubtype] تُرسل كـ `subtype` في طلب `GET /api/academies`.
class AcademySport {
  final String apiSubtype;
  final String titleAr;
  final String titleEn;
  final IconData icon;

  const AcademySport({
    required this.apiSubtype,
    required this.titleAr,
    required this.titleEn,
    required this.icon,
  });
}

/// قائمة الرياضات المطلوبة في الواجهة (يتوافق مع فلترة الكتالوج من الـ API).
class AcademySports {
  AcademySports._();

  static const List<AcademySport> all = [
    AcademySport(
      apiSubtype: 'mma',
      titleAr: 'MMA',
      titleEn: 'MMA',
      icon: Icons.sports_mma_rounded,
    ),
    AcademySport(
      apiSubtype: 'jiu-jitsu',
      titleAr: 'الجيو جيتسو',
      titleEn: 'Jiu-Jitsu',
      icon: Icons.self_improvement_rounded,
    ),
    AcademySport(
      apiSubtype: 'kickbox',
      titleAr: 'الكيك بوكس',
      titleEn: 'Kickbox',
      icon: Icons.sports_kabaddi_rounded,
    ),
    AcademySport(
      apiSubtype: 'parkour',
      titleAr: 'الباركور',
      titleEn: 'Parkour',
      icon: Icons.directions_run_rounded,
    ),
    AcademySport(
      apiSubtype: 'callisthenics',
      titleAr: 'التمارين الإيقاعية',
      titleEn: 'Callisthenics',
      icon: Icons.fitness_center_rounded,
    ),
  ];
}
