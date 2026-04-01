import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/api/api_endpoints.dart';
import '../../../core/consultation_categories.dart';
import '../../../core/design/app_colors.dart';
import '../../../services/student_services_service.dart';
import '../../../core/navigation/route_names.dart';

class ServiceCatalogScreen extends StatefulWidget {
  final String serviceType;

  /// يُمرَّر للـ API كـ `subtype` (مثل رياضة الأكاديمية).
  final String? subtype;

  /// عنوان الشريط العلوي؛ إن كان null يُستنتج من [serviceType].
  final String? catalogTitle;

  const ServiceCatalogScreen({
    super.key,
    required this.serviceType,
    this.subtype,
    this.catalogTitle,
  });

  @override
  State<ServiceCatalogScreen> createState() => _ServiceCatalogScreenState();
}

class _ServiceCatalogScreenState extends State<ServiceCatalogScreen> {
  final _searchController = TextEditingController();
  final _scrollController = ScrollController();

  bool _isLoading = true;
  bool _isLoadingMore = false;
  String? _error;

  int _page = 1;
  final int _limit = 10;
  int _totalPages = 1;
  final List<Map<String, dynamic>> _items = [];

  /// فلتر `subtype` للاستشارات (GET `/api/consultations?subtype=…`).
  String? _consultationSubtypeFilter;

  bool get _canLoadMore => !_isLoadingMore && _page < _totalPages;

  @override
  void initState() {
    super.initState();
    _consultationSubtypeFilter = widget.subtype;
    _load(reset: true);
    _scrollController.addListener(() {
      final pos = _scrollController.position;
      if (pos.pixels >= pos.maxScrollExtent - 240) {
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

  String _titleForType(bool isAr) {
    if (widget.catalogTitle != null && widget.catalogTitle!.trim().isNotEmpty) {
      return widget.catalogTitle!.trim();
    }
    switch (widget.serviceType) {
      case 'tournaments':
        return isAr ? 'البطولات' : 'Tournaments';
      case 'academies':
        return isAr ? 'الأكاديميات' : 'Academies';
      case 'camps':
        return isAr ? 'المعسكرات' : 'Camps';
      case 'consultations':
        return isAr ? 'الاستشارات' : 'Consultations';
      case 'remote-courses':
        return isAr ? 'كورسات عن بُعد' : 'Remote courses';
      default:
        return widget.serviceType;
    }
  }

  Future<void> _load({required bool reset}) async {
    if (reset) {
      setState(() {
        _isLoading = true;
        _error = null;
        _page = 1;
        _totalPages = 1;
        _items.clear();
      });
    }

    try {
      final res = await StudentServicesService.instance.getCatalog(
        serviceType: widget.serviceType,
        page: _page,
        limit: _limit,
        search: _searchController.text,
        subtype: widget.serviceType == 'consultations'
            ? _consultationSubtypeFilter
            : widget.subtype,
      );

      final data = (res['data'] as Map?)?.cast<String, dynamic>() ?? {};
      final list = (data['data'] as List?) ?? const [];
      final totalPages = (data['totalPages'] as int?) ?? 1;

      setState(() {
        _totalPages = totalPages;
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

  String _itemTitle(Map<String, dynamic> item, bool isAr) {
    return (item['title'] ??
            item['name'] ??
            item['nameAr'] ??
            item['name_en'] ??
            item['nameEn'] ??
            item['id'] ??
            '')
        .toString();
  }

  String _itemSubtitle(Map<String, dynamic> item, bool isAr) {
    final price = item['price'] ?? item['totalPrice'] ?? item['amount'];
    final currency = item['currency'] ?? 'EGP';
    final desc = item['description'] ?? item['shortDescription'];
    if (price != null) {
      return isAr ? 'السعر: $price $currency' : 'Price: $price $currency';
    }
    if (desc != null) return desc.toString();
    return isAr ? 'اضغط لعرض التفاصيل' : 'Tap to view details';
  }

  @override
  Widget build(BuildContext context) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final title = _titleForType(isAr);

    return Scaffold(
      backgroundColor: AppColors.beige,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              child: Column(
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
                          child: const Icon(Icons.arrow_back_ios_new_rounded,
                              size: 18, color: AppColors.purple),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          title,
                          style: GoogleFonts.cairo(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: AppColors.foreground,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Container(
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(16),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withOpacity(0.04),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                    ),
                    child: TextField(
                      controller: _searchController,
                      textInputAction: TextInputAction.search,
                      onSubmitted: (_) => _load(reset: true),
                      decoration: InputDecoration(
                        hintText: isAr ? 'بحث...' : 'Search...',
                        prefixIcon: const Icon(Icons.search_rounded,
                            color: AppColors.purple),
                        suffixIcon: IconButton(
                          onPressed: () {
                            _searchController.clear();
                            _load(reset: true);
                          },
                          icon: const Icon(Icons.close_rounded,
                              color: AppColors.mutedForeground),
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide.none,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  if (widget.serviceType == 'consultations') ...[
                    _ConsultationSubtypeChips(
                      selectedSlug: _consultationSubtypeFilter,
                      onSelected: (slug) {
                        setState(() => _consultationSubtypeFilter = slug);
                        _load(reset: true);
                      },
                    ),
                    const SizedBox(height: 12),
                  ],
                  Expanded(
                    child: RefreshIndicator(
                      onRefresh: () async => _load(reset: true),
                      child: _isLoading
                          ? const Center(child: CircularProgressIndicator())
                          : _error != null
                              ? ListView(
                                  children: [
                                    const SizedBox(height: 40),
                                    Center(
                                      child: Text(
                                        _error!,
                                        textAlign: TextAlign.center,
                                        style: GoogleFonts.cairo(
                                          color: Colors.red,
                                          fontWeight: FontWeight.w600,
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    Center(
                                      child: TextButton(
                                        onPressed: () => _load(reset: true),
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
                                )
                              : ListView.separated(
                                  controller: _scrollController,
                                  physics: const BouncingScrollPhysics(),
                                  itemCount:
                                      _items.length + (_canLoadMore ? 1 : 0),
                                  separatorBuilder: (_, __) =>
                                      const SizedBox(height: 12),
                                  itemBuilder: (context, index) {
                                    if (index >= _items.length) {
                                      return const Padding(
                                        padding:
                                            EdgeInsets.symmetric(vertical: 16),
                                        child: Center(
                                          child: CircularProgressIndicator(),
                                        ),
                                      );
                                    }
                                    final item = _items[index];
                                    final img = item['image']?.toString();
                                    final imageUrl =
                                        (img != null && img.isNotEmpty)
                                            ? ApiEndpoints.getImageUrl(img)
                                            : null;
                                    final sub = item['subtype']?.toString();
                                    final categoryBadge =
                                        widget.serviceType == 'consultations' &&
                                                sub != null &&
                                                sub.isNotEmpty
                                            ? ConsultationCategories.labelFor(
                                                sub, isAr)
                                            : null;
                                    return _CatalogCard(
                                      title: _itemTitle(item, isAr),
                                      subtitle: _itemSubtitle(item, isAr),
                                      categoryBadge: categoryBadge,
                                      imageUrl: imageUrl,
                                      onTap: () => context.push(
                                        RouteNames.serviceDetails,
                                        extra: {
                                          'serviceType': widget.serviceType,
                                          'id': item['id']?.toString() ?? '',
                                          'item': item,
                                        },
                                      ),
                                    );
                                  },
                                ),
                    ),
                  ),
                ],
              ),
            ),
          ),
    );
  }
}

/// شريط تصنيفات الاستشارات الخمسة + «الكل».
class _ConsultationSubtypeChips extends StatelessWidget {
  final String? selectedSlug;
  final void Function(String? slug) onSelected;

  const _ConsultationSubtypeChips({
    required this.selectedSlug,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    return SizedBox(
      height: 40,
      child: ListView(
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        children: [
          Padding(
            padding: EdgeInsetsDirectional.only(
                end: isAr ? 0 : 8, start: isAr ? 8 : 0),
            child: FilterChip(
              label: Text(
                isAr ? 'الكل' : 'All',
                style: GoogleFonts.cairo(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
              selected: selectedSlug == null || selectedSlug!.isEmpty,
              onSelected: (_) => onSelected(null),
              selectedColor: AppColors.purple.withOpacity(0.18),
              checkmarkColor: AppColors.purple,
            ),
          ),
          ...ConsultationCategories.orderedSlugs.map((slug) {
            final label = ConsultationCategories.labelFor(slug, isAr);
            final selected = selectedSlug == slug;
            return Padding(
              padding: const EdgeInsetsDirectional.only(end: 8),
              child: FilterChip(
                label: Text(
                  label,
                  style: GoogleFonts.cairo(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                selected: selected,
                onSelected: (_) => onSelected(slug),
                selectedColor: AppColors.purple.withOpacity(0.18),
                checkmarkColor: AppColors.purple,
              ),
            );
          }),
        ],
      ),
    );
  }
}

class _CatalogCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final String? categoryBadge;
  final String? imageUrl;
  final VoidCallback onTap;

  const _CatalogCard({
    required this.title,
    required this.subtitle,
    this.categoryBadge,
    this.imageUrl,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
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
        child: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: AppColors.lavenderLight,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: imageUrl != null && imageUrl!.isNotEmpty
                    ? Image.network(
                        imageUrl!,
                        fit: BoxFit.cover,
                        errorBuilder: (_, __, ___) => const Icon(
                          Icons.local_activity_rounded,
                          color: AppColors.primary,
                          size: 26,
                        ),
                      )
                    : const Icon(Icons.local_activity_rounded,
                        color: AppColors.primary, size: 26),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.cairo(
                      fontSize: 15,
                      fontWeight: FontWeight.bold,
                      color: AppColors.foreground,
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: GoogleFonts.cairo(
                      fontSize: 12,
                      color: AppColors.mutedForeground,
                    ),
                  ),
                  if (categoryBadge != null && categoryBadge!.isNotEmpty) ...[
                    const SizedBox(height: 6),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.lavenderLight,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        categoryBadge!,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: GoogleFonts.cairo(
                          fontSize: 10,
                          fontWeight: FontWeight.w600,
                          color: AppColors.purple,
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 10),
            const Icon(Icons.arrow_forward_ios_rounded,
                size: 16, color: AppColors.mutedForeground),
          ],
        ),
      ),
    );
  }
}
