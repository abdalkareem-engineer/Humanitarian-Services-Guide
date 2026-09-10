import 'package:flutter/material.dart';
import '../../services/auth_service.dart';
import '../../l10n/app_localizations.dart';
import '../../widgets/language_toggle_button.dart';

/// Combined Login / Sign up screen.
///
/// Both forms live on the same screen and are switched with the pill
/// toggle at the top, matching the approved design. This avoids a full
/// page navigation between login and sign-up, which keeps the transition
/// instant even on a slow connection.
///
/// All visible text comes from [AppLocalizations], so the screen adapts
/// automatically to Arabic or English (including layout direction, which
/// MaterialApp handles on its own based on the active locale).
class AuthScreen extends StatefulWidget {
  const AuthScreen({super.key});

  @override
  State<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends State<AuthScreen> {
  final _authService = AuthService();
  final _formKey = GlobalKey<FormState>();

  bool _isLogin = true;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;
  bool _isLoading = false;

  final _fullNameController = TextEditingController();
  final _emailController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  static const _primaryBlue = Color(0xFF1565C0);
  static const _lightBlueBg = Color(0xFFDCEBFB);
  static const _pageBg = Color(0xFFEAF3FC);

  @override
  void dispose() {
    _fullNameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _toggleMode(bool showLogin) {
    if (_isLogin == showLogin) return;
    setState(() {
      _isLogin = showLogin;
      _formKey.currentState?.reset();
    });
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;

    setState(() => _isLoading = true);
    try {
      if (_isLogin) {
        await _authService.signInWithEmail(
          email: _emailController.text,
          password: _passwordController.text,
        );
      } else {
        await _authService.signUpWithEmail(
          fullName: _fullNameController.text,
          email: _emailController.text,
          password: _passwordController.text,
        );
      }
      // Navigation after successful auth is handled by the
      // authStateChanges stream listener at the app root.
    } on Exception catch (e) {
      _showError(_friendlyError(e));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _continueWithGoogle() async {
    setState(() => _isLoading = true);
    try {
      await _authService.signInWithGoogle();
    } on Exception catch (e) {
      _showError(_friendlyError(e));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  String _friendlyError(Exception e) {
    final l10n = AppLocalizations.of(context)!;
    final message = e.toString();
    if (message.contains('user-not-found') || message.contains('wrong-password')) {
      return l10n.invalidCredentials;
    }
    if (message.contains('email-already-in-use')) {
      return l10n.emailAlreadyInUse;
    }
    if (message.contains('network-request-failed')) {
      return l10n.networkError;
    }
    return l10n.genericError;
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: Colors.red.shade700),
    );
  }

  Future<void> _forgotPassword() async {
    final l10n = AppLocalizations.of(context)!;
    if (_emailController.text.trim().isEmpty) {
      _showError(l10n.pleaseEnterEmailFirst);
      return;
    }
    try {
      await _authService.sendPasswordResetEmail(_emailController.text);
      if (mounted) _showError(l10n.passwordResetSent);
    } on Exception catch (e) {
      _showError(_friendlyError(e));
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;

    // No manual Directionality wrapper needed here: MaterialApp already
    // sets the correct text direction (RTL for ar, LTR for en) based on
    // the active locale, via the localizationsDelegates configured in
    // main.dart.
    return Scaffold(
      backgroundColor: _pageBg,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 24),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                const Align(
                  alignment: Alignment.centerRight,
                  child: LanguageToggleButton(),
                ),
                const SizedBox(height: 12),
                _buildModeToggle(l10n),
                const SizedBox(height: 32),
                _buildLogo(l10n),
                const SizedBox(height: 32),
                if (!_isLogin) ...[
                  _buildLabel(l10n.fullName),
                  const SizedBox(height: 8),
                  _buildTextField(
                    controller: _fullNameController,
                    hint: l10n.fullNameHint,
                    icon: Icons.person_outline,
                    validator: (value) =>
                        (value == null || value.trim().isEmpty) ? l10n.pleaseEnterFullName : null,
                  ),
                  const SizedBox(height: 20),
                ],
                _buildLabel(l10n.email),
                const SizedBox(height: 8),
                _buildTextField(
                  controller: _emailController,
                  hint: l10n.emailHint,
                  icon: Icons.mail_outline,
                  keyboardType: TextInputType.emailAddress,
                  validator: (value) => _validateEmail(value, l10n),
                ),
                const SizedBox(height: 20),
                _buildLabel(l10n.password),
                const SizedBox(height: 8),
                _buildTextField(
                  controller: _passwordController,
                  hint: '••••••••',
                  icon: Icons.lock_outline,
                  obscureText: _obscurePassword,
                  validator: (value) => _validatePassword(value, l10n),
                  suffixIcon: IconButton(
                    icon: Icon(
                      _obscurePassword ? Icons.visibility_off_outlined : Icons.visibility_outlined,
                      color: _primaryBlue,
                    ),
                    onPressed: () => setState(() => _obscurePassword = !_obscurePassword),
                  ),
                ),
                if (!_isLogin) ...[
                  const SizedBox(height: 20),
                  _buildLabel(l10n.confirmPassword),
                  const SizedBox(height: 8),
                  _buildTextField(
                    controller: _confirmPasswordController,
                    hint: '••••••••',
                    icon: Icons.lock_outline,
                    obscureText: _obscureConfirmPassword,
                    validator: (value) {
                      if (value != _passwordController.text) {
                        return l10n.passwordsDoNotMatch;
                      }
                      return null;
                    },
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscureConfirmPassword
                            ? Icons.visibility_off_outlined
                            : Icons.visibility_outlined,
                        color: _primaryBlue,
                      ),
                      onPressed: () => setState(
                        () => _obscureConfirmPassword = !_obscureConfirmPassword,
                      ),
                    ),
                  ),
                ],
                if (_isLogin) ...[
                  const SizedBox(height: 12),
                  Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: TextButton(
                      onPressed: _forgotPassword,
                      child: Text(
                        l10n.forgotPassword,
                        style: const TextStyle(color: _primaryBlue, fontSize: 14),
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 12),
                _buildSubmitButton(l10n),
                const SizedBox(height: 20),
                _buildDivider(l10n),
                const SizedBox(height: 20),
                _buildGoogleButton(l10n),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildModeToggle(AppLocalizations l10n) {
    return Container(
      height: 56,
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: _lightBlueBg,
        borderRadius: BorderRadius.circular(28),
      ),
      child: Row(
        children: [
          Expanded(child: _toggleButton(l10n.login, _isLogin, () => _toggleMode(true))),
          Expanded(child: _toggleButton(l10n.signup, !_isLogin, () => _toggleMode(false))),
        ],
      ),
    );
  }

  Widget _toggleButton(String label, bool selected, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: selected ? _primaryBlue : Colors.transparent,
          borderRadius: BorderRadius.circular(24),
        ),
        child: Text(
          label,
          style: TextStyle(
            color: selected ? Colors.white : _primaryBlue,
            fontWeight: FontWeight.w700,
            fontSize: 15,
          ),
        ),
      ),
    );
  }

  Widget _buildLogo(AppLocalizations l10n) {
    return Column(
      children: [
        Image.asset(
          'assets/icon/icon.png',
          width: 100,
          height: 100,
        ),
        const SizedBox(height: 12),
        Text(
          l10n.appTagline,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w700,
            color: Color(0xFF0D2B4E),
          ),
        ),
      ],
    );
  }

  Widget _buildLabel(String text) {
    return Text(
      text,
      style: const TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w700,
        color: Color(0xFF0D2B4E),
      ),
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String hint,
    required IconData icon,
    bool obscureText = false,
    TextInputType? keyboardType,
    Widget? suffixIcon,
    String? Function(String?)? validator,
  }) {
    return TextFormField(
      controller: controller,
      obscureText: obscureText,
      keyboardType: keyboardType,
      validator: validator,
      style: const TextStyle(fontSize: 15),
      decoration: InputDecoration(
        hintText: hint,
        prefixIcon: Icon(icon, color: _primaryBlue),
        suffixIcon: suffixIcon,
        filled: true,
        fillColor: Colors.white,
        contentPadding: const EdgeInsets.symmetric(vertical: 16, horizontal: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide.none,
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: const BorderSide(color: _primaryBlue, width: 1.5),
        ),
        errorBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: Colors.red.shade400, width: 1.2),
        ),
      ),
    );
  }

  Widget _buildSubmitButton(AppLocalizations l10n) {
    return SizedBox(
      height: 54,
      child: ElevatedButton(
        onPressed: _isLoading ? null : _submit,
        style: ElevatedButton.styleFrom(
          backgroundColor: _primaryBlue,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
          elevation: 0,
        ),
        child: _isLoading
            ? const SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
              )
            : Text(
                _isLogin ? l10n.login : l10n.signup,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
      ),
    );
  }

  Widget _buildDivider(AppLocalizations l10n) {
    return Row(
      children: [
        Expanded(child: Divider(color: Colors.grey.shade400, thickness: 1)),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          child: Text(l10n.or, style: TextStyle(color: Colors.grey.shade600, fontSize: 13)),
        ),
        Expanded(child: Divider(color: Colors.grey.shade400, thickness: 1)),
      ],
    );
  }

  Widget _buildGoogleButton(AppLocalizations l10n) {
    return SizedBox(
      height: 54,
      child: OutlinedButton(
        onPressed: _isLoading ? null : _continueWithGoogle,
        style: OutlinedButton.styleFrom(
          backgroundColor: Colors.white,
          side: BorderSide(color: Colors.grey.shade300),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        ),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Replace with the official Google "G" logo asset for production, e.g.:
            // Image.asset('assets/images/google_logo.png', height: 20)
            const Icon(Icons.g_mobiledata, color: Colors.redAccent, size: 26),
            const SizedBox(width: 8),
            Text(
              l10n.continueWithGoogle,
              style: const TextStyle(
                color: Color(0xFF0D2B4E),
                fontSize: 15,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  String? _validateEmail(String? value, AppLocalizations l10n) {
    if (value == null || value.trim().isEmpty) return l10n.pleaseEnterEmail;
    final emailRegex = RegExp(r'^[\w\.\-]+@([\w\-]+\.)+[\w\-]{2,4}$');
    if (!emailRegex.hasMatch(value.trim())) return l10n.invalidEmailFormat;
    return null;
  }

  String? _validatePassword(String? value, AppLocalizations l10n) {
    if (value == null || value.isEmpty) return l10n.pleaseEnterPassword;
    if (value.length < 6) return l10n.passwordTooShort;
    return null;
  }
}