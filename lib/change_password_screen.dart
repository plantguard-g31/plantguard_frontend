import 'package:flutter/material.dart';

import 'api_service.dart';
import 'app_colors.dart';
import 'login_screen.dart';
import 'widgets/shared_widgets.dart';

class ChangePasswordScreen extends StatefulWidget {
  const ChangePasswordScreen({super.key});

  @override
  State<ChangePasswordScreen> createState() => _ChangePasswordScreenState();
}

class _ChangePasswordScreenState extends State<ChangePasswordScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  final TextEditingController _currentPasswordController =
      TextEditingController();

  final TextEditingController _newPasswordController = TextEditingController();

  final TextEditingController _confirmPasswordController =
      TextEditingController();

  bool _isLoading = false;

  @override
  void dispose() {
    _currentPasswordController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  String? _validateCurrentPassword(String? value) {
    final String password = value ?? '';

    if (password.isEmpty) {
      return 'Current password is required.';
    }

    if (password.length < 8) {
      return 'Current password must contain at least 8 characters.';
    }

    return null;
  }

  String? _validateNewPassword(String? value) {
    final String password = value ?? '';

    if (password.isEmpty) {
      return 'New password is required.';
    }

    if (password.length < 8) {
      return 'New password must contain at least 8 characters.';
    }

    if (password == _currentPasswordController.text) {
      return 'New password must be different from your current password.';
    }

    return null;
  }

  String? _validateConfirmPassword(String? value) {
    final String password = value ?? '';

    if (password.isEmpty) {
      return 'Please confirm your new password.';
    }

    if (password != _newPasswordController.text) {
      return 'New password and confirmation do not match.';
    }

    return null;
  }

  Future<void> _submitChangePassword() async {
    FocusScope.of(context).unfocus();

    if (_isLoading) {
      return;
    }

    final bool isValid = _formKey.currentState?.validate() ?? false;

    if (!isValid) {
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final String message = await ApiService.changePassword(
        currentPassword: _currentPasswordController.text,
        newPassword: _newPasswordController.text,
        confirmPassword: _confirmPasswordController.text,
      );

      await ApiService.logout();

      if (!mounted) {
        return;
      }

      await _showSuccessDialog(message);

      if (!mounted) {
        return;
      }

      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(builder: (context) => const LoginScreen()),
        (Route<dynamic> route) => false,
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

  Future<void> _showSuccessDialog(String message) async {
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) {
        return AlertDialog(
          backgroundColor: AppColors.cardBg,
          surfaceTintColor: Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(22),
            side: const BorderSide(color: AppColors.borderColor),
          ),
          icon: const Icon(
            Icons.check_circle_outline,
            color: AppColors.green,
            size: 54,
          ),
          title: const Text(
            'Password Changed',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: Colors.white,
              fontSize: 21,
              fontWeight: FontWeight.w800,
            ),
          ),
          content: Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: AppColors.labelColor,
              fontSize: 14,
              height: 1.45,
            ),
          ),
          actionsAlignment: MainAxisAlignment.center,
          actions: [
            SizedBox(
              width: 180,
              child: AppPrimaryButton(
                label: 'LOGIN AGAIN',
                icon: Icons.login,
                height: 48,
                onPressed: () {
                  Navigator.pop(dialogContext);
                },
              ),
            ),
          ],
        );
      },
    );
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
        appBar: AppPageAppBar(title: 'Change Password', onBack: _goBack),
        body: SafeArea(
          top: false,
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 30),
            child: Form(
              key: _formKey,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildHeaderCard(),

                  const SizedBox(height: 28),

                  const AppFieldLabel(text: 'Current Password'),

                  AppPasswordField(
                    controller: _currentPasswordController,
                    hintText: 'Enter your current password',
                    textInputAction: TextInputAction.next,
                    autofillHints: const [AutofillHints.password],
                    validator: _validateCurrentPassword,
                    enabled: !_isLoading,
                    onChanged: (_) {
                      if (_newPasswordController.text.isNotEmpty) {
                        _formKey.currentState?.validate();
                      }
                    },
                  ),

                  const SizedBox(height: 20),

                  const AppFieldLabel(text: 'New Password'),

                  AppPasswordField(
                    controller: _newPasswordController,
                    hintText: 'Minimum 8 characters',
                    textInputAction: TextInputAction.next,
                    autofillHints: const [AutofillHints.newPassword],
                    validator: _validateNewPassword,
                    enabled: !_isLoading,
                    onChanged: (_) {
                      if (_confirmPasswordController.text.isNotEmpty) {
                        _formKey.currentState?.validate();
                      }
                    },
                  ),

                  const SizedBox(height: 20),

                  const AppFieldLabel(text: 'Confirm New Password'),

                  AppPasswordField(
                    controller: _confirmPasswordController,
                    hintText: 'Re-enter your new password',
                    textInputAction: TextInputAction.done,
                    autofillHints: const [AutofillHints.newPassword],
                    validator: _validateConfirmPassword,
                    enabled: !_isLoading,
                    onSubmitted: (_) {
                      _submitChangePassword();
                    },
                  ),

                  const SizedBox(height: 18),

                  const AppGlassCard(
                    backgroundColor: Color(0x1411B8FF),
                    borderColor: Color(0x594FC3F7),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Icon(
                          Icons.info_outline,
                          color: Colors.lightBlueAccent,
                          size: 20,
                        ),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            'Your new password must contain at least 8 characters and must be different from your current password. You will need to log in again after changing it.',
                            style: TextStyle(
                              color: AppColors.labelColor,
                              fontSize: 12.5,
                              height: 1.45,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 28),

                  AppPrimaryButton(
                    label: 'CHANGE PASSWORD',
                    loadingLabel: 'CHANGING PASSWORD...',
                    icon: Icons.lock_reset,
                    isLoading: _isLoading,
                    height: 56,
                    onPressed: _submitChangePassword,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeaderCard() {
    return const AppElevatedGlassCard(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppIconBox(
            icon: Icons.lock_reset,
            size: 58,
            iconSize: 30,
            borderRadius: 18,
            glow: true,
          ),

          SizedBox(width: 16),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Secure Your Account',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),

                SizedBox(height: 7),

                Text(
                  'Verify your current password and choose a secure new password.',
                  style: TextStyle(
                    color: AppColors.labelColor,
                    fontSize: 13,
                    height: 1.45,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
