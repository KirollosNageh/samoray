/// API Endpoints Configuration
class ApiEndpoints {
  ApiEndpoints._();

  static const String baseUrl = 'https://samurai-city.anmka.com/api';

  /// Base URL for images and media files
  static const String imageBaseUrl = 'https://samurai-city.anmka.com';

  /// Helper method to convert relative image path to full URL
  static String getImageUrl(String? imagePath) {
    if (imagePath == null || imagePath.isEmpty) {
      return '';
    }
    // If already a full URL, return as is
    if (imagePath.startsWith('http://') || imagePath.startsWith('https://')) {
      return imagePath;
    }

    // Handle both /uploads/ and /api/uploads/ paths
    String cleanPath = imagePath;

    // If path starts with /uploads/ (old format), convert to /api/uploads/
    if (cleanPath.startsWith('/uploads/')) {
      cleanPath = '/api${cleanPath}';
    }
    // If path already starts with /api/uploads/, keep it as is
    else if (!cleanPath.startsWith('/api/')) {
      // If path doesn't start with /, add it
      if (!cleanPath.startsWith('/')) {
        cleanPath = '/$cleanPath';
      }
      // If path doesn't start with /api/, add it
      if (!cleanPath.startsWith('/api/')) {
        cleanPath = '/api$cleanPath';
      }
    }

    // Remove leading slash to avoid double slashes when combining with baseUrl
    final finalPath =
        cleanPath.startsWith('/') ? cleanPath.substring(1) : cleanPath;
    return '$imageBaseUrl/$finalPath';
  }

  // App Configuration
  static String get appConfig => '$baseUrl/config/app';

  // Authentication
  static String get login => '$baseUrl/auth/login';
  static String get register => '$baseUrl/auth/register';
  static String get logout => '$baseUrl/auth/logout';
  static String get forgotPassword => '$baseUrl/auth/forgot-password';
  static String get refreshToken => '$baseUrl/auth/refresh';
  static String get me => '$baseUrl/auth/me';
  static String get profile => '$baseUrl/auth/profile';
  static String get changePassword => '$baseUrl/auth/change-password';
  static String get socialLogin => '$baseUrl/auth/social-login';

  // Home Page
  static String get home => '$baseUrl/home';

  // Categories
  static String get categories => '$baseUrl/categories';
  static String get adminCategories => '$baseUrl/admin/categories';
  static String categoryCourses(String id) => '$baseUrl/categories/$id/courses';

  // Courses
  static String get courses => '$baseUrl/courses';
  static String course(String id) => '$baseUrl/courses/$id';
  static String courseReviews(String id) => '$baseUrl/courses/$id/reviews';
  static String courseLesson(String courseId, String lessonId) =>
      '$baseUrl/courses/$courseId/lessons/$lessonId';
  static String courseLessonContent(String courseId, String lessonId) =>
      '$baseUrl/courses/$courseId/lessons/$lessonId/content';
  static String courseLessonProgress(String courseId, String lessonId) =>
      '$baseUrl/courses/$courseId/lessons/$lessonId/progress';

  // Enrollment
  static String enrollCourse(String id) => '$baseUrl/courses/$id/enroll';
  static String get enrollments => '$baseUrl/enrollments';
  static String get enrollmentRequests => '$baseUrl/enrollment-requests';

  // Payments & Checkout
  static String get payments => '$baseUrl/admin/payments';
  static String confirmPayment(String id) =>
      '$baseUrl/admin/payments/$id/confirm';
  static String get validateCoupon =>
      '$baseUrl/admin/payments/coupons/validate';

  /// After Paymob/Fatoorak WebView: poll until `Payment.status` is terminal (student).
  /// Must match backend route (same idea as [verifyServiceBookingPayment]).
  static String verifyCourseCheckoutPayment(String checkoutSessionId) =>
      '$baseUrl/payments/checkout/$checkoutSessionId/verify';

  // Exams
  static String get exams => '$baseUrl/admin/exams';
  static String exam(String id) => '$baseUrl/admin/exams/$id';
  static String startExam(String id) => '$baseUrl/admin/exams/$id/start';
  static String submitExam(String id) => '$baseUrl/admin/exams/$id/submit';

  // Course Exams
  static String courseExams(String courseId) =>
      '$baseUrl/courses/$courseId/exams';
  static String courseExamDetails(String courseId, String examId) =>
      '$baseUrl/courses/$courseId/exams/$examId';

  // Certificates
  static String get certificates => '$baseUrl/certificates';
  static String certificate(String id) => '$baseUrl/admin/certificates/$id';

  // Live Courses
  static String get liveCourses => '$baseUrl/live-courses';
  static String liveSession(String id) => '$baseUrl/admin/live-sessions/$id';

  // Notifications
  static String get notifications => '$baseUrl/notifications';
  static String markNotificationRead(String id) =>
      '$baseUrl/notifications/$id/read';
  static String get markAllNotificationsRead =>
      '$baseUrl/notifications/read-all';

  // Downloads
  static String get curriculum => '$baseUrl/admin/curriculum';
  static String curriculumItem(String id) => '$baseUrl/admin/curriculum/$id';

  // Search
  static String get search => '$baseUrl/search';

  // Upload (API_DOCUMENTATION - POST multipart, returns url)
  static String get upload => '$baseUrl/upload';

  // Student Service APIs (per student_endpoints.md)
  static String get tournaments => '$baseUrl/tournaments';
  static String tournament(String id) => '$baseUrl/tournaments/$id';

  /// الأكاديميات (طالب):
  /// - قائمة مع فلتر رياضة: GET [academies] ?page &limit &search &subtype
  /// - تفاصيل: GET [academy]
  /// - حجز: POST `$baseUrl/academies/:id/bookings` ([createServiceBooking])
  /// - تحقق دفع الحجز: GET `$baseUrl/academies/bookings/:bookingId/verify-payment`
  /// - حجوزاتي: GET `$baseUrl/academies/my/bookings`
  static String get academies => '$baseUrl/academies';
  static String academy(String id) => '$baseUrl/academies/$id';

  /// فروع / عناوين (إن وُجد المسار في الـ backend).
  static String get academyBranches => '$baseUrl/academies/branches';

  /// المعسكرات (طالب) — camps_flutter_api.md:
  /// - `GET [camps]` (عام)، `GET [camp]` (يتطلب توكن)
  /// - `POST` [createServiceBooking](`camps`, id)، `GET` [verifyServiceBookingPayment]، [myServiceBookings]
  static String get camps => '$baseUrl/camps';
  static String camp(String id) => '$baseUrl/camps/$id';

  static String get consultations => '$baseUrl/consultations';
  static String consultation(String id) => '$baseUrl/consultations/$id';

  static String get remoteCourses => '$baseUrl/remote-courses';
  static String remoteCourse(String id) => '$baseUrl/remote-courses/$id';

  static String createServiceBooking(String serviceType, String id) =>
      '$baseUrl/$serviceType/$id/bookings';
  static String verifyServiceBookingPayment(String serviceType, String bookingId) =>
      '$baseUrl/$serviceType/bookings/$bookingId/verify-payment';
  static String myServiceBookings(String serviceType) =>
      '$baseUrl/$serviceType/my/bookings';

  // Wishlist
  static String get wishlist => '$baseUrl/wishlist';
  static String wishlistItem(String courseId) => '$baseUrl/wishlist/$courseId';

  // QR Code (student/teacher - TEACHER_DASHBOARD_API uses attendance path)
  static String get myQrCode => '$baseUrl/my-qr-code';
  static String get attendanceMyQrCode => '$baseUrl/attendance/my-qr-code';

  // Progress
  static String progress(String period) => '$baseUrl/progress?period=$period';

  // Teachers (public)
  static String get teachers => '$baseUrl/teachers';
  static String teacher(String id) => '$baseUrl/teachers/$id';
  static String teacherCourses(String id) => '$baseUrl/teachers/$id/courses';

  // Teacher dashboard (admin/instructor APIs - TEACHER_DASHBOARD_API.md)
  static String get adminDashboardOverview =>
      '$baseUrl/admin/dashboard/overview';
  static String get adminDashboardCharts => '$baseUrl/admin/dashboard/charts';
  static String get adminDashboardActivity =>
      '$baseUrl/admin/dashboard/activity';
  static String get adminCourses => '$baseUrl/admin/courses';
  static String adminCourse(String id) => '$baseUrl/admin/courses/$id';

  /// Curriculum per teacher reference: GET/PUT /api/admin/curriculum/:courseId
  static String adminCurriculum(String courseId) =>
      '$baseUrl/admin/curriculum/$courseId';
  static String adminCurriculumSections(String courseId) =>
      '$baseUrl/admin/curriculum/$courseId/sections';
  static String adminCurriculumSection(String courseId, String sectionId) =>
      '$baseUrl/admin/curriculum/$courseId/sections/$sectionId';
  static String adminCurriculumLessons(String courseId, String sectionId) =>
      '$baseUrl/admin/curriculum/$courseId/sections/$sectionId/lessons';
  static String adminCurriculumLesson(
          String courseId, String sectionId, String lessonId) =>
      '$baseUrl/admin/curriculum/$courseId/sections/$sectionId/lessons/$lessonId';
  static String adminCourseCurriculum(String courseId) =>
      '$baseUrl/admin/courses/$courseId/curriculum';
  static String adminCourseLectures(String courseId) =>
      '$baseUrl/admin/courses/$courseId/lectures';
  static String adminCourseLecture(String courseId, String lectureId) =>
      '$baseUrl/admin/courses/$courseId/lectures/$lectureId';
  static String get adminPayments => '$baseUrl/admin/payments';
  static String get adminUsersMeEarnings => '$baseUrl/admin/users/me/earnings';
  static String adminUsersEarnings(String userId) =>
      '$baseUrl/admin/users/$userId/earnings';
  static String get adminTeachersMeSalarySettings =>
      '$baseUrl/admin/teachers/me/salary-settings';
  static String get adminTeachersMeCalculateSalary =>
      '$baseUrl/admin/teachers/me/calculate-salary';
  static String get adminTeachersReports => '$baseUrl/admin/teachers/reports';

  // Attendance (teacher/instructor)
  static String get adminAttendance => '$baseUrl/admin/attendance';
  static String get attendanceMyAttendance =>
      '$baseUrl/attendance/my-attendance';
  static String get attendanceScan => '$baseUrl/attendance/scan';
  static String get attendanceSession => '$baseUrl/attendance/session';

  // Update student parent phone (teacher only - students in their courses)
  static String adminStudentParentPhone(String studentId) =>
      '$baseUrl/admin/students/$studentId/parent-phone';

  // Chat (teacher-student)
  static String get chatConversations => '$baseUrl/chat/conversations';

  /// Socket.IO base URL – https://samurai-city.anmka.com, no port (default 443).
  /// Use with socket_io_client at path /api/socket.io.
  static String get chatSocketBaseUrl {
    final url =
        baseUrl.replaceFirst('https://', '').replaceFirst('http://', '');
    final host = url.split('/').first;
    // Strip port if present; never add :0 or empty port
    final cleanHost = host.contains(':') ? host.split(':').first : host;
    return 'https://$cleanHost';
  }

  static String chatConversation(String id) =>
      '$baseUrl/chat/conversations/$id';
  static String chatMessages(String conversationId) =>
      '$baseUrl/chat/conversations/$conversationId/messages';
  static String chatMessageRead(String messageId) =>
      '$baseUrl/chat/messages/$messageId/read';

  // Store (store_student_endpoints.md)
  static String get productCategories =>
      '$baseUrl/product-categories?includeInactive=false';
  static String products({int page = 1, int limit = 10, String? search, String? categoryId}) {
    final q = <String, String>{
      'page': '$page',
      'limit': '$limit',
    };
    if (search != null && search.isNotEmpty) q['search'] = search;
    if (categoryId != null && categoryId.isNotEmpty) q['categoryId'] = categoryId;
    final qs = q.entries.map((e) => '${e.key}=${Uri.encodeComponent(e.value)}').join('&');
    return '$baseUrl/products?$qs';
  }

  static String product(String id) => '$baseUrl/products/$id';
  static String productPurchase(String id) => '$baseUrl/products/$id/purchase';
  /// GET /api/me/products — مشتريات المنتجات (ترقيم قياسي).
  static String myProductPurchases({int page = 1, int limit = 10}) =>
      '$baseUrl/me/products?page=$page&limit=$limit';

  /// Relative paths from API (e.g. `/payment/mock/uuid`) -> full URL on site host.
  static String absoluteSiteUrl(String path) {
    if (path.isEmpty) return '';
    if (path.startsWith('http://') || path.startsWith('https://')) return path;
    final p = path.startsWith('/') ? path : '/$path';
    return '$imageBaseUrl$p';
  }

  // Comics (store_comics_student_endpoints.md)
  static String comics({
    int page = 1,
    int limit = 10,
    String? search,
    String? seriesTitle,
    String? format,
  }) {
    final q = <String, String>{
      'page': '$page',
      'limit': '$limit',
    };
    if (search != null && search.trim().isNotEmpty) {
      q['search'] = search.trim();
    }
    if (seriesTitle != null && seriesTitle.trim().isNotEmpty) {
      q['seriesTitle'] = seriesTitle.trim();
    }
    if (format != null && format.trim().isNotEmpty) {
      q['format'] = format.trim();
    }
    return Uri.parse('$baseUrl/comics').replace(queryParameters: q).toString();
  }

  static String comic(String id) => '$baseUrl/comics/$id';
  static String comicPreview(String id) => '$baseUrl/comics/$id/preview';
  static String comicPurchase(String id) => '$baseUrl/comics/$id/purchase';
  static String comicRead(String id) => '$baseUrl/comics/$id/read';
  static String myComicPurchases({int page = 1, int limit = 10}) =>
      '$baseUrl/comics/my/purchases?page=$page&limit=$limit';

  // VR Cinema bookings: POST `$baseUrl/vr-cinema/:id/bookings` (same as [createServiceBooking]).
}
