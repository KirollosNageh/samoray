import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/design/app_colors.dart';
import '../../core/navigation/route_names.dart';
import '../../services/auth_service.dart';
import '../../services/warrior_categories_service.dart';
import '../../l10n/app_localizations.dart';

/// Register Screen - Clean Design like Account Page
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _dateOfBirthController = TextEditingController();
  final _governorateController = TextEditingController();
  final _cityController = TextEditingController();
  final _gameController = TextEditingController();
  final _warriorCategoryIdController = TextEditingController();
  final _passwordController = TextEditingController();
  final _passwordConfirmationController = TextEditingController();
  bool _showPassword = false;
  bool _showPasswordConfirmation = false;
  bool _isLoading = false;
  bool _acceptTerms = false;
  DateTime? _dateOfBirth;
  List<Map<String, dynamic>> _warriorCategories = const [];
  bool _warriorCategoriesLoading = false;
  String? _selectedWarriorCategoryId;

  String _formatIsoDate(DateTime d) => DateFormat('yyyy-MM-dd').format(d);

  @override
  void initState() {
    super.initState();
    _loadWarriorCategories();
  }

  Future<void> _loadWarriorCategories() async {
    setState(() {
      _warriorCategoriesLoading = true;
    });
    try {
      final list = await WarriorCategoriesService.instance.getWarriorCategories();
      if (!mounted) return;
      setState(() {
        _warriorCategories = list;
        _warriorCategoriesLoading = false;
        // Auto-select first item if available
        if (_warriorCategories.isNotEmpty) {
          final firstId = _warriorCategories.first['id']?.toString();
          if (firstId != null && firstId.isNotEmpty) {
            _selectedWarriorCategoryId = firstId;
            _warriorCategoryIdController.text = firstId;
          }
        }
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _warriorCategoriesLoading = false;
        _warriorCategories = const [];
      });
    }
  }

  Future<void> _pickDateOfBirth() async {
    final now = DateTime.now();
    final initial = _dateOfBirth ?? DateTime(now.year - 16, now.month, now.day);
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(1900, 1, 1),
      lastDate: DateTime(now.year, now.month, now.day),
      helpText: 'اختر تاريخ الميلاد',
      locale: const Locale('ar'),
    );
    if (picked == null) return;
    setState(() {
      _dateOfBirth = picked;
      _dateOfBirthController.text = _formatIsoDate(picked);
    });
  }

  Future<void> _handleRegister() async {
    if (!_acceptTerms) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(AppLocalizations.of(context)!.pleaseAcceptTerms,
              style: GoogleFonts.cairo()),
          backgroundColor: Colors.red,
        ),
      );
      return;
    }

    if (_formKey.currentState!.validate()) {
      // Validate password confirmation
      if (_passwordController.text != _passwordConfirmationController.text) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(AppLocalizations.of(context)!.passwordMismatch,
                style: GoogleFonts.cairo()),
            backgroundColor: Colors.red,
          ),
        );
        return;
      }

      setState(() => _isLoading = true);

      try {
        final authResponse = await AuthService.instance.register(
          name: _nameController.text.trim(),
          email: _emailController.text.trim(),
          phone: _phoneController.text.trim(),
          password: _passwordController.text,
          passwordConfirmation: _passwordConfirmationController.text,
          acceptTerms: _acceptTerms,
          dateOfBirth: _dateOfBirthController.text.trim(),
          governorate: _governorateController.text.trim(),
          city: _cityController.text.trim(),
          game: _gameController.text.trim(),
          warriorCategoryId:
              (_selectedWarriorCategoryId ?? _warriorCategoryIdController.text)
                  .trim(),
        );

        if (!mounted) return;

        // Save launch flag
        final prefs = await SharedPreferences.getInstance();
        await prefs.setBool('hasLaunched', true);

        // Navigate by role: instructor → instructor flow, else → student flow
        if (mounted) {
          final role = authResponse.user.role.toLowerCase();
          if (role == 'instructor' || role == 'teacher') {
            context.go(RouteNames.instructorHome);
          } else {
            context.go(RouteNames.home);
          }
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
            duration: const Duration(seconds: 3),
          ),
        );
      } finally {
        if (mounted) {
          setState(() => _isLoading = false);
        }
      }
    }
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _dateOfBirthController.dispose();
    _governorateController.dispose();
    _cityController.dispose();
    _gameController.dispose();
    _warriorCategoryIdController.dispose();
    _passwordController.dispose();
    _passwordConfirmationController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    SystemChrome.setSystemUIOverlayStyle(
      const SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: Brightness.light,
      ),
    );

    return Scaffold(
      backgroundColor: AppColors.beige,
      body: Column(
        children: [
          // Purple Header (smaller for register)
          Container(
            decoration: const BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [AppColors.primary, AppColors.primaryDark],
              ),
            ),
            child: SafeArea(
              bottom: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 40),
                child: Column(
                  children: [
                    // Back Button & Title
                    Row(
                      children: [
                        GestureDetector(
                          onTap: () => context.go(RouteNames.login),
                          child: Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: Colors.white.withOpacity(0.15),
                              borderRadius: BorderRadius.circular(14),
                            ),
                            child: const Icon(
                              Icons.arrow_back_ios_new_rounded,
                              color: Colors.white,
                              size: 18,
                            ),
                          ),
                        ),
                        const Spacer(),
                        Text(
                          AppLocalizations.of(context)!.register,
                          style: GoogleFonts.cairo(
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                        const Spacer(),
                        const SizedBox(width: 44),
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      AppLocalizations.of(context)!.joinUsMessage,
                      style: GoogleFonts.cairo(
                        fontSize: 15,
                        color: Colors.white.withOpacity(0.85),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),

          // Form Container
          Expanded(
            child: Transform.translate(
              offset: const Offset(0, -20),
              child: Container(
                decoration: const BoxDecoration(
                  color: AppColors.beige,
                  borderRadius: BorderRadius.vertical(top: Radius.circular(32)),
                ),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(24, 30, 24, 24),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Name Field
                        _buildLabel(AppLocalizations.of(context)!.fullName),
                        const SizedBox(height: 8),
                        _buildTextField(
                          controller: _nameController,
                          hint: AppLocalizations.of(context)!.pleaseEnterName,
                          icon: Icons.person_outline_rounded,
                        ),
                        const SizedBox(height: 16),

                        // Email Field
                        _buildLabel(AppLocalizations.of(context)!.email),
                        const SizedBox(height: 8),
                        _buildTextField(
                          controller: _emailController,
                          hint: 'example@email.com',
                          icon: Icons.email_outlined,
                          keyboardType: TextInputType.emailAddress,
                        ),
                        const SizedBox(height: 16),

                        // Phone Field
                        _buildLabel(AppLocalizations.of(context)!.phone),
                        const SizedBox(height: 8),
                        _buildTextField(
                          controller: _phoneController,
                          hint: AppLocalizations.of(context)!.phonePlaceholder,
                          icon: Icons.phone_outlined,
                          keyboardType: TextInputType.phone,
                        ),
                        const SizedBox(height: 16),

                        // Date of Birth
                        _buildLabel('تاريخ الميلاد'),
                        const SizedBox(height: 8),
                        _buildTextField(
                          controller: _dateOfBirthController,
                          hint: 'YYYY-MM-DD',
                          icon: Icons.cake_outlined,
                          keyboardType: TextInputType.datetime,
                          readOnly: true,
                          onTap: _pickDateOfBirth,
                        ),
                        const SizedBox(height: 16),

                        // Governorate
                        _buildLabel('المحافظة'),
                        const SizedBox(height: 8),
                        _buildTextField(
                          controller: _governorateController,
                          hint: 'مثال: القاهرة',
                          icon: Icons.location_city_outlined,
                        ),
                        const SizedBox(height: 16),

                        // City
                        _buildLabel('المدينة'),
                        const SizedBox(height: 8),
                        _buildTextField(
                          controller: _cityController,
                          hint: 'مثال: مدينة نصر',
                          icon: Icons.place_outlined,
                        ),
                        const SizedBox(height: 16),

                        // Game
                        _buildLabel('اللعبة'),
                        const SizedBox(height: 8),
                        _buildTextField(
                          controller: _gameController,
                          hint: 'مثال: كرة القدم',
                          icon: Icons.sports_soccer_outlined,
                        ),
                        const SizedBox(height: 16),

                        // Warrior Category Id
                        _buildLabel('تصنيف الرتبة'),
                        const SizedBox(height: 8),
                        _warriorCategoriesLoading
                            ? Container(
                                padding: const EdgeInsets.all(16),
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
                                child: Row(
                                  children: [
                                    const SizedBox(
                                      width: 18,
                                      height: 18,
                                      child: CircularProgressIndicator(
                                        strokeWidth: 2.5,
                                      ),
                                    ),
                                    const SizedBox(width: 10),
                                    Text(
                                      'جارِ تحميل التصنيفات...',
                                      style: GoogleFonts.cairo(
                                        fontSize: 13,
                                        color: AppColors.mutedForeground,
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            : (_warriorCategories.isNotEmpty
                                ? _buildWarriorCategoryDropdown()
                                : _buildTextField(
                                    controller: _warriorCategoryIdController,
                                    hint: 'ID من الباك (fallback)',
                                    icon: Icons.verified_outlined,
                                  )),
                        const SizedBox(height: 16),

                        // Password Field
                        _buildLabel(AppLocalizations.of(context)!.password),
                        const SizedBox(height: 8),
                        _buildTextField(
                          controller: _passwordController,
                          hint: AppLocalizations.of(context)!.enterPassword,
                          icon: Icons.lock_outline_rounded,
                          isPassword: true,
                          passwordFieldType: 'password',
                        ),
                        const SizedBox(height: 16),

                        // Password Confirmation Field
                        _buildLabel(
                            AppLocalizations.of(context)!.confirmNewPassword),
                        const SizedBox(height: 8),
                        _buildTextField(
                          controller: _passwordConfirmationController,
                          hint:
                              AppLocalizations.of(context)!.enterPasswordAgain,
                          icon: Icons.lock_outline_rounded,
                          isPassword: true,
                          passwordFieldType: 'confirmation',
                        ),
                        const SizedBox(height: 16),

                        // Terms Checkbox
                        GestureDetector(
                          onTap: () =>
                              setState(() => _acceptTerms = !_acceptTerms),
                          child: Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: Colors.white,
                              borderRadius: BorderRadius.circular(12),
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
                                Container(
                                  width: 22,
                                  height: 22,
                                  decoration: BoxDecoration(
                                    color: _acceptTerms
                                        ? AppColors.purple
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(6),
                                    border: Border.all(
                                      color: _acceptTerms
                                          ? AppColors.purple
                                          : AppColors.mutedForeground,
                                      width: 2,
                                    ),
                                  ),
                                  child: _acceptTerms
                                      ? const Icon(Icons.check,
                                          size: 14, color: Colors.white)
                                      : null,
                                ),
                                const SizedBox(width: 12),
                                Expanded(
                                  child: Text.rich(
                                    TextSpan(
                                      text:
                                          '${AppLocalizations.of(context)!.iAgreeTo} ',
                                      style: GoogleFonts.cairo(
                                          fontSize: 13,
                                          color: AppColors.mutedForeground),
                                      children: [
                                        TextSpan(
                                          text: AppLocalizations.of(context)!
                                              .termsAndConditions,
                                          style: GoogleFonts.cairo(
                                            fontSize: 13,
                                            color: AppColors.purple,
                                            fontWeight: FontWeight.bold,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                        const SizedBox(height: 24),

                        // Register Button
                        SizedBox(
                          width: double.infinity,
                          height: 54,
                          child: ElevatedButton(
                            onPressed: _isLoading ? null : _handleRegister,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.purple,
                              foregroundColor: Colors.white,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                              elevation: 0,
                            ),
                            child: _isLoading
                                ? const SizedBox(
                                    width: 24,
                                    height: 24,
                                    child: CircularProgressIndicator(
                                        color: Colors.white, strokeWidth: 2.5),
                                  )
                                : Text(
                                    AppLocalizations.of(context)!.createAccount,
                                    style: GoogleFonts.cairo(
                                        fontSize: 16,
                                        fontWeight: FontWeight.bold),
                                  ),
                          ),
                        ),
                        const SizedBox(height: 20),

                        // Login Link
                        Center(
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Text(
                                AppLocalizations.of(context)!
                                    .alreadyHaveAccount,
                                style: GoogleFonts.cairo(
                                    fontSize: 14,
                                    color: AppColors.mutedForeground),
                              ),
                              TextButton(
                                onPressed: () => context.go(RouteNames.login),
                                child: Text(
                                  AppLocalizations.of(context)!.login,
                                  style: GoogleFonts.cairo(
                                    fontSize: 14,
                                    fontWeight: FontWeight.bold,
                                    color: AppColors.purple,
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
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLabel(String text) {
    return Text(
      text,
      style: GoogleFonts.cairo(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: AppColors.foreground),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    bool isPassword = false,
    TextInputType? keyboardType,
    String passwordFieldType = 'password',
    bool readOnly = false,
    VoidCallback? onTap,
  }) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 10,
              offset: const Offset(0, 4)),
        ],
      ),
      child: TextFormField(
        controller: controller,
        readOnly: readOnly,
        onTap: onTap,
        obscureText: isPassword &&
            (passwordFieldType == 'password'
                ? !_showPassword
                : !_showPasswordConfirmation),
        keyboardType: keyboardType,
        style: GoogleFonts.cairo(fontSize: 15),
        decoration: InputDecoration(
          hintText: hint,
          hintStyle:
              GoogleFonts.cairo(color: AppColors.mutedForeground, fontSize: 14),
          prefixIcon: Icon(icon, color: AppColors.purple, size: 22),
          suffixIcon: isPassword
              ? IconButton(
                  onPressed: () => setState(() {
                    if (passwordFieldType == 'password') {
                      _showPassword = !_showPassword;
                    } else {
                      _showPasswordConfirmation = !_showPasswordConfirmation;
                    }
                  }),
                  icon: Icon(
                    (passwordFieldType == 'password'
                            ? _showPassword
                            : _showPasswordConfirmation)
                        ? Icons.visibility_off_outlined
                        : Icons.visibility_outlined,
                    color: AppColors.mutedForeground,
                    size: 22,
                  ),
                )
              : null,
          border: OutlineInputBorder(
              borderRadius: BorderRadius.circular(14),
              borderSide: BorderSide.none),
          contentPadding:
              const EdgeInsets.symmetric(vertical: 14, horizontal: 16),
        ),
        validator: (value) {
          final l10n = AppLocalizations.of(context)!;
          if (value == null || value.isEmpty) {
            return l10n.fieldRequired;
          }
          if (keyboardType == TextInputType.emailAddress) {
            final emailRegex = RegExp(r'^[\w-\.]+@([\w-]+\.)+[\w-]{2,4}$');
            if (!emailRegex.hasMatch(value)) {
              return l10n.invalidEmail;
            }
          }
          if (isPassword &&
              passwordFieldType == 'password' &&
              value.length < 8) {
            return 'كلمة المرور يجب أن تكون 8 أحرف على الأقل';
          }
          if (isPassword && passwordFieldType == 'confirmation') {
            if (value != _passwordController.text) {
              return l10n.passwordMismatch;
            }
          }
          if (keyboardType == TextInputType.phone) {
            final digits = value.replaceAll(RegExp(r'\D'), '');
            if (digits.length < 10 || digits.length > 15) {
              return 'رقم الهاتف يجب أن يكون من 10 إلى 15 رقم';
            }
          }
          return null;
        },
      ),
    );
  }

  Widget _buildWarriorCategoryDropdown() {
    final isAr = Localizations.localeOf(context).languageCode == 'ar';
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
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
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          isExpanded: true,
          value: _selectedWarriorCategoryId,
          items: _warriorCategories.map((c) {
            final id = c['id']?.toString() ?? '';
            final name = (c['name'] ??
                    c['title'] ??
                    c['nameAr'] ??
                    c['nameEn'] ??
                    id)
                .toString();
            return DropdownMenuItem(
              value: id,
              child: Text(
                name,
                style: GoogleFonts.cairo(fontSize: 14),
              ),
            );
          }).toList(),
          onChanged: (v) {
            setState(() {
              _selectedWarriorCategoryId = v;
              if (v != null) _warriorCategoryIdController.text = v;
            });
          },
          hint: Text(
            isAr ? 'اختر تصنيف الرتبة' : 'Select category',
            style: GoogleFonts.cairo(fontSize: 14),
          ),
        ),
      ),
    );
  }
}
