import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/api/api_endpoints.dart';
import '../../../core/design/app_colors.dart';
import '../../../core/navigation/route_names.dart';
import '../../../models/cart_item.dart';
import '../../../services/cart_service.dart';
import '../../../services/store_service.dart';
import '../../../services/token_storage_service.dart';

class ProductDetailScreen extends StatefulWidget {
  final String id;
  final Map<String, dynamic>? initialItem;

  const ProductDetailScreen({
    super.key,
    required this.id,
    this.initialItem,
  });

  @override
  State<ProductDetailScreen> createState() => _ProductDetailScreenState();
}

class _ProductDetailScreenState extends State<ProductDetailScreen> {
  bool _loading = true;
  String? _error;
  Map<String, dynamic>? _item;

  bool _purchaseLoading = false;
  bool _cartLoading = false;
  int _quantity = 1;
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
      final res = await StoreService.instance.getProduct(widget.id);
      setState(() {
        _item = res;
        _loading = false;
        _clampQuantityToStock();
      });
    } catch (e) {
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
  }

  int? get _stock {
    final s = _item?['stock'];
    if (s == null) return null;
    if (s is num) return s.toInt();
    return int.tryParse('$s');
  }

  bool get _outOfStock => _stock != null && _stock! <= 0;

  void _clampQuantityToStock() {
    final st = _stock;
    if (st == null || st < 1) return;
    if (_quantity > st) _quantity = st;
  }

  Future<void> _purchase(bool isAr) async {
    final token = await TokenStorageService.instance.getAccessToken();
    if (token == null || token.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isAr ? 'سجّل الدخول لإتمام الشراء.' : 'Sign in to purchase.',
            style: GoogleFonts.cairo(),
          ),
        ),
      );
      context.push(RouteNames.login);
      return;
    }

    if (_outOfStock) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isAr ? 'المنتج غير متوفر في المخزون.' : 'Product is out of stock.',
            style: GoogleFonts.cairo(),
          ),
        ),
      );
      return;
    }

    if (_purchaseLoading) return;
    setState(() => _purchaseLoading = true);
    try {
      final res = await StoreService.instance.purchaseProduct(
        productId: widget.id,
        quantity: _quantity,
        paymentMethod: _paymentMethod,
        idempotencyKey: 'product_${widget.id}_${_quantity}_${_paymentMethod}',
      );

      final status = (res['status'] ?? '').toString().toLowerCase();
      final paymentUrlRaw = res['paymentUrl']?.toString() ?? '';
      final paymentUrl = ApiEndpoints.absoluteSiteUrl(paymentUrlRaw);

      if (!mounted) return;

      if (status == 'completed') {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              isAr ? 'تم إتمام الطلب.' : 'Order completed.',
              style: GoogleFonts.cairo(),
            ),
            backgroundColor: Colors.green,
          ),
        );
        context.push(RouteNames.myProductPurchases);
        return;
      }

      if (paymentUrl.isNotEmpty) {
        context.push(
          RouteNames.productPayment,
          extra: {
            'paymentUrl': paymentUrl,
            'productId': widget.id,
          },
        );
        return;
      }

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isAr ? 'لم يُرجع الخادم رابط دفع.' : 'No payment URL returned.',
            style: GoogleFonts.cairo(),
          ),
          backgroundColor: Colors.orange,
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

  Future<void> _addToCart(bool isAr) async {
    final item = _item;
    if (item == null || item.isEmpty) return;
    if (_cartLoading) return;
    setState(() => _cartLoading = true);
    try {
      await CartService.instance.ensureLoaded();
      final rawPrice = item['price'];
      final unit =
          rawPrice is num ? rawPrice : num.tryParse('${rawPrice ?? 0}') ?? 0;
      await CartService.instance.addOrMerge(
        CartItem(
          productId: widget.id,
          title: (item['title'] ?? '').toString(),
          imagePath: item['image']?.toString(),
          unitPrice: unit,
          quantity: _quantity,
        ),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            isAr ? 'تمت الإضافة إلى السلة' : 'Added to cart',
            style: GoogleFonts.cairo(),
          ),
          backgroundColor: Colors.green.shade700,
        ),
      );
    } finally {
      if (mounted) setState(() => _cartLoading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final item = _item ?? {};

    final title = (item['title'] ?? '').toString();
    final desc = (item['description'] ?? '').toString();
    final price = item['price'];
    final compare = item['compareAtPrice'];
    final img = ApiEndpoints.getImageUrl(item['image']?.toString());
    String categoryName = '';
    final rawCat = item['category'];
    if (rawCat is Map) {
      final n = rawCat['name']?.toString().trim();
      if (n != null && n.isNotEmpty) categoryName = n;
    }
    final st = _stock;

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
                            TextButton(
                              onPressed: _fetch,
                              child: Text(
                                isAr ? 'إعادة المحاولة' : 'Retry',
                                style:
                                    GoogleFonts.cairo(color: AppColors.purple),
                              ),
                            ),
                          ],
                        )
                      : SingleChildScrollView(
                          physics: const BouncingScrollPhysics(),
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
                                            color:
                                                Colors.black.withOpacity(0.04),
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
                              ClipRRect(
                                borderRadius: BorderRadius.circular(20),
                                child: AspectRatio(
                                  aspectRatio: 16 / 10,
                                  child: img.isNotEmpty
                                      ? Image.network(
                                          img,
                                          fit: BoxFit.cover,
                                          errorBuilder: (_, __, ___) =>
                                              Container(
                                            color: AppColors.lavenderLight,
                                            child: const Icon(
                                                Icons.shopping_bag_rounded,
                                                size: 64,
                                                color: AppColors.purple),
                                          ),
                                        )
                                      : Container(
                                          color: AppColors.lavenderLight,
                                          child: const Icon(
                                              Icons.shopping_bag_rounded,
                                              size: 64,
                                              color: AppColors.purple),
                                        ),
                                ),
                              ),
                              const SizedBox(height: 16),
                              Text(
                                title,
                                style: GoogleFonts.cairo(
                                  fontSize: 22,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              if (categoryName.isNotEmpty) ...[
                                const SizedBox(height: 10),
                                Align(
                                  alignment: AlignmentDirectional.centerStart,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 12,
                                      vertical: 6,
                                    ),
                                    decoration: BoxDecoration(
                                      color: AppColors.lavenderLight,
                                      borderRadius: BorderRadius.circular(20),
                                    ),
                                    child: Text(
                                      categoryName,
                                      style: GoogleFonts.cairo(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w600,
                                        color: AppColors.purple,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                              const SizedBox(height: 8),
                              if (price != null)
                                Row(
                                  children: [
                                    Text(
                                      '$price EGP',
                                      style: GoogleFonts.cairo(
                                        fontSize: 18,
                                        fontWeight: FontWeight.bold,
                                        color: AppColors.purple,
                                      ),
                                    ),
                                    if (compare != null) ...[
                                      const SizedBox(width: 10),
                                      Text(
                                        '$compare EGP',
                                        style: GoogleFonts.cairo(
                                          decoration:
                                              TextDecoration.lineThrough,
                                          color: AppColors.mutedForeground,
                                        ),
                                      ),
                                    ],
                                  ],
                                ),
                              if (st != null) ...[
                                const SizedBox(height: 8),
                                Text(
                                  _outOfStock
                                      ? (isAr
                                          ? 'غير متوفر في المخزون'
                                          : 'Out of stock')
                                      : (isAr ? 'المخزون: $st' : 'Stock: $st'),
                                  style: GoogleFonts.cairo(
                                    fontSize: 13,
                                    color: _outOfStock
                                        ? Colors.red.shade700
                                        : AppColors.mutedForeground,
                                    fontWeight: _outOfStock
                                        ? FontWeight.w700
                                        : FontWeight.normal,
                                  ),
                                ),
                              ],
                              const SizedBox(height: 16),
                              Text(
                                desc.isEmpty
                                    ? (isAr
                                        ? 'لا يوجد وصف.'
                                        : 'No description.')
                                    : desc,
                                style: GoogleFonts.cairo(
                                  fontSize: 14,
                                  height: 1.5,
                                  color: AppColors.foreground,
                                ),
                              ),
                              const SizedBox(height: 20),
                              Text(
                                isAr ? 'الكمية' : 'Quantity',
                                style: GoogleFonts.cairo(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              Row(
                                children: [
                                  IconButton(
                                    onPressed: _quantity > 1
                                        ? () => setState(() => _quantity--)
                                        : null,
                                    icon:
                                        const Icon(Icons.remove_circle_outline),
                                    color: AppColors.purple,
                                  ),
                                  Text(
                                    '$_quantity',
                                    style: GoogleFonts.cairo(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                    ),
                                  ),
                                  IconButton(
                                    onPressed: st != null && _quantity >= st
                                        ? null
                                        : () => setState(() {
                                              final max = st ?? 9999;
                                              if (_quantity < max) {
                                                _quantity++;
                                              }
                                            }),
                                    icon: const Icon(Icons.add_circle_outline),
                                    color: AppColors.purple,
                                  ),
                                ],
                              ),
                              const SizedBox(height: 16),
                              SizedBox(
                                width: double.infinity,
                                height: 52,
                                child: OutlinedButton(
                                  onPressed: (_cartLoading || _outOfStock)
                                      ? null
                                      : () => _addToCart(isAr),
                                  style: OutlinedButton.styleFrom(
                                    side: const BorderSide(
                                        color: AppColors.purple),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                  ),
                                  child: _cartLoading
                                      ? const SizedBox(
                                          width: 22,
                                          height: 22,
                                          child: CircularProgressIndicator(
                                            color: AppColors.purple,
                                            strokeWidth: 2.5,
                                          ),
                                        )
                                      : Text(
                                          isAr
                                              ? 'أضف إلى السلة'
                                              : 'Add to cart',
                                          style: GoogleFonts.cairo(
                                            fontWeight: FontWeight.bold,
                                            color: AppColors.purple,
                                          ),
                                        ),
                                ),
                              ),
                              const SizedBox(height: 20),
                              Text(
                                isAr ? 'شراء مباشر' : 'Buy now',
                                style: GoogleFonts.cairo(
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                isAr ? 'طريقة الدفع' : 'Payment method',
                                style: GoogleFonts.cairo(
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              DropdownButton<String>(
                                value: _paymentMethod,
                                isExpanded: true,
                                items: [
                                  DropdownMenuItem(
                                    value: 'card',
                                    child: Text(isAr ? 'بطاقة' : 'Card',
                                        style: GoogleFonts.cairo()),
                                  ),
                                  DropdownMenuItem(
                                    value: 'wallet',
                                    child: Text(isAr ? 'محفظة' : 'Wallet',
                                        style: GoogleFonts.cairo()),
                                  ),
                                  DropdownMenuItem(
                                    value: 'bank',
                                    child: Text(isAr ? 'بنك' : 'Bank',
                                        style: GoogleFonts.cairo()),
                                  ),
                                ],
                                onChanged: (v) {
                                  if (v != null) {
                                    setState(() => _paymentMethod = v);
                                  }
                                },
                              ),
                              const SizedBox(height: 16),
                              SizedBox(
                                width: double.infinity,
                                height: 52,
                                child: ElevatedButton(
                                  onPressed: (_purchaseLoading || _outOfStock)
                                      ? null
                                      : () => _purchase(isAr),
                                  style: ElevatedButton.styleFrom(
                                    backgroundColor: AppColors.purple,
                                    foregroundColor: Colors.white,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                    elevation: 0,
                                  ),
                                  child: _purchaseLoading
                                      ? const SizedBox(
                                          width: 22,
                                          height: 22,
                                          child: CircularProgressIndicator(
                                            color: Colors.white,
                                            strokeWidth: 2.5,
                                          ),
                                        )
                                      : Text(
                                          isAr ? 'شراء الآن' : 'Buy now',
                                          style: GoogleFonts.cairo(
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                ),
                              ),
                            ],
                          ),
                        ),
            ),
          ),
    );
  }
}
