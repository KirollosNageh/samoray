import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/api/api_endpoints.dart';
import '../../../core/design/app_colors.dart';
import '../../../core/navigation/route_names.dart';
import '../../../services/token_storage_service.dart';
import '../../../services/vr_cinema_service.dart';

class VrCinemaDetailScreen extends StatefulWidget {
  final String id;
  final Map<String, dynamic>? initialItem;

  const VrCinemaDetailScreen({
    super.key,
    required this.id,
    this.initialItem,
  });

  @override
  State<VrCinemaDetailScreen> createState() => _VrCinemaDetailScreenState();
}

class _VrCinemaDetailScreenState extends State<VrCinemaDetailScreen> {
  bool _loading = true;
  String? _error;
  Map<String, dynamic>? _item;
  bool _bookingLoading = false;
  final TextEditingController _notesController = TextEditingController();
  String _paymentMethod = 'card';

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

  Future<void> _openDocVideo(String? raw) async {
    if (raw == null || raw.trim().isEmpty) return;
    final path = raw.trim();
    final url = path.startsWith('http://') || path.startsWith('https://')
        ? path
        : ApiEndpoints.getImageUrl(path);
    if (url.isEmpty) return;
    final uri = Uri.tryParse(url);
    if (uri == null) return;
    if (!await canLaunchUrl(uri)) return;
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  Future<void> _fetch() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final res = await VrCinemaService.instance.getDetails(widget.id);
      final data = (res['data'] as Map?)?.cast<String, dynamic>() ?? {};
      setState(() {
        _item = data.isNotEmpty ? data : _item;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
  }

  Future<void> _bookNow(bool isAr) async {
    final token = await TokenStorageService.instance.getAccessToken();
    if (token == null || token.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isAr ? 'سجّل الدخول لإتمام الحجز.' : 'Sign in to book.',
            style: GoogleFonts.cairo(),
          ),
        ),
      );
      context.push(RouteNames.login);
      return;
    }

    if (_bookingLoading) return;
    setState(() => _bookingLoading = true);
    try {
      final notes = _notesController.text.trim();
      final data = await VrCinemaService.instance.createBooking(
        widget.id,
        paymentMethod: _paymentMethod,
        notes: notes.isEmpty ? null : notes,
        idempotencyKey: 'vr_${widget.id}_$_paymentMethod',
      );
      final bookingId = data['bookingId']?.toString() ??
          (data['booking'] as Map?)?['id']?.toString() ??
          '';
      final paymentUrlRaw = data['paymentUrl']?.toString() ?? '';
      final paymentUrl = ApiEndpoints.absoluteSiteUrl(paymentUrlRaw);

      if (!mounted) return;

      if (bookingId.isEmpty || paymentUrl.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isAr
                  ? 'تم إنشاء الحجز دون رابط دفع. تحقق من حالة الحجز لاحقاً.'
                  : 'Booking created without payment URL.',
              style: GoogleFonts.cairo(),
            ),
            backgroundColor: Colors.orange,
          ),
        );
        return;
      }

      context.push(
        RouteNames.servicePayment,
        extra: {
          'serviceType': VrCinemaService.serviceType,
          'bookingId': bookingId,
          'paymentUrl': paymentUrl,
        },
      );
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
    final item = _item ?? {};
    final title = item['title']?.toString() ??
        (isAr ? 'تجربة VR' : 'VR experience');
    final desc = item['description']?.toString() ?? '';
    final price = item['price'];
    final meta = (item['metadata'] as Map?)?.cast<String, dynamic>() ?? {};
    final docs = (meta['documentaries'] as List?) ?? const [];

    return Scaffold(
      backgroundColor: AppColors.beige,
      body: SafeArea(
        child: _loading && item.isEmpty
                ? const Center(child: CircularProgressIndicator())
                : _error != null && item.isEmpty
                    ? Center(
                        child: Padding(
                          padding: const EdgeInsets.all(24),
                          child: Text(
                            _error!,
                            style: GoogleFonts.cairo(color: Colors.red),
                          ),
                        ),
                      )
                    : Column(
                        children: [
                          Expanded(
                            child: SingleChildScrollView(
                              padding:
                                  const EdgeInsets.fromLTRB(20, 8, 20, 24),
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
                                            color: AppColors.purple,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          isAr
                                              ? 'سينما الساموراي (VR) 🕶️'
                                              : 'Samurai Cinema (VR)',
                                          style: GoogleFonts.cairo(
                                            fontSize: 13,
                                            color: AppColors.mutedForeground,
                                          ),
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  Text(
                                    title,
                                    style: GoogleFonts.cairo(
                                      fontSize: 22,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  if (price != null) ...[
                                    const SizedBox(height: 8),
                                    Text(
                                      '${isAr ? 'السعر' : 'Price'}: $price',
                                      style: GoogleFonts.cairo(
                                        fontSize: 16,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.purple,
                                      ),
                                    ),
                                  ],
                                  if (desc.isNotEmpty) ...[
                                    const SizedBox(height: 16),
                                    Text(
                                      desc,
                                      style: GoogleFonts.cairo(
                                        fontSize: 14,
                                        height: 1.5,
                                      ),
                                    ),
                                  ],
                                  const SizedBox(height: 20),
                                  Text(
                                    isAr
                                        ? 'الأفلام الوثائقية'
                                        : 'Documentary films',
                                    style: GoogleFonts.cairo(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  if (docs.isEmpty)
                                    Text(
                                      isAr
                                          ? 'لا توجد عناصر في القائمة بعد.'
                                          : 'No documentaries listed yet.',
                                      style: GoogleFonts.cairo(
                                        color: AppColors.mutedForeground,
                                      ),
                                    )
                                  else
                                    ...docs.map((raw) {
                                      if (raw is! Map) {
                                        return const SizedBox.shrink();
                                      }
                                      final d = raw.cast<String, dynamic>();
                                      final dTitle = d['title']?.toString() ??
                                          (isAr ? 'وثائقي' : 'Documentary');
                                      final minutes = d['durationMinutes'];
                                      final isVR = d['isVR'] == true;
                                      final videoRaw =
                                          d['videoUrl']?.toString();
                                      final hasVideo = videoRaw != null &&
                                          videoRaw.trim().isNotEmpty;
                                      final poster = ApiEndpoints.getImageUrl(
                                        d['posterUrl']?.toString(),
                                      );
                                      return Padding(
                                        padding:
                                            const EdgeInsets.only(bottom: 10),
                                        child: Material(
                                          color: Colors.transparent,
                                          child: InkWell(
                                            onTap: hasVideo
                                                ? () => _openDocVideo(videoRaw)
                                                : null,
                                            borderRadius:
                                                BorderRadius.circular(14),
                                            child: Container(
                                              width: double.infinity,
                                              padding: const EdgeInsets.all(12),
                                              decoration: BoxDecoration(
                                                color: Colors.white,
                                                borderRadius:
                                                    BorderRadius.circular(14),
                                                border: Border.all(
                                                  color: AppColors.purple
                                                      .withOpacity(0.12),
                                                ),
                                              ),
                                              child: Row(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  ClipRRect(
                                                    borderRadius:
                                                        BorderRadius.circular(
                                                            10),
                                                    child: SizedBox(
                                                      width: 88,
                                                      height: 56,
                                                      child: poster.isEmpty
                                                          ? Container(
                                                              color: AppColors
                                                                  .purple
                                                                  .withOpacity(
                                                                      0.1),
                                                              child: Icon(
                                                                hasVideo
                                                                    ? Icons
                                                                        .play_circle_filled_rounded
                                                                    : Icons
                                                                        .play_circle_outline,
                                                                color: AppColors
                                                                    .purple,
                                                              ),
                                                            )
                                                          : Image.network(
                                                              poster,
                                                              fit: BoxFit
                                                                  .cover,
                                                            ),
                                                    ),
                                                  ),
                                                  const SizedBox(width: 12),
                                                  Expanded(
                                                    child: Column(
                                                      crossAxisAlignment:
                                                          CrossAxisAlignment
                                                              .start,
                                                      children: [
                                                        Text(
                                                          dTitle,
                                                          style: GoogleFonts
                                                              .cairo(
                                                            fontWeight:
                                                                FontWeight
                                                                    .w600,
                                                          ),
                                                        ),
                                                        if (minutes != null)
                                                          Text(
                                                            '$minutes ${isAr ? 'دقيقة' : 'min'}'
                                                                '${isVR ? ' · VR' : ''}',
                                                            style: GoogleFonts
                                                                .cairo(
                                                              fontSize: 12,
                                                              color: AppColors
                                                                  .mutedForeground,
                                                            ),
                                                          ),
                                                        if (hasVideo)
                                                          Padding(
                                                            padding:
                                                                const EdgeInsets
                                                                    .only(
                                                                    top: 4),
                                                            child: Text(
                                                              isAr
                                                                  ? 'اضغط للمعاينة / التشغيل'
                                                                  : 'Tap to open video',
                                                              style:
                                                                  GoogleFonts
                                                                      .cairo(
                                                                fontSize: 11,
                                                                color: const Color(
                                                                    0xFF0EA5E9),
                                                              ),
                                                            ),
                                                          ),
                                                      ],
                                                    ),
                                                  ),
                                                  if (hasVideo)
                                                    IconButton(
                                                      onPressed: () =>
                                                          _openDocVideo(
                                                              videoRaw),
                                                      icon: const Icon(
                                                        Icons
                                                            .play_circle_fill_rounded,
                                                        color:
                                                            Color(0xFF0EA5E9),
                                                        size: 36,
                                                      ),
                                                    ),
                                                ],
                                              ),
                                            ),
                                          ),
                                        ),
                                      );
                                    }),
                                ],
                              ),
                            ),
                          ),
                          Padding(
                            padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  isAr ? 'الحجز والدفع' : 'Booking & payment',
                                  style: GoogleFonts.cairo(
                                    fontSize: 15,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                const SizedBox(height: 10),
                                Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 4),
                                  decoration: BoxDecoration(
                                    color: Colors.white,
                                    borderRadius: BorderRadius.circular(16),
                                    border: Border.all(
                                      color:
                                          AppColors.purple.withOpacity(0.15),
                                    ),
                                  ),
                                  child: DropdownButtonHideUnderline(
                                    child: DropdownButton<String>(
                                      value: _paymentMethod,
                                      isExpanded: true,
                                      items: [
                                        DropdownMenuItem(
                                          value: 'card',
                                          child: Text(
                                            isAr ? 'بطاقة' : 'card',
                                            style: GoogleFonts.cairo(),
                                          ),
                                        ),
                                        DropdownMenuItem(
                                          value: 'wallet',
                                          child: Text(
                                            isAr ? 'محفظة' : 'wallet',
                                            style: GoogleFonts.cairo(),
                                          ),
                                        ),
                                        DropdownMenuItem(
                                          value: 'bank',
                                          child: Text(
                                            isAr ? 'تحويل بنكي' : 'bank',
                                            style: GoogleFonts.cairo(),
                                          ),
                                        ),
                                      ],
                                      onChanged: (v) => setState(
                                        () => _paymentMethod = v ?? 'card',
                                      ),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 10),
                                TextField(
                                  controller: _notesController,
                                  maxLines: 2,
                                  decoration: InputDecoration(
                                    hintText: isAr
                                        ? 'ملاحظات (اختياري)'
                                        : 'Notes (optional)',
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(16),
                                      borderSide: BorderSide.none,
                                    ),
                                    filled: true,
                                    fillColor: Colors.white,
                                  ),
                                ),
                                const SizedBox(height: 14),
                                SizedBox(
                                  width: double.infinity,
                                  height: 54,
                                  child: ElevatedButton(
                                    onPressed: _bookingLoading
                                        ? null
                                        : () => _bookNow(isAr),
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: AppColors.purple,
                                      foregroundColor: Colors.white,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(16),
                                      ),
                                    ),
                                    child: _bookingLoading
                                        ? const SizedBox(
                                            width: 22,
                                            height: 22,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: Colors.white,
                                            ),
                                          )
                                        : Text(
                                            isAr ? 'احجز الآن' : 'Book now',
                                            style: GoogleFonts.cairo(
                                              fontSize: 16,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
      ),
    );
  }
}
