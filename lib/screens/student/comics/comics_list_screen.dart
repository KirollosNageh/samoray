import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/api/api_endpoints.dart';
import '../../../core/constants/entertainment_constants.dart';
import '../../../core/design/app_colors.dart';
import '../../../core/navigation/route_names.dart';
import '../../../services/comics_service.dart';

/// Lists comic issues; filter via [seriesTitle] / [search] / [initialFormat] (API query params).
class ComicsListScreen extends StatefulWidget {
  final String? seriesTitle;
  final String? search;
  /// `digital` | `print` | `both` — matches `GET /api/comics?format=…`
  final String? initialFormat;

  const ComicsListScreen({
    super.key,
    this.seriesTitle,
    this.search,
    this.initialFormat,
  });

  @override
  State<ComicsListScreen> createState() => _ComicsListScreenState();
}

class _ComicsListScreenState extends State<ComicsListScreen> {
  static const int _pageSize = 20;

  bool _loading = true;
  bool _loadingMore = false;
  String? _error;
  final List<Map<String, dynamic>> _items = [];
  late final TextEditingController _searchController;
  String? _formatFilter;
  int _page = 1;
  bool _hasMore = true;

  @override
  void initState() {
    super.initState();
    _searchController = TextEditingController(text: widget.search ?? '');
    final f = widget.initialFormat?.trim().toLowerCase();
    if (f == 'digital' || f == 'print' || f == 'both') {
      _formatFilter = f;
    }
    _load(refresh: true);
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load({bool refresh = false}) async {
    if (refresh) {
      setState(() {
        _loading = true;
        _error = null;
        _page = 1;
        _hasMore = true;
      });
    }
    try {
      final q = _searchController.text.trim();
      final data = await ComicsService.instance.getComics(
        page: _page,
        limit: _pageSize,
        search: q.isEmpty ? null : q,
        seriesTitle: widget.seriesTitle ?? kMrRickySeriesTitle,
        format: _formatFilter,
      );
      final raw = data['data'];
      final list = raw is List ? raw : <dynamic>[];
      final mapped =
          list.map((e) => (e as Map).cast<String, dynamic>()).toList();
      setState(() {
        if (refresh) {
          _items.clear();
        }
        _items.addAll(mapped);
        _hasMore = mapped.length >= _pageSize;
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
    if (_loadingMore || !_hasMore || _loading) return;
    setState(() => _loadingMore = true);
    _page += 1;
    try {
      final q = _searchController.text.trim();
      final data = await ComicsService.instance.getComics(
        page: _page,
        limit: _pageSize,
        search: q.isEmpty ? null : q,
        seriesTitle: widget.seriesTitle ?? kMrRickySeriesTitle,
        format: _formatFilter,
      );
      final raw = data['data'];
      final list = raw is List ? raw : <dynamic>[];
      final mapped =
          list.map((e) => (e as Map).cast<String, dynamic>()).toList();
      setState(() {
        _items.addAll(mapped);
        _hasMore = mapped.length >= _pageSize;
        _loadingMore = false;
      });
    } catch (e) {
      setState(() {
        _page -= 1;
        _loadingMore = false;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              e.toString().replaceFirst('Exception: ', ''),
              style: GoogleFonts.cairo(),
            ),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  void _applyFormatFilter(String? format) {
    setState(() => _formatFilter = format);
    _load(refresh: true);
  }

  String _title(bool isAr) {
    if (widget.search != null && widget.search!.trim().isNotEmpty) {
      return isAr ? 'مغامرات ريكي' : 'Ricky adventures';
    }
    return isAr ? 'أعداد ريكي الشهريّة' : 'Monthly Ricky issues';
  }

  @override
  Widget build(BuildContext context) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';

    return Scaffold(
      backgroundColor: AppColors.beige,
      body: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 8, 20, 8),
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
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      _title(isAr),
                      style: GoogleFonts.cairo(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
              child: TextField(
                controller: _searchController,
                textInputAction: TextInputAction.search,
                onSubmitted: (_) => _load(refresh: true),
                decoration: InputDecoration(
                  hintText: isAr
                      ? 'بحث في السلسلة أو عنوان العدد…'
                      : 'Search series or issue…',
                  hintStyle: GoogleFonts.cairo(fontSize: 14),
                  prefixIcon: const Icon(Icons.search_rounded,
                      color: AppColors.purple, size: 22),
                  suffixIcon: IconButton(
                    tooltip: isAr ? 'تصفية' : 'Search',
                    onPressed: () => _load(refresh: true),
                    icon: const Icon(Icons.arrow_forward_rounded,
                        color: AppColors.purple),
                  ),
                  filled: true,
                  fillColor: Colors.white,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(
                        color: AppColors.purple.withOpacity(0.2)),
                  ),
                  enabledBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                    borderSide: BorderSide(
                        color: AppColors.purple.withOpacity(0.15)),
                  ),
                  contentPadding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
                ),
                style: GoogleFonts.cairo(fontSize: 15),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 0, 12, 8),
              child: SingleChildScrollView(
                scrollDirection: Axis.horizontal,
                child: Row(
                  children: [
                    FilterChip(
                      label: Text(
                        isAr ? 'الكل' : 'All',
                        style: GoogleFonts.cairo(),
                      ),
                      selected: _formatFilter == null,
                      onSelected: (v) {
                        if (v) _applyFormatFilter(null);
                      },
                      selectedColor: AppColors.purple.withOpacity(0.2),
                      checkmarkColor: AppColors.purple,
                    ),
                    const SizedBox(width: 8),
                    FilterChip(
                      label: Text(
                        isAr ? 'رقمي' : 'Digital',
                        style: GoogleFonts.cairo(),
                      ),
                      selected: _formatFilter == 'digital',
                      onSelected: (v) {
                        if (v) _applyFormatFilter('digital');
                      },
                      selectedColor: AppColors.purple.withOpacity(0.2),
                      checkmarkColor: AppColors.purple,
                    ),
                    const SizedBox(width: 8),
                    FilterChip(
                      label: Text(
                        isAr ? 'ورقي' : 'Print',
                        style: GoogleFonts.cairo(),
                      ),
                      selected: _formatFilter == 'print',
                      onSelected: (v) {
                        if (v) _applyFormatFilter('print');
                      },
                      selectedColor: AppColors.purple.withOpacity(0.2),
                      checkmarkColor: AppColors.purple,
                    ),
                    const SizedBox(width: 8),
                    FilterChip(
                      label: Text(
                        isAr ? 'الاثنان' : 'Both',
                        style: GoogleFonts.cairo(),
                      ),
                      selected: _formatFilter == 'both',
                      onSelected: (v) {
                        if (v) _applyFormatFilter('both');
                      },
                      selectedColor: AppColors.purple.withOpacity(0.2),
                      checkmarkColor: AppColors.purple,
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              child: _loading
                  ? const Center(child: CircularProgressIndicator())
                  : _error != null
                      ? Center(
                          child: Padding(
                            padding: const EdgeInsets.all(24),
                            child: Text(
                              _error!,
                              textAlign: TextAlign.center,
                              style: GoogleFonts.cairo(color: Colors.red),
                            ),
                          ),
                        )
                      : _items.isEmpty
                          ? Center(
                              child: Text(
                                isAr ? 'لا توجد أعداد بعد.' : 'No issues yet.',
                                style: GoogleFonts.cairo(),
                              ),
                            )
                          : Column(
                              children: [
                                Expanded(
                                  child: RefreshIndicator(
                                    onRefresh: () => _load(refresh: true),
                                    child: GridView.builder(
                                      padding: const EdgeInsets.fromLTRB(
                                          20, 0, 20, 8),
                                      gridDelegate:
                                          const SliverGridDelegateWithFixedCrossAxisCount(
                                        crossAxisCount: 2,
                                        mainAxisSpacing: 14,
                                        crossAxisSpacing: 14,
                                        childAspectRatio: 0.72,
                                      ),
                                      itemCount: _items.length,
                                      itemBuilder: (context, i) {
                                        final item = _items[i];
                                        final cover = ApiEndpoints.getImageUrl(
                                          item['coverImage']?.toString(),
                                        );
                                        final issueTitle =
                                            item['issueTitle']?.toString() ??
                                                item['seriesTitle']?.toString() ??
                                                '';
                                        final issueNum = item['issueNumber'];
                                        final fmt =
                                            item['format']?.toString() ?? '';
                                        String? fmtShort;
                                        if (fmt == 'digital') {
                                          fmtShort = isAr ? 'رقمي' : 'Digital';
                                        } else if (fmt == 'print') {
                                          fmtShort = isAr ? 'ورقي' : 'Print';
                                        } else if (fmt == 'both') {
                                          fmtShort = isAr ? 'ورقي+رقمي' : 'Both';
                                        }
                                  return Material(
                                    color: Colors.transparent,
                                    child: InkWell(
                                      borderRadius: BorderRadius.circular(18),
                                      onTap: () => context.push(
                                        RouteNames.comicDetail,
                                        extra: {
                                          'id': item['id']?.toString() ?? '',
                                          'item': item,
                                        },
                                      ),
                                      child: Ink(
                                        decoration: BoxDecoration(
                                          color: Colors.white,
                                          borderRadius:
                                              BorderRadius.circular(18),
                                          boxShadow: [
                                            BoxShadow(
                                              color: Colors.black
                                                  .withOpacity(0.06),
                                              blurRadius: 12,
                                              offset: const Offset(0, 4),
                                            ),
                                          ],
                                        ),
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.stretch,
                                          children: [
                                            Expanded(
                                              child: ClipRRect(
                                                borderRadius:
                                                    const BorderRadius.vertical(
                                                  top: Radius.circular(18),
                                                ),
                                                child: cover.isEmpty
                                                    ? Container(
                                                        color: AppColors.purple
                                                            .withOpacity(0.12),
                                                        child: const Icon(
                                                          Icons
                                                              .auto_stories_rounded,
                                                          size: 48,
                                                          color:
                                                              AppColors.purple,
                                                        ),
                                                      )
                                                    : Image.network(
                                                        cover,
                                                        fit: BoxFit.cover,
                                                        errorBuilder:
                                                            (_, __, ___) =>
                                                                Container(
                                                          color: AppColors
                                                              .purple
                                                              .withOpacity(
                                                                  0.12),
                                                          child: const Icon(Icons
                                                              .broken_image_outlined),
                                                        ),
                                                      ),
                                              ),
                                            ),
                                            Padding(
                                              padding:
                                                  const EdgeInsets.fromLTRB(
                                                      10, 8, 10, 10),
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    issueTitle,
                                                    maxLines: 2,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                    style: GoogleFonts.cairo(
                                                      fontSize: 13,
                                                      fontWeight:
                                                          FontWeight.w600,
                                                    ),
                                                  ),
                                                  if (issueNum != null ||
                                                      fmtShort != null)
                                                    Padding(
                                                      padding:
                                                          const EdgeInsets.only(
                                                              top: 4),
                                                      child: Text(
                                                        [
                                                          if (issueNum != null)
                                                            isAr
                                                                ? 'العدد $issueNum'
                                                                : '#$issueNum',
                                                          if (fmtShort != null)
                                                            fmtShort,
                                                        ].join(' · '),
                                                        maxLines: 1,
                                                        overflow: TextOverflow
                                                            .ellipsis,
                                                        style:
                                                            GoogleFonts.cairo(
                                                          fontSize: 11,
                                                          color: AppColors
                                                              .mutedForeground,
                                                        ),
                                                      ),
                                                    ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ),
                                  );
                                        },
                                      ),
                                    ),
                                  ),
                                if (_hasMore && _items.isNotEmpty)
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 16),
                                    child: _loadingMore
                                        ? const SizedBox(
                                            height: 40,
                                            child: Center(
                                              child: SizedBox(
                                                width: 24,
                                                height: 24,
                                                child:
                                                    CircularProgressIndicator(
                                                  strokeWidth: 2,
                                                ),
                                              ),
                                            ),
                                          )
                                        : TextButton.icon(
                                            onPressed: _loadMore,
                                            icon: const Icon(
                                              Icons.expand_more_rounded,
                                              color: AppColors.purple,
                                            ),
                                            label: Text(
                                              isAr
                                                  ? 'تحميل المزيد'
                                                  : 'Load more',
                                              style: GoogleFonts.cairo(
                                                fontWeight: FontWeight.bold,
                                                color: AppColors.purple,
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
