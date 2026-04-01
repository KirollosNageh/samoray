import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../../core/design/app_colors.dart';
import '../../../core/navigation/route_names.dart';
import '../../../services/store_service.dart';
import '../../../utils/payment_flow.dart';

/// Opens [paymentUrl] from POST /api/products/{id}/purchase; poll [StoreService.getMyPurchases].
class ProductPaymentScreen extends StatefulWidget {
  final String paymentUrl;
  final String productId;

  const ProductPaymentScreen({
    super.key,
    required this.paymentUrl,
    required this.productId,
  });

  @override
  State<ProductPaymentScreen> createState() => _ProductPaymentScreenState();
}

class _ProductPaymentScreenState extends State<ProductPaymentScreen> {
  late final WebViewController _controller;
  bool _loading = true;
  bool _checking = false;
  Timer? _pollingTimer;
  int _pollElapsedSec = 0;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (_) => setState(() => _loading = true),
          onPageFinished: (_) => setState(() => _loading = false),
        ),
      )
      ..loadRequest(Uri.parse(widget.paymentUrl));
    WidgetsBinding.instance.addPostFrameCallback((_) => _startPolling());
  }

  @override
  void dispose() {
    _pollingTimer?.cancel();
    super.dispose();
  }

  Future<void> _checkPurchaseOnce({bool showSnackOnPaid = true}) async {
    if (_checking) return;
    setState(() => _checking = true);
    try {
      final data =
          await StoreService.instance.getMyPurchases(page: 1, limit: 40);
      final raw = data['data'];
      final list = raw is List ? raw : <dynamic>[];

      for (final row in list) {
        if (row is! Map) continue;
        final m = row.cast<String, dynamic>();
        final product = (m['product'] as Map?)?.cast<String, dynamic>() ?? {};
        final id = product['id']?.toString() ?? '';
        if (id != widget.productId) continue;
        final status = m['status']?.toString();
        if (isPurchaseRowPaid(status)) {
          if (!mounted) return;
          _pollingTimer?.cancel();
          if (showSnackOnPaid) {
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('تم تأكيد الشراء', style: GoogleFonts.cairo()),
                backgroundColor: Colors.green,
              ),
            );
          }
          context.pop(true);
          return;
        }
        if (isPurchaseRowFailed(status)) {
          if (!mounted) return;
          _pollingTimer?.cancel();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('فشلت عملية الدفع', style: GoogleFonts.cairo()),
              backgroundColor: Colors.orange,
            ),
          );
          return;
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
      if (mounted) setState(() => _checking = false);
    }
  }

  void _startPolling() {
    _pollingTimer?.cancel();
    _pollElapsedSec = 0;
    _pollingTimer = Timer.periodic(kPaymentPollInterval, (_) async {
      _pollElapsedSec += kPaymentPollInterval.inSeconds;
      if (_pollElapsedSec > kPaymentPollMaxDuration.inSeconds) {
        _pollingTimer?.cancel();
        return;
      }
      await _checkPurchaseOnce(showSnackOnPaid: false);
    });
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
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
                  child: Row(
                    children: [
                      GestureDetector(
                        onTap: () => context.pop(false),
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
                      Expanded(
                        child: Text(
                          isAr ? 'الدفع' : 'Payment',
                          style: GoogleFonts.cairo(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () async => _controller.reload(),
                        icon: const Icon(Icons.refresh_rounded),
                        color: AppColors.purple,
                      ),
                    ],
                  ),
                ),
                Expanded(
                  child: Stack(
                    children: [
                      WebViewWidget(controller: _controller),
                      if (_loading)
                        Container(
                          color: Colors.white.withOpacity(0.6),
                          child: const Center(
                            child: CircularProgressIndicator(),
                          ),
                        ),
                    ],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 12, 20, 18),
                  child: Column(
                    children: [
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: ElevatedButton(
                          onPressed:
                              _checking ? null : () => _checkPurchaseOnce(),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.purple,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            elevation: 0,
                          ),
                          child: _checking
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
                                      ? 'تحقق من حالة الدفع'
                                      : 'Verify payment',
                                  style: GoogleFonts.cairo(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                        ),
                      ),
                      const SizedBox(height: 10),
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: OutlinedButton(
                          onPressed: _startPolling,
                          style: OutlinedButton.styleFrom(
                            side: BorderSide(
                                color: AppColors.purple.withOpacity(0.4)),
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                          ),
                          child: Text(
                            isAr
                                ? 'إعادة التحقق التلقائي'
                                : 'Restart auto verify',
                            style: GoogleFonts.cairo(
                              color: AppColors.purple,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      SizedBox(
                        width: double.infinity,
                        height: 48,
                        child: TextButton(
                          onPressed: () =>
                              context.push(RouteNames.myProductPurchases),
                          child: Text(
                            isAr ? 'عرض مشترياتي' : 'View my purchases',
                            style: GoogleFonts.cairo(
                              color: AppColors.purple,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                      ),
                      Text(
                        isAr
                            ? 'بعد الدفع تُحدَّث الحالة عبر الخادم؛ استخدم التحقق أو انتظر التلقائي.'
                            : 'After paying, status updates on the server; verify or wait for polling.',
                        textAlign: TextAlign.center,
                        style: GoogleFonts.cairo(
                          fontSize: 12,
                          color: AppColors.mutedForeground,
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
