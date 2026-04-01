import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../core/api/api_endpoints.dart';
import '../../../core/design/app_colors.dart';
import '../../../core/navigation/route_names.dart';
import '../../../services/comics_service.dart';
import '../../../services/token_storage_service.dart';
import '../../../utils/payment_flow.dart';

class MyComicPurchasesScreen extends StatefulWidget {
  const MyComicPurchasesScreen({super.key});

  @override
  State<MyComicPurchasesScreen> createState() => _MyComicPurchasesScreenState();
}

class _MyComicPurchasesScreenState extends State<MyComicPurchasesScreen> {
  bool _loading = true;
  String? _error;
  final List<Map<String, dynamic>> _items = [];
  final Set<String> _readLoadingIds = {};

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final data = await ComicsService.instance.getMyPurchases(page: 1, limit: 30);
      final raw = data['data'];
      final list = raw is List ? raw : <dynamic>[];
      setState(() {
        _items.clear();
        _items.addAll(list.map((e) => (e as Map).cast<String, dynamic>()));
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
  }

  Future<void> _openRead(String comicId, bool isAr) async {
    final token = await TokenStorageService.instance.getAccessToken();
    if (token == null || token.isEmpty) {
      if (!mounted) return;
      context.push(RouteNames.login);
      return;
    }
    if (_readLoadingIds.contains(comicId)) return;
    setState(() => _readLoadingIds.add(comicId));
    try {
      final data = await ComicsService.instance.readComic(comicId);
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
      if (mounted) {
        setState(() => _readLoadingIds.remove(comicId));
      }
    }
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
                          isAr ? 'مشتريات القصص المصورة' : 'My comic purchases',
                          style: GoogleFonts.cairo(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                      IconButton(
                        onPressed: _load,
                        icon: const Icon(Icons.refresh_rounded),
                        color: AppColors.purple,
                      ),
                    ],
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
                                    isAr ? 'لا مشتريات بعد.' : 'No purchases yet.',
                                    style: GoogleFonts.cairo(),
                                  ),
                                )
                              : RefreshIndicator(
                                  onRefresh: _load,
                                  child: ListView.separated(
                                    padding: const EdgeInsets.fromLTRB(
                                        20, 0, 20, 24),
                                    itemCount: _items.length,
                                    separatorBuilder: (_, __) =>
                                        const SizedBox(height: 12),
                                    itemBuilder: (context, i) {
                                      final row = _items[i];
                                      final comic = (row['comic']
                                              as Map?)
                                          ?.cast<String, dynamic>() ??
                                          {};
                                      final title =
                                          '${comic['seriesTitle'] ?? ''} — ${comic['issueTitle'] ?? ''}';
                                      final cover = ApiEndpoints.getImageUrl(
                                        comic['coverImage']?.toString(),
                                      );
                                      final status =
                                          row['status']?.toString() ?? '';
                                      final paid = isPurchaseRowPaid(status);
                                      final fmt =
                                          comic['format']?.toString() ?? '';
                                      final canDigitalRead =
                                          paid && fmt.toLowerCase() != 'print';
                                      final cid =
                                          comic['id']?.toString() ?? '';
                                      final reading =
                                          _readLoadingIds.contains(cid);
                                      return Material(
                                        color: Colors.transparent,
                                        child: InkWell(
                                          borderRadius:
                                              BorderRadius.circular(16),
                                          onTap: () {
                                            final id =
                                                comic['id']?.toString() ?? '';
                                            if (id.isEmpty) return;
                                            context.push(
                                              RouteNames.comicDetail,
                                              extra: {
                                                'id': id,
                                                'item': comic,
                                              },
                                            );
                                          },
                                          child: Ink(
                                            decoration: BoxDecoration(
                                              color: Colors.white,
                                              borderRadius:
                                                  BorderRadius.circular(16),
                                              boxShadow: [
                                                BoxShadow(
                                                  color: Colors.black
                                                      .withOpacity(0.05),
                                                  blurRadius: 10,
                                                  offset: const Offset(0, 2),
                                                ),
                                              ],
                                            ),
                                            padding: const EdgeInsets.all(12),
                                            child: Row(
                                              children: [
                                                ClipRRect(
                                                  borderRadius:
                                                      BorderRadius.circular(12),
                                                  child: SizedBox(
                                                    width: 56,
                                                    height: 72,
                                                    child: cover.isEmpty
                                                        ? Container(
                                                            color: AppColors
                                                                .purple
                                                                .withOpacity(
                                                                    0.1),
                                                          )
                                                        : Image.network(
                                                            cover,
                                                            fit: BoxFit.cover,
                                                          ),
                                                  ),
                                                ),
                                                const SizedBox(width: 12),
                                                Expanded(
                                                  child: Column(
                                                    crossAxisAlignment:
                                                        CrossAxisAlignment
                                                            .start,
                                                    children: [
                                                      Text(
                                                        title.trim(),
                                                        maxLines: 2,
                                                        overflow: TextOverflow
                                                            .ellipsis,
                                                        style:
                                                            GoogleFonts.cairo(
                                                          fontWeight:
                                                              FontWeight.w600,
                                                        ),
                                                      ),
                                                      if (status.isNotEmpty)
                                                        Text(
                                                          status,
                                                          style: GoogleFonts
                                                              .cairo(
                                                            fontSize: 12,
                                                            color: AppColors
                                                                .mutedForeground,
                                                          ),
                                                        ),
                                                    ],
                                                  ),
                                                ),
                                                Row(
                                                  mainAxisSize: MainAxisSize.min,
                                                  children: [
                                                    if (canDigitalRead)
                                                      IconButton(
                                                        tooltip: isAr
                                                            ? 'قراءة رقمية'
                                                            : 'Read digital',
                                                        onPressed: reading
                                                            ? null
                                                            : () => _openRead(
                                                                  cid,
                                                                  isAr,
                                                                ),
                                                        icon: reading
                                                            ? const SizedBox(
                                                                width: 22,
                                                                height: 22,
                                                                child:
                                                                    CircularProgressIndicator(
                                                                  strokeWidth:
                                                                      2,
                                                                ),
                                                              )
                                                            : const Icon(
                                                                Icons
                                                                    .menu_book_rounded,
                                                                color: AppColors
                                                                    .purple,
                                                              ),
                                                      ),
                                                    const Icon(
                                                      Icons
                                                          .chevron_left_rounded,
                                                      color: AppColors.purple,
                                                    ),
                                                  ],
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
              ],
            ),
      ),
    );
  }
}
