import 'package:flutter/material.dart';

import 'api_service.dart';
import 'app_colors.dart';
import 'widgets/shared_widgets.dart';

class HistoryDetailScreen extends StatefulWidget {
  const HistoryDetailScreen({super.key, required this.historyId});

  final String historyId;

  @override
  State<HistoryDetailScreen> createState() => _HistoryDetailScreenState();
}

class _HistoryDetailScreenState extends State<HistoryDetailScreen> {
  late Future<Map<String, dynamic>> detailFuture;

  bool isDeleting = false;

  @override
  void initState() {
    super.initState();
    detailFuture = _fetchHistoryDetail();
  }

  Future<Map<String, dynamic>> _fetchHistoryDetail() {
    return ApiService.getHistoryDetail(widget.historyId);
  }

  Future<void> reloadDetail() async {
    final Future<Map<String, dynamic>> newFuture = _fetchHistoryDetail();

    if (!mounted) {
      return;
    }

    setState(() {
      detailFuture = newFuture;
    });

    try {
      await newFuture;
    } catch (_) {
      // FutureBuilder displays the error state.
    }
  }

  Future<void> deleteHistory() async {
    if (isDeleting) {
      return;
    }

    final bool confirmed = await showAppConfirmationDialog(
      context: context,
      title: 'Delete Diagnosis?',
      message:
          'Are you sure you want to delete this diagnosis history?\n\nThis action cannot be undone.',
      confirmLabel: 'Delete',
      icon: Icons.delete_outline,
      isDestructive: true,
    );

    if (!confirmed || !mounted) {
      return;
    }

    setState(() {
      isDeleting = true;
    });

    try {
      await ApiService.deleteHistoryItem(widget.historyId);

      if (!mounted) {
        return;
      }

      setState(() {
        isDeleting = false;
      });

      Navigator.pop(context, true);
    } catch (error) {
      if (!mounted) {
        return;
      }

      setState(() {
        isDeleting = false;
      });

      showAppSnackBar(
        context,
        error.toString().replaceFirst('Exception: ', ''),
        isError: true,
      );
    }
  }

  String cleanText(dynamic value, {String fallback = 'Not available'}) {
    if (value == null) {
      return fallback;
    }

    final String text = value.toString().trim();

    if (text.isEmpty || text.toLowerCase() == 'null') {
      return fallback;
    }

    return text.replaceAll('__', ' ').replaceAll('_', ' ');
  }

  String formatConfidence(dynamic value) {
    if (value == null) {
      return '0.0%';
    }

    double number = 0;

    if (value is num) {
      number = value.toDouble();
    } else {
      number = double.tryParse(value.toString()) ?? 0;
    }

    if (number <= 1) {
      number *= 100;
    }

    return '${number.toStringAsFixed(1)}%';
  }

  String formatDate(dynamic value) {
    if (value == null) {
      return 'Date not available';
    }

    try {
      final DateTime date = DateTime.parse(value.toString()).toLocal();

      const List<String> months = <String>[
        'January',
        'February',
        'March',
        'April',
        'May',
        'June',
        'July',
        'August',
        'September',
        'October',
        'November',
        'December',
      ];

      return '${months[date.month - 1]} '
          '${date.day}, ${date.year}';
    } catch (_) {
      return 'Date not available';
    }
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

  bool isHealthyDiagnosis(Map<String, dynamic> data, String disease) {
    final dynamic healthyValue = data['is_healthy'];

    if (healthyValue is bool) {
      return healthyValue;
    }

    final String normalizedValue =
        healthyValue?.toString().trim().toLowerCase() ?? '';

    return normalizedValue == 'true' ||
        disease.toLowerCase().contains('healthy');
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: !isDeleting,
      child: AppScreen(
        appBar: AppPageAppBar(
          title: 'History Detail',
          onBack: isDeleting
              ? () {}
              : () {
                  Navigator.pop(context);
                },
          actions: <Widget>[
            if (isDeleting)
              const Padding(
                padding: EdgeInsets.only(right: 18),
                child: Center(
                  child: SizedBox(
                    width: 21,
                    height: 21,
                    child: CircularProgressIndicator(
                      color: Colors.redAccent,
                      strokeWidth: 2.2,
                    ),
                  ),
                ),
              )
            else
              IconButton(
                tooltip: 'Delete diagnosis',
                onPressed: deleteHistory,
                icon: const Icon(Icons.delete_outline, color: Colors.redAccent),
              ),
          ],
        ),
        body: SafeArea(
          top: false,
          child: FutureBuilder<Map<String, dynamic>>(
            future: detailFuture,
            builder:
                (
                  BuildContext context,
                  AsyncSnapshot<Map<String, dynamic>> snapshot,
                ) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const AppLoadingView(
                      message: 'Loading diagnosis details...',
                    );
                  }

                  if (snapshot.hasError) {
                    return AppErrorView(
                      title: 'Could not load details',
                      message: snapshot.error.toString().replaceFirst(
                        'Exception: ',
                        '',
                      ),
                      onRetry: reloadDetail,
                    );
                  }

                  final Map<String, dynamic> data =
                      snapshot.data ?? <String, dynamic>{};

                  return _buildDetailContent(data);
                },
          ),
        ),
      ),
    );
  }

  Widget _buildDetailContent(Map<String, dynamic> data) {
    final dynamic treatmentValue = data['treatment'];

    final Map<String, dynamic> treatment = treatmentValue is Map
        ? Map<String, dynamic>.from(treatmentValue)
        : <String, dynamic>{};

    final String disease = cleanText(
      data['disease_label'] ?? data['disease'],
      fallback: 'Unknown Disease',
    );

    final bool isHealthy = isHealthyDiagnosis(data, disease);

    final String crop = cleanText(
      data['crop_type'] ?? data['crop'],
      fallback: 'Unknown Crop',
    ).toUpperCase();

    final String severity = cleanText(
      data['severity'],
      fallback: 'Not assigned',
    );

    final String displayedStatus = isHealthy ? 'Healthy' : severity;

    final String confidence = formatConfidence(data['confidence']);

    final String diagnosedAt = formatDate(data['diagnosed_at']);

    final Color currentSeverityColor = severityColor(displayedStatus);

    final dynamic preHarvestValue =
        treatment['pre_harvest_interval_days'] ??
        data['pre_harvest_interval_days'];

    final String preHarvestText = preHarvestValue == null
        ? 'Not available'
        : '${cleanText(preHarvestValue)} days';

    return RefreshIndicator(
      color: AppColors.green,
      backgroundColor: AppColors.cardBg,
      onRefresh: reloadDetail,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 30),
        children: <Widget>[
          _buildMainCard(
            disease: disease,
            crop: crop,
            confidence: confidence,
            severity: displayedStatus,
            severityColor: currentSeverityColor,
            diagnosedAt: diagnosedAt,
          ),

          const SizedBox(height: 26),

          const AppSectionHeader(
            title: 'Treatment Recommendation',
            margin: EdgeInsets.only(bottom: 13),
          ),

          _buildInfoCard(
            icon: Icons.medical_services_outlined,
            title: 'Pesticide / Treatment',
            value: cleanText(
              treatment['pesticide_name'] ??
                  treatment['pesticide'] ??
                  data['pesticide'],
            ),
          ),

          _buildInfoCard(
            icon: Icons.science_outlined,
            title: 'Dosage',
            value: cleanText(treatment['dosage'] ?? data['dosage']),
          ),

          _buildInfoCard(
            icon: Icons.schedule,
            title: 'Application Timing',
            value: cleanText(
              treatment['application_timing'] ?? data['application_timing'],
            ),
          ),

          _buildInfoCard(
            icon: Icons.health_and_safety_outlined,
            title: 'Safety Instructions',
            value: cleanText(
              treatment['safety_instructions'] ?? data['safety_instructions'],
            ),
          ),

          _buildInfoCard(
            icon: Icons.calendar_month_outlined,
            title: 'Pre-Harvest Interval',
            value: preHarvestText,
          ),

          _buildInfoCard(
            icon: Icons.link,
            title: 'Source Reference',
            value: cleanText(
              treatment['source_reference'] ?? data['source_reference'],
            ),
            margin: EdgeInsets.zero,
          ),
        ],
      ),
    );
  }

  Widget _buildMainCard({
    required String disease,
    required String crop,
    required String confidence,
    required String severity,
    required Color severityColor,
    required String diagnosedAt,
  }) {
    return AppElevatedGlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: 62,
            height: 62,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.green.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(19),
              border: Border.all(
                color: AppColors.green.withValues(alpha: 0.55),
              ),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: AppColors.green.withValues(alpha: 0.16),
                  blurRadius: 16,
                  spreadRadius: 1,
                ),
              ],
            ),
            child: Text(
              cropEmoji(crop),
              style: const TextStyle(fontSize: 33, height: 1),
            ),
          ),

          const SizedBox(height: 18),

          Text(
            disease,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 23,
              fontWeight: FontWeight.w800,
              height: 1.25,
            ),
          ),

          const SizedBox(height: 9),

          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const Icon(Icons.grass, color: AppColors.green, size: 17),

              const SizedBox(width: 7),

              Expanded(
                child: Text(
                  crop,
                  style: const TextStyle(
                    color: AppColors.labelColor,
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 8),

          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const Icon(
                Icons.calendar_today_outlined,
                color: AppColors.green,
                size: 16,
              ),

              const SizedBox(width: 8),

              Expanded(
                child: Text(
                  diagnosedAt,
                  style: const TextStyle(
                    color: AppColors.labelColor,
                    fontSize: 13,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 18),

          Wrap(
            spacing: 9,
            runSpacing: 9,
            children: <Widget>[
              AppStatusChip(
                text: confidence,
                color: AppColors.green,
                icon: Icons.analytics_outlined,
              ),
              AppStatusChip(
                text: severity,
                color: severityColor,
                icon: severityIcon(severity),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildInfoCard({
    required IconData icon,
    required String title,
    required String value,
    EdgeInsetsGeometry margin = const EdgeInsets.only(bottom: 12),
  }) {
    return AppGlassCard(
      width: double.infinity,
      margin: margin,
      padding: const EdgeInsets.all(15),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          AppIconBox(icon: icon, size: 45, iconSize: 23, borderRadius: 13),

          const SizedBox(width: 13),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  title.toUpperCase(),
                  style: const TextStyle(
                    color: AppColors.labelColor,
                    fontSize: 10.5,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.8,
                  ),
                ),

                const SizedBox(height: 7),

                Text(
                  value,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14.5,
                    height: 1.45,
                    fontWeight: FontWeight.w500,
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
