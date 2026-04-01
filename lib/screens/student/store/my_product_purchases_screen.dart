import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';

import '../../../core/api/api_endpoints.dart';
import '../../../core/design/app_colors.dart';
import '../../../services/store_service.dart';

class MyProductPurchasesScreen extends StatefulWidget {
  const MyProductPurchasesScreen({super.key});

  @override
  State<MyProductPurchasesScreen> createState() =>
      _MyProductPurchasesScreenState();
}

class _MyProductPurchasesScreenState extends State<MyProductPurchasesScreen> {
  final _scrollController = ScrollController();

  bool _loading = true;
  bool _loadingMore = false;
  String? _error;

  int _page = 1;
  final int _limit = 10;
  int _totalPages = 1;
  final List<Map<String, dynamic>> _items = [];

  bool get _canLoadMore => !_loadingMore && _page < _totalPages;

  @override
  void initState() {
    super.initState();
    _load(reset: true);
    _scrollController.addListener(() {
      final pos = _scrollController.position;
      if (pos.pixels >= pos.maxScrollExtent - 240) {
        _loadMore();
      }
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  Future<void> _load({required bool reset}) async {
    if (reset) {
      setState(() {
        _loading = true;
        _error = null;
        _page = 1;
        _totalPages = 1;
        _items.clear();
      });
    }

    try {
      final data = await StoreService.instance.getMyPurchases(
        page: _page,
        limit: _limit,
      );
      final list = (data['data'] as List?) ?? const [];
      final totalPages = (data['totalPages'] as int?) ?? 1;

      setState(() {
        _totalPages = totalPages;
        _items.addAll(list.map((e) => (e as Map).cast<String, dynamic>()));
        _loading = false;
        _loadingMore = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _loading = false;
        _loadingMore = false;
      });
    }
  }

  Future<void> _loadMore() async {
    if (!_canLoadMore) return;
    setState(() {
      _loadingMore = true;
      _page += 1;
    });
    await _load(reset: false);
  }

  String _formatDate(String? iso, bool isAr) {
    if (iso == null || iso.isEmpty) return '';
    try {
      final dt = DateTime.parse(iso).toLocal();
      return DateFormat(isAr ? 'yyyy/MM/dd HH:mm' : 'yyyy-MM-dd HH:mm')
          .format(dt);
    } catch (_) {
      return iso;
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
                          child: const Icon(Icons.arrow_back_ios_new_rounded,
                              size: 18, color: AppColors.purple),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        isAr ? 'مشترياتي' : 'My purchases',
                        style: GoogleFonts.cairo(
                          fontSize: 20,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Expanded(
                    child: RefreshIndicator(
                      onRefresh: () async => _load(reset: true),
                      child: _loading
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
                              : _items.isEmpty
                                  ? ListView(
                                      children: [
                                        const SizedBox(height: 80),
                                        Center(
                                          child: Text(
                                            isAr
                                                ? 'لا توجد مشتريات بعد.'
                                                : 'No purchases yet.',
                                            style: GoogleFonts.cairo(
                                              color: AppColors.mutedForeground,
                                            ),
                                          ),
                                        ),
                                      ],
                                    )
                                  : ListView.separated(
                                      controller: _scrollController,
                                      physics: const BouncingScrollPhysics(),
                                      itemCount: _items.length +
                                          (_canLoadMore ? 1 : 0),
                                      separatorBuilder: (_, __) =>
                                          const SizedBox(height: 12),
                                      itemBuilder: (context, index) {
                                        if (index >= _items.length) {
                                          return const Padding(
                                            padding: EdgeInsets.symmetric(
                                                vertical: 16),
                                            child: Center(
                                              child:
                                                  CircularProgressIndicator(),
                                            ),
                                          );
                                        }
                                        final row = _items[index];
                                        final product = (row['product'] as Map?)
                                                ?.cast<String, dynamic>() ??
                                            {};
                                        final title =
                                            (product['title'] ?? '').toString();
                                        final img = ApiEndpoints.getImageUrl(
                                            product['image']?.toString());
                                        final status =
                                            (row['status'] ?? '').toString();
                                        final totalPaid = row['totalPaid'];
                                        final unitPrice = row['unitPrice'];
                                        final qty = row['quantity'];
                                        final created =
                                            row['createdAt']?.toString();

                                        return Container(
                                          padding: const EdgeInsets.all(12),
                                          decoration: BoxDecoration(
                                            color: Colors.white,
                                            borderRadius:
                                                BorderRadius.circular(18),
                                            boxShadow: [
                                              BoxShadow(
                                                color: Colors.black
                                                    .withOpacity(0.04),
                                                blurRadius: 10,
                                                offset: const Offset(0, 4),
                                              ),
                                            ],
                                          ),
                                          child: Row(
                                            crossAxisAlignment:
                                                CrossAxisAlignment.start,
                                            children: [
                                              ClipRRect(
                                                borderRadius:
                                                    BorderRadius.circular(12),
                                                child: img.isNotEmpty
                                                    ? Image.network(
                                                        img,
                                                        width: 64,
                                                        height: 64,
                                                        fit: BoxFit.cover,
                                                        errorBuilder:
                                                            (_, __, ___) =>
                                                                Container(
                                                          width: 64,
                                                          height: 64,
                                                          color: AppColors
                                                              .lavenderLight,
                                                          child: const Icon(
                                                              Icons
                                                                  .shopping_bag_rounded,
                                                              color: AppColors
                                                                  .purple),
                                                        ),
                                                      )
                                                    : Container(
                                                        width: 64,
                                                        height: 64,
                                                        color: AppColors
                                                            .lavenderLight,
                                                        child: const Icon(
                                                            Icons
                                                                .shopping_bag_rounded,
                                                            color: AppColors
                                                                .purple),
                                                      ),
                                              ),
                                              const SizedBox(width: 12),
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    Text(
                                                      title.isEmpty
                                                          ? '—'
                                                          : title,
                                                      style: GoogleFonts.cairo(
                                                        fontWeight:
                                                            FontWeight.bold,
                                                        fontSize: 15,
                                                      ),
                                                    ),
                                                    const SizedBox(height: 4),
                                                    Text(
                                                      '${isAr ? 'الحالة' : 'Status'}: $status',
                                                      style: GoogleFonts.cairo(
                                                        fontSize: 12,
                                                        color: AppColors
                                                            .mutedForeground,
                                                      ),
                                                    ),
                                                    if (qty != null)
                                                      Text(
                                                        '${isAr ? 'الكمية' : 'Qty'}: $qty',
                                                        style:
                                                            GoogleFonts.cairo(
                                                          fontSize: 12,
                                                          color: AppColors
                                                              .mutedForeground,
                                                        ),
                                                      ),
                                                    if (unitPrice != null)
                                                      Text(
                                                        '${isAr ? 'سعر الوحدة' : 'Unit price'}: $unitPrice EGP',
                                                        style:
                                                            GoogleFonts.cairo(
                                                          fontSize: 12,
                                                          color: AppColors
                                                              .mutedForeground,
                                                        ),
                                                      ),
                                                    if (totalPaid != null)
                                                      Text(
                                                        '${isAr ? 'الإجمالي' : 'Total'}: $totalPaid EGP',
                                                        style:
                                                            GoogleFonts.cairo(
                                                          fontSize: 13,
                                                          fontWeight:
                                                              FontWeight.w600,
                                                          color:
                                                              AppColors.purple,
                                                        ),
                                                      ),
                                                    if (created != null)
                                                      Text(
                                                        _formatDate(
                                                            created, isAr),
                                                        style:
                                                            GoogleFonts.cairo(
                                                          fontSize: 11,
                                                          color: AppColors
                                                              .mutedForeground,
                                                        ),
                                                      ),
                                                  ],
                                                ),
                                              ),
                                            ],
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
