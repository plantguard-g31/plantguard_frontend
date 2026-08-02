import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'widgets/shared_widgets.dart';

class DiagnosisResultScreen extends StatelessWidget {
  const DiagnosisResultScreen({super.key, required this.result});

  /// Diagnosis response already received from the backend.
  ///
  /// This screen does not call the diagnosis API again.
  final Map<String, dynamic> result;

  String _text(dynamic value, {String fallback = 'Not available'}) {
    if (value == null) {
      return fallback;
    }

    final String text = value.toString().trim();

    if (text.isEmpty || text.toLowerCase() == 'null') {
      return fallback;
    }

    return text;
  }

  double _toDouble(dynamic value) {
    if (value == null) {
      return 0;
    }

    if (value is num) {
      return value.toDouble();
    }

    return double.tryParse(value.toString()) ?? 0;
  }

  double get _confidenceFraction {
    double confidence = _toDouble(result['confidence']);

    if (confidence > 1) {
      confidence /= 100;
    }

    return confidence.clamp(0.0, 1.0).toDouble();
  }

  String _confidencePercent(dynamic value) {
    double confidence = _toDouble(value);

    if (confidence <= 1) {
      confidence *= 100;
    }

    return '${confidence.toStringAsFixed(1)}%';
  }

  bool get _isHealthy {
    final dynamic value = result['is_healthy'];

    if (value is bool) {
      return value;
    }

    return value?.toString().trim().toLowerCase() == 'true';
  }

  String get _diseaseName {
    return _text(
      result['disease'] ?? result['disease_label'],
      fallback: 'Unknown Disease',
    );
  }

  String get _severity {
    return _text(result['severity'], fallback: 'Not assigned');
  }

  String get _pesticide {
    return _text(result['pesticide']);
  }

  String get _dosage {
    return _text(result['dosage']);
  }

  String get _applicationTiming {
    return _text(result['application_timing']);
  }

  String get _safetyInstructions {
    return _text(result['safety_instructions']);
  }

  String get _sourceReference {
    return _text(result['source_reference']);
  }

  String get _preHarvestInterval {
    final dynamic value = result['pre_harvest_interval_days'];

    if (value == null ||
        value.toString().trim().isEmpty ||
        value.toString().toLowerCase() == 'null') {
      return 'Not available';
    }

    return '$value days';
  }

  List<dynamic> get _topPredictions {
    final dynamic predictions = result['top3'] ?? result['top_3_predictions'];

    if (predictions is List) {
      return predictions;
    }

    return <dynamic>[];
  }

  Map<String, dynamic>? get _spreadingAlert {
    final dynamic alert = result['spreading_alert'];

    if (alert is Map) {
      return Map<String, dynamic>.from(alert);
    }

    return null;
  }

  bool get _hasLowConfidenceWarning {
    final dynamic warning = result['low_confidence_warning'];

    if (warning == null || warning == false) {
      return false;
    }

    final String text = warning.toString().trim();

    return text.isNotEmpty &&
        text.toLowerCase() != 'false' &&
        text.toLowerCase() != 'null';
  }

  String get _lowConfidenceMessage {
    final dynamic warning = result['low_confidence_warning'];

    if (warning is bool && warning) {
      return 'Confidence is low. Please take another clear photo or consult an agricultural expert.';
    }

    return _text(
      warning,
      fallback:
          'Confidence is low. Please take another clear photo or consult an agricultural expert.',
    );
  }

  Color get _severityColor {
    switch (_severity.toLowerCase()) {
      case 'mild':
        return AppColors.green;

      case 'moderate':
        return Colors.orangeAccent;

      case 'severe':
        return Colors.redAccent;

      default:
        return AppColors.labelColor;
    }
  }

  IconData get _severityIcon {
    switch (_severity.toLowerCase()) {
      case 'mild':
        return Icons.eco_outlined;

      case 'moderate':
        return Icons.warning_amber_rounded;

      case 'severe':
        return Icons.crisis_alert_rounded;

      default:
        return Icons.help_outline_rounded;
    }
  }

  @override
  Widget build(BuildContext context) {
    return AppScreen(
      appBar: AppPageAppBar(
        title: 'Diagnosis Result',
        titleColor: AppColors.green,
        actions: [
          IconButton(
            tooltip: 'How to understand this result',
            onPressed: () {
              _showHowToReadSheet(context);
            },
            icon: const Icon(
              Icons.info_outline_rounded,
              color: AppColors.green,
            ),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 30),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _buildMainResultCard(),

              if (_hasLowConfidenceWarning) ...[
                const SizedBox(height: 14),
                _buildLowConfidenceWarning(),
              ],

              const SizedBox(height: 14),

              _buildQuickSummary(),

              const SizedBox(height: 22),

              const AppSectionHeader(
                title: 'What you should do now',
                margin: EdgeInsets.only(bottom: 6),
              ),

              const Text(
                'Follow these treatment details in order. Tap any step to read it more clearly.',
                style: TextStyle(
                  color: AppColors.labelColor,
                  fontSize: 13,
                  height: 1.45,
                ),
              ),

              const SizedBox(height: 14),

              _buildActionStep(
                context: context,
                number: 1,
                title: 'Use the recommended product',
                value: _pesticide,
                icon: Icons.medical_services_outlined,
              ),

              const SizedBox(height: 10),

              _buildActionStep(
                context: context,
                number: 2,
                title: 'Measure the correct dosage',
                value: _dosage,
                icon: Icons.science_outlined,
              ),

              const SizedBox(height: 10),

              _buildActionStep(
                context: context,
                number: 3,
                title: 'Apply at the correct time',
                value: _applicationTiming,
                icon: Icons.schedule_outlined,
              ),

              const SizedBox(height: 14),

              _buildSafetyCard(context),

              const SizedBox(height: 14),

              _buildFullTreatmentSection(),

              const SizedBox(height: 14),

              _buildPredictionsSection(),

              const SizedBox(height: 14),

              _buildSpreadingAlertCard(),

              const SizedBox(height: 24),

              AppPrimaryButton(
                label: 'SCAN ANOTHER PLANT',
                icon: Icons.qr_code_scanner,
                height: 56,
                onPressed: () {
                  Navigator.pop(context);
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildMainResultCard() {
    final Color statusColor = _isHealthy
        ? AppColors.green
        : Colors.orangeAccent;

    final IconData statusIcon = _isHealthy
        ? Icons.eco_rounded
        : Icons.pest_control_rounded;

    final String statusText = _isHealthy ? 'Healthy Plant' : 'Disease Detected';

    final String description = _isHealthy
        ? 'The plant appears healthy based on the submitted photo.'
        : 'The system detected signs of disease. Review the recommended treatment below.';

    return AppElevatedGlassCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              AppIconBox(
                icon: statusIcon,
                iconColor: statusColor,
                size: 66,
                iconSize: 35,
                borderRadius: 20,
                backgroundColor: statusColor.withValues(alpha: 0.10),
                borderColor: statusColor.withValues(alpha: 0.55),
                glow: true,
              ),

              const SizedBox(width: 15),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    AppStatusChip(
                      text: statusText,
                      color: statusColor,
                      icon: statusIcon,
                    ),

                    const SizedBox(height: 12),

                    Text(
                      _diseaseName,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 23,
                        fontWeight: FontWeight.w800,
                        height: 1.25,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 18),

          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.inputBg.withValues(alpha: 0.70),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: AppColors.borderColor),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.lightbulb_outline_rounded,
                  color: statusColor,
                  size: 22,
                ),

                const SizedBox(width: 10),

                Expanded(
                  child: Text(
                    description,
                    style: const TextStyle(
                      color: AppColors.labelColor,
                      fontSize: 13,
                      height: 1.45,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuickSummary() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: _buildConfidenceCard()),

        const SizedBox(width: 12),

        Expanded(child: _buildSeverityCard()),
      ],
    );
  }

  Widget _buildConfidenceCard() {
    final String confidenceText = _confidencePercent(result['confidence']);

    return AppGlassCard(
      padding: const EdgeInsets.all(15),
      child: Column(
        children: [
          SizedBox(
            width: 78,
            height: 78,
            child: TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0, end: _confidenceFraction),
              duration: const Duration(milliseconds: 900),
              curve: Curves.easeOutCubic,
              builder: (BuildContext context, double value, Widget? child) {
                return Stack(
                  alignment: Alignment.center,
                  children: [
                    SizedBox(
                      width: 72,
                      height: 72,
                      child: CircularProgressIndicator(
                        value: value,
                        strokeWidth: 7,
                        backgroundColor: AppColors.borderColor.withValues(
                          alpha: 0.45,
                        ),
                        valueColor: const AlwaysStoppedAnimation<Color>(
                          AppColors.green,
                        ),
                      ),
                    ),

                    Text(
                      confidenceText,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                );
              },
            ),
          ),

          const SizedBox(height: 12),

          const Text(
            'Confidence',
            style: TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.w800,
            ),
          ),

          const SizedBox(height: 5),

          const Text(
            'How certain the Model is',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.labelColor,
              fontSize: 11.5,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSeverityCard() {
    return AppGlassCard(
      padding: const EdgeInsets.all(15),
      child: Column(
        children: [
          AppIconBox(
            icon: _severityIcon,
            iconColor: _severityColor,
            size: 72,
            iconSize: 34,
            borderRadius: 22,
            backgroundColor: _severityColor.withValues(alpha: 0.09),
            borderColor: _severityColor.withValues(alpha: 0.50),
          ),

          const SizedBox(height: 12),

          Text(
            _severity,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: _severityColor,
              fontSize: 17,
              fontWeight: FontWeight.w800,
            ),
          ),

          const SizedBox(height: 5),

          const Text(
            'Detected severity level',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: AppColors.labelColor,
              fontSize: 11.5,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionStep({
    required BuildContext context,
    required int number,
    required String title,
    required String value,
    required IconData icon,
  }) {
    return AppGlassCard(
      width: double.infinity,
      onTap: () {
        _showDetailSheet(
          context: context,
          title: title,
          value: value,
          icon: icon,
          color: AppColors.green,
        );
      },
      padding: const EdgeInsets.all(15),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 38,
            height: 38,
            alignment: Alignment.center,
            decoration: const BoxDecoration(
              color: AppColors.green,
              shape: BoxShape.circle,
            ),
            child: Text(
              '$number',
              style: const TextStyle(
                color: AppUiTokens.darkText,
                fontSize: 15,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),

          const SizedBox(width: 13),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(icon, color: AppColors.green, size: 19),

                    const SizedBox(width: 7),

                    Expanded(
                      child: Text(
                        title,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 8),

                Text(
                  value,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: AppColors.labelColor,
                    fontSize: 13,
                    height: 1.45,
                  ),
                ),

                const SizedBox(height: 9),

                const Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'Tap to read clearly',
                      style: TextStyle(
                        color: AppColors.green,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    SizedBox(width: 4),
                    Icon(
                      Icons.open_in_new_rounded,
                      color: AppColors.green,
                      size: 13,
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSafetyCard(BuildContext context) {
    return AppGlassCard(
      width: double.infinity,
      onTap: () {
        _showDetailSheet(
          context: context,
          title: 'Safety Instructions',
          value: _safetyInstructions,
          icon: Icons.health_and_safety_outlined,
          color: Colors.orangeAccent,
          supportingText: 'Pre-harvest interval: $_preHarvestInterval',
        );
      },
      padding: const EdgeInsets.all(16),
      backgroundColor: const Color(0xCC3A2A12),
      borderColor: Colors.orangeAccent.withValues(alpha: 0.70),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              AppIconBox(
                icon: Icons.health_and_safety_outlined,
                iconColor: Colors.orangeAccent,
                size: 48,
                iconSize: 25,
                borderRadius: 14,
                backgroundColor: Colors.orangeAccent.withValues(alpha: 0.09),
                borderColor: Colors.orangeAccent.withValues(alpha: 0.50),
              ),

              const SizedBox(width: 12),

              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Safety first',
                      style: TextStyle(
                        color: Colors.orangeAccent,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    SizedBox(height: 3),
                    Text(
                      'Read before applying treatment',
                      style: TextStyle(
                        color: AppColors.labelColor,
                        fontSize: 12,
                      ),
                    ),
                  ],
                ),
              ),

              const Icon(
                Icons.chevron_right_rounded,
                color: Colors.orangeAccent,
              ),
            ],
          ),

          const SizedBox(height: 13),

          Text(
            _safetyInstructions,
            maxLines: 4,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 13,
              height: 1.45,
            ),
          ),

          const SizedBox(height: 12),

          Container(
            padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.orangeAccent.withValues(alpha: 0.09),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: Colors.orangeAccent.withValues(alpha: 0.35),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.calendar_month_outlined,
                  color: Colors.orangeAccent,
                  size: 18,
                ),

                const SizedBox(width: 8),

                const Text(
                  'Pre-harvest interval:',
                  style: TextStyle(color: AppColors.labelColor, fontSize: 12),
                ),

                const SizedBox(width: 6),

                Expanded(
                  child: Text(
                    _preHarvestInterval,
                    textAlign: TextAlign.right,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLowConfidenceWarning() {
    return AppGlassCard(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      backgroundColor: const Color(0xCC3A2A12),
      borderColor: Colors.orangeAccent.withValues(alpha: 0.72),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const AppIconBox(
            icon: Icons.warning_amber_rounded,
            iconColor: Colors.orangeAccent,
            size: 48,
            iconSize: 25,
            borderRadius: 14,
          ),

          const SizedBox(width: 13),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'Check this result carefully',
                  style: TextStyle(
                    color: Colors.orangeAccent,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),

                const SizedBox(height: 6),

                Text(
                  _lowConfidenceMessage,
                  style: const TextStyle(
                    color: Colors.white,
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

  Widget _buildFullTreatmentSection() {
    return _buildExpandableSection(
      title: 'Complete treatment details',
      subtitle: 'Pesticide, dosage, timing and source',
      icon: Icons.fact_check_outlined,
      initiallyExpanded: false,
      child: Column(
        children: [
          AppInfoRow(
            label: 'Recommended pesticide',
            value: _pesticide,
            icon: Icons.medical_services_outlined,
          ),

          AppInfoRow(
            label: 'Dosage',
            value: _dosage,
            icon: Icons.science_outlined,
          ),

          AppInfoRow(
            label: 'Application timing',
            value: _applicationTiming,
            icon: Icons.schedule_outlined,
          ),

          AppInfoRow(
            label: 'Safety instructions',
            value: _safetyInstructions,
            icon: Icons.health_and_safety_outlined,
          ),

          AppInfoRow(
            label: 'Pre-harvest interval',
            value: _preHarvestInterval,
            icon: Icons.calendar_month_outlined,
          ),

          AppInfoRow(
            label: 'Source reference',
            value: _sourceReference,
            icon: Icons.menu_book_outlined,
            divider: false,
          ),
        ],
      ),
    );
  }

  Widget _buildPredictionsSection() {
    return _buildExpandableSection(
      title: 'Other possible results',
      subtitle: 'See the AI model’s top predictions',
      icon: Icons.analytics_outlined,
      initiallyExpanded: false,
      child: _topPredictions.isEmpty
          ? const Padding(
              padding: EdgeInsets.only(bottom: 16),
              child: Text(
                'No additional prediction results were returned.',
                style: TextStyle(
                  color: AppColors.labelColor,
                  fontSize: 13,
                  height: 1.4,
                ),
              ),
            )
          : Column(
              children: List<Widget>.generate(_topPredictions.length, (
                int index,
              ) {
                return _buildPredictionItem(
                  item: _topPredictions[index],
                  index: index,
                  isLast: index == _topPredictions.length - 1,
                );
              }),
            ),
    );
  }

  Widget _buildPredictionItem({
    required dynamic item,
    required int index,
    required bool isLast,
  }) {
    String disease = 'Unknown';
    String confidenceText = '0.0%';
    String rank = '${index + 1}';
    double progress = 0;

    if (item is Map) {
      disease = _text(
        item['disease'] ?? item['label'] ?? item['disease_label'],
        fallback: 'Unknown',
      );

      confidenceText = _confidencePercent(item['confidence']);

      rank = _text(item['rank'], fallback: '${index + 1}');

      progress = _toDouble(item['confidence']);

      if (progress > 1) {
        progress /= 100;
      }

      progress = progress.clamp(0.0, 1.0).toDouble();
    }

    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 12 : 14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CircleAvatar(
            radius: 17,
            backgroundColor: index == 0 ? AppColors.green : AppColors.inputBg,
            child: Text(
              rank,
              style: TextStyle(
                color: index == 0 ? AppUiTokens.darkText : Colors.white,
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),

          const SizedBox(width: 12),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        disease,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),

                    const SizedBox(width: 8),

                    Text(
                      confidenceText,
                      style: const TextStyle(
                        color: AppColors.green,
                        fontSize: 12,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 8),

                ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 6,
                    backgroundColor: AppColors.borderColor.withValues(
                      alpha: 0.45,
                    ),
                    valueColor: AlwaysStoppedAnimation<Color>(
                      index == 0 ? AppColors.green : AppColors.labelColor,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSpreadingAlertCard() {
    final Map<String, dynamic>? alert = _spreadingAlert;

    if (alert == null) {
      return _buildInformationCard(
        title: 'Spreading alert unavailable',
        message:
            'No spreading-alert information was returned for this diagnosis.',
        icon: Icons.notifications_none_outlined,
        color: AppColors.labelColor,
      );
    }

    final bool triggered = alert['triggered'] == true;

    if (!triggered) {
      return _buildInformationCard(
        title: 'No spreading alert',
        message:
            'No repeated disease alert was detected in your recent diagnosis history.',
        icon: Icons.verified_outlined,
        color: AppColors.green,
      );
    }

    final String disease = _text(
      alert['disease_label'],
      fallback: 'This disease',
    );

    final String count = _text(alert['count'], fallback: '0');

    return _buildInformationCard(
      title: 'Spreading disease alert',
      message:
          '$disease has appeared $count times in your recent diagnosis history. Check nearby plants carefully.',
      icon: Icons.crisis_alert_rounded,
      color: Colors.orangeAccent,
    );
  }

  Widget _buildInformationCard({
    required String title,
    required String message,
    required IconData icon,
    required Color color,
  }) {
    return AppGlassCard(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      borderColor: color.withValues(alpha: 0.55),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AppIconBox(
            icon: icon,
            iconColor: color,
            size: 48,
            iconSize: 25,
            borderRadius: 14,
          ),

          const SizedBox(width: 13),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: color,
                    fontSize: 15,
                    fontWeight: FontWeight.w800,
                  ),
                ),

                const SizedBox(height: 6),

                Text(
                  message,
                  style: const TextStyle(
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

  Widget _buildExpandableSection({
    required String title,
    required String subtitle,
    required IconData icon,
    required Widget child,
    bool initiallyExpanded = false,
  }) {
    return AppGlassCard(
      width: double.infinity,
      padding: EdgeInsets.zero,
      child: Theme(
        data: ThemeData.dark().copyWith(
          dividerColor: Colors.transparent,
          splashColor: AppColors.green.withValues(alpha: 0.06),
          highlightColor: AppColors.green.withValues(alpha: 0.04),
        ),
        child: ExpansionTile(
          initiallyExpanded: initiallyExpanded,
          maintainState: true,
          tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 5),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
          iconColor: AppColors.green,
          collapsedIconColor: AppColors.labelColor,
          shape: const Border(),
          collapsedShape: const Border(),
          leading: AppIconBox(
            icon: icon,
            size: 44,
            iconSize: 23,
            borderRadius: 13,
          ),
          title: Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
          ),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 4),
            child: Text(
              subtitle,
              style: const TextStyle(color: AppColors.labelColor, fontSize: 12),
            ),
          ),
          children: [child],
        ),
      ),
    );
  }

  void _showDetailSheet({
    required BuildContext context,
    required String title,
    required String value,
    required IconData icon,
    required Color color,
    String? supportingText,
  }) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.72),
      builder: (BuildContext sheetContext) {
        return SafeArea(
          child: Container(
            width: double.infinity,
            constraints: BoxConstraints(
              maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.78,
            ),
            decoration: const BoxDecoration(
              color: AppColors.deepGreen,
              borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
              border: Border(top: BorderSide(color: AppColors.borderColor)),
            ),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 42,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.labelColor.withValues(alpha: 0.45),
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),

                  const SizedBox(height: 22),

                  Row(
                    children: [
                      AppIconBox(
                        icon: icon,
                        iconColor: color,
                        size: 54,
                        iconSize: 28,
                        borderRadius: 16,
                      ),

                      const SizedBox(width: 13),

                      Expanded(
                        child: Text(
                          title,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 21,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),

                  const SizedBox(height: 20),

                  AppGlassCard(
                    width: double.infinity,
                    padding: const EdgeInsets.all(17),
                    borderColor: color.withValues(alpha: 0.45),
                    child: SelectableText(
                      value,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        height: 1.6,
                      ),
                    ),
                  ),

                  if (supportingText != null) ...[
                    const SizedBox(height: 14),

                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(13),
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: 0.08),
                        borderRadius: BorderRadius.circular(13),
                        border: Border.all(
                          color: color.withValues(alpha: 0.35),
                        ),
                      ),
                      child: Text(
                        supportingText,
                        style: TextStyle(
                          color: color,
                          fontSize: 13,
                          fontWeight: FontWeight.w700,
                          height: 1.4,
                        ),
                      ),
                    ),
                  ],

                  const SizedBox(height: 22),

                  AppPrimaryButton(
                    label: 'GOT IT',
                    icon: Icons.check_rounded,
                    onPressed: () {
                      Navigator.pop(sheetContext);
                    },
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _showHowToReadSheet(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(alpha: 0.72),
      builder: (BuildContext sheetContext) {
        return SafeArea(
          child: Container(
            width: double.infinity,
            decoration: const BoxDecoration(
              color: AppColors.deepGreen,
              borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
              border: Border(top: BorderSide(color: AppColors.borderColor)),
            ),
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Container(
                      width: 42,
                      height: 4,
                      decoration: BoxDecoration(
                        color: AppColors.labelColor.withValues(alpha: 0.45),
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),

                  const SizedBox(height: 22),

                  const Text(
                    'How to understand this result',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                    ),
                  ),

                  const SizedBox(height: 8),

                  const Text(
                    'The values shown on this screen come from the diagnosis response.',
                    style: TextStyle(
                      color: AppColors.labelColor,
                      fontSize: 13,
                      height: 1.45,
                    ),
                  ),

                  const SizedBox(height: 22),

                  _buildGuidePoint(
                    number: 1,
                    title: 'Check the disease name',
                    message:
                        'This is the disease identified from the submitted plant photo.',
                  ),

                  _buildGuidePoint(
                    number: 2,
                    title: 'Review confidence and severity',
                    message:
                        'Confidence shows how certain the prediction is. Severity shows the detected treatment level.',
                  ),

                  _buildGuidePoint(
                    number: 3,
                    title: 'Follow treatment in order',
                    message:
                        'Read the pesticide, dosage, application timing and safety instructions before treatment.',
                  ),

                  _buildGuidePoint(
                    number: 4,
                    title: 'Respect the safety interval',
                    message:
                        'Check the pre-harvest interval before collecting or eating the crop.',
                    isLast: true,
                  ),

                  const SizedBox(height: 20),

                  AppPrimaryButton(
                    label: 'UNDERSTOOD',
                    icon: Icons.check_circle_outline,
                    onPressed: () {
                      Navigator.pop(sheetContext);
                    },
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildGuidePoint({
    required int number,
    required String title,
    required String message,
    bool isLast = false,
  }) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 34,
            child: Column(
              children: [
                Container(
                  width: 30,
                  height: 30,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    color: AppColors.green,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    '$number',
                    style: const TextStyle(
                      color: AppUiTokens.darkText,
                      fontSize: 12,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),

                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      margin: const EdgeInsets.symmetric(vertical: 5),
                      color: AppColors.borderColor,
                    ),
                  ),
              ],
            ),
          ),

          const SizedBox(width: 12),

          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                    ),
                  ),

                  const SizedBox(height: 5),

                  Text(
                    message,
                    style: const TextStyle(
                      color: AppColors.labelColor,
                      fontSize: 13,
                      height: 1.45,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
