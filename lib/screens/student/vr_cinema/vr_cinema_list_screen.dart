import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/api/api_endpoints.dart';
import '../../../core/design/app_colors.dart';
import '../../../core/navigation/route_names.dart';
import '../../../services/vr_cinema_service.dart';

/// Lists VR experiences and/or a flat list of documentary clips from `metadata.documentaries`.
class VrCinemaListScreen extends StatefulWidget {
  /// When true, shows one row per documentary (grouped by experience).
  final bool documentariesOnly;

  /// After first successful load, opens detail for the first experience (for "تفاصيل التجربة" shortcut).
  final bool openFirstDetail;

  const VrCinemaListScreen({
    super.key,
    this.documentariesOnly = false,
    this.openFirstDetail = false,
  });

  @override
  State<VrCinemaListScreen> createState() => _VrCinemaListScreenState();
}

class _VrCinemaListScreenState extends State<VrCinemaListScreen> {
  bool _loading = true;
  String? _error;
  final List<Map<String, dynamic>> _experiences = [];
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    try {
      final q = _searchController.text.trim();
      final res = await VrCinemaService.instance.list(
        page: 1,
        limit: 30,
        search: q.isEmpty ? null : q,
      );
      final data = (res['data'] as Map?)?.cast<String, dynamic>() ?? {};
      final list = (data['data'] as List?) ?? const [];
      final items =
          list.map((e) => (e as Map).cast<String, dynamic>()).toList();

      setState(() {
        _experiences.clear();
        _experiences.addAll(items);
        _loading = false;
      });

      if (widget.openFirstDetail && items.isNotEmpty && mounted) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;
          final id = items.first['id']?.toString() ?? '';
          if (id.isEmpty) return;
          context.push(
            RouteNames.vrCinemaDetail,
            extra: {'id': id, 'item': items.first},
          );
        });
      }
    } catch (e) {
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
  }

  List<Map<String, dynamic>> _flattenDocs() {
    final out = <Map<String, dynamic>>[];
    for (final exp in _experiences) {
      final meta = (exp['metadata'] as Map?)?.cast<String, dynamic>() ?? {};
      final docs = (meta['documentaries'] as List?) ?? const [];
      var i = 0;
      for (final d in docs) {
        if (d is! Map) continue;
        final m = d.cast<String, dynamic>();
        out.add({
          ...m,
          '_experienceId': exp['id'],
          '_experienceTitle': exp['title'],
          '_idx': i++,
        });
      }
    }
    return out;
  }

  @override
  Widget build(BuildContext context) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final flat = _flattenDocs();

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
                          widget.documentariesOnly
                              ? (isAr
                                  ? 'الأفلام الوثائقية — سينما الساموراي'
                                  : 'Documentaries — Samurai Cinema')
                              : (isAr
                                  ? 'سينما الساموراي (VR)'
                                  : 'Samurai Cinema (VR)'),
                          style: GoogleFonts.cairo(
                            fontSize: 17,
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
                if (!widget.documentariesOnly)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                    child: TextField(
                      controller: _searchController,
                      textInputAction: TextInputAction.search,
                      onSubmitted: (_) => _load(),
                      decoration: InputDecoration(
                        hintText: isAr ? 'بحث في التجارب…' : 'Search experiences…',
                        prefixIcon: const Icon(Icons.search_rounded,
                            color: AppColors.purple),
                        suffixIcon: _searchController.text.isNotEmpty
                            ? IconButton(
                                icon: const Icon(Icons.clear_rounded),
                                onPressed: () {
                                  _searchController.clear();
                                  _load();
                                },
                              )
                            : null,
                        filled: true,
                        fillColor: Colors.white,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(16),
                          borderSide: BorderSide.none,
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 12),
                      ),
                      onChanged: (_) => setState(() {}),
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
                          : widget.documentariesOnly
                              ? (flat.isEmpty
                                  ? Center(
                                      child: Text(
                                        isAr
                                            ? 'لا وثائقيات مضافة بعد.'
                                            : 'No documentaries yet.',
                                        style: GoogleFonts.cairo(),
                                      ),
                                    )
                                  : RefreshIndicator(
                                      onRefresh: _load,
                                      child: ListView.separated(
                                        padding: const EdgeInsets.fromLTRB(
                                            20, 0, 20, 24),
                                        itemCount: flat.length,
                                        separatorBuilder: (_, __) =>
                                            const SizedBox(height: 12),
                                        itemBuilder: (context, i) {
                                          final d = flat[i];
                                          final title =
                                              d['title']?.toString() ??
                                                  (isAr ? 'بدون عنوان' : 'Untitled');
                                          final minutes =
                                              d['durationMinutes'];
                                          final poster = ApiEndpoints.getImageUrl(
                                            d['posterUrl']?.toString(),
                                          );
                                          final expTitle =
                                              d['_experienceTitle']
                                                      ?.toString() ??
                                                  '';
                                          final expId =
                                              d['_experienceId']?.toString() ??
                                                  '';
                                          return Material(
                                            color: Colors.transparent,
                                            child: InkWell(
                                              borderRadius:
                                                  BorderRadius.circular(16),
                                              onTap: expId.isEmpty
                                                  ? null
                                                  : () => context.push(
                                                        RouteNames
                                                            .vrCinemaDetail,
                                                        extra: {
                                                          'id': expId,
                                                        },
                                                      ),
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
                                                      offset:
                                                          const Offset(0, 2),
                                                    ),
                                                  ],
                                                ),
                                                padding:
                                                    const EdgeInsets.all(12),
                                                child: Row(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    ClipRRect(
                                                      borderRadius:
                                                          BorderRadius.circular(
                                                              12),
                                                      child: SizedBox(
                                                        width: 96,
                                                        height: 64,
                                                        child: poster.isEmpty
                                                            ? Container(
                                                                color: AppColors
                                                                    .purple
                                                                    .withOpacity(
                                                                        0.12),
                                                                child: const Icon(
                                                                    Icons
                                                                        .movie_outlined,
                                                                    color: AppColors
                                                                        .purple),
                                                              )
                                                            : Image.network(
                                                                poster,
                                                                fit: BoxFit
                                                                    .cover,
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
                                                            title,
                                                            style: GoogleFonts
                                                                .cairo(
                                                              fontWeight:
                                                                  FontWeight
                                                                      .w700,
                                                            ),
                                                          ),
                                                          if (expTitle
                                                              .isNotEmpty)
                                                            Text(
                                                              expTitle,
                                                              style:
                                                                  GoogleFonts
                                                                      .cairo(
                                                                fontSize: 12,
                                                                color: AppColors
                                                                    .mutedForeground,
                                                              ),
                                                            ),
                                                          if (minutes != null)
                                                            Text(
                                                              '${isAr ? 'المدة' : 'Duration'}: $minutes ${isAr ? 'دقيقة' : 'min'}',
                                                              style:
                                                                  GoogleFonts
                                                                      .cairo(
                                                                fontSize: 12,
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
                                    ))
                              : (_experiences.isEmpty
                                  ? Center(
                                      child: Text(
                                        isAr
                                            ? 'لا تجارب منشورة بعد.'
                                            : 'No experiences yet.',
                                        style: GoogleFonts.cairo(),
                                      ),
                                    )
                                  : RefreshIndicator(
                                      onRefresh: _load,
                                      child: ListView.separated(
                                        padding: const EdgeInsets.fromLTRB(
                                            20, 0, 20, 24),
                                        itemCount: _experiences.length,
                                        separatorBuilder: (_, __) =>
                                            const SizedBox(height: 12),
                                        itemBuilder: (context, i) {
                                          final exp = _experiences[i];
                                          final id =
                                              exp['id']?.toString() ?? '';
                                          final title = exp['title']
                                                  ?.toString() ??
                                              (isAr ? 'تجربة' : 'Experience');
                                          final price = exp['price'];
                                          final meta = (exp['metadata'] as Map?)
                                                  ?.cast<String, dynamic>() ??
                                              {};
                                          final docCount =
                                              (meta['documentaries'] as List?)
                                                      ?.length ??
                                                  0;
                                          return Material(
                                            color: Colors.transparent,
                                            child: InkWell(
                                              borderRadius:
                                                  BorderRadius.circular(16),
                                              onTap: () => context.push(
                                                RouteNames.vrCinemaDetail,
                                                extra: {
                                                  'id': id,
                                                  'item': exp,
                                                },
                                              ),
                                              child: Ink(
                                                decoration: BoxDecoration(
                                                  gradient: LinearGradient(
                                                    colors: [
                                                      Colors.white,
                                                      AppColors.purple
                                                          .withOpacity(0.04),
                                                    ],
                                                  ),
                                                  borderRadius:
                                                      BorderRadius.circular(16),
                                                  border: Border.all(
                                                    color: AppColors.purple
                                                        .withOpacity(0.15),
                                                  ),
                                                ),
                                                padding:
                                                    const EdgeInsets.all(16),
                                                child: Row(
                                                  children: [
                                                    const Icon(
                                                      Icons
                                                          .video_camera_front_rounded,
                                                      color: AppColors.purple,
                                                      size: 36,
                                                    ),
                                                    const SizedBox(width: 14),
                                                    Expanded(
                                                      child: Column(
                                                        crossAxisAlignment:
                                                            CrossAxisAlignment
                                                                .start,
                                                        children: [
                                                          Text(
                                                            title,
                                                            style: GoogleFonts
                                                                .cairo(
                                                              fontWeight:
                                                                  FontWeight
                                                                      .bold,
                                                              fontSize: 16,
                                                            ),
                                                          ),
                                                          if (price != null)
                                                            Text(
                                                              '${isAr ? 'السعر' : 'Price'}: $price',
                                                              style:
                                                                  GoogleFonts
                                                                      .cairo(
                                                                fontSize: 13,
                                                              ),
                                                            ),
                                                          if (docCount > 0)
                                                            Padding(
                                                              padding:
                                                                  const EdgeInsets
                                                                      .only(
                                                                      top: 4),
                                                              child: Text(
                                                                '$docCount ${isAr ? 'وثائقي' : 'documentaries'}',
                                                                style:
                                                                    GoogleFonts
                                                                        .cairo(
                                                                  fontSize: 12,
                                                                  color: const Color(
                                                                      0xFF0EA5E9),
                                                                  fontWeight:
                                                                      FontWeight
                                                                          .w600,
                                                                ),
                                                              ),
                                                            ),
                                                        ],
                                                      ),
                                                    ),
                                                    const Icon(
                                                      Icons.chevron_left_rounded,
                                                      color: AppColors.purple,
                                                    ),
                                                  ],
                                                ),
                                              ),
                                            ),
                                          );
                                        },
                                      ),
                                    )),
                ),
              ],
            ),
      ),
    );
  }
}
