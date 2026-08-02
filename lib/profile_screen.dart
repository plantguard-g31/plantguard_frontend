import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'api_service.dart';
import 'app_colors.dart';
import 'change_password_screen.dart';
import 'farmer_dashboard.dart';
import 'history_screen.dart';
import 'login_screen.dart';
import 'scan_screen.dart';
import 'services/notification_service.dart';
import 'user_cache.dart';
import 'widgets/shared_widgets.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  String userName = 'Loading...';
  String userEmail = '';
  String userRole = 'Farmer';
  String? profilePhotoUrl;

  String selectedLanguage = 'en';

  bool isLoadingProfile = true;
  bool isUploadingPhoto = false;
  bool isUpdatingLanguage = false;

  bool notificationsEnabled = false;
  bool isLoadingNotificationStatus = true;
  bool isUpdatingNotifications = false;

  @override
  void initState() {
    super.initState();

    loadCachedUser();
    loadUserProfile();
    loadNotificationStatus();
  }

  Future<void> loadCachedUser() async {
    final Map<String, dynamic> cached = await UserCache.getUser();

    if (!mounted) {
      return;
    }

    setState(() {
      userName = cached['name']?.toString() ?? 'User';
      profilePhotoUrl = cached['photo_url']?.toString();
    });
  }

  Future<void> loadUserProfile() async {
    try {
      final Map<String, dynamic> user = await ApiService.getCurrentUser();

      if (!mounted) {
        return;
      }

      final String backendLanguage =
          user['language_pref']?.toString() ?? ApiService.currentLanguage;

      setState(() {
        userName = user['name']?.toString() ?? 'User';
        userEmail = user['email']?.toString() ?? '';
        userRole = user['role']?.toString() ?? 'Farmer';

        profilePhotoUrl = user['profile_picture_url']?.toString();

        selectedLanguage = backendLanguage == 'ne' ? 'ne' : 'en';

        isLoadingProfile = false;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }

      setState(() {
        isLoadingProfile = false;
      });

      showMessage(
        error.toString().replaceFirst('Exception: ', ''),
        isError: true,
      );
    }
  }

  Future<void> loadNotificationStatus() async {
    if (mounted) {
      setState(() {
        isLoadingNotificationStatus = true;
      });
    }

    try {
      final bool enabled = await ApiService.getNotificationsEnabled();

      if (!mounted) {
        return;
      }

      setState(() {
        notificationsEnabled = enabled;
        isLoadingNotificationStatus = false;
      });
    } catch (error) {
      debugPrint('Could not load notification status: $error');

      if (!mounted) {
        return;
      }

      setState(() {
        notificationsEnabled = false;
        isLoadingNotificationStatus = false;
      });
    }
  }

  Future<void> toggleNotifications(bool enabled) async {
    if (isUpdatingNotifications) {
      return;
    }

    setState(() {
      isUpdatingNotifications = true;
    });

    try {
      if (enabled) {
        final bool enabledSuccessfully = await NotificationService.instance
            .enableNotifications();

        if (!enabledSuccessfully) {
          throw Exception(
            'Notification permission was not granted. '
            'Please allow notifications from the Android app settings.',
          );
        }
      } else {
        await NotificationService.instance.disableNotifications();
      }

      if (!mounted) {
        return;
      }

      setState(() {
        notificationsEnabled = enabled;
      });

      showMessage(
        enabled ? 'Notifications turned on.' : 'Notifications turned off.',
        isError: false,
      );
    } catch (error) {
      if (!mounted) {
        return;
      }

      showMessage(
        error.toString().replaceFirst('Exception: ', ''),
        isError: true,
      );

      await loadNotificationStatus();
    } finally {
      if (mounted) {
        setState(() {
          isUpdatingNotifications = false;
        });
      }
    }
  }

  Future<void> refreshProfile() async {
    await Future.wait<void>(<Future<void>>[
      loadUserProfile(),
      loadNotificationStatus(),
    ]);
  }

  String get languageDisplayName {
    return selectedLanguage == 'ne' ? 'नेपाली' : 'English';
  }

  Future<void> updateLanguage(String languageCode) async {
    if (isUpdatingLanguage || languageCode == selectedLanguage) {
      return;
    }

    setState(() {
      isUpdatingLanguage = true;
    });

    try {
      final String message = await ApiService.updateLanguagePreference(
        languageCode: languageCode,
      );

      if (!mounted) {
        return;
      }

      final String savedLanguage = ApiService.currentLanguage;

      setState(() {
        selectedLanguage = savedLanguage == 'ne' ? 'ne' : 'en';
      });

      showMessage(message, isError: false);
    } catch (error) {
      if (!mounted) {
        return;
      }

      showMessage(
        error.toString().replaceFirst('Exception: ', ''),
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() {
          isUpdatingLanguage = false;
        });
      }
    }
  }

  void showLanguageOptions() {
    if (isUpdatingLanguage) {
      return;
    }

    showModalBottomSheet<void>(
      context: context,
      backgroundColor: AppColors.cardBg,
      barrierColor: Colors.black.withValues(alpha: 0.65),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (BuildContext sheetContext) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(18, 12, 18, 22),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Center(
                  child: Container(
                    width: 42,
                    height: 4,
                    decoration: BoxDecoration(
                      color: AppColors.borderColor,
                      borderRadius: BorderRadius.circular(20),
                    ),
                  ),
                ),

                const SizedBox(height: 22),

                const Text(
                  'Select Language',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 21,
                    fontWeight: FontWeight.w800,
                  ),
                ),

                const SizedBox(height: 7),

                const Text(
                  'Choose the language for diagnosis and treatment information.',
                  style: TextStyle(
                    color: AppColors.labelColor,
                    fontSize: 13,
                    height: 1.4,
                  ),
                ),

                const SizedBox(height: 20),

                _buildLanguageOption(
                  sheetContext: sheetContext,
                  languageCode: 'en',
                  title: 'English',
                  subtitle:
                      'Show diagnosis and treatment information in English',
                ),

                const SizedBox(height: 11),

                _buildLanguageOption(
                  sheetContext: sheetContext,
                  languageCode: 'ne',
                  title: 'नेपाली',
                  subtitle: 'निदान र उपचार जानकारी नेपालीमा देखाउनुहोस्',
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildLanguageOption({
    required BuildContext sheetContext,
    required String languageCode,
    required String title,
    required String subtitle,
  }) {
    final bool isSelected = selectedLanguage == languageCode;

    return AppGlassCard(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      borderRadius: 16,
      backgroundColor: isSelected
          ? AppColors.green.withValues(alpha: 0.12)
          : AppUiTokens.glassInput,
      borderColor: isSelected ? AppColors.green : AppColors.borderColor,
      onTap: () {
        Navigator.pop(sheetContext);
        updateLanguage(languageCode);
      },
      child: Row(
        children: <Widget>[
          AppIconBox(
            icon: Icons.language,
            size: 44,
            iconSize: 23,
            borderRadius: 14,
            iconColor: isSelected ? AppUiTokens.darkText : AppColors.green,
            backgroundColor: isSelected
                ? AppColors.green
                : AppColors.green.withValues(alpha: 0.10),
            borderColor: isSelected
                ? AppColors.green
                : AppColors.green.withValues(alpha: 0.30),
          ),

          const SizedBox(width: 14),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  title,
                  style: TextStyle(
                    color: isSelected ? AppColors.green : Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),

                const SizedBox(height: 4),

                Text(
                  subtitle,
                  style: const TextStyle(
                    color: AppColors.labelColor,
                    fontSize: 12,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),

          if (isSelected)
            const Icon(Icons.check_circle, color: AppColors.green),
        ],
      ),
    );
  }

  Future<void> pickAndUploadProfilePhoto(ImageSource source) async {
    if (isUploadingPhoto) {
      return;
    }

    try {
      final ImagePicker picker = ImagePicker();

      final XFile? pickedImage = await picker.pickImage(
        source: source,
        imageQuality: 85,
        maxWidth: 1600,
        maxHeight: 1600,
        preferredCameraDevice: CameraDevice.front,
      );

      if (pickedImage == null || !mounted) {
        return;
      }

      setState(() {
        isUploadingPhoto = true;
      });

      final String? uploadedUrl = await ApiService.uploadProfilePhoto(
        pickedImage.path,
      );

      if (!mounted) {
        return;
      }

      if (uploadedUrl == null || uploadedUrl.isEmpty) {
        throw Exception(
          'The server did not return the uploaded profile photo URL.',
        );
      }

      if (profilePhotoUrl != null && profilePhotoUrl!.isNotEmpty) {
        await CachedNetworkImage.evictFromCache(profilePhotoUrl!);
      }

      await CachedNetworkImage.evictFromCache(uploadedUrl);

      final String refreshedPhotoUrl = uploadedUrl.contains('?')
          ? '$uploadedUrl&t=${DateTime.now().millisecondsSinceEpoch}'
          : '$uploadedUrl?t=${DateTime.now().millisecondsSinceEpoch}';

      final Map<String, dynamic> cachedUser = await UserCache.getUser();

      cachedUser['name'] = userName;
      cachedUser['photo_url'] = refreshedPhotoUrl;
      cachedUser['profile_picture_url'] = refreshedPhotoUrl;

      await UserCache.saveUser(cachedUser);

      if (!mounted) {
        return;
      }

      setState(() {
        profilePhotoUrl = refreshedPhotoUrl;
      });

      showMessage('Profile photo updated successfully.', isError: false);
    } catch (error) {
      if (!mounted) {
        return;
      }

      showMessage(
        error.toString().replaceFirst('Exception: ', ''),
        isError: true,
      );
    } finally {
      if (mounted) {
        setState(() {
          isUploadingPhoto = false;
        });
      }
    }
  }

  void showImageOptions() {
    showAppOptionsSheet(
      context: context,
      title: 'Profile Photo',
      subtitle: 'Choose how you want to update your profile picture.',
      options: <AppSheetOption>[
        AppSheetOption(
          icon: Icons.camera_alt,
          title: 'Camera',
          subtitle: 'Take a new photo',
          onTap: () {
            pickAndUploadProfilePhoto(ImageSource.camera);
          },
        ),
        AppSheetOption(
          icon: Icons.photo_library,
          title: 'Gallery',
          subtitle: 'Choose from gallery',
          onTap: () {
            pickAndUploadProfilePhoto(ImageSource.gallery);
          },
        ),
      ],
    );
  }

  Future<bool> showLogoutConfirmation() {
    return showAppConfirmationDialog(
      context: context,
      title: 'Logout',
      message: 'Are you sure you want to logout from your PlantGuard account?',
      confirmLabel: 'Logout',
      icon: Icons.logout,
      isDestructive: true,
    );
  }

  void showLogoutLoading() {
    showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext dialogContext) {
        return const Dialog(
          backgroundColor: Colors.transparent,
          elevation: 0,
          child: AppGlassCard(
            padding: EdgeInsets.all(24),
            child: AppLoadingView(message: 'Logging out...', compact: true),
          ),
        );
      },
    );
  }

  Future<void> logoutUser() async {
    final bool confirmLogout = await showLogoutConfirmation();

    if (!confirmLogout || !mounted) {
      return;
    }

    showLogoutLoading();

    try {
      await ApiService.logout();

      if (!mounted) {
        return;
      }

      Navigator.of(context, rootNavigator: true).pop();

      Navigator.pushAndRemoveUntil<void>(
        context,
        MaterialPageRoute<void>(
          builder: (BuildContext context) {
            return const LoginScreen();
          },
        ),
        (Route<dynamic> route) => false,
      );
    } catch (error) {
      if (!mounted) {
        return;
      }

      Navigator.of(context, rootNavigator: true).pop();

      showMessage(
        error.toString().replaceFirst('Exception: ', ''),
        isError: true,
      );
    }
  }

  void openChangePasswordScreen() {
    Navigator.push<void>(
      context,
      MaterialPageRoute<void>(
        builder: (BuildContext context) {
          return const ChangePasswordScreen();
        },
      ),
    );
  }

  void openHistoryScreen() {
    Navigator.push<void>(
      context,
      MaterialPageRoute<void>(
        builder: (BuildContext context) {
          return const HistoryScreen();
        },
      ),
    );
  }

  void openHomeScreen() {
    Navigator.pushReplacement<void, void>(
      context,
      MaterialPageRoute<void>(
        builder: (BuildContext context) {
          return const FarmerDashboardScreen();
        },
      ),
    );
  }

  void openScanScreen() {
    Navigator.pushReplacement<void, void>(
      context,
      MaterialPageRoute<void>(
        builder: (BuildContext context) {
          return const ScanScreen();
        },
      ),
    );
  }

  void handleBottomNavigation(int index) {
    if (index == 0) {
      openHomeScreen();
      return;
    }

    if (index == 1) {
      openScanScreen();
      return;
    }

    if (index == 2) {
      openHistoryScreen();
    }
  }

  void showComingSoon(String featureName) {
    showMessage('$featureName will be added later.', isError: false);
  }

  void showMessage(String message, {required bool isError}) {
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);

    messenger.hideCurrentSnackBar();

    messenger.showSnackBar(
      SnackBar(
        behavior: SnackBarBehavior.floating,
        backgroundColor: isError ? Colors.redAccent : const Color(0xFF2E7D32),
        elevation: 10,
        duration: const Duration(seconds: 3),
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 88),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        content: Row(
          children: <Widget>[
            Icon(
              isError
                  ? Icons.error_outline_rounded
                  : Icons.check_circle_outline_rounded,
              color: Colors.white,
              size: 22,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                message,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                  height: 1.3,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  String formatRole(String role) {
    final String value = role.trim();

    if (value.isEmpty) {
      return 'Farmer';
    }

    return value[0].toUpperCase() + value.substring(1);
  }

  @override
  Widget build(BuildContext context) {
    return AppScreen(
      extendBody: true,
      appBar: const AppPageAppBar(
        title: 'Profile',
        showBackButton: false,
        automaticallyImplyLeading: false,
      ),
      bottomNavigationBar: AppBottomNavigationBar(
        currentIndex: 3,
        onTap: handleBottomNavigation,
      ),
      body: SafeArea(
        top: false,
        child: isLoadingProfile
            ? const AppLoadingView(message: 'Loading your profile...')
            : RefreshIndicator(
                color: AppColors.green,
                backgroundColor: AppColors.cardBg,
                onRefresh: refreshProfile,
                child: SingleChildScrollView(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.fromLTRB(18, 14, 18, 110),
                  child: Column(
                    children: <Widget>[
                      _buildProfileHeader(),

                      const SizedBox(height: 26),

                      const AppSectionHeader(
                        title: 'Account',
                        uppercase: true,
                        margin: EdgeInsets.only(bottom: 11),
                      ),

                      AppActionTile(
                        icon: Icons.lock_outline,
                        title: 'Change Password',
                        subtitle: 'Update your account password',
                        iconColor: AppColors.green,
                        onTap: openChangePasswordScreen,
                      ),

                      AppActionTile(
                        icon: Icons.history,
                        title: 'Diagnosis History',
                        subtitle: 'Review previous plant diagnoses',
                        iconColor: Colors.orangeAccent,
                        onTap: openHistoryScreen,
                      ),

                      AppActionTile(
                        icon: notificationsEnabled
                            ? Icons.notifications_active_outlined
                            : Icons.notifications_off_outlined,
                        title: 'Notifications',
                        subtitle: notificationsEnabled
                            ? 'PlantGuard alerts are enabled'
                            : 'PlantGuard alerts are disabled',
                        iconColor: notificationsEnabled
                            ? AppColors.green
                            : Colors.orangeAccent,
                        trailing:
                            isLoadingNotificationStatus ||
                                isUpdatingNotifications
                            ? const SizedBox(
                                width: 20,
                                height: 20,
                                child: CircularProgressIndicator(
                                  color: AppColors.green,
                                  strokeWidth: 2,
                                ),
                              )
                            : Switch(
                                value: notificationsEnabled,
                                activeThumbColor: AppColors.green,
                                activeTrackColor: AppColors.green.withValues(
                                  alpha: 0.35,
                                ),
                                onChanged: toggleNotifications,
                              ),
                        onTap: null,
                      ),

                      const SizedBox(height: 14),

                      const AppSectionHeader(
                        title: 'Settings',
                        uppercase: true,
                        margin: EdgeInsets.only(bottom: 11),
                      ),

                      AppActionTile(
                        icon: Icons.language,
                        title: 'Language',
                        subtitle: 'Diagnosis and treatment language',
                        iconColor: Colors.purpleAccent,
                        trailing: isUpdatingLanguage
                            ? const SizedBox(
                                width: 17,
                                height: 17,
                                child: CircularProgressIndicator(
                                  color: AppColors.green,
                                  strokeWidth: 2,
                                ),
                              )
                            : Text(
                                languageDisplayName,
                                style: const TextStyle(
                                  color: AppColors.green,
                                  fontSize: 12,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                        onTap: isUpdatingLanguage ? null : showLanguageOptions,
                      ),

                      AppActionTile(
                        icon: Icons.info_outline,
                        title: 'About PlantGuard',
                        subtitle: 'Application information',
                        iconColor: Colors.white,
                        margin: EdgeInsets.zero,
                        onTap: () {
                          showComingSoon('About PlantGuard');
                        },
                      ),

                      const SizedBox(height: 28),

                      AppPrimaryButton(
                        label: 'LOGOUT',
                        icon: Icons.logout,
                        backgroundColor: Colors.redAccent,
                        foregroundColor: Colors.white,
                        height: 56,
                        onPressed: logoutUser,
                      ),
                    ],
                  ),
                ),
              ),
      ),
    );
  }

  Widget _buildProfileHeader() {
    return AppElevatedGlassCard(
      child: Column(
        children: <Widget>[
          Stack(
            children: <Widget>[
              Container(
                padding: const EdgeInsets.all(3),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.green, width: 2),
                  boxShadow: <BoxShadow>[
                    BoxShadow(
                      color: AppColors.green.withValues(alpha: 0.22),
                      blurRadius: 28,
                    ),
                  ],
                ),
                child: CircleAvatar(
                  key: ValueKey<String?>(profilePhotoUrl),
                  radius: 53,
                  backgroundColor: AppColors.cardBg,
                  backgroundImage:
                      profilePhotoUrl != null && profilePhotoUrl!.isNotEmpty
                      ? CachedNetworkImageProvider(profilePhotoUrl!)
                      : null,
                  child: profilePhotoUrl == null || profilePhotoUrl!.isEmpty
                      ? const Icon(
                          Icons.person,
                          color: AppColors.green,
                          size: 56,
                        )
                      : null,
                ),
              ),

              if (isUploadingPhoto)
                Positioned.fill(
                  child: Container(
                    decoration: const BoxDecoration(
                      color: Color.fromRGBO(0, 0, 0, 0.55),
                      shape: BoxShape.circle,
                    ),
                    child: const Center(
                      child: CircularProgressIndicator(
                        color: AppColors.green,
                        strokeWidth: 2.3,
                      ),
                    ),
                  ),
                ),

              Positioned(
                right: 0,
                bottom: 0,
                child: GestureDetector(
                  onTap: isUploadingPhoto ? null : showImageOptions,
                  child: Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: AppColors.green,
                      shape: BoxShape.circle,
                      border: Border.all(color: AppColors.cardBg, width: 3),
                    ),
                    child: const Icon(
                      Icons.camera_alt,
                      color: AppUiTokens.darkText,
                      size: 19,
                    ),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 18),

          Text(
            userName,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 24,
              fontWeight: FontWeight.w800,
            ),
          ),

          const SizedBox(height: 6),

          Text(
            userEmail.isEmpty ? 'No email available' : userEmail,
            textAlign: TextAlign.center,
            style: const TextStyle(color: AppColors.labelColor, fontSize: 13),
          ),

          const SizedBox(height: 12),

          AppStatusChip(text: formatRole(userRole), color: AppColors.green),

          const SizedBox(height: 12),

          TextButton.icon(
            onPressed: isUploadingPhoto ? null : showImageOptions,
            icon: const Icon(Icons.upload, color: AppColors.green, size: 18),
            label: const Text(
              'Upload Profile Photo',
              style: TextStyle(
                color: AppColors.green,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
