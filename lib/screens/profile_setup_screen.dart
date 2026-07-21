import 'package:flutter/material.dart';
import '../theme/app_theme.dart';
import '../widgets/premium_text_field.dart';
import '../widgets/professor_nova_widget.dart';
import '../widgets/profile_photo_picker.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import 'home_screen.dart';

/// Profile Setup Screen â€” redesigned.
/// Onboarding step that captures the user's identity and BAC track.
class ProfileSetupScreen extends StatefulWidget {
  const ProfileSetupScreen({super.key});

  @override
  State<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends State<ProfileSetupScreen>
    with SingleTickerProviderStateMixin {
  final _firstNameController = TextEditingController();
  final _lastNameController  = TextEditingController();
  final _cityController      = TextEditingController();
  final _firestoreService    = FirestoreService();
  final _authService         = AuthService();

  String?  _selectedBac;
  DateTime? _selectedBirthday;
  String    _photoBase64 = '';
  bool     _isLoading = false;
  String?  _error;

  late final AnimationController _entry = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 900),
  )..forward();

  late final Animation<double> _fade = CurvedAnimation(
    parent: _entry,
    curve: Curves.easeOutCubic,
  );

  final List<String> _bacOptions = const [
    'Sciences Expérimentales',
    'Technique',
    'Mathématique',
    'Economie et Gestion',
    'Informatique',
    'Sport',
    'Autre',
  ];

  int _calculateAge(DateTime birthday) {
    final today = DateTime.now();
    int age = today.year - birthday.year;
    if (today.month < birthday.month ||
        (today.month == birthday.month && today.day < birthday.day)) {
      age--;
    }
    return age;
  }

  Future<void> _pickBirthday() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(2005),
      firstDate: DateTime(1980),
      lastDate: DateTime(2010),
      builder: (context, child) => Theme(
        data: ThemeData.light().copyWith(
          colorScheme: ColorScheme.light(
            primary: AppColors.purple600,
            onPrimary: Colors.white,
            surface: AppColors.surface,
            onSurface: AppColors.textPrimary,
          ),
          dialogTheme: const DialogThemeData(
              backgroundColor: AppColors.surface),
        ),
        child: child!,
      ),
    );
    if (picked != null) {
      setState(() => _selectedBirthday = picked);
    }
  }

  String get _formattedBirthday {
    if (_selectedBirthday == null) return '';
    return '${_selectedBirthday!.day.toString().padLeft(2, '0')}/'
        '${_selectedBirthday!.month.toString().padLeft(2, '0')}/'
        '${_selectedBirthday!.year}';
  }

  @override
  void dispose() {
    _entry.dispose();
    _firstNameController.dispose();
    _lastNameController.dispose();
    _cityController.dispose();
    super.dispose();
  }

  Future<void> _saveProfile() async {
    if (_firstNameController.text.trim().isEmpty ||
        _lastNameController.text.trim().isEmpty ||
        _cityController.text.trim().isEmpty ||
        _selectedBac == null ||
        _selectedBirthday == null) {
      setState(() => _error = 'Please fill in all fields.');
      return;
    }

    setState(() {
      _isLoading = true;
      _error = null;
    });

    final userId = _authService.currentUser?.uid;
    if (userId == null) return;

    await _firestoreService.updateProfile(
      userId:    userId,
      firstName: _firstNameController.text.trim(),
      lastName:  _lastNameController.text.trim(),
      city:      _cityController.text.trim(),
      bacType:   _selectedBac!,
      birthday:  _formattedBirthday,
      age:       _calculateAge(_selectedBirthday!),
    );

    if (_photoBase64.isNotEmpty) {
      try {
        await _firestoreService.updatePhoto(
          userId: userId,
          photoBase64: _photoBase64,
        );
      } catch (_) {}
    }

    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (_) => const HomeScreen(isGuest: false)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: FadeTransition(
            opacity: _fade,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SizedBox(height: 8),

                // â”€â”€ Header with mascot â”€â”€
                Center(
                  child: Column(
                    children: [
                      Stack(
                        alignment: Alignment.center,
                        children: [
                          Container(
                            width: 140,
                            height: 140,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: RadialGradient(colors: [
                                AppColors.purple200.withValues(alpha: 0.5),
                                AppColors.purple200.withValues(alpha: 0),
                              ]),
                            ),
                          ),
                          ProfessorNovaWidget(
                            size: 130,
                            state: NovaState.happy,
                            enableFloat: true,
                            enableGlow: true,
                            glowColor: AppColors.purple400,
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      Text('Complete Your Profile',
                          style: AppTextStyles.h1,
                          textAlign: TextAlign.center),
                      const SizedBox(height: 6),
                      Text(
                        'Tell us a bit about yourself to personalize your experience.',
                        textAlign: TextAlign.center,
                        style: AppTextStyles.bodyLarge,
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 22),

                Center(
                  child: Column(
                    children: [
                      ProfilePhotoPicker(
                        base64: _photoBase64,
                        initials: _firstNameController.text.isNotEmpty
                            ? _firstNameController.text[0]
                            : ((_authService.currentUser?.email ?? '').isNotEmpty
                                ? _authService.currentUser!.email![0]
                                : '?'),
                        size: 110,
                        onImagePicked: (b64) =>
                            setState(() => _photoBase64 = b64),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        'Tap to add a profile picture',
                        style: AppTextStyles.caption,
                      ),
                    ],
                  ),
                ),

                const SizedBox(height: 28),

                _FieldLabel('FIRST NAME'),
                const SizedBox(height: 6),
                PremiumTextField(
                  controller: _firstNameController,
                  hint: 'Ahmed',
                  icon: Icons.person_outline_rounded,
                  textInputAction: TextInputAction.next,
                ),
                const SizedBox(height: 14),

                _FieldLabel('LAST NAME'),
                const SizedBox(height: 6),
                PremiumTextField(
                  controller: _lastNameController,
                  hint: 'Ben Ali',
                  icon: Icons.person_outline_rounded,
                  textInputAction: TextInputAction.next,
                ),
                const SizedBox(height: 14),

                _FieldLabel('DATE OF BIRTH'),
                const SizedBox(height: 6),
                _DateField(
                  selected: _selectedBirthday,
                  formatted: _formattedBirthday,
                  ageText: _selectedBirthday == null
                      ? null
                      : '${_calculateAge(_selectedBirthday!)} yrs',
                  onTap: _pickBirthday,
                ),
                const SizedBox(height: 14),

                _FieldLabel('CITY'),
                const SizedBox(height: 6),
                PremiumTextField(
                  controller: _cityController,
                  hint: 'Tunis',
                  icon: Icons.location_city_outlined,
                  textInputAction: TextInputAction.next,
                ),
                const SizedBox(height: 14),

                _FieldLabel('BAC TYPE'),
                const SizedBox(height: 6),
                _DropdownField(
                  value: _selectedBac,
                  options: _bacOptions,
                  hint: 'Select your BAC type',
                  icon: Icons.school_outlined,
                  onChanged: (val) => setState(() => _selectedBac = val),
                ),

                const SizedBox(height: 22),

                if (_error != null)
                  _ErrorBanner(message: _error!),

                const SizedBox(height: 8),

                AppPrimaryButton(
                  label: _isLoading ? '' : 'Save & Continue',
                  icon: Icons.arrow_forward_rounded,
                  loading: _isLoading,
                  onPressed: _saveProfile,
                ),

                const SizedBox(height: 24),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FieldLabel extends StatelessWidget {
  final String text;
  const _FieldLabel(this.text);
  @override
  Widget build(BuildContext context) {
    return Text(text, style: AppTextStyles.label);
  }
}

class _DateField extends StatelessWidget {
  final DateTime? selected;
  final String formatted;
  final String? ageText;
  final VoidCallback onTap;

  const _DateField({
    required this.selected,
    required this.formatted,
    required this.ageText,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final hasValue = selected != null;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
        onTap: onTap,
        child: AnimatedContainer(
          duration: AppSpacing.durNormal,
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          decoration: BoxDecoration(
            color: hasValue ? AppColors.purple50 : AppColors.surface,
            borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
            border: Border.all(
              color: hasValue ? AppColors.purple600 : AppColors.border,
              width: hasValue ? 1.6 : 1,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
            child: Row(
              children: [
                Icon(
                  Icons.calendar_today_rounded,
                  color: hasValue ? AppColors.purple600 : AppColors.textMuted,
                  size: 20,
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    hasValue ? formatted : 'Select your date of birth',
                    style: AppTextStyles.bodyBold.copyWith(
                      color: hasValue
                          ? AppColors.textPrimary
                          : AppColors.textMuted,
                      fontSize: 15,
                      fontWeight:
                          hasValue ? FontWeight.w600 : FontWeight.w500,
                    ),
                  ),
                ),
                if (ageText != null) ...[
                  AppChip(
                    label: ageText!,
                    icon: Icons.cake_rounded,
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _DropdownField extends StatelessWidget {
  final String? value;
  final List<String> options;
  final String hint;
  final IconData icon;
  final ValueChanged<String?> onChanged;

  const _DropdownField({
    required this.value,
    required this.options,
    required this.hint,
    required this.icon,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final hasValue = value != null;
    return AnimatedContainer(
      duration: AppSpacing.durNormal,
      curve: Curves.easeOutCubic,
      decoration: BoxDecoration(
        color: hasValue ? AppColors.purple50 : AppColors.surface,
        borderRadius: BorderRadius.circular(AppSpacing.radiusPill),
        border: Border.all(
          color: hasValue ? AppColors.purple600 : AppColors.border,
          width: hasValue ? 1.6 : 1,
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: value,
          isExpanded: true,
          dropdownColor: AppColors.surface,
          borderRadius: BorderRadius.circular(AppSpacing.radiusLg),
          icon: Icon(Icons.keyboard_arrow_down_rounded,
              color: hasValue ? AppColors.purple600 : AppColors.textMuted),
          items: options
              .map((opt) => DropdownMenuItem<String>(
                    value: opt,
                    child: Text(
                      opt,
                      style: AppTextStyles.bodyBold.copyWith(fontSize: 14),
                    ),
                  ))
              .toList(),
          onChanged: onChanged,
          selectedItemBuilder: (context) => options
              .map((opt) => Row(
                    children: [
                      Icon(icon,
                          color: hasValue
                              ? AppColors.purple600
                              : AppColors.textMuted,
                          size: 20),
                      const SizedBox(width: 12),
                      Text(opt,
                          style: AppTextStyles.bodyBold.copyWith(
                            color: hasValue
                                ? AppColors.textPrimary
                                : AppColors.textMuted,
                            fontSize: 15,
                          )),
                    ],
                  ))
              .toList(),
        ),
      ),
    );
  }
}

class _ErrorBanner extends StatelessWidget {
  final String message;
  const _ErrorBanner({required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      margin: const EdgeInsets.only(bottom: AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.errorLight,
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        border: Border.all(color: AppColors.error.withValues(alpha: 0.3)),
      ),
      child: Row(
        children: [
          const Icon(Icons.error_outline_rounded,
              color: AppColors.error, size: 18),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              message,
              style: AppTextStyles.caption.copyWith(
                color: AppColors.error,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
