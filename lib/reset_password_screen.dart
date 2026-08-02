import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'api_service.dart';
import 'app_colors.dart';
import 'widgets/shared_widgets.dart';

class ResetPasswordScreen extends StatefulWidget {
  const ResetPasswordScreen({super.key, required this.email});

  final String email;

  @override
  State<ResetPasswordScreen> createState() => _ResetPasswordScreenState();
}

class _ResetPasswordScreenState extends State<ResetPasswordScreen> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  final TextEditingController _otpController = TextEditingController();

  final TextEditingController _newPasswordController = TextEditingController();

  final TextEditingController _confirmPasswordController =
      TextEditingController();

  bool _isLoading = false;
  bool _isResending = false;

  int _resendSeconds = 60;
  Timer? _resendTimer;

  @override
  void initState() {
    super.initState();
    _startResendTimer(updateScreen: false);
  }

  @override
  void dispose() {
    _resendTimer?.cancel();
    _otpController.dispose();
    _newPasswordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  void _startResendTimer({bool updateScreen = true}) {
    _resendTimer?.cancel();
    _resendSeconds = 60;

    if (updateScreen && mounted) {
      setState(() {});
    }

    _resendTimer = Timer.periodic(const Duration(seconds: 1), (Timer timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }

      if (_resendSeconds <= 1) {
        timer.cancel();

        setState(() {
          _resendSeconds = 0;
        });

        return;
      }

      setState(() {
        _resendSeconds--;
      });
    });
  }

  String? _validateOtp(String? value) {
    final String otp = value?.trim() ?? '';

    if (otp.isEmpty) {
      return 'Please enter the reset code.';
    }

    if (!RegExp(r'^\d{6}$').hasMatch(otp)) {
      return 'Reset code must contain exactly six digits.';
    }

    return null;
  }

  String? _validatePassword(String? value) {
    final String password = value ?? '';

    if (password.isEmpty) {
      return 'Please enter a new password.';
    }

    if (password.length < 8) {
      return 'Password must be at least 8 characters.';
    }

    return null;
  }

  String? _validateConfirmPassword(String? value) {
    final String password = value ?? '';

    if (password.isEmpty) {
      return 'Please confirm your new password.';
    }

    if (password != _newPasswordController.text) {
      return 'Passwords do not match.';
    }

    return null;
  }

  Future<void> _resetPassword() async {
    FocusScope.of(context).unfocus();

    if (_isLoading || _isResending) {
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
      final String message = await ApiService.resetPassword(
        email: widget.email,
        otpCode: _otpController.text.trim(),
        newPassword: _newPasswordController.text,
        confirmNewPassword: _confirmPasswordController.text,
      );

      if (!mounted) {
        return;
      }

      _resendTimer?.cancel();

      await _showSuccessDialog(message);

      if (!mounted) {
        return;
      }

      Navigator.of(context).popUntil((Route<dynamic> route) => route.isFirst);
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

  Future<void> _resendCode() async {
    if (_isResending || _isLoading || _resendSeconds > 0) {
      return;
    }

    setState(() {
      _isResending = true;
    });

    try {
      final String message = await ApiService.forgotPassword(
        email: widget.email,
      );

      if (!mounted) {
        return;
      }

      _otpController.clear();
      _startResendTimer();

      showAppSnackBar(context, message);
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
          _isResending = false;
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
            'Password Reset Successful',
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
              width: 170,
              child: AppPrimaryButton(
                label: 'LOGIN NOW',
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
    if (_isLoading || _isResending) {
      return;
    }

    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final bool isBusy = _isLoading || _isResending;

    return PopScope(
      canPop: !isBusy,
      child: AppScreen(
        resizeToAvoidBottomInset: true,
        appBar: AppPageAppBar(title: 'Reset Password', onBack: _goBack),
        body: SafeArea(
          top: false,
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
            child: Form(
              key: _formKey,
              autovalidateMode: AutovalidateMode.onUserInteraction,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const SizedBox(height: 16),

                  AppHeroHeader(
                    title: 'Check your email',
                    subtitle:
                        'Enter the six-digit reset code sent to\n${widget.email}',
                    icon: Icons.mark_email_read_outlined,
                    iconSize: 48,
                    boxSize: 90,
                  ),

                  const SizedBox(height: 32),

                  _buildResetCard(),

                  const SizedBox(height: 14),

                  _buildResendButton(),

                  const SizedBox(height: 8),

                  const Text(
                    'The reset code expires after 15 minutes.',
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: AppColors.labelColor,
                      fontSize: 12,
                      height: 1.4,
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
              'Create a new password',
              style: TextStyle(
                color: Colors.white,
                fontSize: 21,
                fontWeight: FontWeight.w800,
              ),
            ),

            const SizedBox(height: 6),

            const Text(
              'Enter your reset code and choose a secure new password.',
              style: TextStyle(
                color: AppColors.labelColor,
                fontSize: 13,
                height: 1.4,
              ),
            ),

            const SizedBox(height: 24),

            const AppFieldLabel(text: 'Reset Code'),

            AppTextField(
              controller: _otpController,
              hintText: '000000',
              prefixIcon: Icons.password,
              keyboardType: TextInputType.number,
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.oneTimeCode],
              inputFormatters: [
                FilteringTextInputFormatter.digitsOnly,
                LengthLimitingTextInputFormatter(6),
              ],
              maxLength: 6,
              textAlign: TextAlign.center,
              validator: _validateOtp,
              enabled: !_isLoading,
            ),

            const SizedBox(height: 18),

            const AppFieldLabel(text: 'New Password'),

            AppPasswordField(
              controller: _newPasswordController,
              hintText: 'Minimum 8 characters',
              textInputAction: TextInputAction.next,
              autofillHints: const [AutofillHints.newPassword],
              validator: _validatePassword,
              enabled: !_isLoading,
              onChanged: (_) {
                if (_confirmPasswordController.text.isNotEmpty) {
                  _formKey.currentState?.validate();
                }
              },
            ),

            const SizedBox(height: 18),

            const AppFieldLabel(text: 'Confirm New Password'),

            AppPasswordField(
              controller: _confirmPasswordController,
              hintText: 'Re-enter your password',
              textInputAction: TextInputAction.done,
              autofillHints: const [AutofillHints.newPassword],
              validator: _validateConfirmPassword,
              enabled: !_isLoading,
              onSubmitted: (_) {
                _resetPassword();
              },
            ),

            const SizedBox(height: 12),

            const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.info_outline, color: AppColors.green, size: 17),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    'Your password must contain at least 8 characters.',
                    style: TextStyle(
                      color: AppColors.labelColor,
                      fontSize: 12,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 26),

            AppPrimaryButton(
              label: 'RESET PASSWORD',
              loadingLabel: 'RESETTING PASSWORD...',
              icon: Icons.lock_reset,
              isLoading: _isLoading,
              onPressed: _resetPassword,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResendButton() {
    if (_isResending) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: 12),
          child: SizedBox(
            width: 20,
            height: 20,
            child: CircularProgressIndicator(
              color: AppColors.green,
              strokeWidth: 2,
            ),
          ),
        ),
      );
    }

    final bool canResend = _resendSeconds == 0 && !_isLoading;

    return TextButton.icon(
      onPressed: canResend ? _resendCode : null,
      icon: Icon(
        Icons.refresh,
        color: canResend ? AppColors.green : AppColors.hintColor,
        size: 19,
      ),
      label: Text(
        _resendSeconds > 0
            ? 'Resend code in $_resendSeconds seconds'
            : 'Resend code',
        style: TextStyle(
          color: canResend ? AppColors.green : AppColors.labelColor,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}
