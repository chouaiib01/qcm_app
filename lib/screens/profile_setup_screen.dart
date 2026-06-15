import 'package:flutter/material.dart';
import '../constants/app_theme.dart';
import '../services/auth_service.dart';
import '../services/firestore_service.dart';
import 'home_screen.dart';

class ProfileSetupScreen extends StatefulWidget {
  const ProfileSetupScreen({super.key});

  @override
  State<ProfileSetupScreen> createState() => _ProfileSetupScreenState();
}

class _ProfileSetupScreenState extends State<ProfileSetupScreen> {
  final _firstNameController = TextEditingController();
  final _lastNameController  = TextEditingController();
  final _cityController      = TextEditingController();
  final _firestoreService    = FirestoreService();
  final _authService         = AuthService();

  String?  _selectedBac;
  DateTime? _selectedBirthday;
  bool     _isLoading = false;
  String?  _error;

  final List<String> _bacOptions = [
    'Sciences Expérimentales',
    'Technique',
    'Mathématique',
    'Economie et Gestion',
    'Informatique',
    'Sport',
    'Autre',
  ];

  // Calculate age from birthday
  int _calculateAge(DateTime birthday) {
    final today = DateTime.now();
    int age     = today.year - birthday.year;
    if (today.month < birthday.month ||
        (today.month == birthday.month && today.day < birthday.day)) {
      age--;
    }
    return age;
  }

  // Open date picker
  Future<void> _pickBirthday() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: DateTime(2005),
      firstDate: DateTime(1980),
      lastDate: DateTime(2010),
      builder: (context, child) {
        return Theme(
          data: ThemeData.dark().copyWith(
            colorScheme: const ColorScheme.dark(
              primary:   AppTheme.correct,
              surface:   AppTheme.surface,
              onSurface: AppTheme.textPrimary,
            ),
          ),
          child: child!,
        );
      },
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

    setState(() { _isLoading = true; _error = null; });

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

    if (!mounted) return;
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(
          builder: (_) => const HomeScreen(isGuest: false)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 10),

              // ── Header ───────────────────────────────
              Center(
                child: Column(
                  children: [
                    Container(
                      width: 72, height: 72,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: AppTheme.correct.withOpacity(0.15),
                        border: Border.all(
                            color: AppTheme.correct.withOpacity(0.5),
                            width: 2),
                      ),
                      child: const Center(
                        child: Text('👤',
                            style: TextStyle(fontSize: 30))),
                    ),
                    const SizedBox(height: 16),
                    Text('Complete Your Profile',
                        style: AppTheme.heading.copyWith(fontSize: 22)),
                    const SizedBox(height: 8),
                    Text(
                      'Fill in your details to get started',
                      textAlign: TextAlign.center,
                      style: AppTheme.body,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 32),

              // ── First Name ───────────────────────────
              _buildLabel('FIRST NAME'),
              const SizedBox(height: 8),
              _buildTextField(
                controller: _firstNameController,
                hint: 'Ahmed',
                icon: Icons.person_outline,
              ),
              const SizedBox(height: 16),

              // ── Last Name ────────────────────────────
              _buildLabel('LAST NAME'),
              const SizedBox(height: 8),
              _buildTextField(
                controller: _lastNameController,
                hint: 'Ben Ali',
                icon: Icons.person_outline,
              ),
              const SizedBox(height: 16),

              // ── Birthday ─────────────────────────────
              _buildLabel('DATE OF BIRTH'),
              const SizedBox(height: 8),
              GestureDetector(
                onTap: _pickBirthday,
                child: Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 16),
                  decoration: BoxDecoration(
                    color: AppTheme.surface,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: _selectedBirthday != null
                          ? AppTheme.correct
                          : AppTheme.cardBorder,
                    ),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.calendar_today_outlined,
                          color: AppTheme.textMuted, size: 20),
                      const SizedBox(width: 12),
                      Text(
                        _selectedBirthday == null
                            ? 'Select your date of birth'
                            : _formattedBirthday,
                        style: TextStyle(
                          color: _selectedBirthday == null
                              ? AppTheme.textMuted
                              : AppTheme.textPrimary,
                          fontSize: 14,
                        ),
                      ),
                      const Spacer(),
                      if (_selectedBirthday != null)
                        Text(
                          '${_calculateAge(_selectedBirthday!)} years old',
                          style: const TextStyle(
                              color: AppTheme.correct,
                              fontSize: 12,
                              fontWeight: FontWeight.w600),
                        ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 16),

              // ── City ─────────────────────────────────
              _buildLabel('CITY'),
              const SizedBox(height: 8),
              _buildTextField(
                controller: _cityController,
                hint: 'Tunis',
                icon: Icons.location_city_outlined,
              ),
              const SizedBox(height: 16),

              // ── BAC Type ─────────────────────────────
              _buildLabel('BAC TYPE'),
              const SizedBox(height: 8),
              Container(
                decoration: BoxDecoration(
                  color: AppTheme.surface,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: _selectedBac != null
                        ? AppTheme.correct
                        : AppTheme.cardBorder,
                  ),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _selectedBac,
                    hint: Padding(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16),
                      child: Row(
                        children: const [
                          Icon(Icons.school_outlined,
                              color: AppTheme.textMuted,
                              size: 20),
                          SizedBox(width: 12),
                          Text('Select your BAC type',
                              style: TextStyle(
                                  color: AppTheme.textMuted,
                                  fontSize: 14)),
                        ],
                      ),
                    ),
                    isExpanded: true,
                    dropdownColor: AppTheme.surface,
                    borderRadius: BorderRadius.circular(12),
                    padding: const EdgeInsets.symmetric(
                        horizontal: 16, vertical: 4),
                    icon: const Icon(Icons.keyboard_arrow_down,
                        color: AppTheme.textMuted),
                    items: _bacOptions.map((option) {
                      return DropdownMenuItem<String>(
                        value: option,
                        child: Text(option,
                            style: const TextStyle(
                              color: AppTheme.textPrimary,
                              fontSize: 14,
                            )),
                      );
                    }).toList(),
                    onChanged: (val) =>
                        setState(() => _selectedBac = val),
                  ),
                ),
              ),
              const SizedBox(height: 28),

              // ── Error ─────────────────────────────────
              if (_error != null)
                Container(
                  padding: const EdgeInsets.all(12),
                  margin: const EdgeInsets.only(bottom: 16),
                  decoration: BoxDecoration(
                    color: AppTheme.wrong.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                        color: AppTheme.wrong.withOpacity(0.4)),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.error_outline,
                          color: AppTheme.wrong, size: 16),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(_error!,
                            style: const TextStyle(
                                color: AppTheme.wrong,
                                fontSize: 13)),
                      ),
                    ],
                  ),
                ),

              // ── Save Button ───────────────────────────
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _saveProfile,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppTheme.correct,
                    foregroundColor: AppTheme.background,
                    padding:
                        const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  child: _isLoading
                      ? const SizedBox(
                          height: 20, width: 20,
                          child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppTheme.background))
                      : const Text('Save & Continue →',
                          style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 15)),
                ),
              ),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLabel(String text) =>
      Text(text, style: AppTheme.label);

  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
  }) {
    return TextField(
      controller: controller,
      style: const TextStyle(
          color: AppTheme.textPrimary, fontSize: 14),
      decoration: InputDecoration(
        hintText: hint,
        hintStyle: const TextStyle(color: AppTheme.textMuted),
        prefixIcon:
            Icon(icon, color: AppTheme.textMuted, size: 20),
        filled: true,
        fillColor: AppTheme.surface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide:
              const BorderSide(color: AppTheme.cardBorder),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide:
              const BorderSide(color: AppTheme.cardBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: const BorderSide(
              color: AppTheme.correct, width: 1.5),
        ),
      ),
    );
  }
}