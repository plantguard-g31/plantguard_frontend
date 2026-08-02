import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';

import 'analytics_screen.dart';
import 'api_service.dart';
import 'app_colors.dart';
import 'guide_screen.dart';
import 'history_detail_screen.dart';
import 'history_screen.dart';
import 'services/history_item_model.dart';
import 'profile_screen.dart';
import 'scan_screen.dart';
import 'treatment_screen.dart';
import 'user_cache.dart';
import 'widgets/shared_widgets.dart';

class FarmerDashboardScreen extends StatefulWidget {
  const FarmerDashboardScreen({super.key});

  @override
  State<FarmerDashboardScreen> createState() => _FarmerDashboardScreenState();
}

class _FarmerDashboardScreenState extends State<FarmerDashboardScreen> {
  String userName = 'Loading...';
  String? profilePhotoUrl;

  late Future<List<HistoryItemModel>> recentActivitiesFuture;

  @override
  void initState() {
    super.initState();

    recentActivitiesFuture = _fetchRecentActivities();

    loadCachedUser();
    loadUserProfile();
  }

  Future<List<HistoryItemModel>> _fetchRecentActivities() {
    return ApiService.getHistoryList(limit: 3, offset: 0);
  }

  Future<void> refreshRecentActivities() async {
    final Future<List<HistoryItemModel>> newFuture = _fetchRecentActivities();

    if (!mounted) {
      return;
    }

    setState(() {
      recentActivitiesFuture = newFuture;
    });

    try {
      await newFuture;
    } catch (_) {
      // FutureBuilder displays the request error.
    }
  }

  Future<void> refreshDashboard() async {
    await Future.wait<void>(<Future<void>>[
      refreshRecentActivities(),
      loadUserProfile(),
    ]);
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

      setState(() {
        userName = user['name']?.toString() ?? 'User';

        profilePhotoUrl = user['profile_picture_url']?.toString();
      });
    } catch (_) {
      // Cached user information remains visible.
    }
  }

  Future<void> openScanScreen() async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute<void>(
        builder: (BuildContext context) {
          return const ScanScreen();
        },
      ),
    );

    if (!mounted) {
      return;
    }

    await refreshRecentActivities();
  }

  Future<void> openHistoryScreen() async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute<void>(
        builder: (BuildContext context) {
          return const HistoryScreen();
        },
      ),
    );

    if (!mounted) {
      return;
    }

    await refreshRecentActivities();
  }

  Future<void> openRecentActivity(HistoryItemModel item) async {
    await Navigator.push<void>(
      context,
      MaterialPageRoute<void>(
        builder: (BuildContext context) {
          return HistoryDetailScreen(historyId: item.id);
        },
      ),
    );

    if (!mounted) {
      return;
    }

    await refreshRecentActivities();
  }

  void openTreatmentScreen() {
    Navigator.push<void>(
      context,
      MaterialPageRoute<void>(
        builder: (BuildContext context) {
          return const TreatmentScreen();
        },
      ),
    );
  }

  void openGuideScreen() {
    Navigator.push<void>(
      context,
      MaterialPageRoute<void>(
        builder: (BuildContext context) {
          return const GuideScreen();
        },
      ),
    );
  }

  void openAnalyticsScreen() {
    Navigator.push<void>(
      context,
      MaterialPageRoute<void>(
        builder: (BuildContext context) {
          return const AnalyticsScreen();
        },
      ),
    );
  }

  Future<void> openProfileScreen() async {
    final String previousLanguage = ApiService.currentLanguage;

    await Navigator.push<void>(
      context,
      MaterialPageRoute<void>(
        builder: (BuildContext context) {
          return const ProfileScreen();
        },
      ),
    );

    if (!mounted) {
      return;
    }

    final bool languageChanged = previousLanguage != ApiService.currentLanguage;

    await loadUserProfile();

    if (languageChanged) {
      await refreshRecentActivities();
    }
  }

  void handleBottomNavigation(int index) {
    if (index == 0) {
      return;
    }

    if (index == 1) {
      openScanScreen();
      return;
    }

    if (index == 2) {
      openHistoryScreen();
      return;
    }

    if (index == 3) {
      openProfileScreen();
    }
  }

  bool isHealthyItem(HistoryItemModel item) {
    final String disease = item.displayDisease.trim().toLowerCase();

    final String severity = item.severity.trim().toLowerCase();

    return disease.contains('healthy') || severity == 'healthy';
  }

  Color severityColor(String severity) {
    final String value = severity.trim().toLowerCase();

    if (value == 'healthy') {
      return AppColors.green;
    }

    if (value == 'severe') {
      return Colors.redAccent;
    }

    if (value == 'moderate') {
      return Colors.orangeAccent;
    }

    if (value == 'mild') {
      return AppColors.green;
    }

    return AppColors.labelColor;
  }

  IconData severityIcon(String severity) {
    final String value = severity.trim().toLowerCase();

    if (value == 'healthy') {
      return Icons.verified_outlined;
    }

    if (value == 'severe') {
      return Icons.crisis_alert_rounded;
    }

    if (value == 'moderate') {
      return Icons.warning_amber_rounded;
    }

    if (value == 'mild') {
      return Icons.eco_outlined;
    }

    return Icons.info_outline_rounded;
  }

  String cropEmoji(String cropType) {
    final String crop = cropType.trim().toLowerCase();

    if (crop.contains('tomato')) {
      return '🍅';
    }

    if (crop.contains('potato')) {
      return '🥔';
    }

    if (crop.contains('bell') || crop.contains('pepper')) {
      return '🫑';
    }

    return '🌱';
  }

  @override
  Widget build(BuildContext context) {
    return AppScreen(
      extendBody: true,
      bottomNavigationBar: AppBottomNavigationBar(
        currentIndex: 0,
        onTap: handleBottomNavigation,
      ),
      body: SafeArea(
        child: RefreshIndicator(
          color: AppColors.green,
          backgroundColor: AppColors.cardBg,
          onRefresh: refreshDashboard,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 110),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                _buildHeader(),

                const SizedBox(height: 32),

                const Text(
                  'FARMER DASHBOARD',
                  style: TextStyle(
                    color: AppColors.green,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.5,
                  ),
                ),

                const SizedBox(height: 8),

                Text(
                  'Welcome, $userName',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 27,
                    fontWeight: FontWeight.w800,
                    height: 1.2,
                  ),
                ),

                const SizedBox(height: 8),

                const Text(
                  'Monitor your crops and quickly access PlantGuard tools.',
                  style: TextStyle(
                    color: AppColors.labelColor,
                    fontSize: 14,
                    height: 1.45,
                  ),
                ),

                const SizedBox(height: 28),

                _buildDiagnosisCard(),

                const SizedBox(height: 28),

                _buildRecentActivities(),

                const SizedBox(height: 28),

                const AppSectionHeader(
                  title: 'Quick Actions',
                  margin: EdgeInsets.only(bottom: 14),
                ),

                AppActionTile(
                  icon: Icons.bar_chart_rounded,
                  title: 'Analytics',
                  subtitle: 'View crop diagnosis insights',
                  iconColor: Colors.purpleAccent,
                  onTap: openAnalyticsScreen,
                ),

                AppActionTile(
                  icon: Icons.history_rounded,
                  title: 'History',
                  subtitle: 'Review previous diagnoses',
                  iconColor: AppColors.green,
                  onTap: openHistoryScreen,
                ),

                AppActionTile(
                  icon: Icons.menu_book_outlined,
                  title: 'Guide',
                  subtitle: 'Learn how to use PlantGuard',
                  iconColor: Colors.lightBlueAccent,
                  onTap: openGuideScreen,
                ),

                AppActionTile(
                  icon: Icons.medical_services_outlined,
                  title: 'Treatment',
                  subtitle: 'Browse treatment recommendations',
                  iconColor: Colors.amberAccent,
                  onTap: openTreatmentScreen,
                ),

                AppActionTile(
                  icon: Icons.info_outline,
                  title: 'About Us',
                  subtitle: 'Learn more about PlantGuard',
                  iconColor: Colors.white,
                  margin: EdgeInsets.zero,
                  onTap: () {
                    showAppSnackBar(
                      context,
                      'About Us screen will be added later.',
                    );
                  },
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: <Widget>[
        const Row(
          children: <Widget>[
            AppIconBox(
              icon: Icons.eco,
              size: 46,
              iconSize: 27,
              borderRadius: 14,
              backgroundColor: Color(0x801A3421),
              borderColor: AppUiTokens.glassBorderStrong,
              glow: true,
            ),

            SizedBox(width: 12),

            Text(
              'PlantGuard',
              style: TextStyle(
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.2,
              ),
            ),
          ],
        ),

        GestureDetector(
          onTap: openProfileScreen,
          child: Container(
            padding: const EdgeInsets.all(2),
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: AppColors.green, width: 1.5),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: AppColors.green.withValues(alpha: 0.18),
                  blurRadius: 20,
                ),
              ],
            ),
            child: CircleAvatar(
              radius: 21,
              backgroundColor: AppColors.cardBg,
              backgroundImage:
                  profilePhotoUrl != null && profilePhotoUrl!.isNotEmpty
                  ? CachedNetworkImageProvider(profilePhotoUrl!)
                  : null,
              child: profilePhotoUrl == null || profilePhotoUrl!.isEmpty
                  ? const Icon(Icons.person, color: AppColors.green, size: 24)
                  : null,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildDiagnosisCard() {
    return AppElevatedGlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const AppIconBox(
            icon: Icons.document_scanner_outlined,
            size: 58,
            iconSize: 30,
            borderRadius: 18,
            backgroundColor: Color(0x298BEA62),
            borderColor: Color(0x738BEA62),
          ),

          const SizedBox(height: 18),

          const Text(
            'Diagnose your plant',
            style: TextStyle(
              color: Colors.white,
              fontSize: 22,
              fontWeight: FontWeight.w800,
            ),
          ),

          const SizedBox(height: 8),

          const Text(
            'Capture or upload a plant leaf image to receive an AI-powered diagnosis.',
            style: TextStyle(
              color: AppColors.labelColor,
              fontSize: 14,
              height: 1.45,
            ),
          ),

          const SizedBox(height: 22),

          AppPrimaryButton(
            label: 'DIAGNOSE YOUR PLANT',
            icon: Icons.qr_code_scanner,
            onPressed: openScanScreen,
          ),
        ],
      ),
    );
  }

  Widget _buildRecentActivities() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        AppSectionHeader(
          title: 'Recent Activities',
          actionText: 'View All',
          onAction: openHistoryScreen,
        ),

        FutureBuilder<List<HistoryItemModel>>(
          future: recentActivitiesFuture,
          builder:
              (
                BuildContext context,
                AsyncSnapshot<List<HistoryItemModel>> snapshot,
              ) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const AppGlassCard(
                    width: double.infinity,
                    height: 96,
                    padding: EdgeInsets.zero,
                    child: AppLoadingView(compact: true),
                  );
                }

                if (snapshot.hasError) {
                  final String message = snapshot.error.toString().replaceFirst(
                    'Exception: ',
                    '',
                  );

                  return AppGlassCard(
                    width: double.infinity,
                    padding: EdgeInsets.zero,
                    borderColor: Colors.redAccent.withValues(alpha: 0.45),
                    child: AppErrorView(
                      title: 'Could not load activities',
                      message: message,
                      retryLabel: 'TRY AGAIN',
                      compact: true,
                      onRetry: refreshRecentActivities,
                    ),
                  );
                }

                final List<HistoryItemModel> items =
                    snapshot.data ?? <HistoryItemModel>[];

                if (items.isEmpty) {
                  return const AppGlassCard(
                    width: double.infinity,
                    padding: EdgeInsets.zero,
                    child: AppEmptyView(
                      title: 'No recent diagnoses',
                      message:
                          'Your latest diagnosis records will appear here.',
                      icon: Icons.history,
                      compact: true,
                    ),
                  );
                }

                return Column(
                  children: <Widget>[
                    for (
                      int index = 0;
                      index < items.length;
                      index++
                    ) ...<Widget>[
                      _buildRecentActivityCard(items[index]),
                      if (index != items.length - 1) const SizedBox(height: 10),
                    ],
                  ],
                );
              },
        ),
      ],
    );
  }

  Widget _buildRecentActivityCard(HistoryItemModel item) {
    final bool isHealthy = isHealthyItem(item);

    final String displayedStatus = isHealthy ? 'Healthy' : item.severity;

    final Color statusColor = severityColor(displayedStatus);

    final IconData statusIcon = severityIcon(displayedStatus);

    return AppGlassCard(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      onTap: () {
        openRecentActivity(item);
      },
      child: Row(
        children: <Widget>[
          Container(
            width: 48,
            height: 48,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.green.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Text(
              cropEmoji(item.cropType),
              style: const TextStyle(fontSize: 24, height: 1),
            ),
          ),

          const SizedBox(width: 13),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  item.displayDisease,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),

                const SizedBox(height: 5),

                Text(
                  '${item.displayCrop} • ${item.displayDate}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.labelColor,
                    fontSize: 11.5,
                  ),
                ),

                const SizedBox(height: 9),

                Wrap(
                  spacing: 7,
                  runSpacing: 7,
                  children: <Widget>[
                    AppStatusChip(
                      text: item.displayConfidence,
                      color: AppColors.green,
                      icon: Icons.analytics_outlined,
                      compact: true,
                    ),
                    AppStatusChip(
                      text: displayedStatus,
                      color: statusColor,
                      icon: statusIcon,
                      compact: true,
                    ),
                  ],
                ),
              ],
            ),
          ),

          const SizedBox(width: 8),

          const Icon(
            Icons.arrow_forward_ios,
            color: AppColors.labelColor,
            size: 15,
          ),
        ],
      ),
    );
  }
}
