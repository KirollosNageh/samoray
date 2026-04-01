import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/api/api_endpoints.dart';
import '../../../core/design/app_colors.dart';
import '../../../core/navigation/route_names.dart';
import '../../../services/cart_service.dart';
import '../../../services/store_service.dart';
import '../../../services/token_storage_service.dart';

/// Checkout: calls `POST /api/products/{id}/purchase` per cart line (same as app store API).
/// If a line returns `pending` + `paymentUrl`, opens [ProductPaymentScreen] then continues.
class StoreCheckoutScreen extends StatefulWidget {
  const StoreCheckoutScreen({super.key});

  @override
  State<StoreCheckoutScreen> createState() => _StoreCheckoutScreenState();
}

class _StoreCheckoutScreenState extends State<StoreCheckoutScreen> {
  String _paymentMethod = 'card';
  bool _loading = false;

  Future<void> _runCheckout(bool isAr) async {
    await CartService.instance.ensureLoaded();
    if (!mounted) return;
    if (CartService.instance.items.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isAr ? 'السلة فارغة.' : 'Cart is empty.',
            style: GoogleFonts.cairo(),
          ),
        ),
      );
      return;
    }

    final token = await TokenStorageService.instance.getAccessToken();
    if (token == null || token.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isAr ? 'سجّل الدخول لإتمام الشراء.' : 'Sign in to checkout.',
            style: GoogleFonts.cairo(),
          ),
        ),
      );
      context.push(RouteNames.login);
      return;
    }

    if (_loading) return;
    setState(() => _loading = true);

    try {
      while (mounted) {
        await CartService.instance.ensureLoaded();
        final items = CartService.instance.items;
        if (items.isEmpty) break;

        final line = items.first;

        final res = await StoreService.instance.purchaseProduct(
          productId: line.productId,
          quantity: line.quantity,
          paymentMethod: _paymentMethod,
          idempotencyKey:
              'cart_${line.productId}_${line.quantity}_$_paymentMethod',
        );

        final status = (res['status'] ?? '').toString().toLowerCase();
        final paymentUrlRaw = res['paymentUrl']?.toString() ?? '';
        final paymentUrl = ApiEndpoints.absoluteSiteUrl(paymentUrlRaw);

        if (status == 'completed') {
          await CartService.instance.remove(line.productId);
          continue;
        }

        if (paymentUrl.isNotEmpty) {
          if (!mounted) return;
          await context.push(
            RouteNames.productPayment,
            extra: {
              'paymentUrl': paymentUrl,
              'productId': line.productId,
            },
          );
          await CartService.instance.remove(line.productId);
          continue;
        }

        throw Exception(
          isAr ? 'لم يُرجع الخادم رابط دفع.' : 'No payment URL returned.',
        );
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isAr ? 'تم إرسال الطلبات.' : 'Orders submitted.',
            style: GoogleFonts.cairo(),
          ),
          backgroundColor: Colors.green,
        ),
      );
      context.push(RouteNames.myProductPurchases);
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
      if (mounted) setState(() => _loading = false);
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
              child: ListenableBuilder(
                listenable: CartService.instance,
                builder: (context, _) {
                  final items = CartService.instance.items;
                  final subtotal = CartService.instance.subtotalEgp;

                  return Column(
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
                                color: AppColors.purple,
                              ),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              isAr ? 'الدفع' : 'Checkout',
                              style: GoogleFonts.cairo(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        isAr
                            ? 'يتم إنشاء عملية دفع لكل منتج في السلة حسب الخادم.'
                            : 'The server creates one payment per product in your cart.',
                        style: GoogleFonts.cairo(
                          fontSize: 12,
                          color: AppColors.mutedForeground,
                        ),
                      ),
                      const SizedBox(height: 16),
                      Expanded(
                        child: items.isEmpty
                            ? Center(
                                child: Text(
                                  isAr ? 'لا توجد عناصر.' : 'No items.',
                                  style: GoogleFonts.cairo(
                                    color: AppColors.mutedForeground,
                                  ),
                                ),
                              )
                            : ListView(
                                physics: const BouncingScrollPhysics(),
                                children: [
                                  ...items.map(
                                    (e) => Padding(
                                      padding: const EdgeInsets.only(bottom: 8),
                                      child: Text(
                                        '• ${e.title} × ${e.quantity} — ${e.lineTotal.toStringAsFixed(0)} EGP',
                                        style: GoogleFonts.cairo(fontSize: 14),
                                      ),
                                    ),
                                  ),
                                  const Divider(),
                                  Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        isAr ? 'الإجمالي' : 'Subtotal',
                                        style: GoogleFonts.cairo(
                                          fontWeight: FontWeight.bold,
                                        ),
                                      ),
                                      Text(
                                        '${subtotal.toStringAsFixed(0)} EGP',
                                        style: GoogleFonts.cairo(
                                          fontWeight: FontWeight.bold,
                                          color: AppColors.purple,
                                          fontSize: 18,
                                        ),
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                      ),
                      Text(
                        isAr ? 'طريقة الدفع' : 'Payment method',
                        style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
                      ),
                      DropdownButton<String>(
                        value: _paymentMethod,
                        isExpanded: true,
                        items: [
                          DropdownMenuItem(
                            value: 'card',
                            child: Text(
                              isAr ? 'بطاقة' : 'Card',
                              style: GoogleFonts.cairo(),
                            ),
                          ),
                          DropdownMenuItem(
                            value: 'wallet',
                            child: Text(
                              isAr ? 'محفظة' : 'Wallet',
                              style: GoogleFonts.cairo(),
                            ),
                          ),
                          DropdownMenuItem(
                            value: 'bank',
                            child: Text(
                              isAr ? 'بنك' : 'Bank',
                              style: GoogleFonts.cairo(),
                            ),
                          ),
                        ],
                        onChanged: _loading
                            ? null
                            : (v) {
                                if (v != null) {
                                  setState(() => _paymentMethod = v);
                                }
                              },
                      ),
                      const SizedBox(height: 12),
                      SizedBox(
                        width: double.infinity,
                        height: 52,
                        child: ElevatedButton(
                          onPressed: _loading || items.isEmpty
                              ? null
                              : () => _runCheckout(isAr),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.purple,
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(16),
                            ),
                            elevation: 0,
                          ),
                          child: _loading
                              ? const SizedBox(
                                  width: 22,
                                  height: 22,
                                  child: CircularProgressIndicator(
                                    color: Colors.white,
                                    strokeWidth: 2.5,
                                  ),
                                )
                              : Text(
                                  isAr ? 'تأكيد والدفع' : 'Confirm & pay',
                                  style: GoogleFonts.cairo(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
    );
  }
}
