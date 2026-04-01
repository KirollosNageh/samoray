import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/design/app_colors.dart';
import '../../../core/navigation/route_names.dart';
import '../../../services/student_services_service.dart';

class MyServiceBookingsScreen extends StatefulWidget {
  /// Opens this tab on load (e.g. `vr-cinema`). Clamped to valid range.
  final int? initialTabIndex;

  /// Prefer over [initialTabIndex]: matches `_types` by service key.
  final String? initialTabServiceType;

  const MyServiceBookingsScreen({
    super.key,
    this.initialTabIndex,
    this.initialTabServiceType,
  });

  @override
  State<MyServiceBookingsScreen> createState() =>
      _MyServiceBookingsScreenState();
}

class _MyServiceBookingsScreenState extends State<MyServiceBookingsScreen>
    with TickerProviderStateMixin {
  late final TabController _tabController;

  final _types = const [
    ('tournaments', 'البطولات', 'Tournaments'),
    ('academies', 'الأكاديميات', 'Academies'),
    ('camps', 'المعسكرات', 'Camps'),
    ('consultations', 'الاستشارات', 'Consultations'),
    ('remote-courses', 'عن بُعد', 'Remote'),
    ('vr-cinema', 'سينما الساموراي (VR)', 'Samurai VR'),
  ];

  @override
  void initState() {
    super.initState();
    final len = _types.length;
    var idx = 0;
    if (widget.initialTabServiceType != null &&
        widget.initialTabServiceType!.isNotEmpty) {
      final i = _types.indexWhere((t) => t.$1 == widget.initialTabServiceType);
      if (i >= 0) idx = i;
    } else if (widget.initialTabIndex != null) {
      idx = widget.initialTabIndex!.clamp(0, len - 1);
    }
    _tabController = TabController(length: len, vsync: this, initialIndex: idx);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    return Scaffold(
      backgroundColor: AppColors.beige,
      body: SafeArea(
        child: Column(
          children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
                  child: Row(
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
                        isAr ? 'حجوزاتي' : 'My bookings',
                        style: GoogleFonts.cairo(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppColors.foreground,
                        ),
                      ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  child: TabBar(
                    controller: _tabController,
                    isScrollable: true,
                    labelStyle: GoogleFonts.cairo(fontWeight: FontWeight.bold),
                    labelColor: AppColors.purple,
                    unselectedLabelColor: AppColors.mutedForeground,
                    indicatorColor: AppColors.purple,
                    tabs: [
                      for (final t in _types) Tab(text: isAr ? t.$2 : t.$3),
                    ],
                  ),
                ),
                const SizedBox(height: 8),
                Expanded(
                  child: TabBarView(
                    controller: _tabController,
                    children: [
                      for (final t in _types) _BookingsList(serviceType: t.$1),
                    ],
                  ),
                ),
              ],
            ),
          ),
    );
  }
}

class _BookingsList extends StatefulWidget {
  final String serviceType;
  const _BookingsList({required this.serviceType});

  @override
  State<_BookingsList> createState() => _BookingsListState();
}

class _BookingsListState extends State<_BookingsList> {
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _items = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await StudentServicesService.instance.myBookings(
        serviceType: widget.serviceType,
        page: 1,
        limit: 20,
      );
      final data = (res['data'] as Map?)?.cast<String, dynamic>() ?? {};
      final list = (data['data'] as List?) ?? const [];
      setState(() {
        _items = list.map((e) => (e as Map).cast<String, dynamic>()).toList();
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    if (_loading) return const Center(child: CircularProgressIndicator());
    if (_error != null) {
      return ListView(
        physics: const BouncingScrollPhysics(),
        children: [
          const SizedBox(height: 40),
          Center(
            child: Text(
              _error!,
              textAlign: TextAlign.center,
              style: GoogleFonts.cairo(
                color: Colors.red,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          const SizedBox(height: 12),
          Center(
            child: TextButton(
              onPressed: _load,
              child: Text(
                isAr ? 'إعادة المحاولة' : 'Retry',
                style: GoogleFonts.cairo(
                  color: AppColors.purple,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      );
    }

    if (_items.isEmpty) {
      return Center(
        child: Text(
          isAr ? 'لا توجد حجوزات حتى الآن' : 'No bookings yet',
          style: GoogleFonts.cairo(color: AppColors.mutedForeground),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _load,
      child: ListView.separated(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
        itemCount: _items.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, index) {
          final item = _items[index];
          final id = item['id']?.toString() ?? '';
          final status = item['status']?.toString() ?? '';
          final paymentStatus = item['paymentStatus']?.toString() ??
              item['payment_status']?.toString() ??
              '';
          final total = item['totalPrice']?.toString() ??
              item['total_price']?.toString() ??
              '';
          final service = item['service'];
          String? serviceTitle;
          String? serviceId;
          if (service is Map) {
            final sm = service.cast<String, dynamic>();
            serviceTitle = sm['title']?.toString();
            serviceId = sm['id']?.toString();
          }
          serviceId ??= item['serviceCatalogId']?.toString() ??
              item['service_catalog_id']?.toString();
          final canOpenDetails = serviceId != null && serviceId.isNotEmpty;
          return Container(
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
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  serviceTitle != null && serviceTitle.isNotEmpty
                      ? serviceTitle
                      : (isAr
                          ? 'حجز #${id.isEmpty ? (index + 1) : id.substring(0, id.length > 8 ? 8 : id.length)}'
                          : 'Booking'),
                  style: GoogleFonts.cairo(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: AppColors.foreground,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  '${isAr ? 'الحالة' : 'status'}: $status  •  ${isAr ? 'الدفع' : 'payment'}: $paymentStatus  •  ${isAr ? 'الإجمالي' : 'total'}: $total',
                  style: GoogleFonts.cairo(
                    fontSize: 12,
                    color: AppColors.mutedForeground,
                  ),
                ),
                if (canOpenDetails) ...[
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton.icon(
                      onPressed: () {
                        if (widget.serviceType == 'vr-cinema') {
                          context.push(
                            RouteNames.vrCinemaDetail,
                            extra: {
                              'id': serviceId,
                              if (service is Map) 'item': service,
                            },
                          );
                          return;
                        }
                        context.push(
                          RouteNames.serviceDetails,
                          extra: {
                            'serviceType': widget.serviceType,
                            'id': serviceId,
                            if (service is Map) 'item': service,
                          },
                        );
                      },
                      icon: Icon(
                        widget.serviceType == 'tournaments'
                            ? Icons.sports_soccer_outlined
                            : widget.serviceType == 'vr-cinema'
                                ? Icons.movie_filter_rounded
                                : Icons.open_in_new_rounded,
                        size: 18,
                        color: AppColors.purple,
                      ),
                      label: Text(
                        widget.serviceType == 'tournaments'
                            ? (isAr
                                ? 'البطولة والمباريات'
                                : 'Tournament & matches')
                            : widget.serviceType == 'vr-cinema'
                                ? (isAr
                                    ? 'تفاصيل التجربة'
                                    : 'Experience details')
                                : (isAr ? 'تفاصيل الخدمة' : 'Service details'),
                        style: GoogleFonts.cairo(
                          fontWeight: FontWeight.bold,
                          color: AppColors.purple,
                        ),
                      ),
                      style: OutlinedButton.styleFrom(
                        side: BorderSide(
                          color: AppColors.purple.withOpacity(0.35),
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                    ),
                  ),
                ],
              ],
            ),
          );
        },
      ),
    );
  }
}
