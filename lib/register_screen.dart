import 'package:flutter/material.dart';

import 'api_service.dart';
import 'app_colors.dart';
import 'widgets/shared_widgets.dart';

class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  final TextEditingController _nameController = TextEditingController();

  final TextEditingController _emailController = TextEditingController();

  final TextEditingController _passwordController = TextEditingController();

  final TextEditingController _confirmController = TextEditingController();

  bool _isLoading = false;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _passwordController.dispose();
    _confirmController.dispose();
    super.dispose();
  }

  Future<void> _handleRegister() async {
    FocusScope.of(context).unfocus();

    if (_isLoading) {
      return;
    }

    final bool isValid = _formKey.currentState?.validate() ?? false;

    if (!isValid) {
      return;
    }

    final String name = _nameController.text.trim();

    final String email = _emailController.text.trim().toLowerCase();

    final String password = _passwordController.text;

    final String confirmPassword = _confirmController.text;

    setState(() {
      _isLoading = true;
    });

    try {
      await ApiService.register(
        name: name,
        email: email,
        password: password,
        confirmPassword: confirmPassword,
      );

      if (!mounted) {
        return;
      }

      showAppSnackBar(context, 'Account created successfully. Please log in.');

      Navigator.pop(context);
    } catch (error) {
      if (!mounted) {
        return;
      }

      showAppSnackBar(
        context,
        error.toString().replaceFirst('Exception: ', ''),
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  String? _validateName(String? value) {
    final String name = value?.trim() ?? '';

    if (name.isEmpty) {
      return 'Full name is required.';
    }

    if (name.length < 2) {
      return 'Enter a valid full name.';
    }

    return null;
  }

  String? _validateEmail(String? value) {
    final String email = value?.trim() ?? '';

    if (email.isEmpty) {
      return 'Email address is required.';
    }

    final RegExp emailPattern = RegExp(
      r'^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$',
    );

    if (!emailPattern.hasMatch(email)) {
      return 'Enter a valid email address.';
    }

    return null;
  }

  String? _validatePassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Password is required.';
    }

    return null;
  }

  String? _validateConfirmPassword(String? value) {
    if (value == null || value.isEmpty) {
      return 'Confirm your password.';
    }

    if (value != _passwordController.text) {
      return 'Passwords do not match.';
    }

    return null;
  }

  void _openPrivacyPolicy() {
    showAppSnackBar(context, 'Privacy Policy will be added later.');
  }

  void _openTermsOfService() {
    showAppSnackBar(context, 'Terms of Service will be added later.');
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_isLoading,
      child: AppScreen(
        resizeToAvoidBottomInset: true,
        appBar: AppPageAppBar(
          title: '',
          onBack: _isLoading
              ? () {}
              : () {
                  Navigator.pop(context);
                },
        ),
        body: SafeArea(
          top: false,
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
            child: Column(
              children: [
                const AppHeroHeader(
                  title: 'Join PlantGuard',
                  subtitle: 'Create an account to protect your crops',
                  iconWidget: Stack(
                    alignment: Alignment.center,
                    children: [
                      Icon(
                        Icons.shield_outlined,
                        color: AppColors.green,
                        size: 52,
                      ),
                      Icon(Icons.person, color: AppColors.green, size: 24),
                    ],
                  ),
                ),

                const SizedBox(height: 30),

                _buildRegisterCard(),

                const SizedBox(height: 24),

                _buildLoginLink(),

                const SizedBox(height: 16),

                _buildPolicyLinks(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildRegisterCard() {
    return AppElevatedGlassCard(
      child: Form(
        key: _formKey,
        autovalidateMode: AutovalidateMode.onUserInteraction,
        child: AutofillGroup(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                'Create your account',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 22,
                  fontWeight: FontWeight.w800,
                ),
              ),

              const SizedBox(height: 6),

              const Text(
                'Enter your information below',
                style: TextStyle(color: AppColors.labelColor, fontSize: 13),
              ),

              const SizedBox(height: 24),

              const AppFieldLabel(text: 'Full Name'),

              AppTextField(
                controller: _nameController,
                hintText: 'e.g. Biraj Khadka',
                prefixIcon: Icons.person_outline,
                textCapitalization: TextCapitalization.words,
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.name],
                validator: _validateName,
                enabled: !_isLoading,
                autocorrect: true,
                enableSuggestions: true,
              ),

              const SizedBox(height: 18),

              const AppFieldLabel(text: 'Email Address'),

              AppTextField(
                controller: _emailController,
                hintText: 'farmer@example.com',
                prefixIcon: Icons.mail_outline,
                keyboardType: TextInputType.emailAddress,
                textInputAction: TextInputAction.next,
                autofillHints: const [
                  AutofillHints.email,
                  AutofillHints.newUsername,
                ],
                validator: _validateEmail,
                enabled: !_isLoading,
              ),

              const SizedBox(height: 18),

              const AppFieldLabel(text: 'Password'),

              AppPasswordField(
                controller: _passwordController,
                hintText: '••••••••',
                textInputAction: TextInputAction.next,
                autofillHints: const [AutofillHints.newPassword],
                validator: _validatePassword,
                enabled: !_isLoading,
                onChanged: (_) {
                  if (_confirmController.text.isNotEmpty) {
                    _formKey.currentState?.validate();
                  }
                },
              ),

              const SizedBox(height: 18),

              const AppFieldLabel(text: 'Confirm Password'),

              AppPasswordField(
                controller: _confirmController,
                hintText: '••••••••',
                textInputAction: TextInputAction.done,
                autofillHints: const [AutofillHints.newPassword],
                validator: _validateConfirmPassword,
                enabled: !_isLoading,
                onSubmitted: (_) {
                  _handleRegister();
                },
              ),

              const SizedBox(height: 26),

              AppPrimaryButton(
                label: 'CREATE ACCOUNT',
                loadingLabel: 'CREATING ACCOUNT...',
                icon: Icons.person_add_outlined,
                isLoading: _isLoading,
                onPressed: _handleRegister,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLoginLink() {
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      children: [
        const Text(
          'Already have an account? ',
          style: TextStyle(color: AppColors.labelColor, fontSize: 14),
        ),
        TextButton(
          onPressed: _isLoading
              ? null
              : () {
                  Navigator.pop(context);
                },
          style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          child: const Text(
            'Log in',
            style: TextStyle(
              color: AppColors.green,
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildPolicyLinks() {
    return Wrap(
      alignment: WrapAlignment.center,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 8,
      runSpacing: 8,
      children: [
        TextButton(
          onPressed: _isLoading ? null : _openPrivacyPolicy,
          style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          child: const Text(
            'PRIVACY POLICY',
            style: TextStyle(
              color: AppColors.hintColor,
              fontSize: 10,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.8,
            ),
          ),
        ),
        const Text(
          '•',
          style: TextStyle(color: AppColors.hintColor, fontSize: 10),
        ),
        TextButton(
          onPressed: _isLoading ? null : _openTermsOfService,
          style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          child: const Text(
            'TERMS OF SERVICE',
            style: TextStyle(
              color: AppColors.hintColor,
              fontSize: 10,
              fontWeight: FontWeight.w600,
              letterSpacing: 0.8,
            ),
          ),
        ),
      ],
    );
  }
}
