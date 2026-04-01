import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/api/api_endpoints.dart';
import '../../../core/design/app_colors.dart';
import '../../../core/navigation/route_names.dart';
import '../../../services/comics_service.dart';
import '../../../services/token_storage_service.dart';

class ComicDetailScreen extends StatefulWidget {
  final String id;
  final Map<String, dynamic>? initialItem;

  const ComicDetailScreen({
    super.key,
    required this.id,
    this.initialItem,
  });

  @override
  State<ComicDetailScreen> createState() => _ComicDetailScreenState();
}

class _ComicDetailScreenState extends State<ComicDetailScreen> {
  bool _loading = true;
  String? _error;
  Map<String, dynamic>? _item;
  bool _purchaseLoading = false;
  bool _readLoading = false;
  String _paymentMethod = 'card';

  @override
  void initState() {
    super.initState();
    _item = widget.initialItem;
    _fetch();
  }

  Future<void> _fetch() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      var res = await ComicsService.instance.getComic(widget.id);
      final previews = (res['previewPages'] as List?) ?? const [];
      if (previews.isEmpty) {
        try {
          final prev = await ComicsService.instance.getComicPreview(widget.id);
          final extra = prev['previewPages'];
          if (extra is List && extra.isNotEmpty) {
            res = Map<String, dynamic>.from(res)..['previewPages'] = extra;
          }
        } catch (_) {}
      }
      setState(() {
        _item = res;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
  }

  String _formatLabel(String format, bool isAr) {
    switch (format.trim().toLowerCase()) {
      case 'print':
        return isAr ? 'ورقي (مجلّة)' : 'Print';
      case 'digital':
        return isAr ? 'رقمي' : 'Digital';
      case 'both':
        return isAr ? 'ورقي ورقمي' : 'Print & digital';
      default:
        return format;
    }
  }

  Future<void> _purchase(bool isAr) async {
    final token = await TokenStorageService.instance.getAccessToken();
    if (token == null || token.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isAr ? 'سجّل الدخول لشراء العدد.' : 'Sign in to purchase.',
            style: GoogleFonts.cairo(),
          ),
        ),
      );
      context.push(RouteNames.login);
      return;
    }

    if (_purchaseLoading) return;
    setState(() => _purchaseLoading = true);
    try {
      final data = await ComicsService.instance.purchaseComic(
        comicId: widget.id,
        quantity: 1,
        paymentMethod: _paymentMethod,
        idempotencyKey: 'comic_${widget.id}_${_paymentMethod}',
      );
      final paymentUrlRaw = data['paymentUrl']?.toString() ?? '';
      final paymentUrl = ApiEndpoints.absoluteSiteUrl(paymentUrlRaw);
      final requiresDigital =
          data['requiresDigitalAccess'] == true;
      final hasDigitalAsset = data['hasDigitalAsset'] == true;

      if (!mounted) return;

      if (requiresDigital && !hasDigitalAsset) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isAr
                  ? 'لم يُرفع ملف رقمي لهذا العدد بعد؛ يمكنك إكمال الدفع للنسخة الورقية أو انتظار رفع الملف.'
                  : 'No digital file uploaded yet; you can still pay for print or wait for the file.',
              style: GoogleFonts.cairo(),
            ),
            backgroundColor: Colors.orange.shade800,
          ),
        );
      }

      if (paymentUrl.isNotEmpty) {
        final paid = await context.push<bool>(
          RouteNames.comicPayment,
          extra: {
            'paymentUrl': paymentUrl,
            'comicId': widget.id,
          },
        );
        if (paid == true && mounted) await _fetch();
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isAr ? 'لم يُرجع رابط الدفع.' : 'No payment URL returned.',
            style: GoogleFonts.cairo(),
          ),
          backgroundColor: Colors.red,
        ),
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
      if (mounted) setState(() => _purchaseLoading = false);
    }
  }

  Future<void> _openRead(bool isAr) async {
    final token = await TokenStorageService.instance.getAccessToken();
    if (token == null || token.isEmpty) {
      if (!mounted) return;
      context.push(RouteNames.login);
      return;
    }
    if (_readLoading) return;
    setState(() => _readLoading = true);
    try {
      final data = await ComicsService.instance.readComic(widget.id);
      final asset = (data['asset'] as Map?)?.cast<String, dynamic>() ?? {};
      final fileUrlRaw = asset['fileUrl']?.toString() ?? '';
      final fileUrl = ApiEndpoints.absoluteSiteUrl(fileUrlRaw);
      if (fileUrl.isEmpty) throw Exception(isAr ? 'لا يوجد ملف' : 'No file');
      final uri = Uri.parse(fileUrl);
      final ok = await launchUrl(uri, mode: LaunchMode.externalApplication);
      if (!ok && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isAr ? 'تعذّر فتح الملف' : 'Could not open file',
              style: GoogleFonts.cairo(),
            ),
          ),
        );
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
      if (mounted) setState(() => _readLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final item = _item ?? {};
    final series = item['seriesTitle']?.toString() ?? '';
    final issue = item['issueTitle']?.toString() ?? '';
    final issueNumber = item['issueNumber'];
    final desc = item['description']?.toString() ?? '';
    final price = item['price'];
    final format = item['format']?.toString() ?? '';
    final stock = item['stock'];
    final isPrintOnly = format.trim().toLowerCase() == 'print';
    final previews = (item['previewPages'] as List?) ?? const [];

    return Scaffold(
      backgroundColor: AppColors.beige,
      body: SafeArea(
        child: _loading
            ? const Center(child: CircularProgressIndicator())
            : _error != null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(_error!,
                          style: GoogleFonts.cairo(color: Colors.red)),
                    ),
                  )
                : SingleChildScrollView(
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
                                child: const Icon(
                                    Icons.arrow_back_ios_new_rounded,
                                    size: 18,
                                    color: AppColors.purple),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 16),
                        Text(
                          series,
                          style: GoogleFonts.cairo(
                            fontSize: 14,
                            color: AppColors.mutedForeground,
                          ),
                        ),
                        Text(
                          issue,
                          style: GoogleFonts.cairo(
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        if (issueNumber != null) ...[
                          const SizedBox(height: 6),
                          Text(
                            isAr
                                ? 'رقم العدد: $issueNumber'
                                : 'Issue #$issueNumber',
                            style: GoogleFonts.cairo(
                              fontSize: 14,
                              color: AppColors.mutedForeground,
                            ),
                          ),
                        ],
                        if (format.isNotEmpty) ...[
                          const SizedBox(height: 6),
                          Text(
                            '${isAr ? 'الصيغة' : 'Format'}: ${_formatLabel(format, isAr)}',
                            style: GoogleFonts.cairo(fontSize: 13),
                          ),
                        ],
                        if (stock != null) ...[
                          const SizedBox(height: 4),
                          Text(
                            '${isAr ? 'المخزون' : 'Stock'}: $stock',
                            style: GoogleFonts.cairo(
                              fontSize: 13,
                              color: AppColors.mutedForeground,
                            ),
                          ),
                        ],
                        const SizedBox(height: 16),
                        if (previews.isNotEmpty)
                          SizedBox(
                            height: 220,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              itemCount: previews.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(width: 10),
                              itemBuilder: (context, i) {
                                final p = previews[i] as Map;
                                final url = ApiEndpoints.getImageUrl(
                                  p['imageUrl']?.toString(),
                                );
                                return ClipRRect(
                                  borderRadius: BorderRadius.circular(12),
                                  child: AspectRatio(
                                    aspectRatio: 3 / 4,
                                    child: url.isEmpty
                                        ? Container(color: Colors.grey[200])
                                        : Image.network(
                                            url,
                                            fit: BoxFit.cover,
                                          ),
                                  ),
                                );
                              },
                            ),
                          ),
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
                        if (price != null)
                          Text(
                            '${isAr ? 'السعر' : 'Price'}: $price',
                            style: GoogleFonts.cairo(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: AppColors.purple,
                            ),
                          ),
                        const SizedBox(height: 16),
                        Text(
                          isAr ? 'طريقة الدفع' : 'Payment method',
                          style: GoogleFonts.cairo(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 8,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: AppColors.purple.withOpacity(0.22),
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.04),
                                blurRadius: 8,
                                offset: const Offset(0, 2),
                              ),
                            ],
                          ),
                          child: DropdownButtonHideUnderline(
                            child: DropdownButton<String>(
                              value: _paymentMethod,
                              isExpanded: true,
                              isDense: false,
                              itemHeight: 54,
                              icon: Icon(
                                Icons.keyboard_arrow_down_rounded,
                                color: AppColors.purple,
                                size: 30,
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 14,
                                vertical: 10,
                              ),
                              style: GoogleFonts.cairo(
                                fontSize: 17,
                                fontWeight: FontWeight.w600,
                                color: AppColors.foreground,
                              ),
                              items: [
                                DropdownMenuItem(
                                  value: 'card',
                                  child: Text(
                                    isAr ? 'بطاقة بنكية' : 'Bank card',
                                    style: GoogleFonts.cairo(fontSize: 17),
                                  ),
                                ),
                                DropdownMenuItem(
                                  value: 'wallet',
                                  child: Text(
                                    isAr ? 'محفظة إلكترونية' : 'E-wallet',
                                    style: GoogleFonts.cairo(fontSize: 17),
                                  ),
                                ),
                                DropdownMenuItem(
                                  value: 'bank',
                                  child: Text(
                                    isAr ? 'تحويل بنكي' : 'Bank transfer',
                                    style: GoogleFonts.cairo(fontSize: 17),
                                  ),
                                ),
                              ],
                              onChanged: (v) {
                                if (v != null) {
                                  setState(() => _paymentMethod = v);
                                }
                              },
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        SizedBox(
                          width: double.infinity,
                          height: 52,
                          child: ElevatedButton(
                            onPressed:
                                _purchaseLoading ? null : () => _purchase(isAr),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.purple,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            child: _purchaseLoading
                                ? const SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: Colors.white,
                                    ),
                                  )
                                : Text(
                                    isAr ? 'شراء العدد' : 'Purchase issue',
                                    style: GoogleFonts.cairo(
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                          ),
                        ),
                        const SizedBox(height: 12),
                        OutlinedButton(
                          onPressed: isPrintOnly || _readLoading
                              ? null
                              : () => _openRead(isAr),
                          style: OutlinedButton.styleFrom(
                            minimumSize: const Size(double.infinity, 48),
                            side: BorderSide(
                              color: isPrintOnly
                                  ? AppColors.mutedForeground
                                  : AppColors.purple,
                            ),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          child: _readLoading
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : Text(
                                  isPrintOnly
                                      ? (isAr
                                          ? 'لا توجد نسخة رقمية (ورقي فقط)'
                                          : 'No digital copy (print only)')
                                      : (isAr
                                          ? 'قراءة / تحميل (بعد الشراء)'
                                          : 'Read / download (after purchase)'),
                                  style: GoogleFonts.cairo(
                                    fontWeight: FontWeight.w600,
                                    color: isPrintOnly
                                        ? AppColors.mutedForeground
                                        : AppColors.purple,
                                  ),
                                ),
                        ),
                        if (isPrintOnly) ...[
                          const SizedBox(height: 8),
                          Text(
                            isAr
                                ? 'هذا العدد ورقي فقط؛ القراءة الرقمية من التطبيق غير متاحة له.'
                                : 'This issue is print-only; in-app digital reading is not available.',
                            style: GoogleFonts.cairo(
                              fontSize: 12,
                              color: AppColors.mutedForeground,
                              height: 1.4,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
      ),
    );
  }
}
