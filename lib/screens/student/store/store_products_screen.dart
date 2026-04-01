import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/api/api_endpoints.dart';
import '../../../core/design/app_colors.dart';
import '../../../core/navigation/route_names.dart';
import '../../../models/cart_item.dart';
import '../../../services/cart_service.dart';
import '../../../services/store_service.dart';

class StoreProductsScreen extends StatefulWidget {
  /// Empty = all products ([GET /api/products] without categoryId).
  final String categoryId;
  final String titleAr;
  final String titleEn;

  const StoreProductsScreen({
    super.key,
    this.categoryId = '',
    required this.titleAr,
    required this.titleEn,
  });

  @override
  State<StoreProductsScreen> createState() => _StoreProductsScreenState();
}

class _StoreProductsScreenState extends State<StoreProductsScreen> {
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();

  bool _isLoading = true;
  bool _isLoadingMore = false;
  String? _error;

  int _page = 1;
  final int _limit = 12;
  int _totalPages = 1;
  int _totalCount = 0;
  final List<Map<String, dynamic>> _items = [];

  bool get _canLoadMore => !_isLoadingMore && _page < _totalPages;

  @override
  void initState() {
    super.initState();
    _load(reset: true);
    _scrollController.addListener(() {
      final pos = _scrollController.position;
      if (pos.pixels >= pos.maxScrollExtent - 400) {
        _loadMoreIfNeeded();
      }
    });
  }

  @override
  void dispose() {
    _searchController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _load({required bool reset}) async {
    if (reset) {
      setState(() {
        _isLoading = true;
        _error = null;
        _page = 1;
        _totalPages = 1;
        _totalCount = 0;
        _items.clear();
      });
    }

    try {
      final res = await StoreService.instance.getProducts(
        page: _page,
        limit: _limit,
        search: _searchController.text.trim().isEmpty
            ? null
            : _searchController.text.trim(),
        categoryId: widget.categoryId.trim().isEmpty ? null : widget.categoryId,
      );

      final data = res;
      final list = (data['data'] as List?) ?? const [];
      final totalPages = (data['totalPages'] as int?) ?? 1;
      final total = (data['total'] as int?) ?? list.length;

      setState(() {
        _totalPages = totalPages;
        _totalCount = total;
        _items.addAll(list.map((e) => (e as Map).cast<String, dynamic>()));
        _isLoading = false;
        _isLoadingMore = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _isLoading = false;
        _isLoadingMore = false;
      });
    }
  }

  Future<void> _loadMoreIfNeeded() async {
    if (!_canLoadMore) return;
    setState(() {
      _isLoadingMore = true;
      _page += 1;
    });
    await _load(reset: false);
  }

  Future<void> _quickAddToCart(Map<String, dynamic> item, bool isAr) async {
    final id = item['id']?.toString() ?? '';
    if (id.isEmpty) return;
    final rawPrice = item['price'];
    final unit =
        rawPrice is num ? rawPrice : num.tryParse('${rawPrice ?? 0}') ?? 0;
    await CartService.instance.ensureLoaded();
    await CartService.instance.addOrMerge(
      CartItem(
        productId: id,
        title: (item['title'] ?? '').toString(),
        imagePath: item['image']?.toString(),
        unitPrice: unit,
        quantity: 1,
      ),
    );
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 100),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        content: Row(
          children: [
            const Icon(Icons.check_circle_rounded, color: Colors.white),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                isAr ? 'تمت الإضافة إلى السلة' : 'Added to cart',
                style: GoogleFonts.cairo(),
              ),
            ),
          ],
        ),
        backgroundColor: AppColors.success,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final title = isAr ? widget.titleAr : widget.titleEn;
    final textDir = Directionality.of(context);

    return Scaffold(
      backgroundColor: AppColors.beige,
      body: SafeArea(
        bottom: false,
        child: Column(
              children: [
                _StoreProductsAppBar(
                  title: title,
                  isAr: isAr,
                  onBack: () => context.pop(),
                  onCartTap: () => context.push(RouteNames.storeCart),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                  child: _SearchField(
                    controller: _searchController,
                    isAr: isAr,
                    onSubmitted: () => _load(reset: true),
                    onClear: () {
                      _searchController.clear();
                      _load(reset: true);
                    },
                  ),
                ),
                Expanded(
                  child: RefreshIndicator(
                    color: AppColors.primary,
                    onRefresh: () async => _load(reset: true),
                    child: _isLoading
                        ? _ProductsLoadingGrid()
                        : _error != null
                            ? _ErrorState(
                                message: _error!,
                                isAr: isAr,
                                onRetry: () => _load(reset: true),
                              )
                            : _items.isEmpty
                                ? _EmptyProductsState(isAr: isAr)
                                : CustomScrollView(
                                    controller: _scrollController,
                                    physics: const BouncingScrollPhysics(
                                      parent: AlwaysScrollableScrollPhysics(),
                                    ),
                                    slivers: [
                                      SliverPadding(
                                        padding: const EdgeInsets.fromLTRB(
                                            16, 4, 16, 0),
                                        sliver: SliverToBoxAdapter(
                                          child: _ResultCountBar(
                                            total: _totalCount,
                                            isAr: isAr,
                                          ),
                                        ),
                                      ),
                                      SliverPadding(
                                        padding: const EdgeInsets.fromLTRB(
                                            12, 12, 12, 24),
                                        sliver: SliverGrid(
                                          gridDelegate:
                                              const SliverGridDelegateWithFixedCrossAxisCount(
                                            crossAxisCount: 2,
                                            mainAxisSpacing: 12,
                                            crossAxisSpacing: 12,
                                            childAspectRatio: 0.58,
                                          ),
                                          delegate: SliverChildBuilderDelegate(
                                            (context, index) {
                                              if (index >= _items.length) {
                                                return const Center(
                                                  child: Padding(
                                                    padding: EdgeInsets.all(24),
                                                    child:
                                                        CircularProgressIndicator(
                                                      strokeWidth: 2.5,
                                                      color: AppColors.primary,
                                                    ),
                                                  ),
                                                );
                                              }
                                              final item = _items[index];
                                              return _ProductGridCard(
                                                item: item,
                                                isAr: isAr,
                                                textDirection: textDir,
                                                onOpen: () => context.push(
                                                  RouteNames.productDetail,
                                                  extra: {
                                                    'id': item['id']
                                                            ?.toString() ??
                                                        '',
                                                    'item': item,
                                                  },
                                                ),
                                                onAddToCart: () =>
                                                    _quickAddToCart(item, isAr),
                                              );
                                            },
                                            childCount: _items.length +
                                                (_canLoadMore ? 1 : 0),
                                          ),
                                        ),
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

class _StoreProductsAppBar extends StatelessWidget {
  final String title;
  final bool isAr;
  final VoidCallback onBack;
  final VoidCallback onCartTap;

  const _StoreProductsAppBar({
    required this.title,
    required this.isAr,
    required this.onBack,
    required this.onCartTap,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 4, 8, 8),
      child: Row(
        children: [
          Material(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            elevation: 0,
            shadowColor: Colors.black26,
            child: InkWell(
              onTap: onBack,
              borderRadius: BorderRadius.circular(14),
              child: const SizedBox(
                width: 44,
                height: 44,
                child: Icon(
                  Icons.arrow_back_ios_new_rounded,
                  size: 18,
                  color: AppColors.foreground,
                ),
              ),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: GoogleFonts.cairo(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: AppColors.foreground,
                  ),
                ),
                Text(
                  isAr ? 'تسوق أونلاين' : 'Shop online',
                  style: GoogleFonts.cairo(
                    fontSize: 11,
                    color: AppColors.mutedForeground,
                  ),
                ),
              ],
            ),
          ),
          ListenableBuilder(
            listenable: CartService.instance,
            builder: (context, _) {
              final n = CartService.instance.totalQuantity;
              return Material(
                color: Colors.white,
                borderRadius: BorderRadius.circular(14),
                child: InkWell(
                  onTap: onCartTap,
                  borderRadius: BorderRadius.circular(14),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 10),
                    child: Badge(
                      isLabelVisible: n > 0,
                      backgroundColor: AppColors.primary,
                      label: Text(
                        n > 99 ? '99+' : '$n',
                        style: GoogleFonts.cairo(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      child: const Icon(
                        Icons.shopping_bag_outlined,
                        color: AppColors.foreground,
                        size: 22,
                      ),
                    ),
                  ),
                ),
              );
            },
          ),
        ],
      ),
    );
  }
}

class _SearchField extends StatelessWidget {
  final TextEditingController controller;
  final bool isAr;
  final VoidCallback onSubmitted;
  final VoidCallback onClear;

  const _SearchField({
    required this.controller,
    required this.isAr,
    required this.onSubmitted,
    required this.onClear,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 16,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: TextField(
        controller: controller,
        textInputAction: TextInputAction.search,
        onSubmitted: (_) => onSubmitted(),
        style: GoogleFonts.cairo(fontSize: 14),
        decoration: InputDecoration(
          hintText: isAr ? 'ابحث عن منتج...' : 'Search products...',
          hintStyle: GoogleFonts.cairo(
            color: AppColors.mutedForeground,
            fontSize: 14,
          ),
          prefixIcon:
              const Icon(Icons.search_rounded, color: AppColors.primary),
          suffixIcon: ValueListenableBuilder<TextEditingValue>(
            valueListenable: controller,
            builder: (context, value, _) {
              if (value.text.isEmpty) return const SizedBox.shrink();
              return IconButton(
                onPressed: onClear,
                icon: const Icon(Icons.close_rounded,
                    color: AppColors.mutedForeground),
              );
            },
          ),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(16),
            borderSide: BorderSide.none,
          ),
          filled: true,
          fillColor: Colors.white,
          contentPadding:
              const EdgeInsets.symmetric(horizontal: 8, vertical: 12),
        ),
      ),
    );
  }
}

class _ResultCountBar extends StatelessWidget {
  final int total;
  final bool isAr;

  const _ResultCountBar({required this.total, required this.isAr});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Text(
          isAr ? '$total منتج' : '$total products',
          style: GoogleFonts.cairo(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppColors.mutedForeground,
          ),
        ),
        const Spacer(),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
          decoration: BoxDecoration(
            color: AppColors.lavenderLight,
            borderRadius: BorderRadius.circular(20),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.grid_view_rounded,
                  size: 14, color: AppColors.primary),
              const SizedBox(width: 4),
              Text(
                isAr ? 'عرض شبكي' : 'Grid',
                style: GoogleFonts.cairo(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _ProductGridCard extends StatelessWidget {
  final Map<String, dynamic> item;
  final bool isAr;
  final TextDirection textDirection;
  final VoidCallback onOpen;
  final VoidCallback onAddToCart;

  const _ProductGridCard({
    required this.item,
    required this.isAr,
    required this.textDirection,
    required this.onOpen,
    required this.onAddToCart,
  });

  static int? _discountPercent(num? price, num? compare) {
    if (price == null || compare == null) return null;
    final p = price.toDouble();
    final c = compare.toDouble();
    if (c <= p || c <= 0) return null;
    return (((c - p) / c) * 100).round().clamp(1, 99);
  }

  @override
  Widget build(BuildContext context) {
    final img = ApiEndpoints.getImageUrl(item['image']?.toString());
    final title = (item['title'] ?? '').toString();
    final price = item['price'];
    final compare = item['compareAtPrice'];
    final stock = item['stock'];
    final priceNum = price is num ? price : num.tryParse('${price ?? 0}') ?? 0;
    final compareNum =
        compare is num ? compare : num.tryParse('${compare ?? 0}');

    final discount = _discountPercent(priceNum, compareNum);
    final num? stockNum = stock is num ? stock : num.tryParse('${stock ?? ''}');
    final outOfStock = stockNum != null && stockNum <= 0;
    String categoryName = '';
    final rawCat = item['category'];
    if (rawCat is Map) {
      final n = rawCat['name']?.toString().trim();
      if (n != null && n.isNotEmpty) categoryName = n;
    }

    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      clipBehavior: Clip.antiAlias,
      elevation: 2,
      shadowColor: Colors.black.withValues(alpha: 0.08),
      child: GestureDetector(
        onTap: onOpen,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              flex: 3,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  ColoredBox(
                    color: const Color(0xFFF8F9FB),
                    child: img.isNotEmpty
                        ? Image.network(
                            img,
                            fit: BoxFit.cover,
                            loadingBuilder: (context, child, loadingProgress) {
                              if (loadingProgress == null) return child;
                              return Center(
                                child: SizedBox(
                                  width: 28,
                                  height: 28,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                    color: AppColors.primary
                                        .withValues(alpha: 0.5),
                                    value: loadingProgress.expectedTotalBytes !=
                                            null
                                        ? loadingProgress
                                                .cumulativeBytesLoaded /
                                            loadingProgress.expectedTotalBytes!
                                        : null,
                                  ),
                                ),
                              );
                            },
                            errorBuilder: (_, __, ___) => Center(
                              child: Icon(
                                Icons.image_not_supported_outlined,
                                size: 40,
                                color: AppColors.mutedForeground
                                    .withValues(alpha: 0.5),
                              ),
                            ),
                          )
                        : Center(
                            child: Icon(
                              Icons.shopping_bag_outlined,
                              size: 48,
                              color: AppColors.mutedForeground
                                  .withValues(alpha: 0.35),
                            ),
                          ),
                  ),
                  if (discount != null)
                    Positioned.directional(
                      textDirection: textDirection,
                      top: 8,
                      start: 8,
                      child: Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: const Color(0xFFE11D48),
                          borderRadius: BorderRadius.circular(8),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.12),
                              blurRadius: 4,
                              offset: const Offset(0, 2),
                            ),
                          ],
                        ),
                        child: Text(
                          '-$discount%',
                          style: GoogleFonts.cairo(
                            color: Colors.white,
                            fontSize: 11,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                  if (outOfStock)
                    Positioned.fill(
                      child: ColoredBox(
                        color: Colors.white.withValues(alpha: 0.65),
                        child: Center(
                          child: Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 6),
                            decoration: BoxDecoration(
                              color:
                                  AppColors.foreground.withValues(alpha: 0.85),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              isAr ? 'نفدت الكمية' : 'Out of stock',
                              style: GoogleFonts.cairo(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  Positioned.directional(
                    textDirection: textDirection,
                    bottom: 8,
                    end: 8,
                    child: Material(
                      elevation: 4,
                      shadowColor: Colors.black26,
                      shape: const CircleBorder(),
                      color: Colors.white,
                      clipBehavior: Clip.antiAlias,
                      child: IconButton(
                        padding: EdgeInsets.zero,
                        constraints: const BoxConstraints.tightFor(
                            width: 40, height: 40),
                        onPressed: outOfStock ? null : onAddToCart,
                        icon: Icon(
                          Icons.add_shopping_cart_rounded,
                          size: 20,
                          color: outOfStock
                              ? AppColors.mutedForeground
                              : AppColors.primary,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              flex: 2,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title.isEmpty ? '—' : title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: GoogleFonts.cairo(
                        fontSize: 13,
                        fontWeight: FontWeight.w700,
                        height: 1.25,
                        color: AppColors.foreground,
                      ),
                    ),
                    if (categoryName.isNotEmpty) ...[
                      const SizedBox(height: 4),
                      Text(
                        categoryName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.cairo(
                          fontSize: 11,
                          color: AppColors.mutedForeground,
                        ),
                      ),
                    ],
                    const Spacer(),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.end,
                      children: [
                        Flexible(
                          child: Text(
                            '${priceNum.toStringAsFixed(priceNum % 1 == 0 ? 0 : 2)} EGP',
                            style: GoogleFonts.cairo(
                              fontSize: 15,
                              fontWeight: FontWeight.bold,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                        if (compareNum != null &&
                            compareNum.toDouble() > priceNum.toDouble()) ...[
                          const SizedBox(width: 6),
                          Text(
                            compareNum
                                .toStringAsFixed(compareNum % 1 == 0 ? 0 : 2),
                            style: GoogleFonts.cairo(
                              fontSize: 11,
                              decoration: TextDecoration.lineThrough,
                              color: AppColors.mutedForeground,
                            ),
                          ),
                        ],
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

class _ProductsLoadingGrid extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      padding: const EdgeInsets.fromLTRB(12, 8, 12, 160),
      physics: const NeverScrollableScrollPhysics(),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        mainAxisSpacing: 12,
        crossAxisSpacing: 12,
        childAspectRatio: 0.58,
      ),
      itemCount: 6,
      itemBuilder: (_, __) => Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              flex: 3,
              child: Container(
                margin: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: const Color(0xFFE8ECF0),
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            Expanded(
              flex: 2,
              child: Padding(
                padding: const EdgeInsets.all(10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      height: 12,
                      width: double.infinity,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE8ECF0),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Container(
                      height: 12,
                      width: 80,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE8ECF0),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                    const Spacer(),
                    Container(
                      height: 14,
                      width: 60,
                      decoration: BoxDecoration(
                        color: const Color(0xFFFFE5E5),
                        borderRadius: BorderRadius.circular(4),
                      ),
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

class _EmptyProductsState extends StatelessWidget {
  final bool isAr;

  const _EmptyProductsState({required this.isAr});

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        SizedBox(height: MediaQuery.of(context).size.height * 0.12),
        Icon(
          Icons.inventory_2_outlined,
          size: 72,
          color: AppColors.mutedForeground.withValues(alpha: 0.45),
        ),
        const SizedBox(height: 16),
        Center(
          child: Text(
            isAr ? 'لا توجد منتجات' : 'No products found',
            style: GoogleFonts.cairo(
              fontSize: 17,
              fontWeight: FontWeight.bold,
              color: AppColors.foreground,
            ),
          ),
        ),
        const SizedBox(height: 8),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 40),
          child: Text(
            isAr
                ? 'جرّب تغيير البحث أو عد لاحقاً'
                : 'Try another search or check back later',
            textAlign: TextAlign.center,
            style: GoogleFonts.cairo(
              fontSize: 13,
              color: AppColors.mutedForeground,
            ),
          ),
        ),
      ],
    );
  }
}

class _ErrorState extends StatelessWidget {
  final String message;
  final bool isAr;
  final VoidCallback onRetry;

  const _ErrorState({
    required this.message,
    required this.isAr,
    required this.onRetry,
  });

  @override
  Widget build(BuildContext context) {
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      children: [
        SizedBox(height: MediaQuery.of(context).size.height * 0.15),
        Icon(Icons.wifi_off_rounded,
            size: 56, color: AppColors.mutedForeground.withValues(alpha: 0.6)),
        const SizedBox(height: 16),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Text(
            message,
            textAlign: TextAlign.center,
            style: GoogleFonts.cairo(
              color: Colors.red.shade700,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
        const SizedBox(height: 16),
        Center(
          child: FilledButton.icon(
            onPressed: onRetry,
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.primary,
              padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
            icon: const Icon(Icons.refresh_rounded, size: 20),
            label: Text(
              isAr ? 'إعادة المحاولة' : 'Retry',
              style: GoogleFonts.cairo(fontWeight: FontWeight.bold),
            ),
          ),
        ),
      ],
    );
  }
}
