import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/design/app_colors.dart';
import '../../../core/navigation/route_names.dart';

class ServicesHubScreen extends StatelessWidget {
  const ServicesHubScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final items = const [
      _ServiceHubItem(
        titleAr: 'البطولات',
        titleEn: 'Tournaments',
        subtitleAr: 'استكشف البطولات المتاحة',
        subtitleEn: 'Browse available tournaments',
        icon: Icons.emoji_events_rounded,
        serviceType: 'tournaments',
      ),
      _ServiceHubItem(
        titleAr: 'الأكاديميات',
        titleEn: 'Academies',
        subtitleAr: 'حجوزات التدريب والاشتراكات',
        subtitleEn: 'Training bookings & subscriptions',
        icon: Icons.sports_rounded,
        serviceType: 'academies',
      ),
      _ServiceHubItem(
        titleAr: 'المعسكرات',
        titleEn: 'Camps',
        subtitleAr: 'معسكرات وتجارب مكثفة',
        subtitleEn: 'Intensive camps',
        icon: Icons.forest_rounded,
        serviceType: 'camps',
      ),
      _ServiceHubItem(
        titleAr: 'الاستشارات',
        titleEn: 'Consultations',
        subtitleAr: 'احجز استشارة مع متخصص',
        subtitleEn: 'Book a consultation',
        icon: Icons.support_agent_rounded,
        serviceType: 'consultations',
      ),
      _ServiceHubItem(
        titleAr: 'كورسات عن بُعد',
        titleEn: 'Remote courses',
        subtitleAr: 'تعلّم من أي مكان',
        subtitleEn: 'Learn anywhere',
        icon: Icons.video_library_rounded,
        serviceType: 'remote-courses',
      ),
    ];

    final isAr = Localizations.localeOf(context).languageCode == 'ar';

    return Scaffold(
      backgroundColor: AppColors.beige,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      GestureDetector(
                        onTap: () => context.pop(),
                        child: Container(
                          width: 44,
                          height: 44,
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(14),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.04),
                                blurRadius: 10,
                                offset: const Offset(0, 4),
                              ),
                            ],
                          ),
                          child: const Icon(Icons.arrow_back_ios_new_rounded,
                              size: 18, color: AppColors.purple),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        isAr ? 'خدماتنا' : 'Services',
                        style: GoogleFonts.cairo(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                          color: AppColors.foreground,
                        ),
                      ),
                      const Spacer(),
                      TextButton(
                        onPressed: () =>
                            context.push(RouteNames.myServiceBookings),
                        child: Text(
                          isAr ? 'حجوزاتي' : 'My bookings',
                          style: GoogleFonts.cairo(
                            fontWeight: FontWeight.bold,
                            color: AppColors.purple,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    isAr
                        ? 'اختر نوع الخدمة ثم استكشف التفاصيل والحجز.'
                        : 'Pick a service type, then explore and book.',
                    style: GoogleFonts.cairo(
                      fontSize: 13,
                      color: AppColors.mutedForeground,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Expanded(
                    child: ListView.separated(
                      physics: const BouncingScrollPhysics(),
                      itemCount: items.length,
                      separatorBuilder: (_, __) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final item = items[index];
                        return _ServiceCard(
                          title: isAr ? item.titleAr : item.titleEn,
                          subtitle: isAr ? item.subtitleAr : item.subtitleEn,
                          icon: item.icon,
                          onTap: () {
                            if (item.serviceType == 'academies') {
                              context.push(RouteNames.academiesHub);
                            } else {
                              context.push(
                                RouteNames.serviceCatalog,
                                extra: {'serviceType': item.serviceType},
                              );
                            }
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
    );
  }
}

class _ServiceHubItem {
  final String titleAr;
  final String titleEn;
  final String subtitleAr;
  final String subtitleEn;
  final IconData icon;
  final String serviceType;

  const _ServiceHubItem({
    required this.titleAr,
    required this.titleEn,
    required this.subtitleAr,
    required this.subtitleEn,
    required this.icon,
    required this.serviceType,
  });
}

class _ServiceCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback onTap;

  const _ServiceCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 10,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              width: 52,
              height: 52,
              decoration: BoxDecoration(
                color: AppColors.purple.withOpacity(0.10),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Icon(icon, color: AppColors.purple, size: 26),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: GoogleFonts.cairo(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: AppColors.foreground,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.cairo(
                      fontSize: 12,
                      color: AppColors.mutedForeground,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 10),
            const Icon(Icons.arrow_forward_ios_rounded,
                size: 16, color: AppColors.mutedForeground),
          ],
        ),
      ),
    );
  }
}
