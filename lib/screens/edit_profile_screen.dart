import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import '../theme/app_theme.dart';
import '../models/student.dart';
import '../widgets/premium_text_field.dart';
import '../widgets/profile_photo_picker.dart';
import '../services/firestore_service.dart';

class EditProfileScreen extends StatefulWidget {
  final Student student;
  final ValueChanged<Student>? onSaved;

  const EditProfileScreen({
    super.key,
    required this.student,
    this.onSaved,
  });

  @override
  State<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends State<EditProfileScreen> {
  late final TextEditingController _firstNameController;
  late final TextEditingController _lastNameController;
  late final TextEditingController _cityController;
  final FirestoreService _firestoreService = FirestoreService();

  String? _selectedBac;
  DateTime? _selectedBirthday;
  String _photoBase64 = '';
  bool _isLoading = false;
  String? _error;

  static const List<String> _bacOptions = [
'Sciences Expérimentales',
    'Technique',
    'Mathématique',
    'Economie et Gestion',
    'Informatique',
    'Sport',
    'Autre',
  ];

  @override
  void initState() {
    super.initState();
    _firstNameController = TextEditingController(text: widget.student.firstName);
    _lastNameController = TextEditingController(text: widget.student.lastName);
    _cityController = TextEditingController(text: widget.student.city);
    _selectedBac = widget.student.bacType.isNotEmpty ? widget.student.bacType : null;
    _selectedBirthday = _parseBirthday(widget.student.birthday);
    _photoBase64 = widget.student.photoBase64;
  }

  static DateTime? _parseBirthday(String raw) {
    if (raw.isEmpty) return null;
    final parts = raw.split('/');
    if (parts.length != 3) return null;
    final d = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    final y = int.tryParse(parts[2]);
    if (d == null || m == null || y == null) return null;
    return DateTime(y, m, d);
  }

  @override
  void dispose() {
    _firstNameController.dispose();
    _lastNameController.dispose();
    _cityController.dispose();
    super.dispose();
  }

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
      initialDate: _selectedBirthday ?? DateTime(2005),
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
            backgroundColor: AppColors.surface,
          ),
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

    try {
      await _firestoreService.updateProfile(
        userId: widget.student.id,
        firstName: _firstNameController.text.trim(),
        lastName: _lastNameController.text.trim(),
        city: _cityController.text.trim(),
        bacType: _selectedBac!,
        birthday: _formattedBirthday,
        age: _calculateAge(_selectedBirthday!),
      );

      widget.student.firstName = _firstNameController.text.trim();
      widget.student.lastName = _lastNameController.text.trim();
      widget.student.city = _cityController.text.trim();
      widget.student.bacType = _selectedBac!;
      widget.student.birthday = _formattedBirthday;
      widget.student.age = _calculateAge(_selectedBirthday!);
      widget.student.photoBase64 = _photoBase64;

      if (_photoBase64.isNotEmpty) {
        try {
          await _firestoreService.updatePhoto(
            userId: widget.student.id,
            photoBase64: _photoBase64,
          );
        } catch (_) {}
      }

      if (!mounted) return;
      widget.onSaved?.call(widget.student);
      Navigator.pop(context, widget.student);
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _error = 'Failed to save changes. Please try again.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        elevation: 0,
        scrolledUnderElevation: 0,
        iconTheme: const IconThemeData(color: AppColors.textPrimary),
        title: Text('Edit Profile', style: AppTextStyles.h2),
        systemOverlayStyle: SystemUiOverlayStyle.dark,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 8),

              Center(
                child: ProfilePhotoPicker(
                  base64: _photoBase64,
                  initials: widget.student.initials,
                  size: 110,
                  onImagePicked: (b64) => setState(() => _photoBase64 = b64),
                ),
              ),

              const SizedBox(height: 18),

              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(AppSpacing.lg),
                decoration: BoxDecoration(
                  gradient: AppColors.brandGradientSoft,
                  borderRadius: BorderRadius.circular(AppSpacing.radiusXl),
                  border: Border.all(color: AppColors.purple200),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        gradient: AppColors.brandGradient,
                      ),
                      child: const Icon(
                        Icons.edit_rounded,
                        color: Colors.white,
                        size: 22,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Update your info',
                            style: AppTextStyles.subheading.copyWith(
                              color: AppColors.purple800,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            'Changes are saved to your account instantly.',
                            style: AppTextStyles.caption,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              _FieldLabel('FIRST NAME'),
              const SizedBox(height: 6),
              PremiumTextField(
                controller: _firstNameController,
                hint: 'First name',
                icon: Icons.person_outline_rounded,
                textInputAction: TextInputAction.next,
              ),
              const SizedBox(height: 14),

              _FieldLabel('LAST NAME'),
              const SizedBox(height: 6),
              PremiumTextField(
                controller: _lastNameController,
                hint: 'Last name',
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
                hint: 'City',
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

              if (_error != null) _ErrorBanner(message: _error!),

              const SizedBox(height: 8),

              AppPrimaryButton(
                label: _isLoading ? '' : 'Save Changes',
                icon: Icons.check_rounded,
                loading: _isLoading,
                onPressed: _saveProfile,
              ),

              const SizedBox(height: 12),

              AppSecondaryButton(
                label: 'Cancel',
                icon: Icons.close_rounded,
                onPressed: _isLoading ? null : () => Navigator.pop(context),
              ),

              const SizedBox(height: 24),
            ],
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
