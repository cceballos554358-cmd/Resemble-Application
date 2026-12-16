import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/auth_provider.dart';
import '../../theme/colors.dart';
import '../../theme/dimensions.dart';
import '../../theme/typography.dart';
import '../../utils/validators.dart';
import '../shared/widgets/motion_widgets.dart';
import '../shared/widgets/resemble_logo.dart';
import 'login_view.dart';

class RegistrationView extends StatefulWidget {
  final VoidCallback? onAuthSuccess;

  const RegistrationView({super.key, this.onAuthSuccess});

  @override
  State<RegistrationView> createState() => _RegistrationViewState();
}

class _RegistrationViewState extends State<RegistrationView> {
  final _formKey = GlobalKey<FormState>();
  final _fullNameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _contactCtrl = TextEditingController();
  final _passwordCtrl = TextEditingController();
  bool _obscurePassword = true;

  @override
  void dispose() {
    _fullNameCtrl.dispose();
    _emailCtrl.dispose();
    _contactCtrl.dispose();
    _passwordCtrl.dispose();
    super.dispose();
  }

  Future<void> _handleRegister() async {
    if (!_formKey.currentState!.validate()) return;

    final auth = Provider.of<AuthProvider>(context, listen: false);
    final success = await auth.register(
      fullName: _fullNameCtrl.text.trim(),
      email: _emailCtrl.text.trim(),
      password: _passwordCtrl.text.trim(),
      contactNumber: _contactCtrl.text.trim(),
    );

    if (mounted) {
      if (success) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Account created! Please check your email for a verification link.',
            ),
            backgroundColor: context.appPalette.statusApproved,
          ),
        );
        if (widget.onAuthSuccess != null) {
          widget.onAuthSuccess!();
        } else {
          Navigator.of(context).pop();
        }
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(auth.errorMessage ?? 'Registration failed'),
            backgroundColor: context.appPalette.statusRejected,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthProvider>(context);

    return Scaffold(
      backgroundColor: context.appPalette.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(
            horizontal: AppDimensions.xl,
            vertical: AppDimensions.md,
          ),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                TextButton.icon(
                  onPressed: () => Navigator.of(context).maybePop(),
                  style: TextButton.styleFrom(
                    padding: EdgeInsets.zero,
                    foregroundColor: context.appPalette.textSecondary,
                  ),
                  icon: const Icon(Icons.arrow_back_rounded, size: 18),
                  label: const Text(
                    'Back to browsing',
                    style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500),
                  ),
                ),
                const SizedBox(height: AppDimensions.md),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const ResembleLogo(height: 28),
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: context.appPalette.lavenderSurface,
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: Icon(
                        Icons.verified_user_outlined,
                        color: context.appPalette.primary,
                        size: 22,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: AppDimensions.xl),
                Text(
                  'Make it official.',
                  style: TextStyle(
                    fontSize: 30,
                    fontWeight: FontWeight.w600,
                    fontFamily: 'Inter',
                    color: context.appPalette.textPrimary,
                    letterSpacing: -0.5,
                  ),
                ),
                const SizedBox(height: AppDimensions.xs),
                Text(
                  'One account for your bookings, messages, and every character you become.',
                  style: context.appTypography.bodySecondary.copyWith(
                    fontSize: 14.5,
                    height: 1.5,
                  ),
                ),
                const SizedBox(height: AppDimensions.xl),

                // Full Name
                Text('Full Name', style: context.appTypography.heading3),
                const SizedBox(height: AppDimensions.xs),
                TextFormField(
                  controller: _fullNameCtrl,
                  validator: (val) =>
                      Validators.validateRequired(val, 'Full Name'),
                  decoration: InputDecoration(
                    hintText: 'e.g. Maria Santos',
                    prefixIcon: Icon(
                      Icons.person_outline_rounded,
                      color: context.appPalette.textMuted,
                    ),
                  ),
                ),
                const SizedBox(height: AppDimensions.lg),

                // Email
                Text('Email Address', style: context.appTypography.heading3),
                const SizedBox(height: AppDimensions.xs),
                TextFormField(
                  controller: _emailCtrl,
                  keyboardType: TextInputType.emailAddress,
                  validator: Validators.validateEmail,
                  decoration: InputDecoration(
                    hintText: 'name@example.com',
                    prefixIcon: Icon(
                      Icons.email_outlined,
                      color: context.appPalette.textMuted,
                    ),
                  ),
                ),
                const SizedBox(height: AppDimensions.lg),

                // Contact Number
                Text('Contact Number', style: context.appTypography.heading3),
                const SizedBox(height: AppDimensions.xs),
                TextFormField(
                  controller: _contactCtrl,
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(
                    hintText: 'e.g. +63 912 345 6789',
                    prefixIcon: Icon(
                      Icons.phone_outlined,
                      color: context.appPalette.textMuted,
                    ),
                  ),
                ),
                const SizedBox(height: AppDimensions.lg),

                // Password
                Text('Password', style: context.appTypography.heading3),
                const SizedBox(height: AppDimensions.xs),
                TextFormField(
                  controller: _passwordCtrl,
                  obscureText: _obscurePassword,
                  validator: Validators.validatePassword,
                  decoration: InputDecoration(
                    hintText: 'Minimum 6 characters',
                    prefixIcon: Icon(
                      Icons.lock_outline_rounded,
                      color: context.appPalette.textMuted,
                    ),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscurePassword
                            ? Icons.visibility_outlined
                            : Icons.visibility_off_outlined,
                        color: context.appPalette.textMuted,
                      ),
                      onPressed: () {
                        setState(() => _obscurePassword = !_obscurePassword);
                      },
                    ),
                  ),
                ),
                const SizedBox(height: AppDimensions.xxl),

                // Gradient Submit button
                PressableScale(
                  onTap: auth.isLoading ? null : _handleRegister,
                  pressedScale: 0.98,
                  child: Container(
                    width: double.infinity,
                    height: 54,
                    decoration: BoxDecoration(
                      gradient: auth.isLoading
                          ? null
                          : context.appPalette.brandGradient,
                      color: auth.isLoading ? context.appPalette.border : null,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Center(
                      child: auth.isLoading
                          ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Text(
                              'Create account & continue',
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: Colors.white,
                              ),
                            ),
                    ),
                  ),
                ),
                const SizedBox(height: AppDimensions.lg),

                // Login shortcut
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      'Already have an account?',
                      style: context.appTypography.bodySecondary,
                    ),
                    TextButton(
                      onPressed: () {
                        Navigator.of(context).pushReplacement(
                          MaterialPageRoute(
                            builder: (_) =>
                                LoginView(onAuthSuccess: widget.onAuthSuccess),
                          ),
                        );
                      },
                      child: const Text('Log In'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
