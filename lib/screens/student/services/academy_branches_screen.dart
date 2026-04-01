import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';

import '../../../core/design/app_colors.dart';
import '../../../services/student_services_service.dart';

/// عناوين وفروع الأكاديميات — `GET /api/academies/branches`.
class AcademyBranchesScreen extends StatefulWidget {
  const AcademyBranchesScreen({super.key});

  @override
  State<AcademyBranchesScreen> createState() => _AcademyBranchesScreenState();
}

class _AcademyBranchesScreenState extends State<AcademyBranchesScreen> {
  bool _loading = true;
  String? _error;
  final List<Map<String, dynamic>> _branches = [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
      _branches.clear();
    });
    try {
      final res = await StudentServicesService.instance.getAcademyBranches();
      final list = _extractBranchList(res);
      setState(() {
        _branches.addAll(list);
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = e.toString().replaceFirst('Exception: ', '');
        _loading = false;
      });
    }
  }

  /// يدعم أشكال الرد الشائعة: `data` كقائمة، أو `data.data`، أو `data.branches`.
  List<Map<String, dynamic>> _extractBranchList(Map<String, dynamic> res) {
    final raw = res['data'];
    if (raw is List) {
      return raw.map((e) => (e as Map).cast<String, dynamic>()).toList();
    }
    if (raw is Map) {
      final m = raw.cast<String, dynamic>();
      for (final key in ['data', 'branches', 'items']) {
        final inner = m[key];
        if (inner is List) {
          return inner.map((e) => (e as Map).cast<String, dynamic>()).toList();
        }
      }
    }
    return [];
  }

  String _line1(Map<String, dynamic> b, bool isAr) {
    return (b['name'] ?? b['title'] ?? b['branchName'] ?? b['label'] ?? '')
        .toString();
  }

  String _line2(Map<String, dynamic> b, bool isAr) {
    final addr = b['address'] ?? b['location'] ?? b['fullAddress'];
    final city = b['city'] ?? b['area'];
    final parts = <String>[];
    if (addr != null && addr.toString().trim().isNotEmpty) {
      parts.add(addr.toString());
    }
    if (city != null && city.toString().trim().isNotEmpty) {
      parts.add(city.toString());
    }
    if (parts.isEmpty) {
      return isAr ? 'اضغط للتفاصيل' : 'Tap for details';
    }
    return parts.join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    final title = isAr ? 'العناوين / الفروع' : 'Addresses / Branches';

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
                  const SizedBox(height: 16),
                  Expanded(
                    child: RefreshIndicator(
                      onRefresh: _load,
                      child: _loading
                          ? const Center(child: CircularProgressIndicator())
                          : _error != null
                              ? ListView(
                                  children: [
                                    const SizedBox(height: 40),
                                    Center(
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                            horizontal: 16),
                                        child: Text(
                                          _error!,
                                          textAlign: TextAlign.center,
                                          style: GoogleFonts.cairo(
                                            color: Colors.red,
                                            fontWeight: FontWeight.w600,
                                          ),
                                        ),
                                      ),
                                    ),
                                    const SizedBox(height: 12),
                                    Center(
                                      child: TextButton(
                                        onPressed: _load,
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
                              : _branches.isEmpty
                                  ? ListView(
                                      children: [
                                        const SizedBox(height: 48),
                                        Center(
                                          child: Text(
                                            isAr
                                                ? 'لا توجد فروع حالياً.'
                                                : 'No branches yet.',
                                            style: GoogleFonts.cairo(
                                              color: AppColors.mutedForeground,
                                            ),
                                          ),
                                        ),
                                      ],
                                    )
                                  : ListView.separated(
                                      physics: const BouncingScrollPhysics(),
                                      itemCount: _branches.length,
                                      separatorBuilder: (_, __) =>
                                          const SizedBox(height: 12),
                                      itemBuilder: (context, index) {
                                        final b = _branches[index];
                                        final l1 = _line1(b, isAr);
                                        final l2 = _line2(b, isAr);
                                        return Container(
                                          padding: const EdgeInsets.all(16),
                                          decoration: BoxDecoration(
                                            color: Colors.white,
                                            borderRadius:
                                                BorderRadius.circular(20),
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
                                              Container(
                                                width: 44,
                                                height: 44,
                                                decoration: BoxDecoration(
                                                  color: AppColors.purple
                                                      .withOpacity(0.10),
                                                  borderRadius:
                                                      BorderRadius.circular(14),
                                                ),
                                                child: const Icon(
                                                  Icons.place_rounded,
                                                  color: AppColors.purple,
                                                  size: 22,
                                                ),
                                              ),
                                              const SizedBox(width: 12),
                                              Expanded(
                                                child: Column(
                                                  crossAxisAlignment:
                                                      CrossAxisAlignment.start,
                                                  children: [
                                                    if (l1.isNotEmpty) ...[
                                                      Text(
                                                        l1,
                                                        style:
                                                            GoogleFonts.cairo(
                                                          fontSize: 15,
                                                          fontWeight:
                                                              FontWeight.bold,
                                                          color: AppColors
                                                              .foreground,
                                                        ),
                                                      ),
                                                      const SizedBox(height: 4),
                                                    ],
                                                    Text(
                                                      l2,
                                                      style: GoogleFonts.cairo(
                                                        fontSize: 12,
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
