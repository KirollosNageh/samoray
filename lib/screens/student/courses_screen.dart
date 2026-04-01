import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import '../../core/design/app_colors.dart';
import '../../core/design/app_text_styles.dart';
import '../../core/design/app_radius.dart';
import '../../core/localization/localization_helper.dart';
import '../../core/navigation/route_names.dart';
import '../../services/courses_service.dart';
import '../../widgets/course_card_courses.dart';
import '../../widgets/subject_chip.dart';

/// Courses tab — قائمة من [GET /api/courses] مع تصفية بالتصنيف (category_id).
class CoursesScreen extends StatefulWidget {
  const CoursesScreen({super.key});

  @override
  State<CoursesScreen> createState() => _CoursesScreenState();
}

class _CoursesScreenState extends State<CoursesScreen> {
  static const List<String> _chipIcons = [
    '📚',
    '📐',
    '🧬',
    '⚛️',
    '🧪',
    '📖',
    '🎓',
    '📂',
  ];

  bool _isLoading = true;
  String? _selectedCategoryId;
  List<Map<String, dynamic>> _categories = [];
  List<Map<String, dynamic>> _courses = [];
  int _totalLessonsOnPage = 0;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  String _categoryLabel(Map<String, dynamic> cat) {
    final locale = Localizations.localeOf(context);
    if (locale.languageCode == 'ar') {
      return cat['name_ar']?.toString().trim().isNotEmpty == true
          ? cat['name_ar']!.toString()
          : (cat['name']?.toString() ?? '');
    }
    return cat['name']?.toString().trim().isNotEmpty == true
        ? cat['name']!.toString()
        : (cat['name_ar']?.toString() ?? '');
  }

  Future<void> _loadData({bool silent = false}) async {
    if (!silent) setState(() => _isLoading = true);
    try {
      try {
        _categories = await CoursesService.instance.getCategories();
      } catch (e) {
        if (kDebugMode) {
          print('⚠️ CoursesScreen: categories failed: $e');
        }
        _categories = [];
      }
      await _loadCourses();
    } finally {
      if (mounted && !silent) setState(() => _isLoading = false);
    }
  }

  Future<void> _loadCourses() async {
    try {
      final response = await CoursesService.instance.getCourses(
        page: 1,
        perPage: 30,
        categoryId: _selectedCategoryId,
        price: 'all',
        sort: 'newest',
        level: 'all',
      );

      List<Map<String, dynamic>> list = [];
      if (response['data'] is Map<String, dynamic>) {
        final d = response['data'] as Map<String, dynamic>;
        if (d['courses'] is List) {
          list = List<Map<String, dynamic>>.from(d['courses'] as List);
        }
      } else if (response['data'] is List) {
        list = List<Map<String, dynamic>>.from(response['data'] as List);
      }

      var totalLessons = 0;
      for (final c in list) {
        final lc = c['lessons_count'];
        if (lc is int) {
          totalLessons += lc;
        } else if (lc is num) {
          totalLessons += lc.toInt();
        }
      }

      if (!mounted) return;
      setState(() {
        _courses = list;
        _totalLessonsOnPage = totalLessons;
      });
    } catch (e) {
      if (kDebugMode) {
        print('❌ CoursesScreen load courses: $e');
      }
      if (!mounted) return;
      setState(() {
        _courses = [];
        _totalLessonsOnPage = 0;
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            context.l10n.errorLoadingCourses,
            style: GoogleFonts.cairo(),
          ),
          backgroundColor: Colors.red,
          behavior: SnackBarBehavior.floating,
          duration: const Duration(seconds: 2),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(10),
          ),
        ),
      );
    }
  }

  void _openCourseDetails(Map<String, dynamic> course) {
    context.push(RouteNames.courseDetails,
        extra: Map<String, dynamic>.from(course));
  }

  String _courseCategoryLine(Map<String, dynamic> course) {
    final cat = course['category'];
    if (cat is Map) {
      return cat['name']?.toString() ??
          cat['name_ar']?.toString() ??
          context.l10n.category;
    }
    return cat?.toString() ?? context.l10n.category;
  }

  int _studentsCount(Map<String, dynamic> course) {
    final v = course['students_count'];
    if (v is int) return v;
    if (v is num) return v.toInt();
    if (v is String) return int.tryParse(v) ?? 0;
    return 0;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return Scaffold(
      backgroundColor: AppColors.beige,
      body: SafeArea(
        child: Container(
              constraints: const BoxConstraints(maxWidth: 400),
              margin: EdgeInsets.symmetric(
                horizontal: MediaQuery.of(context).size.width > 400
                    ? (MediaQuery.of(context).size.width - 400) / 2
                    : 0,
              ),
              child: Column(
                children: [
                  Container(
                    decoration: BoxDecoration(
                      color: AppColors.orange,
                      borderRadius: BorderRadius.only(
                        bottomLeft: Radius.circular(AppRadius.largeCard),
                        bottomRight: Radius.circular(AppRadius.largeCard),
                      ),
                    ),
                    padding: const EdgeInsets.only(
                      top: 16,
                      bottom: 32,
                      left: 16,
                      right: 16,
                    ),
                    constraints: const BoxConstraints(minHeight: 220),
                    child: Stack(
                      children: [
                        Positioned(
                          top: 32,
                          left: 32,
                          child: Container(
                            width: 8,
                            height: 8,
                            decoration: BoxDecoration(
                              color: AppColors.whiteOverlay40,
                              shape: BoxShape.circle,
                            ),
                          ),
                        ),
                        Positioned(
                          top: 80,
                          right: 48,
                          child: Text(
                            '⭐',
                            style: TextStyle(
                              fontSize: 24,
                              color: AppColors.whiteOverlay20,
                            ),
                          ),
                        ),
                        Positioned(
                          bottom: 80,
                          left: 80,
                          child: Text(
                            '✦',
                            style: TextStyle(
                              fontSize: 20,
                              color: AppColors.whiteOverlay20,
                            ),
                          ),
                        ),
                        Column(
                          children: [
                            Align(
                              alignment: Alignment.centerRight,
                              child: GestureDetector(
                                onTap: () =>
                                    context.push(RouteNames.categories),
                                child: Container(
                                  width: 40,
                                  height: 40,
                                  decoration: BoxDecoration(
                                    color: AppColors.whiteOverlay20,
                                    shape: BoxShape.circle,
                                  ),
                                  child: const Icon(
                                    Icons.chevron_right,
                                    color: Colors.white,
                                    size: 20,
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 24),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      l10n.myCourses,
                                      style:
                                          AppTextStyles.h1(color: Colors.white),
                                    ),
                                    const SizedBox(height: 16),
                                    Row(
                                      children: [
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 16,
                                            vertical: 8,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppColors.dark,
                                            borderRadius:
                                                BorderRadius.circular(999),
                                          ),
                                          child: Row(
                                            children: [
                                              const Icon(
                                                Icons.menu_book,
                                                size: 16,
                                                color: Colors.white,
                                              ),
                                              const SizedBox(width: 8),
                                              Text(
                                                l10n.subjects,
                                                style: AppTextStyles.bodySmall(
                                                  color: Colors.white,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 16,
                                            vertical: 8,
                                          ),
                                          decoration: BoxDecoration(
                                            color: AppColors.whiteOverlay20,
                                            borderRadius:
                                                BorderRadius.circular(999),
                                          ),
                                          child: Row(
                                            children: [
                                              const Icon(
                                                Icons.menu_book,
                                                size: 16,
                                                color: Colors.white,
                                              ),
                                              const SizedBox(width: 8),
                                              Text(
                                                l10n.lessonsCount(
                                                    _totalLessonsOnPage),
                                                style: AppTextStyles.bodySmall(
                                                  color: Colors.white,
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                                Transform.rotate(
                                  angle: -0.2,
                                  child: const Text(
                                    '🎓',
                                    style: TextStyle(fontSize: 48),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                  Expanded(
                    child: Transform.translate(
                      offset: const Offset(0, -16),
                      child: RefreshIndicator(
                        onRefresh: () => _loadData(silent: true),
                        color: AppColors.orange,
                        child: SingleChildScrollView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          padding: const EdgeInsets.symmetric(horizontal: 16),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Padding(
                                padding:
                                    const EdgeInsets.symmetric(vertical: 24),
                                child: SizedBox(
                                  height: 40,
                                  child: ListView(
                                    scrollDirection: Axis.horizontal,
                                    children: [
                                      Padding(
                                        padding:
                                            const EdgeInsets.only(right: 12),
                                        child: SubjectChip(
                                          icon: _chipIcons[0],
                                          label: l10n.all,
                                          isActive: _selectedCategoryId == null,
                                          onTap: () {
                                            if (_selectedCategoryId == null)
                                              return;
                                            setState(() =>
                                                _selectedCategoryId = null);
                                            _loadCourses();
                                          },
                                        ),
                                      ),
                                      ...List.generate(_categories.length,
                                          (index) {
                                        final cat = _categories[index];
                                        final id = cat['id']?.toString();
                                        if (id == null || id.isEmpty) {
                                          return const SizedBox.shrink();
                                        }
                                        final isActive =
                                            _selectedCategoryId == id;
                                        return Padding(
                                          padding:
                                              const EdgeInsets.only(right: 12),
                                          child: SubjectChip(
                                            icon: _chipIcons[(index + 1) %
                                                _chipIcons.length],
                                            label: _categoryLabel(cat),
                                            isActive: isActive,
                                            onTap: () {
                                              if (_selectedCategoryId == id)
                                                return;
                                              setState(() =>
                                                  _selectedCategoryId = id);
                                              _loadCourses();
                                            },
                                          ),
                                        );
                                      }),
                                    ],
                                  ),
                                ),
                              ),
                              if (_isLoading)
                                const Padding(
                                  padding: EdgeInsets.symmetric(vertical: 48),
                                  child: Center(
                                    child: CircularProgressIndicator(
                                      color: AppColors.orange,
                                    ),
                                  ),
                                )
                              else if (_courses.isEmpty)
                                Padding(
                                  padding:
                                      const EdgeInsets.symmetric(vertical: 32),
                                  child: Center(
                                    child: Text(
                                      l10n.noCourse,
                                      textAlign: TextAlign.center,
                                      style: AppTextStyles.bodyMedium(
                                        color: AppColors.mutedForeground,
                                      ),
                                    ),
                                  ),
                                )
                              else
                                Padding(
                                  padding: const EdgeInsets.only(top: 16),
                                  child: Column(
                                    children: [
                                      for (var i = 0;
                                          i < _courses.length;
                                          i++) ...[
                                        if (i > 0) const SizedBox(height: 16),
                                        CourseCardCourses(
                                          category:
                                              _courseCategoryLine(_courses[i]),
                                          title: _courses[i]['title']
                                                  ?.toString() ??
                                              l10n.course,
                                          participants:
                                              _studentsCount(_courses[i]),
                                          variant: i.isEven ? 'dark' : 'light',
                                          icon:
                                              _chipIcons[i % _chipIcons.length],
                                          onTap: () =>
                                              _openCourseDetails(_courses[i]),
                                        ),
                                      ],
                                    ],
                                  ),
                                ),
                              const SizedBox(height: 32),
                            ],
                          ),
                        ),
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
