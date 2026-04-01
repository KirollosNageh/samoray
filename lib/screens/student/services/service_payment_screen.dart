import 'dart:async';

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../../../core/design/app_colors.dart';
import '../../../services/student_services_service.dart';
import '../../../utils/payment_flow.dart';

class ServicePaymentScreen extends StatefulWidget {
  final String serviceType;
  final String bookingId;
  final String paymentUrl;
  final String? orderId;

  const ServicePaymentScreen({
    super.key,
    required this.serviceType,
    required this.bookingId,
    required this.paymentUrl,
    this.orderId,
  });

  @override
  State<ServicePaymentScreen> createState() => _ServicePaymentScreenState();
}

class _ServicePaymentScreenState extends State<ServicePaymentScreen> {
  late final WebViewController _controller;
  bool _loading = true;
  bool _verifying = false;
  Map<String, dynamic>? _lastVerify;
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

  Future<void> _verifyOnce({bool showSnackOnPaid = true}) async {
    if (_verifying) return;
    setState(() => _verifying = true);
    try {
      final res = await StudentServicesService.instance.verifyBookingPayment(
        serviceType: widget.serviceType,
        bookingId: widget.bookingId,
      );
      setState(() => _lastVerify = res);

      final data = unwrapDataMap(res);
      final booking =
          (data['booking'] as Map?)?.cast<String, dynamic>() ?? data;
      final paymentStatus =
          (booking['paymentStatus'] ?? booking['payment_status'] ?? '')
              .toString();

      if (!mounted) return;

      if (isBookingPaymentPaid(paymentStatus)) {
        _pollingTimer?.cancel();
        if (showSnackOnPaid) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('تم تأكيد الدفع بنجاح', style: GoogleFonts.cairo()),
              backgroundColor: Colors.green,
            ),
          );
        }
        context.pop(true);
        return;
      }

      if (isBookingPaymentTerminalFailure(paymentStatus) ||
          isBookingPaymentRefunded(paymentStatus)) {
        _pollingTimer?.cancel();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isBookingPaymentRefunded(paymentStatus)
                  ? 'تم رد المبلغ'
                  : 'لم يكتمل الدفع',
              style: GoogleFonts.cairo(),
            ),
            backgroundColor: Colors.orange,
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
      if (mounted) setState(() => _verifying = false);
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
      await _verifyOnce(showSnackOnPaid: false);
    });
  }

  String _statusLine() {
    if (_lastVerify == null) return '';
    final data = unwrapDataMap(_lastVerify!);
    final booking = (data['booking'] as Map?)?.cast<String, dynamic>() ?? data;
    final status =
        booking['status'] ?? booking['bookingStatus'] ?? booking['state'];
    final paymentStatus = booking['paymentStatus'] ?? booking['payment_status'];
    final total = booking['totalPrice'] ?? booking['total_price'];
    final parts = <String>[];
    if (status != null) parts.add('status: $status');
    if (paymentStatus != null) parts.add('payment: $paymentStatus');
    if (total != null) parts.add('total: $total');
    return parts.join('  •  ');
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
                      Expanded(
                        child: Text(
                          isAr ? 'إتمام الدفع' : 'Payment',
                          style: GoogleFonts.cairo(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: () async {
                          await _controller.reload();
                        },
                        icon: const Icon(Icons.refresh_rounded),
                        color: AppColors.purple,
                      ),
                    ],
                  ),
                ),
                if (_statusLine().isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                    child: Text(
                      _statusLine(),
                      style: GoogleFonts.cairo(
                        fontSize: 12,
                        color: AppColors.mutedForeground,
                      ),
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
                          onPressed: _verifying ? null : () => _verifyOnce(),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.purple,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            elevation: 0,
                          ),
                          child: _verifying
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
                                ? 'إعادة التحقق التلقائي (${kPaymentPollInterval.inSeconds}ث × ${kPaymentPollMaxDuration.inSeconds ~/ 60}د)'
                                : 'Restart auto verify',
                            style: GoogleFonts.cairo(
                              color: AppColors.purple,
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
