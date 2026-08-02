import 'package:flutter/material.dart';

import 'api_service.dart';
import 'app_colors.dart';
import 'reset_password_screen.dart';
import 'widgets/shared_widgets.dart';

class ForgotPasswordScreen extends StatefulWidget {
  const ForgotPasswordScreen({super.key, this.initialEmail = ''});

  final String initialEmail;

  @override
  State<ForgotPasswordScreen> createState() => _ForgotPasswordScreenState();
}

class _ForgotPasswordScreenState extends State<ForgotPasswordScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  late final TextEditingController _emailController;

  bool _isLoading = false;

  @override
  void initState() {
    super.initState();

    _emailController = TextEditingController(text: widget.initialEmail);
  }

  @override
  void dispose() {
    _emailController.dispose();
    super.dispose();
  }

  String? _validateEmail(String? value) {
    final String email = value?.trim() ?? '';

    if (email.isEmpty) {
      return 'Please enter your email address.';
    }

    final RegExp emailPattern = RegExp(
      r'^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$',
    );

    if (!emailPattern.hasMatch(email)) {
      return 'Please enter a valid email address.';
    }

    return null;
  }

  Future<void> _sendResetCode() async {
    FocusScope.of(context).unfocus();

    if (_isLoading) {
      return;
    }

    final bool isValid = _formKey.currentState?.validate() ?? false;

    if (!isValid) {
      return;
    }

    final String email = _emailController.text.trim().toLowerCase();

    setState(() {
      _isLoading = true;
    });

    try {
      final String message = await ApiService.forgotPassword(email: email);

      if (!mounted) {
        return;
      }

      showAppSnackBar(context, message);

      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => ResetPasswordScreen(email: email),
        ),
      );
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

  void _goBack() {
    if (_isLoading) {
      return;
    }

    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !_isLoading,
      child: AppScreen(
        resizeToAvoidBottomInset: true,
        appBar: AppPageAppBar(title: 'Forgot Password', onBack: _goBack),
        body: SafeArea(
          top: false,
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
            child: Form(
              key: _formKey,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 20),

                  const AppHeroHeader(
                    title: 'Reset your password',
                    subtitle:
                        'Enter your registered email address. We will send a six-digit reset code to your email.',
                    icon: Icons.lock_reset,
                    iconSize: 50,
                    boxSize: 92,
                  ),

                  const SizedBox(height: 34),

                  _buildResetCard(),

                  const SizedBox(height: 18),

                  TextButton.icon(
                    onPressed: _isLoading ? null : _goBack,
                    icon: const Icon(Icons.arrow_back, color: AppColors.green),
                    label: const Text(
                      'Back to Login',
                      style: TextStyle(
                        color: AppColors.green,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildResetCard() {
    return AppElevatedGlassCard(
      child: AutofillGroup(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              'Recovery email',
              style: TextStyle(
                color: Colors.white,
                fontSize: 21,
                fontWeight: FontWeight.w800,
              ),
            ),

            const SizedBox(height: 6),

            const Text(
              'We will send your password reset code to this address.',
              style: TextStyle(
                color: AppColors.labelColor,
                fontSize: 13,
                height: 1.4,
              ),
            ),

            const SizedBox(height: 24),

            const AppFieldLabel(text: 'Email Address'),

            AppTextField(
              controller: _emailController,
              hintText: 'farmer@example.com',
              prefixIcon: Icons.email_outlined,
              keyboardType: TextInputType.emailAddress,
              textInputAction: TextInputAction.done,
              autofillHints: const [
                AutofillHints.email,
                AutofillHints.username,
              ],
              validator: _validateEmail,
              enabled: !_isLoading,
              onSubmitted: (_) {
                _sendResetCode();
              },
            ),

            const SizedBox(height: 26),

            AppPrimaryButton(
              label: 'SEND RESET CODE',
              loadingLabel: 'SENDING CODE...',
              icon: Icons.send_outlined,
              isLoading: _isLoading,
              onPressed: _sendResetCode,
            ),
          ],
        ),
      ),
    );
  }
}
