import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/api/api_endpoints.dart';
import '../../../core/consultation_categories.dart';
import '../../../core/design/app_colors.dart';
import '../../../core/navigation/route_names.dart';
import '../../../services/student_services_service.dart';
import '../../../utils/payment_flow.dart';

class ServiceDetailsScreen extends StatefulWidget {
  final String serviceType;
  final String id;
  final Map<String, dynamic>? initialItem;

  const ServiceDetailsScreen({
    super.key,
    required this.serviceType,
    required this.id,
    this.initialItem,
  });

  @override
  State<ServiceDetailsScreen> createState() => _ServiceDetailsScreenState();
}

class _ServiceDetailsScreenState extends State<ServiceDetailsScreen> {
  bool _loading = true;
  String? _error;
  Map<String, dynamic>? _item;

  bool _bookingLoading = false;
  final _notesController = TextEditingController();
  int _quantity = 1;
  String _paymentMethod = 'card';

  /// consultations_flutter_api.md: اختيار صف من `metadata.services` لإرسال اسمه في الملاحظات.
  int? _selectedConsultationServiceIndex;

  /// tournaments_flutter_api.md: روابط البث/التسجيل بعد حجز `confirmed`/`completed`.
  bool _tournamentAccessLoading = false;
  bool _hasTournamentWatchAccess = false;

  /// remote_courses_flutter_api.md: meetingUrl / videoUrl / ربط LMS بعد حجز مؤكّد.
  bool _remoteAccessLoading = false;
  bool _hasRemoteCourseAccess = false;

  @override
  void initState() {
    super.initState();
    _item = widget.initialItem;
    _fetch();
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _fetch() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await StudentServicesService.instance.getDetails(
        serviceType: widget.serviceType,
        id: widget.id,
      );
      setState(() {
        _item = (res['data'] as Map?)?.cast<String, dynamic>() ?? {};
        _loading = false;
        if (widget.serviceType == 'consultations') {
          final svcs = _consultationServicesList(_item);
          if (svcs.length == 1) {
            _selectedConsultationServiceIndex = 0;
          } else if (svcs.isEmpty) {
            _selectedConsultationServiceIndex = null;
          }
        }
      });
      if (widget.serviceType == 'tournaments') {
        await _checkTournamentBookingAccess();
      }
      if (widget.serviceType == 'remote-courses') {
        await _checkRemoteCourseBookingAccess();
      }
    } catch (e) {
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
  }

  String _title(bool isAr) {
    final item = _item ?? widget.initialItem ?? {};
    return (item['title'] ??
            item['name'] ??
            item['nameAr'] ??
            item['nameEn'] ??
            item['id'] ??
            (isAr ? 'تفاصيل الخدمة' : 'Service details'))
        .toString();
  }

  String _desc(bool isAr) {
    final item = _item ?? widget.initialItem ?? {};
    return (item['description'] ??
            item['details'] ??
            item['about'] ??
            (isAr ? 'لا يوجد وصف' : 'No description'))
        .toString();
  }

  bool _bookingAllowsWatch(String? status) {
    final s = normalizePaymentStatus(status);
    return s == 'confirmed' || s == 'completed';
  }

  /// حجز عن بُعد: قد يُعتمد على `status` أو `paymentStatus` حسب الـ backend.
  bool _remoteBookingHasContentAccess(Map<String, dynamic> m) {
    final st = normalizePaymentStatus(m['status']?.toString());
    if (_bookingAllowsWatch(m['status']?.toString()) ||
        st == 'paid' ||
        st == 'active') {
      return true;
    }
    final ps = normalizePaymentStatus(
      m['paymentStatus']?.toString() ?? m['payment_status']?.toString(),
    );
    return isBookingPaymentPaid(ps) || ps == 'completed' || ps == 'confirmed';
  }

  Future<void> _checkRemoteCourseBookingAccess() async {
    if (widget.serviceType != 'remote-courses') return;
    setState(() => _remoteAccessLoading = true);
    try {
      final res = await StudentServicesService.instance.myBookings(
        serviceType: 'remote-courses',
        page: 1,
        limit: 50,
      );
      final data = (res['data'] as Map?)?.cast<String, dynamic>() ?? {};
      final list = (data['data'] as List?) ?? const [];
      var found = false;
      for (final e in list) {
        final m = (e as Map).cast<String, dynamic>();
        final sid = m['serviceCatalogId']?.toString() ??
            m['service_catalog_id']?.toString() ??
            '';
        if (sid != widget.id) continue;
        if (_remoteBookingHasContentAccess(m)) {
          found = true;
          break;
        }
      }
      if (!mounted) return;
      setState(() {
        _hasRemoteCourseAccess = found;
        _remoteAccessLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _hasRemoteCourseAccess = false;
        _remoteAccessLoading = false;
      });
    }
  }

  Future<void> _checkTournamentBookingAccess() async {
    if (widget.serviceType != 'tournaments') return;
    setState(() => _tournamentAccessLoading = true);
    try {
      final res = await StudentServicesService.instance.myBookings(
        serviceType: 'tournaments',
        page: 1,
        limit: 50,
      );
      final data = (res['data'] as Map?)?.cast<String, dynamic>() ?? {};
      final list = (data['data'] as List?) ?? const [];
      var found = false;
      for (final e in list) {
        final m = (e as Map).cast<String, dynamic>();
        final sid = m['serviceCatalogId']?.toString() ??
            m['service_catalog_id']?.toString() ??
            '';
        if (sid != widget.id) continue;
        if (_bookingAllowsWatch(m['status']?.toString())) {
          found = true;
          break;
        }
      }
      if (!mounted) return;
      setState(() {
        _hasTournamentWatchAccess = found;
        _tournamentAccessLoading = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _hasTournamentWatchAccess = false;
        _tournamentAccessLoading = false;
      });
    }
  }

  List<Map<String, dynamic>> _tournamentMatches() {
    final item = _item ?? widget.initialItem ?? {};
    final meta = item['metadata'];
    if (meta is! Map) return [];
    final raw = meta['matches'];
    if (raw is! List) return [];
    return raw.map((e) => (e as Map).cast<String, dynamic>()).toList();
  }

  String? _matchWatchUrl(Map<String, dynamic> m) {
    final t = (m['matchType'] ?? '').toString().toLowerCase().trim();
    if (t == 'live') {
      final u = m['streamUrl']?.toString().trim() ?? '';
      return u.isEmpty ? null : u;
    }
    if (t == 'recorded') {
      final u = m['recordingUrl']?.toString().trim() ?? '';
      return u.isEmpty ? null : u;
    }
    final stream = m['streamUrl']?.toString().trim() ?? '';
    if (stream.isNotEmpty) return stream;
    final rec = m['recordingUrl']?.toString().trim() ?? '';
    return rec.isEmpty ? null : rec;
  }

  Future<void> _openWatchUrl(String url, bool isAr) async {
    final uri = Uri.tryParse(url.trim());
    if (uri == null ||
        !(uri.hasScheme && (uri.scheme == 'http' || uri.scheme == 'https'))) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isAr ? 'رابط المشاهدة غير صالح' : 'Invalid watch URL',
            style: GoogleFonts.cairo(),
          ),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }
    final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
    if (!ok && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isAr ? 'تعذّر فتح الرابط' : 'Could not open link',
            style: GoogleFonts.cairo(),
          ),
          backgroundColor: Colors.orange,
        ),
      );
    }
  }

  String _formatMatchTime(String? iso, bool isAr) {
    if (iso == null || iso.isEmpty) return '';
    final dt = DateTime.tryParse(iso);
    if (dt == null) return iso;
    final locale = isAr ? 'ar' : 'en';
    return DateFormat.yMMMd(locale).add_jm().format(dt.toLocal());
  }

  /// للمعسكرات: إن وُجد `metadata.onlineBooking === false` يخفى الحجز الأونلاين (camps_flutter_api.md).
  List<Map<String, dynamic>> _consultationServicesList(
      Map<String, dynamic>? item) {
    if (item == null) return [];
    final meta = item['metadata'];
    if (meta is! Map) return [];
    final raw = meta['services'];
    if (raw is! List) return [];
    return raw.map((e) => (e as Map).cast<String, dynamic>()).toList();
  }

  String? _combinedBookingNotes(bool isAr) {
    if (widget.serviceType != 'consultations') {
      final t = _notesController.text.trim();
      return t.isEmpty ? null : t;
    }
    final item = _item ?? widget.initialItem;
    final svcs = _consultationServicesList(item);
    final idx = _selectedConsultationServiceIndex;
    final user = _notesController.text.trim();
    String? serviceLine;
    if (idx != null && idx >= 0 && idx < svcs.length) {
      final name = svcs[idx]['name']?.toString().trim() ?? '';
      if (name.isNotEmpty) {
        serviceLine = isAr ? 'نوع الخدمة: $name' : 'Service type: $name';
      }
    }
    if (serviceLine == null && user.isEmpty) return null;
    if (serviceLine == null) return user;
    if (user.isEmpty) return serviceLine;
    return '$serviceLine\n$user';
  }

  bool _onlineBookingAllowed() {
    if (widget.serviceType != 'camps') return true;
    final item = _item ?? widget.initialItem ?? {};
    final meta = item['metadata'];
    if (meta is! Map) return true;
    final v = meta['onlineBooking'];
    if (v == null) return true;
    return v == true;
  }

  Future<void> _createBooking() async {
    if (_bookingLoading) return;
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    if (widget.serviceType == 'consultations') {
      final item = _item ?? widget.initialItem;
      final svcs = _consultationServicesList(item);
      if (svcs.length > 1 &&
          (_selectedConsultationServiceIndex == null ||
              _selectedConsultationServiceIndex! < 0 ||
              _selectedConsultationServiceIndex! >= svcs.length)) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isAr
                  ? 'يرجى اختيار نوع الخدمة من القائمة أدناه.'
                  : 'Please select a service type from the list below.',
              style: GoogleFonts.cairo(),
            ),
            backgroundColor: Colors.orange,
          ),
        );
        return;
      }
    }
    setState(() => _bookingLoading = true);
    try {
      final res = await StudentServicesService.instance.createBooking(
        serviceType: widget.serviceType,
        id: widget.id,
        quantity: _quantity,
        paymentMethod: _paymentMethod,
        notes: _combinedBookingNotes(isAr),
        idempotencyKey:
            '${widget.serviceType}_${widget.id}_${_quantity}_$_paymentMethod'
            '${widget.serviceType == 'consultations' ? '_c${_selectedConsultationServiceIndex ?? 'x'}' : ''}',
      );

      final data = (res['data'] as Map?)?.cast<String, dynamic>() ?? {};
      final booking = (data['booking'] as Map?)?.cast<String, dynamic>() ?? {};
      final bookingId = booking['id']?.toString() ?? '';
      final paymentUrlRaw = data['paymentUrl']?.toString() ?? '';
      final paymentUrl = ApiEndpoints.absoluteSiteUrl(paymentUrlRaw);
      final orderId = data['orderId']?.toString();

      if (!mounted) return;

      if (bookingId.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'تعذّر إنشاء الحجز.',
              style: GoogleFonts.cairo(),
            ),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      // مبلغ = 0: الخادم يعيد paymentUrl = null وحالة مؤكّدة (معسكرات/خدمات).
      if (paymentUrl.isEmpty) {
        final ps = booking['paymentStatus'] ?? booking['payment_status'];
        final st = booking['status'];
        final settled = isBookingPaymentPaid(ps?.toString()) ||
            normalizePaymentStatus(ps?.toString()) == 'confirmed' ||
            normalizePaymentStatus(st?.toString()) == 'confirmed' ||
            normalizePaymentStatus(st?.toString()) == 'completed';
        if (settled) {
          if (widget.serviceType == 'tournaments') {
            await _checkTournamentBookingAccess();
          }
          if (widget.serviceType == 'remote-courses') {
            await _checkRemoteCourseBookingAccess();
          }
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                'تم تأكيد الحجز بنجاح',
                style: GoogleFonts.cairo(),
              ),
              backgroundColor: Colors.green,
            ),
          );
          return;
        }
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'تم إنشاء الحجز، لكن لم يتم استلام رابط الدفع.',
              style: GoogleFonts.cairo(),
            ),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      final paid = await context.push<bool>(
        RouteNames.servicePayment,
        extra: {
          'serviceType': widget.serviceType,
          'bookingId': bookingId,
          'paymentUrl': paymentUrl,
          'orderId': orderId,
        },
      );
      if (paid == true && mounted) {
        if (widget.serviceType == 'tournaments') {
          await _checkTournamentBookingAccess();
          await _fetch();
        }
        if (widget.serviceType == 'remote-courses') {
          await _checkRemoteCourseBookingAccess();
          await _fetch();
        }
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e.toString().replaceFirst('Exception: ', ''),
            style: GoogleFonts.cairo(),
          ),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) setState(() => _bookingLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';

    return Scaffold(
      backgroundColor: AppColors.beige,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null
                      ? Column(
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
                                    child: const Icon(
                                        Icons.arrow_back_ios_new_rounded,
                                        size: 18,
                                        color: AppColors.purple),
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 24),
                            Text(
                              _error!,
                              style: GoogleFonts.cairo(
                                color: Colors.red,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                            const SizedBox(height: 12),
                            TextButton(
                              onPressed: _fetch,
                              child: Text(
                                isAr ? 'إعادة المحاولة' : 'Retry',
                                style: GoogleFonts.cairo(
                                  color: AppColors.purple,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ],
                        )
                      : RefreshIndicator(
                          onRefresh: _fetch,
                          child: SingleChildScrollView(
                            physics: const AlwaysScrollableScrollPhysics(
                              parent: BouncingScrollPhysics(),
                            ),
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
                                          borderRadius:
                                              BorderRadius.circular(14),
                                          boxShadow: [
                                            BoxShadow(
                                              color: Colors.black
                                                  .withOpacity(0.04),
                                              blurRadius: 10,
                                              offset: const Offset(0, 4),
                                            ),
                                          ],
                                        ),
                                        child: const Icon(
                                            Icons.arrow_back_ios_new_rounded,
                                            size: 18,
                                            color: AppColors.purple),
                                      ),
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Text(
                                        _title(isAr),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                        style: GoogleFonts.cairo(
                                          fontSize: 18,
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 14),
                                Container(
                                  width: double.infinity,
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
                                  child: Text(
                                    _desc(isAr),
                                    style: GoogleFonts.cairo(
                                      fontSize: 13,
                                      color: AppColors.foreground,
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 14),
                                if (widget.serviceType == 'tournaments') ...[
                                  _buildTournamentHero(isAr),
                                  const SizedBox(height: 14),
                                  _buildTournamentInfoRow(isAr),
                                  const SizedBox(height: 14),
                                  _buildTournamentMetadataPrices(isAr),
                                  const SizedBox(height: 14),
                                  _buildTournamentMatchesSection(isAr),
                                  const SizedBox(height: 14),
                                ],
                                if (widget.serviceType == 'remote-courses') ...[
                                  _buildRemoteCourseHero(isAr),
                                  const SizedBox(height: 14),
                                  _buildRemoteCourseInfoRow(isAr),
                                  const SizedBox(height: 14),
                                  _buildRemoteCourseMetadataCourses(isAr),
                                  const SizedBox(height: 14),
                                  _buildRemoteCourseLiveLecturesSection(isAr),
                                  const SizedBox(height: 14),
                                  _buildRemoteCourseRecordedSection(isAr),
                                  const SizedBox(height: 14),
                                ],
                                if (widget.serviceType == 'consultations') ...[
                                  _buildConsultationHero(isAr),
                                  const SizedBox(height: 14),
                                  _buildConsultationInfoRow(isAr),
                                  const SizedBox(height: 14),
                                  _buildConsultationServicesSection(isAr),
                                  const SizedBox(height: 14),
                                ],
                                _buildBookingCard(isAr),
                                const SizedBox(height: 18),
                              ],
                            ),
                          ),
                        ),
            ),
          ),
    );
  }

  Widget _buildTournamentHero(bool isAr) {
    final item = _item ?? widget.initialItem ?? {};
    final raw = item['image']?.toString();
    final url =
        raw != null && raw.isNotEmpty ? ApiEndpoints.getImageUrl(raw) : '';
    if (url.isEmpty) return const SizedBox.shrink();
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: AspectRatio(
        aspectRatio: 16 / 9,
        child: Image.network(
          url,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => Container(
            color: AppColors.lavenderLight,
            alignment: Alignment.center,
            child: Icon(Icons.image_not_supported_outlined,
                color: AppColors.mutedForeground, size: 40),
          ),
        ),
      ),
    );
  }

  Widget _buildTournamentInfoRow(bool isAr) {
    final item = _item ?? widget.initialItem ?? {};
    final branch = item['branchName']?.toString();
    final starts = item['startsAt']?.toString();
    final ends = item['endsAt']?.toString();
    final online = item['isOnline'];
    final cap = item['capacity'];
    if (branch == null &&
        starts == null &&
        ends == null &&
        online == null &&
        cap == null) {
      return const SizedBox.shrink();
    }
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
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
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          if (branch != null && branch.isNotEmpty)
            _InfoChip(
              icon: Icons.location_on_outlined,
              label: branch,
            ),
          if (online == true)
            _InfoChip(
              icon: Icons.cloud_outlined,
              label: isAr ? 'أونلاين' : 'Online',
            ),
          if (cap != null)
            _InfoChip(
              icon: Icons.groups_outlined,
              label: isAr ? 'السعة: $cap' : 'Capacity: $cap',
            ),
          if (starts != null && starts.isNotEmpty)
            _InfoChip(
              icon: Icons.event_outlined,
              label: isAr
                  ? 'البداية: ${_formatMatchTime(starts, isAr)}'
                  : 'Starts: ${_formatMatchTime(starts, isAr)}',
            ),
          if (ends != null && ends.isNotEmpty)
            _InfoChip(
              icon: Icons.event_busy_outlined,
              label: isAr
                  ? 'النهاية: ${_formatMatchTime(ends, isAr)}'
                  : 'Ends: ${_formatMatchTime(ends, isAr)}',
            ),
        ],
      ),
    );
  }

  Widget _buildTournamentMetadataPrices(bool isAr) {
    final item = _item ?? widget.initialItem ?? {};
    final meta = item['metadata'];
    if (meta is! Map) return const SizedBox.shrink();
    final sub = meta['subscriptionPrice'];
    final tick = meta['ticketPrice'];
    final tickDesc = meta['ticketDescription']?.toString();
    if (sub == null && tick == null && (tickDesc == null || tickDesc.isEmpty)) {
      return const SizedBox.shrink();
    }
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.lavenderLight.withOpacity(0.35),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.purple.withOpacity(0.12)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            isAr ? 'معلومات الأسعار (مرجعية)' : 'Pricing reference',
            style: GoogleFonts.cairo(
              fontSize: 13,
              fontWeight: FontWeight.bold,
              color: AppColors.foreground,
            ),
          ),
          const SizedBox(height: 6),
          if (sub != null)
            Text(
              isAr ? 'سعر اشتراك (مرجعي): $sub' : 'Subscription (ref.): $sub',
              style:
                  GoogleFonts.cairo(fontSize: 12, color: AppColors.foreground),
            ),
          if (tick != null)
            Text(
              isAr ? 'سعر تذكرة (مرجعي): $tick' : 'Ticket (ref.): $tick',
              style:
                  GoogleFonts.cairo(fontSize: 12, color: AppColors.foreground),
            ),
          if (tickDesc != null && tickDesc.isNotEmpty)
            Text(
              tickDesc,
              style: GoogleFonts.cairo(
                fontSize: 12,
                color: AppColors.mutedForeground,
              ),
            ),
          const SizedBox(height: 6),
          Text(
            isAr
                ? 'الدفع يتم حسب سعر البطولة المعروض أدناه × الكمية.'
                : 'Checkout uses the tournament unit price below × quantity.',
            style: GoogleFonts.cairo(
              fontSize: 11,
              color: AppColors.mutedForeground,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTournamentMatchesSection(bool isAr) {
    final matches = _tournamentMatches();
    if (matches.isEmpty) return const SizedBox.shrink();

    return Container(
      width: double.infinity,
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
          Row(
            children: [
              Expanded(
                child: Text(
                  isAr ? 'جدول المباريات والمشاهدة' : 'Matches & viewing',
                  style: GoogleFonts.cairo(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: AppColors.foreground,
                  ),
                ),
              ),
              if (_tournamentAccessLoading)
                const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
            ],
          ),
          if (!_tournamentAccessLoading && !_hasTournamentWatchAccess) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.beige,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Icon(Icons.lock_outline_rounded,
                      size: 18, color: AppColors.mutedForeground),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      isAr
                          ? 'بعد تأكيد الحجز يمكنك فتح بث مباشر أو التسجيلات.'
                          : 'After a confirmed booking you can open live stream or recordings.',
                      style: GoogleFonts.cairo(
                        fontSize: 12,
                        color: AppColors.mutedForeground,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          for (final m in matches) ...[
            _buildTournamentMatchCard(m, isAr),
            const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }

  Widget _buildTournamentMatchCard(Map<String, dynamic> m, bool isAr) {
    final rawTitle = (m['title'] ?? m['name'] ?? '').toString().trim();
    final title = rawTitle.isEmpty ? (isAr ? 'مباراة' : 'Match') : rawTitle;
    final matchType = (m['matchType'] ?? '').toString().toLowerCase().trim();
    final isLive = matchType == 'live';
    final isRec = matchType == 'recorded';
    final venue = m['venue']?.toString() ?? '';
    final status = m['status']?.toString() ?? '';
    final startAt = m['startAt']?.toString();
    final watchUrl = _matchWatchUrl(m);
    final canTap =
        _hasTournamentWatchAccess && watchUrl != null && watchUrl.isNotEmpty;

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.beige,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Text(
                  title,
                  style: GoogleFonts.cairo(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.foreground,
                  ),
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: isLive
                      ? Colors.red.shade50
                      : isRec
                          ? Colors.blue.shade50
                          : AppColors.lavenderLight,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  isLive
                      ? (isAr ? 'مباشر' : 'Live')
                      : isRec
                          ? (isAr ? 'مسجّل' : 'Recorded')
                          : (isAr ? 'مباراة' : 'Match'),
                  style: GoogleFonts.cairo(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: isLive
                        ? Colors.red.shade800
                        : isRec
                            ? Colors.blue.shade800
                            : AppColors.purple,
                  ),
                ),
              ),
            ],
          ),
          if (startAt != null && startAt.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              _formatMatchTime(startAt, isAr),
              style: GoogleFonts.cairo(
                fontSize: 12,
                color: AppColors.mutedForeground,
              ),
            ),
          ],
          if (venue.isNotEmpty)
            Text(
              venue,
              style: GoogleFonts.cairo(
                fontSize: 12,
                color: AppColors.mutedForeground,
              ),
            ),
          if (status.isNotEmpty)
            Text(
              '${isAr ? 'الحالة' : 'Status'}: $status',
              style: GoogleFonts.cairo(
                fontSize: 11,
                color: AppColors.mutedForeground,
              ),
            ),
          const SizedBox(height: 8),
          if (watchUrl == null || watchUrl.isEmpty)
            Text(
              isAr ? 'لا يوجد رابط مشاهدة بعد.' : 'No watch link yet.',
              style: GoogleFonts.cairo(
                fontSize: 11,
                color: AppColors.mutedForeground,
              ),
            )
          else
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: canTap ? () => _openWatchUrl(watchUrl, isAr) : null,
                icon: Icon(
                  isLive
                      ? Icons.play_circle_outline
                      : Icons.video_library_outlined,
                  size: 20,
                  color: canTap ? AppColors.purple : AppColors.mutedForeground,
                ),
                label: Text(
                  isLive
                      ? (isAr ? 'مشاهدة مباشرة' : 'Watch live')
                      : (isAr ? 'تشغيل التسجيل' : 'Play recording'),
                  style: GoogleFonts.cairo(
                    fontWeight: FontWeight.bold,
                    color:
                        canTap ? AppColors.purple : AppColors.mutedForeground,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  side: BorderSide(
                    color: canTap
                        ? AppColors.purple.withOpacity(0.5)
                        : AppColors.mutedForeground.withOpacity(0.3),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  List<Map<String, dynamic>> _remoteMetadataCourses() {
    final item = _item ?? widget.initialItem ?? {};
    final meta = item['metadata'];
    if (meta is! Map) return [];
    final raw = meta['courses'];
    if (raw is! List) return [];
    return raw.map((e) => (e as Map).cast<String, dynamic>()).toList();
  }

  List<Map<String, dynamic>> _remoteLiveLectures() {
    final item = _item ?? widget.initialItem ?? {};
    final meta = item['metadata'];
    if (meta is! Map) return [];
    final raw = meta['liveLectures'];
    if (raw is! List) return [];
    return raw.map((e) => (e as Map).cast<String, dynamic>()).toList();
  }

  List<Map<String, dynamic>> _remoteRecordedLessons() {
    final item = _item ?? widget.initialItem ?? {};
    final meta = item['metadata'];
    if (meta is! Map) return [];
    final raw = meta['recordedLessons'];
    if (raw is! List) return [];
    return raw.map((e) => (e as Map).cast<String, dynamic>()).toList();
  }

  Widget _buildRemoteCourseHero(bool isAr) {
    final item = _item ?? widget.initialItem ?? {};
    final raw = item['image']?.toString();
    final url =
        raw != null && raw.isNotEmpty ? ApiEndpoints.getImageUrl(raw) : '';
    if (url.isEmpty) return const SizedBox.shrink();
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: AspectRatio(
        aspectRatio: 16 / 9,
        child: Image.network(
          url,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => Container(
            color: AppColors.lavenderLight,
            alignment: Alignment.center,
            child: Icon(Icons.image_not_supported_outlined,
                color: AppColors.mutedForeground, size: 40),
          ),
        ),
      ),
    );
  }

  Widget _buildRemoteCourseInfoRow(bool isAr) {
    final item = _item ?? widget.initialItem ?? {};
    final price = item['price'];
    final online = item['isOnline'];
    if (price == null && online != true) return const SizedBox.shrink();
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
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
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          if (online == true)
            _InfoChip(
              icon: Icons.cloud_outlined,
              label: isAr ? 'أونلاين' : 'Online',
            ),
          if (price != null)
            _InfoChip(
              icon: Icons.payments_outlined,
              label: isAr ? 'سعر الباقة: $price' : 'Package price: $price',
            ),
        ],
      ),
    );
  }

  Widget _buildRemoteCourseMetadataCourses(bool isAr) {
    final courses = _remoteMetadataCourses();
    if (courses.isEmpty) return const SizedBox.shrink();

    return Container(
      width: double.infinity,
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
            isAr ? 'الدورات المرتبطة (LMS)' : 'Linked courses (LMS)',
            style: GoogleFonts.cairo(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: AppColors.foreground,
            ),
          ),
          const SizedBox(height: 10),
          for (final c in courses) ...[
            _buildRemoteCourseLmsRow(c, isAr),
            const SizedBox(height: 8),
          ],
        ],
      ),
    );
  }

  Widget _buildRemoteCourseLmsRow(Map<String, dynamic> c, bool isAr) {
    final title = (c['title'] ?? c['name'] ?? '').toString().trim();
    final displayTitle = title.isEmpty ? (isAr ? 'دورة' : 'Course') : title;
    final price = c['price'];
    final hours = c['durationHours'] ?? c['duration_hours'];
    final courseId = c['courseId']?.toString().trim() ?? '';
    final canOpenLms = _hasRemoteCourseAccess && courseId.isNotEmpty;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.beige,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            displayTitle,
            style: GoogleFonts.cairo(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: AppColors.foreground,
            ),
          ),
          if (hours != null)
            Text(
              isAr ? 'المدة (ساعات): $hours' : 'Duration (h): $hours',
              style: GoogleFonts.cairo(
                fontSize: 12,
                color: AppColors.mutedForeground,
              ),
            ),
          if (price != null)
            Text(
              isAr ? 'سعر مرجعي: $price' : 'Ref. price: $price',
              style: GoogleFonts.cairo(
                fontSize: 12,
                color: AppColors.mutedForeground,
              ),
            ),
          if (courseId.isNotEmpty) ...[
            const SizedBox(height: 8),
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: canOpenLms
                    ? () => context.push(
                          RouteNames.courseDetails,
                          extra: <String, dynamic>{
                            'id': courseId,
                            'title': displayTitle,
                          },
                        )
                    : null,
                icon: Icon(
                  Icons.school_outlined,
                  size: 20,
                  color:
                      canOpenLms ? AppColors.purple : AppColors.mutedForeground,
                ),
                label: Text(
                  isAr ? 'فتح الكورس في المنصة' : 'Open course on platform',
                  style: GoogleFonts.cairo(
                    fontWeight: FontWeight.bold,
                    color: canOpenLms
                        ? AppColors.purple
                        : AppColors.mutedForeground,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  side: BorderSide(
                    color: canOpenLms
                        ? AppColors.purple.withOpacity(0.5)
                        : AppColors.mutedForeground.withOpacity(0.3),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildRemoteCourseLiveLecturesSection(bool isAr) {
    final lectures = _remoteLiveLectures();
    if (lectures.isEmpty) return const SizedBox.shrink();

    return Container(
      width: double.infinity,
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
          Row(
            children: [
              Expanded(
                child: Text(
                  isAr ? 'محاضرات مباشرة (أونلاين)' : 'Live online lectures',
                  style: GoogleFonts.cairo(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: AppColors.foreground,
                  ),
                ),
              ),
              if (_remoteAccessLoading)
                const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
            ],
          ),
          if (!_remoteAccessLoading && !_hasRemoteCourseAccess) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.beige,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Icon(Icons.lock_outline_rounded,
                      size: 18, color: AppColors.mutedForeground),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      isAr
                          ? 'بعد تأكيد الحجز يمكنك فتح رابط الاجتماع.'
                          : 'After a confirmed booking you can open the meeting link.',
                      style: GoogleFonts.cairo(
                        fontSize: 12,
                        color: AppColors.mutedForeground,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          for (final lec in lectures) ...[
            _buildRemoteLiveLectureCard(lec, isAr),
            const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }

  Widget _buildRemoteLiveLectureCard(Map<String, dynamic> lec, bool isAr) {
    final title = (lec['title'] ?? '').toString().trim().isEmpty
        ? (isAr ? 'محاضرة' : 'Lecture')
        : lec['title'].toString();
    final startAt = lec['startAt']?.toString();
    final instructor = lec['instructor']?.toString() ?? '';
    final meetingUrl = lec['meetingUrl']?.toString().trim() ?? '';
    final canJoin = _hasRemoteCourseAccess &&
        meetingUrl.isNotEmpty &&
        (meetingUrl.startsWith('http://') || meetingUrl.startsWith('https://'));

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.beige,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: GoogleFonts.cairo(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.foreground,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.red.shade50,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  isAr ? 'مباشر' : 'Live',
                  style: GoogleFonts.cairo(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: Colors.red.shade800,
                  ),
                ),
              ),
            ],
          ),
          if (startAt != null && startAt.isNotEmpty) ...[
            const SizedBox(height: 4),
            Text(
              _formatMatchTime(startAt, isAr),
              style: GoogleFonts.cairo(
                fontSize: 12,
                color: AppColors.mutedForeground,
              ),
            ),
          ],
          if (instructor.isNotEmpty)
            Text(
              isAr ? 'المحاضر: $instructor' : 'Instructor: $instructor',
              style: GoogleFonts.cairo(
                fontSize: 12,
                color: AppColors.mutedForeground,
              ),
            ),
          const SizedBox(height: 8),
          if (meetingUrl.isEmpty)
            Text(
              isAr ? 'لا يوجد رابط اجتماع بعد.' : 'No meeting link yet.',
              style: GoogleFonts.cairo(
                fontSize: 11,
                color: AppColors.mutedForeground,
              ),
            )
          else
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed:
                    canJoin ? () => _openWatchUrl(meetingUrl, isAr) : null,
                icon: Icon(
                  Icons.video_call_outlined,
                  size: 20,
                  color: canJoin ? AppColors.purple : AppColors.mutedForeground,
                ),
                label: Text(
                  isAr ? 'الدخول للاجتماع' : 'Join meeting',
                  style: GoogleFonts.cairo(
                    fontWeight: FontWeight.bold,
                    color:
                        canJoin ? AppColors.purple : AppColors.mutedForeground,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  side: BorderSide(
                    color: canJoin
                        ? AppColors.purple.withOpacity(0.5)
                        : AppColors.mutedForeground.withOpacity(0.3),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildRemoteCourseRecordedSection(bool isAr) {
    final lessons = _remoteRecordedLessons();
    if (lessons.isEmpty) return const SizedBox.shrink();

    return Container(
      width: double.infinity,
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
          Row(
            children: [
              Expanded(
                child: Text(
                  isAr
                      ? 'دروس مسجّلة (ذاتيّة)'
                      : 'Recorded lessons (self-paced)',
                  style: GoogleFonts.cairo(
                    fontSize: 15,
                    fontWeight: FontWeight.bold,
                    color: AppColors.foreground,
                  ),
                ),
              ),
              if (_remoteAccessLoading)
                const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
            ],
          ),
          if (!_remoteAccessLoading && !_hasRemoteCourseAccess) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.beige,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Icon(Icons.lock_outline_rounded,
                      size: 18, color: AppColors.mutedForeground),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      isAr
                          ? 'بعد تأكيد الحجز يمكنك تشغيل الدروس المسجّلة.'
                          : 'After a confirmed booking you can play recorded lessons.',
                      style: GoogleFonts.cairo(
                        fontSize: 12,
                        color: AppColors.mutedForeground,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
          const SizedBox(height: 12),
          for (final lesson in lessons) ...[
            _buildRemoteRecordedLessonCard(lesson, isAr),
            const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }

  Widget _buildRemoteRecordedLessonCard(
      Map<String, dynamic> lesson, bool isAr) {
    final title = (lesson['title'] ?? '').toString().trim().isEmpty
        ? (isAr ? 'درس' : 'Lesson')
        : lesson['title'].toString();
    final videoUrl = lesson['videoUrl']?.toString().trim() ?? '';
    final minutes = lesson['durationMinutes'] ?? lesson['duration_minutes'];
    final canPlay = _hasRemoteCourseAccess &&
        videoUrl.isNotEmpty &&
        (videoUrl.startsWith('http://') || videoUrl.startsWith('https://'));

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.beige,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  title,
                  style: GoogleFonts.cairo(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: AppColors.foreground,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.blue.shade50,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  isAr ? 'مسجّل' : 'Recorded',
                  style: GoogleFonts.cairo(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: Colors.blue.shade800,
                  ),
                ),
              ),
            ],
          ),
          if (minutes != null)
            Text(
              isAr ? 'المدة (دقائق): $minutes' : 'Duration (min): $minutes',
              style: GoogleFonts.cairo(
                fontSize: 12,
                color: AppColors.mutedForeground,
              ),
            ),
          const SizedBox(height: 8),
          if (videoUrl.isEmpty)
            Text(
              isAr ? 'لا يوجد رابط فيديو بعد.' : 'No video URL yet.',
              style: GoogleFonts.cairo(
                fontSize: 11,
                color: AppColors.mutedForeground,
              ),
            )
          else
            SizedBox(
              width: double.infinity,
              child: OutlinedButton.icon(
                onPressed: canPlay ? () => _openWatchUrl(videoUrl, isAr) : null,
                icon: Icon(
                  Icons.play_circle_outline,
                  size: 20,
                  color: canPlay ? AppColors.purple : AppColors.mutedForeground,
                ),
                label: Text(
                  isAr ? 'تشغيل' : 'Play',
                  style: GoogleFonts.cairo(
                    fontWeight: FontWeight.bold,
                    color:
                        canPlay ? AppColors.purple : AppColors.mutedForeground,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  side: BorderSide(
                    color: canPlay
                        ? AppColors.purple.withOpacity(0.5)
                        : AppColors.mutedForeground.withOpacity(0.3),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildConsultationHero(bool isAr) {
    final item = _item ?? widget.initialItem ?? {};
    final raw = item['image']?.toString();
    final url =
        raw != null && raw.isNotEmpty ? ApiEndpoints.getImageUrl(raw) : '';
    if (url.isEmpty) return const SizedBox.shrink();
    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: AspectRatio(
        aspectRatio: 16 / 9,
        child: Image.network(
          url,
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => Container(
            color: AppColors.lavenderLight,
            alignment: Alignment.center,
            child: Icon(
              Icons.image_not_supported_outlined,
              color: AppColors.mutedForeground,
              size: 40,
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildConsultationInfoRow(bool isAr) {
    final item = _item ?? widget.initialItem ?? {};
    final branch = item['branchName']?.toString();
    final slug = item['subtype']?.toString();
    final price = item['price'];
    if ((branch == null || branch.isEmpty) &&
        (slug == null || slug.isEmpty) &&
        price == null) {
      return const SizedBox.shrink();
    }
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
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
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          if (slug != null && slug.isNotEmpty)
            _InfoChip(
              icon: Icons.category_outlined,
              label: ConsultationCategories.labelFor(slug, isAr),
            ),
          if (branch != null && branch.isNotEmpty)
            _InfoChip(
              icon: Icons.location_on_outlined,
              label: branch,
            ),
          if (price != null)
            _InfoChip(
              icon: Icons.payments_outlined,
              label: isAr ? 'السعر: $price' : 'Price: $price',
            ),
        ],
      ),
    );
  }

  Widget _buildConsultationServicesSection(bool isAr) {
    final item = _item ?? widget.initialItem ?? {};
    final svcs = _consultationServicesList(item);
    if (svcs.isEmpty) return const SizedBox.shrink();

    return Container(
      width: double.infinity,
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
            isAr ? 'أنواع الخدمات المتاحة' : 'Available service options',
            style: GoogleFonts.cairo(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: AppColors.foreground,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            isAr
                ? 'اختر نوع الجلسة (يُذكر تلقائياً في ملاحظات الحجز).'
                : 'Pick a session type (added to booking notes automatically).',
            style: GoogleFonts.cairo(
              fontSize: 12,
              color: AppColors.mutedForeground,
            ),
          ),
          const SizedBox(height: 12),
          for (var i = 0; i < svcs.length; i++) ...[
            _buildConsultationServiceTile(svcs[i], i, isAr),
            if (i < svcs.length - 1) const SizedBox(height: 10),
          ],
        ],
      ),
    );
  }

  Widget _buildConsultationServiceTile(
    Map<String, dynamic> s,
    int index,
    bool isAr,
  ) {
    final name = (s['name'] ?? '').toString().trim().isEmpty
        ? (isAr ? 'خدمة' : 'Service')
        : s['name'].toString();
    final price = s['price'];
    final minutes = s['durationMinutes'] ?? s['duration_minutes'];
    final online = s['bookingOnline'];
    final selected = _selectedConsultationServiceIndex == index;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () => setState(() => _selectedConsultationServiceIndex = index),
        borderRadius: BorderRadius.circular(16),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color:
                selected ? AppColors.purple.withOpacity(0.08) : AppColors.beige,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected
                  ? AppColors.purple.withOpacity(0.45)
                  : Colors.transparent,
              width: 1.5,
            ),
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(
                selected
                    ? Icons.radio_button_checked_rounded
                    : Icons.radio_button_off_rounded,
                color: selected ? AppColors.purple : AppColors.mutedForeground,
                size: 22,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: GoogleFonts.cairo(
                        fontSize: 14,
                        fontWeight: FontWeight.w700,
                        color: AppColors.foreground,
                      ),
                    ),
                    if (minutes != null)
                      Text(
                        isAr ? 'المدة: $minutes د' : 'Duration: $minutes min',
                        style: GoogleFonts.cairo(
                          fontSize: 12,
                          color: AppColors.mutedForeground,
                        ),
                      ),
                    if (price != null)
                      Text(
                        isAr ? 'سعر عرض: $price' : 'Listed price: $price',
                        style: GoogleFonts.cairo(
                          fontSize: 12,
                          color: AppColors.mutedForeground,
                        ),
                      ),
                    if (online == false)
                      Text(
                        isAr
                            ? 'الحجز الأونلاين غير متاح لهذا النوع (مرجعي)'
                            : 'Online booking may not apply (reference)',
                        style: GoogleFonts.cairo(
                          fontSize: 11,
                          color: Colors.orange.shade800,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildBookingCard(bool isAr) {
    if (!_onlineBookingAllowed()) {
      return Container(
        width: double.infinity,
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
        child: Text(
          isAr
              ? 'الحجز الإلكتروني غير متاح لهذا المعسكر.'
              : 'Online booking is not available for this camp.',
          style: GoogleFonts.cairo(
            fontSize: 13,
            color: AppColors.mutedForeground,
          ),
        ),
      );
    }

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
            isAr ? 'الحجز والدفع' : 'Booking & payment',
            style: GoogleFonts.cairo(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: AppColors.foreground,
            ),
          ),
          if (widget.serviceType == 'tournaments') ...[
            const SizedBox(height: 10),
            _tournamentBookingSummary(isAr),
            const SizedBox(height: 6),
            Text(
              isAr
                  ? 'اشتراك البطولة أو حجز تذكرة (دفع أونلاين)'
                  : 'Tournament subscription or ticket booking (online)',
              style: GoogleFonts.cairo(
                fontSize: 12,
                color: AppColors.mutedForeground,
              ),
            ),
          ],
          if (widget.serviceType == 'remote-courses') ...[
            const SizedBox(height: 10),
            _tournamentBookingSummary(isAr),
            const SizedBox(height: 6),
            Text(
              isAr
                  ? 'الدفع حسب سعر الباقة × الكمية (كما في وثيقة العروض).'
                  : 'Checkout uses the package unit price × quantity.',
              style: GoogleFonts.cairo(
                fontSize: 12,
                color: AppColors.mutedForeground,
              ),
            ),
          ],
          if (widget.serviceType == 'consultations') ...[
            const SizedBox(height: 10),
            _tournamentBookingSummary(isAr),
            const SizedBox(height: 6),
            Text(
              isAr
                  ? 'الدفع حسب سعر عرض الاستشارة × الكمية (كما يحدده الخادم).'
                  : 'Checkout uses the consultation unit price × quantity.',
              style: GoogleFonts.cairo(
                fontSize: 12,
                color: AppColors.mutedForeground,
              ),
            ),
          ],
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _NumberField(
                  label: isAr ? 'الكمية' : 'Quantity',
                  value: _quantity,
                  onChanged: (v) => setState(() => _quantity = v),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _PaymentMethodField(
                  value: _paymentMethod,
                  onChanged: (v) => setState(() => _paymentMethod = v),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _notesController,
            maxLines: 3,
            decoration: InputDecoration(
              hintText: widget.serviceType == 'consultations'
                  ? (isAr
                      ? 'ملاحظات إضافية (اختياري) — نوع الخدمة يُضاف تلقائياً عند الاختيار'
                      : 'Extra notes (optional) — service type is added when selected')
                  : (isAr ? 'ملاحظات (اختياري)' : 'Notes (optional)'),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
              filled: true,
              fillColor: AppColors.beige,
            ),
          ),
          const SizedBox(height: 14),
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton(
              onPressed: _bookingLoading ? null : _createBooking,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.purple,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                elevation: 0,
              ),
              child: _bookingLoading
                  ? const SizedBox(
                      width: 22,
                      height: 22,
                      child: CircularProgressIndicator(
                        color: Colors.white,
                        strokeWidth: 2.5,
                      ),
                    )
                  : Text(
                      isAr
                          ? (widget.serviceType == 'tournaments'
                              ? 'اشترك / احجز'
                              : 'احجز الآن')
                          : (widget.serviceType == 'tournaments'
                              ? 'Subscribe / book'
                              : 'Book now'),
                      style: GoogleFonts.cairo(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _tournamentBookingSummary(bool isAr) {
    final item = _item ?? widget.initialItem ?? {};
    final p = item['price'];
    final num? unit = p is num ? p : num.tryParse(p?.toString() ?? '');
    if (unit == null) return const SizedBox.shrink();
    final total = unit * _quantity;
    return Text(
      isAr
          ? 'سعر الوحدة: $unit — المجموع التقريبي: $total'
          : 'Unit price: $unit — Estimated total: $total',
      style: GoogleFonts.cairo(
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: AppColors.foreground,
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  final IconData icon;
  final String label;

  const _InfoChip({required this.icon, required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: AppColors.beige,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 16, color: AppColors.purple),
          const SizedBox(width: 6),
          Flexible(
            child: Text(
              label,
              style: GoogleFonts.cairo(
                fontSize: 11,
                color: AppColors.foreground,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _NumberField extends StatelessWidget {
  final String label;
  final int value;
  final ValueChanged<int> onChanged;

  const _NumberField({
    required this.label,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: AppColors.beige,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              '$label: $value',
              style: GoogleFonts.cairo(
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          IconButton(
            onPressed: value > 1 ? () => onChanged(value - 1) : null,
            icon: const Icon(Icons.remove_circle_outline_rounded),
            color: AppColors.purple,
          ),
          IconButton(
            onPressed: () => onChanged(value + 1),
            icon: const Icon(Icons.add_circle_outline_rounded),
            color: AppColors.purple,
          ),
        ],
      ),
    );
  }
}

class _PaymentMethodField extends StatelessWidget {
  final String value;
  final ValueChanged<String> onChanged;

  const _PaymentMethodField({
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
      decoration: BoxDecoration(
        color: AppColors.beige,
        borderRadius: BorderRadius.circular(16),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          isExpanded: true,
          items: const [
            DropdownMenuItem(value: 'card', child: Text('card')),
            DropdownMenuItem(value: 'wallet', child: Text('wallet')),
            DropdownMenuItem(value: 'bank', child: Text('bank')),
          ],
          onChanged: (v) => onChanged(v ?? 'card'),
          hint: Text(isAr ? 'طريقة الدفع' : 'Payment method'),
        ),
      ),
    );
  }
}
