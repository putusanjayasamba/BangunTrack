import 'package:flutter/material.dart';
import 'package:progres_proyek_rab/app/theme/app_theme.dart';
import 'package:progres_proyek_rab/core/utils/input_validators.dart';
import 'package:progres_proyek_rab/features/authentication/data/auth_repository.dart';
import 'package:progres_proyek_rab/models/auth_models.dart';
import 'package:progres_proyek_rab/features/authentication/presentation/widgets/auth_feedback_banner.dart';
import 'package:progres_proyek_rab/features/authentication/presentation/widgets/auth_shell.dart';
import 'package:progres_proyek_rab/features/authentication/presentation/widgets/auth_text_field.dart';

/// Halaman Register BangunTrack sesuai desain referensi Figma Make.
class RegisterPage extends StatefulWidget {
  const RegisterPage({
    super.key,
    required this.authRepository,
  });

  final AuthRepository authRepository;

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {
  final _formKey = GlobalKey<FormState>();
  final _fullNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _obscurePassword = true;
  bool _isLoading = false;
  String? _errorMessage;
  String? _successMessage;

  @override
  void dispose() {
    _fullNameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_isLoading) return;
    final isValid = _formKey.currentState?.validate() ?? false;
    if (!isValid) return;

    setState(() {
      _isLoading = true;
      _errorMessage = null;
      _successMessage = null;
    });

    try {
      final result = await widget.authRepository.signUpWithEmailAndPassword(
        fullName: _fullNameController.text,
        email: _emailController.text,
        password: _passwordController.text,
      );
      if (!mounted) return;

      if (result.requiresEmailConfirmation) {
        setState(() {
          _isLoading = false;
          _successMessage = result.message;
        });
        _passwordController.clear();
        _confirmPasswordController.clear();
      } else {
        setState(() {
          _isLoading = false;
        });
        Navigator.of(context).popUntil((route) => route.isFirst);
      }
    } on AuthFailure catch (e) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = e.message;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
        _errorMessage = 'Gagal membuat akun. Silakan coba lagi.';
      });
    }
  }

  void _backToLogin() {
    if (_isLoading) return;
    Navigator.of(context).pop(_successMessage);
  }

  @override
  Widget build(BuildContext context) {
    return AuthShell(
      child: AutofillGroup(
        child: Form(
          key: _formKey,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'BUAT WORKSPACE ANDA',
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                  letterSpacing: 1.0,
                  color: AppTheme.textSecondary,
                ),
              ),
              const SizedBox(height: 8),
              const Text(
                'Mulai kelola proyek',
                style: TextStyle(
                  fontSize: 25,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.4,
                  height: 1.2,
                  color: AppTheme.textPrimary,
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Buat akun untuk memantau progres pekerjaan dan menjaga realisasi biaya tetap sesuai RAB.',
                style: TextStyle(
                  fontSize: 13.5,
                  height: 1.45,
                  color: AppTheme.textSecondary,
                ),
              ),
              if (_errorMessage != null) ...[
                const SizedBox(height: 16),
                AuthFeedbackBanner(message: _errorMessage!, isError: true),
              ] else if (_successMessage != null) ...[
                const SizedBox(height: 16),
                AuthFeedbackBanner(message: _successMessage!, isError: false),
              ],
              const SizedBox(height: 20),
              AuthTextField(
                label: 'Nama lengkap',
                hintText: 'Masukkan nama lengkap',
                controller: _fullNameController,
                keyboardType: TextInputType.name,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.name],
                enabled: !_isLoading,
                validator: InputValidators.requiredFullName,
              ),
              const SizedBox(height: 14),
              AuthTextField(
                label: 'Email',
                hintText: 'nama@email.com',
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.email],
                enabled: !_isLoading,
                validator: InputValidators.email,
              ),
              const SizedBox(height: 14),
              AuthTextField(
                label: 'Kata sandi',
                hintText: 'Minimal 8 karakter',
                controller: _passwordController,
                obscureText: _obscurePassword,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.newPassword],
                enabled: !_isLoading,
                validator: InputValidators.registerPassword,
                onToggleObscure: () {
                  setState(() {
                    _obscurePassword = !_obscurePassword;
                  });
                },
              ),
              const SizedBox(height: 14),
              AuthTextField(
                label: 'Konfirmasi kata sandi',
                hintText: 'Ulangi kata sandi',
                controller: _confirmPasswordController,
                obscureText: true,
                textInputAction: TextInputAction.done,
                enabled: !_isLoading,
                validator: (value) => InputValidators.confirmPassword(
                  value,
                  _passwordController.text,
                ),
                onFieldSubmitted: (_) => _submit(),
              ),
              const SizedBox(height: 22),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: FilledButton(
                  onPressed: _isLoading ? null : _submit,
                  style: FilledButton.styleFrom(
                    backgroundColor: AppTheme.primaryGreen,
                    disabledBackgroundColor:
                        AppTheme.primaryGreen.withValues(alpha: 0.65),
                    foregroundColor: Colors.white,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    elevation: 0,
                  ),
                  child: _isLoading
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Text(
                          'Buat Akun',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                ),
              ),
              const SizedBox(height: 18),
              Center(
                child: Wrap(
                  alignment: WrapAlignment.center,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    const Text(
                      'Sudah memiliki akun? ',
                      style: TextStyle(
                        fontSize: 13,
                        color: AppTheme.textSecondary,
                      ),
                    ),
                    GestureDetector(
                      onTap: _isLoading ? null : _backToLogin,
                      child: const Text(
                        'Masuk di sini',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: AppTheme.primaryGreen,
                          decoration: TextDecoration.underline,
                          decorationColor: AppTheme.primaryGreen,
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
  }
}
