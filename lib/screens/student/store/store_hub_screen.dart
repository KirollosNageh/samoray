import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/api/api_endpoints.dart';
import '../../../core/constants/entertainment_constants.dart';
import '../../../core/design/app_colors.dart';
import '../../../core/navigation/route_names.dart';
import '../../../services/cart_service.dart';
import '../../../services/store_service.dart';

/// «منتجاتنا»: [GET /api/product-categories?includeInactive=false] ثم تصفية المنتجات بـ categoryId.
class StoreHubScreen extends StatefulWidget {
  const StoreHubScreen({super.key});

  @override
  State<StoreHubScreen> createState() => _StoreHubScreenState();
}

class _StoreHubScreenState extends State<StoreHubScreen> {
  bool _loading = true;
  String? _error;
  List<Map<String, dynamic>> _categories = [];

  static const _categoryGradients = [
    LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFF64748B), Color(0xFF475569)],
    ),
    LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFFDB2777), Color(0xFFBE185D)],
    ),
    LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFFD97706), Color(0xFFB45309)],
    ),
    LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFF059669), Color(0xFF047857)],
    ),
    LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFF7C3AED), Color(0xFF5B21B6)],
    ),
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  int _displayOrder(Map<String, dynamic> c) {
    final v = c['displayOrder'];
    if (v is num) return v.toInt();
    return int.tryParse('$v') ?? 0;
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final list = await StoreService.instance.getCategories();
      list.sort((a, b) => _displayOrder(a).compareTo(_displayOrder(b)));
      final filtered = list.where((c) {
        final active = c['isActive'];
        if (active is bool) return active;
        return true;
      }).toList();
      setState(() {
        _categories = filtered;
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
  }

  void _openAllProducts(bool isAr) {
    context.push(
      RouteNames.storeProducts,
      extra: {
        'categoryId': '',
        'titleAr': 'جميع المنتجات',
        'titleEn': 'All products',
      },
    );
  }

  void _openCategory(Map<String, dynamic> cat, bool isAr) {
    final id = cat['id']?.toString() ?? '';
    if (id.isEmpty) return;
    final name = (cat['name'] ?? '').toString();
    context.push(
      RouteNames.storeProducts,
      extra: {
        'categoryId': id,
        'titleAr': name.isNotEmpty ? name : 'القسم',
        'titleEn': name.isNotEmpty ? name : 'Category',
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';

    return Scaffold(
      backgroundColor: AppColors.beige,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Material(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        elevation: 0,
                        child: InkWell(
                          onTap: () => context.pop(),
                          borderRadius: BorderRadius.circular(14),
                          child: const SizedBox(
                            width: 44,
                            height: 44,
                            child: Icon(Icons.arrow_back_ios_new_rounded,
                                size: 18, color: AppColors.foreground),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              isAr ? 'متجرنا' : 'Our store',
                              style: GoogleFonts.cairo(
                                fontSize: 11,
                                color: AppColors.mutedForeground,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            Text(
                              isAr ? 'منتجاتنا 🛍️' : 'Our products',
                              style: GoogleFonts.cairo(
                                fontSize: 20,
                                fontWeight: FontWeight.bold,
                                color: AppColors.foreground,
                              ),
                            ),
                          ],
                        ),
                      ),
                      ListenableBuilder(
                        listenable: CartService.instance,
                        builder: (context, _) {
                          final n = CartService.instance.totalQuantity;
                          return IconButton(
                            tooltip: isAr ? 'سلة التسوق' : 'Cart',
                            onPressed: () => context.push(RouteNames.storeCart),
                            icon: Badge(
                              isLabelVisible: n > 0,
                              label: Text(
                                n > 99 ? '99+' : '$n',
                                style: GoogleFonts.cairo(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              child: const Icon(
                                Icons.shopping_cart_outlined,
                                color: AppColors.purple,
                              ),
                            ),
                          );
                        },
                      ),
                      TextButton(
                        onPressed: () =>
                            context.push(RouteNames.myProductPurchases),
                        child: Text(
                          isAr ? 'مشترياتي' : 'My purchases',
                          style: GoogleFonts.cairo(
                            fontWeight: FontWeight.bold,
                            color: AppColors.purple,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  Text(
                    isAr ? 'تصفّح المتجر' : 'Browse the store',
                    style: GoogleFonts.cairo(
                      fontSize: 13,
                      color: AppColors.mutedForeground,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Material(
                    color: Colors.transparent,
                    child: InkWell(
                      onTap: () => context.push(
                        RouteNames.comicsList,
                        extra: <String, dynamic>{
                          'seriesTitle': kMrRickySeriesTitle,
                        },
                      ),
                      borderRadius: BorderRadius.circular(18),
                      child: Ink(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: [
                              AppColors.purple,
                              AppColors.purple.withValues(alpha: 0.85),
                            ],
                          ),
                          borderRadius: BorderRadius.circular(18),
                          boxShadow: [
                            BoxShadow(
                              color: AppColors.purple.withValues(alpha: 0.25),
                              blurRadius: 14,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: Colors.white.withValues(alpha: 0.2),
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: const Icon(
                                Icons.auto_stories_rounded,
                                color: Colors.white,
                                size: 28,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    isAr
                                        ? 'مستر ريكي — القصص المصورة'
                                        : 'Mr. Ricky — Comics',
                                    style: GoogleFonts.cairo(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    isAr
                                        ? 'أعداد السلسلة، معاينة مجانية، شراء وقراءة رقمية'
                                        : 'Issues, free preview, purchase & digital read',
                                    style: GoogleFonts.cairo(
                                      fontSize: 12,
                                      color: Colors.white.withValues(
                                        alpha: 0.92,
                                      ),
                                      height: 1.3,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Icon(
                              Icons.arrow_back_ios_new_rounded,
                              color: Colors.white.withValues(alpha: 0.9),
                              size: 18,
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Material(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(18),
                    elevation: 2,
                    shadowColor: Colors.black.withValues(alpha: 0.06),
                    child: InkWell(
                      onTap: () => _openAllProducts(isAr),
                      borderRadius: BorderRadius.circular(18),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 14,
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(10),
                              decoration: BoxDecoration(
                                color: AppColors.lavenderLight,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: const Icon(
                                Icons.storefront_rounded,
                                color: AppColors.purple,
                                size: 26,
                              ),
                            ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    isAr ? 'جميع المنتجات' : 'All products',
                                    style: GoogleFonts.cairo(
                                      fontSize: 16,
                                      fontWeight: FontWeight.bold,
                                      color: AppColors.foreground,
                                    ),
                                  ),
                                  const SizedBox(height: 4),
                                  Text(
                                    isAr
                                        ? 'عرض كل ما يتوفر في المتجر (بدون تصفية بقسم)'
                                        : 'Everything in the store (no category filter)',
                                    style: GoogleFonts.cairo(
                                      fontSize: 12,
                                      color: AppColors.mutedForeground,
                                      height: 1.25,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Icon(
                              Icons.arrow_back_ios_new_rounded,
                              size: 16,
                              color: AppColors.primary.withValues(alpha: 0.7),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    isAr ? 'الأقسام' : 'Categories',
                    style: GoogleFonts.cairo(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: AppColors.mutedForeground,
                    ),
                  ),
                  const SizedBox(height: 10),
                  if (_loading)
                    const Expanded(
                      child: Center(child: CircularProgressIndicator()),
                    )
                  else if (_error != null)
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            _error!,
                            style: GoogleFonts.cairo(color: Colors.red),
                          ),
                          const SizedBox(height: 12),
                          TextButton.icon(
                            onPressed: _load,
                            icon: const Icon(Icons.refresh_rounded),
                            label: Text(
                              isAr ? 'إعادة المحاولة' : 'Retry',
                              style: GoogleFonts.cairo(),
                            ),
                          ),
                        ],
                      ),
                    )
                  else if (_categories.isEmpty)
                    Expanded(
                      child: Center(
                        child: Text(
                          isAr
                              ? 'لا توجد فئات متاحة حالياً.'
                              : 'No categories available yet.',
                          textAlign: TextAlign.center,
                          style: GoogleFonts.cairo(
                            color: AppColors.mutedForeground,
                          ),
                        ),
                      ),
                    )
                  else
                    Expanded(
                      child: GridView.builder(
                        physics: const BouncingScrollPhysics(),
                        gridDelegate:
                            const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 2,
                          mainAxisSpacing: 12,
                          crossAxisSpacing: 12,
                          childAspectRatio: 0.92,
                        ),
                        itemCount: _categories.length,
                        itemBuilder: (context, index) {
                          final cat = _categories[index];
                          final title =
                              (cat['name'] ?? '').toString().trim().isEmpty
                                  ? '—'
                                  : (cat['name'] ?? '').toString();
                          final imgPath = cat['image']?.toString();
                          final imgUrl = imgPath != null && imgPath.isNotEmpty
                              ? ApiEndpoints.getImageUrl(imgPath)
                              : '';
                          final grad = _categoryGradients[
                              index % _categoryGradients.length];

                          return _CategoryGridCard(
                            title: title,
                            subtitle: isAr ? 'تسوق الآن' : 'Shop now',
                            imageUrl: imgUrl,
                            gradient: grad,
                            onTap: () => _openCategory(cat, isAr),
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

class _CategoryGridCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final String imageUrl;
  final LinearGradient gradient;
  final VoidCallback onTap;

  const _CategoryGridCard({
    required this.title,
    required this.subtitle,
    required this.imageUrl,
    required this.gradient,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final hasImage = imageUrl.isNotEmpty;

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(20),
      elevation: 3,
      shadowColor: Colors.black.withValues(alpha: 0.1),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              flex: 5,
              child: Container(
                margin: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  gradient: hasImage ? null : gradient,
                  borderRadius: BorderRadius.circular(16),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.15),
                      blurRadius: 12,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                clipBehavior: Clip.antiAlias,
                child: hasImage
                    ? Image.network(
                        imageUrl,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => Container(
                          decoration: BoxDecoration(gradient: gradient),
                          child: Center(
                            child: Icon(
                              Icons.category_rounded,
                              size: 44,
                              color: Colors.white.withValues(alpha: 0.95),
                            ),
                          ),
                        ),
                      )
                    : Stack(
                        children: [
                          Positioned(
                            right: -8,
                            bottom: -8,
                            child: Icon(
                              Icons.category_rounded,
                              size: 88,
                              color: Colors.white.withValues(alpha: 0.2),
                            ),
                          ),
                          Center(
                            child: Icon(
                              Icons.category_rounded,
                              size: 44,
                              color: Colors.white.withValues(alpha: 0.95),
                            ),
                          ),
                        ],
                      ),
              ),
            ),
            Expanded(
              flex: 3,
              child: Padding(
                padding:
                    const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.cairo(
                        fontSize: 15,
                        fontWeight: FontWeight.bold,
                        color: AppColors.foreground,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            subtitle,
                            style: GoogleFonts.cairo(
                              fontSize: 11,
                              color: AppColors.mutedForeground,
                            ),
                          ),
                        ),
                        Icon(
                          Icons.arrow_forward_ios_rounded,
                          size: 12,
                          color: AppColors.primary.withValues(alpha: 0.7),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
