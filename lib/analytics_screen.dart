import 'package:flutter/material.dart';

import 'api_service.dart';
import 'app_colors.dart';
import 'widgets/shared_widgets.dart';

class AnalyticsScreen extends StatefulWidget {
  const AnalyticsScreen({super.key});

  @override
  State<AnalyticsScreen> createState() => _AnalyticsScreenState();
}

class _AnalyticsScreenState extends State<AnalyticsScreen> {
  static const List<String> _crops = <String>[
    'all',
    'tomato',
    'potato',
    'bell_pepper',
  ];

  static const List<int> _periods = <int>[7, 30, 90];

  String _selectedCrop = 'all';
  int _selectedDays = 30;

  bool _isLoading = true;
  String? _errorMessage;
  Map<String, dynamic>? _analytics;

  @override
  void initState() {
    super.initState();
    _loadAnalytics();
  }

  Future<void> _loadAnalytics() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final Map<String, dynamic> result = await ApiService.getAnalytics(
        cropType: _selectedCrop == 'all' ? null : _selectedCrop,
        days: _selectedDays,
      );

      if (!mounted) {
        return;
      }

      setState(() {
        _analytics = result;
        _isLoading = false;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }

      setState(() {
        _errorMessage = error.toString().replaceFirst('Exception: ', '');

        _isLoading = false;
      });
    }
  }

  Future<void> _changeCrop(String crop) async {
    if (_selectedCrop == crop) {
      return;
    }

    setState(() {
      _selectedCrop = crop;
    });

    await _loadAnalytics();
  }

  Future<void> _changePeriod(int days) async {
    if (_selectedDays == days) {
      return;
    }

    setState(() {
      _selectedDays = days;
    });

    await _loadAnalytics();
  }

  int _intValue(dynamic value) {
    if (value == null) {
      return 0;
    }

    if (value is int) {
      return value;
    }

    if (value is num) {
      return value.toInt();
    }

    return int.tryParse(value.toString()) ?? 0;
  }

  String _cleanText(dynamic value, {String fallback = 'Not available'}) {
    if (value == null) {
      return fallback;
    }

    final String text = value.toString().trim();

    if (text.isEmpty || text.toLowerCase() == 'null') {
      return fallback;
    }

    return text
        .replaceAll('__', ' ')
        .replaceAll('_', ' ')
        .replaceAll(RegExp(r'\s+'), ' ')
        .trim();
  }

  String _cropLabel(String crop) {
    switch (crop) {
      case 'all':
        return 'All Crops';

      case 'tomato':
        return 'Tomato';

      case 'potato':
        return 'Potato';

      case 'bell_pepper':
        return 'Bell Pepper';

      default:
        return _cleanText(crop, fallback: crop);
    }
  }

  String _cropEmoji(String crop) {
    switch (crop) {
      case 'tomato':
        return '🍅';

      case 'potato':
        return '🥔';

      case 'bell_pepper':
        return '🫑';

      case 'all':
      default:
        return '🌾';
    }
  }

  List<Map<String, dynamic>> _diseaseFrequency(Map<String, dynamic> data) {
    final dynamic raw = data['disease_frequency'];

    if (raw is! List) {
      return <Map<String, dynamic>>[];
    }

    return raw.whereType<Map>().map((Map<dynamic, dynamic> item) {
      return Map<String, dynamic>.from(item);
    }).toList();
  }

  Map<String, dynamic> _spreadingAlert(Map<String, dynamic> data) {
    final dynamic raw = data['spreading_alert'];

    if (raw is Map) {
      return Map<String, dynamic>.from(raw);
    }

    return <String, dynamic>{
      'triggered': false,
      'disease_label': null,
      'count': 0,
    };
  }

  double _healthyRate(Map<String, dynamic> data) {
    final int total = _intValue(data['total_diagnoses']);

    final int healthy = _intValue(data['healthy_count']);

    if (total <= 0) {
      return 0;
    }

    return (healthy / total).clamp(0.0, 1.0).toDouble();
  }

  double _diseaseRate(Map<String, dynamic> data) {
    final int total = _intValue(data['total_diagnoses']);

    final int diseased = _intValue(data['diseased_count']);

    if (total <= 0) {
      return 0;
    }

    return (diseased / total).clamp(0.0, 1.0).toDouble();
  }

  String _healthStatus(double rate) {
    if (rate >= 0.75) {
      return 'Good crop condition';
    }

    if (rate >= 0.45) {
      return 'Needs attention';
    }

    return 'High disease pressure';
  }

  Color _healthColor(double rate) {
    if (rate >= 0.75) {
      return AppColors.green;
    }

    if (rate >= 0.45) {
      return Colors.orangeAccent;
    }

    return Colors.redAccent;
  }

  IconData _healthIcon(double rate) {
    if (rate >= 0.75) {
      return Icons.verified_outlined;
    }

    if (rate >= 0.45) {
      return Icons.warning_amber_rounded;
    }

    return Icons.crisis_alert_rounded;
  }

  String _summaryText(Map<String, dynamic> data) {
    final int total = _intValue(data['total_diagnoses']);

    final int healthy = _intValue(data['healthy_count']);

    final int diseased = _intValue(data['diseased_count']);

    if (total == 0) {
      return 'No diagnosis history is available yet. '
          'Scan plants from different parts of the field '
          'to build useful crop-health information.';
    }

    if (diseased == 0) {
      return 'All $total recorded scans were healthy. '
          'Continue checking your plants regularly so '
          'new symptoms are noticed early.';
    }

    if (healthy == 0) {
      return 'All $total recorded scans showed disease '
          'signs. Inspect nearby plants and review each '
          'diagnosis before applying treatment.';
    }

    if (diseased > healthy) {
      return '$diseased of $total scans showed disease '
          'signs. Disease detections are currently higher '
          'than healthy detections.';
    }

    return '$healthy of $total scans were healthy. '
        'The overall record is mostly healthy, but '
        'affected plants still need follow-up.';
  }

  String _patternInsight(Map<String, dynamic> data) {
    final int total = _intValue(data['total_diagnoses']);

    final int diseased = _intValue(data['diseased_count']);

    final String commonDisease = _cleanText(data['most_common_disease']);

    if (total == 0) {
      return 'Scan several leaves from different plants '
          'and different field locations. More records '
          'will make these insights more useful.';
    }

    if (diseased == 0) {
      return 'No disease pattern appears in your current '
          'records. Continue monitoring the crop regularly.';
    }

    if (commonDisease != 'Not available') {
      return '$commonDisease is the most frequently '
          'detected issue. Inspect nearby plants for '
          'similar symptoms before treating a larger area.';
    }

    return 'Disease signs have appeared in your records. '
        'Review recent diagnoses and compare symptoms '
        'across nearby plants.';
  }

  List<_AnalyticsAdvice> _nextSteps(Map<String, dynamic> data) {
    final int total = _intValue(data['total_diagnoses']);

    final int diseased = _intValue(data['diseased_count']);

    final String commonDisease = _cleanText(data['most_common_disease']);

    final Map<String, dynamic> alert = _spreadingAlert(data);

    final bool alertTriggered = alert['triggered'] == true;

    if (total == 0) {
      return const <_AnalyticsAdvice>[
        _AnalyticsAdvice(
          title: 'Scan different plants',
          message:
              'Take clear photos from different parts '
              'of the field, not only from one plant.',
          icon: Icons.add_a_photo_outlined,
        ),
        _AnalyticsAdvice(
          title: 'Check your crop regularly',
          message:
              'Scan weekly and whenever new spots, wilt, '
              'or unusual color changes appear.',
          icon: Icons.event_repeat_outlined,
        ),
        _AnalyticsAdvice(
          title: 'Read each diagnosis',
          message:
              'Open the diagnosis result and review '
              'dosage, timing, and safety instructions.',
          icon: Icons.fact_check_outlined,
        ),
      ];
    }

    final List<_AnalyticsAdvice> steps = <_AnalyticsAdvice>[];

    if (alertTriggered) {
      steps.add(
        const _AnalyticsAdvice(
          title: 'Inspect nearby plants today',
          message:
              'A repeated disease alert is active. '
              'Check surrounding plants for the same '
              'symptoms.',
          icon: Icons.crisis_alert_rounded,
          color: Colors.orangeAccent,
        ),
      );
    } else if (diseased > 0) {
      steps.add(
        _AnalyticsAdvice(
          title: 'Check affected areas again',
          message: commonDisease == 'Not available'
              ? 'Revisit plants that showed disease '
                    'signs and compare their symptoms.'
              : 'Focus first on plants showing '
                    'symptoms similar to $commonDisease.',
          icon: Icons.manage_search_outlined,
        ),
      );
    } else {
      steps.add(
        const _AnalyticsAdvice(
          title: 'Continue regular monitoring',
          message:
              'Current records are healthy. Keep checking '
              'the crop so changes are found early.',
          icon: Icons.visibility_outlined,
        ),
      );
    }

    steps.add(
      const _AnalyticsAdvice(
        title: 'Review treatment carefully',
        message:
            'Use the diagnosis result to check pesticide, '
            'dosage, application timing, and safety.',
        icon: Icons.medical_information_outlined,
      ),
    );

    steps.add(
      const _AnalyticsAdvice(
        title: 'Scan again after follow-up',
        message:
            'Add another scan after monitoring or '
            'treatment to check whether the condition '
            'has changed.',
        icon: Icons.restart_alt_rounded,
      ),
    );

    return steps;
  }

  @override
  Widget build(BuildContext context) {
    return AppScreen(
      appBar: AppPageAppBar(
        title: 'Plant Analytics',
        titleColor: AppColors.green,
        actions: <Widget>[
          IconButton(
            tooltip: 'How to use analytics',
            onPressed: _showHelpSheet,
            icon: const Icon(
              Icons.help_outline_rounded,
              color: AppColors.green,
            ),
          ),
          IconButton(
            tooltip: 'Refresh analytics',
            onPressed: _isLoading ? null : _loadAnalytics,
            icon: const Icon(Icons.refresh_rounded, color: AppColors.green),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: <Widget>[
            _buildPeriodFilters(),
            _buildCropFilters(),
            Expanded(child: _buildContent()),
          ],
        ),
      ),
    );
  }

  Widget _buildPeriodFilters() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
      child: Row(
        children: _periods.map((int days) {
          final bool isSelected = _selectedDays == days;

          return Expanded(
            child: Padding(
              padding: EdgeInsets.only(right: days == _periods.last ? 0 : 8),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(14),
                  onTap: _isLoading
                      ? null
                      : () {
                          _changePeriod(days);
                        },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOut,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 11,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppColors.green.withValues(alpha: 0.16)
                          : AppColors.inputBg.withValues(alpha: 0.72),
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: isSelected
                            ? AppColors.green
                            : AppColors.borderColor,
                        width: isSelected ? 1.5 : 1,
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: <Widget>[
                        Icon(
                          Icons.calendar_today_outlined,
                          color: isSelected
                              ? AppColors.green
                              : AppColors.labelColor,
                          size: 15,
                        ),

                        const SizedBox(width: 6),

                        Flexible(
                          child: Text(
                            '$days Days',
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: isSelected
                                  ? AppColors.green
                                  : Colors.white,
                              fontSize: 12,
                              fontWeight: FontWeight.w800,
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
        }).toList(),
      ),
    );
  }

  Widget _buildCropFilters() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: _crops.map((String crop) {
            final bool isSelected = _selectedCrop == crop;

            return Padding(
              padding: const EdgeInsets.only(right: 9),
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  borderRadius: BorderRadius.circular(30),
                  onTap: () {
                    _changeCrop(crop);
                  },
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOut,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 15,
                      vertical: 11,
                    ),
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppColors.green.withValues(alpha: 0.16)
                          : AppColors.inputBg.withValues(alpha: 0.72),
                      borderRadius: BorderRadius.circular(30),
                      border: Border.all(
                        color: isSelected
                            ? AppColors.green
                            : AppColors.borderColor,
                        width: isSelected ? 1.5 : 1,
                      ),
                      boxShadow: isSelected
                          ? <BoxShadow>[
                              BoxShadow(
                                color: AppColors.green.withValues(alpha: 0.16),
                                blurRadius: 12,
                                spreadRadius: 1,
                              ),
                            ]
                          : null,
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Text(
                          _cropEmoji(crop),
                          style: const TextStyle(fontSize: 21, height: 1),
                        ),

                        const SizedBox(width: 8),

                        Text(
                          _cropLabel(crop),
                          style: TextStyle(
                            color: isSelected ? AppColors.green : Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),

                        if (isSelected) ...[
                          const SizedBox(width: 7),
                          const Icon(
                            Icons.check_circle_rounded,
                            color: AppColors.green,
                            size: 17,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            );
          }).toList(),
        ),
      ),
    );
  }

  Widget _buildContent() {
    if (_isLoading) {
      return const AppLoadingView(
        message: 'Preparing your crop-health insights...',
      );
    }

    if (_errorMessage != null) {
      return AppErrorView(message: _errorMessage!, onRetry: _loadAnalytics);
    }

    final Map<String, dynamic> data = _analytics ?? <String, dynamic>{};

    return RefreshIndicator(
      color: AppColors.green,
      backgroundColor: AppColors.deepGreen,
      onRefresh: _loadAnalytics,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 30),
        children: <Widget>[
          _buildHealthSnapshot(data),

          const SizedBox(height: 14),

          _buildMetricGrid(data),

          const SizedBox(height: 18),

          if (_spreadingAlert(data)['triggered'] == true) ...<Widget>[
            _buildSpreadingAlert(data),
            const SizedBox(height: 18),
          ],

          const AppSectionHeader(
            title: 'What this means',
            margin: EdgeInsets.only(bottom: 10),
          ),

          _buildInsightCard(data),

          const SizedBox(height: 20),

          const AppSectionHeader(
            title: 'What to do next',
            margin: EdgeInsets.only(bottom: 10),
          ),

          _buildActionPlan(data),

          const SizedBox(height: 20),

          const AppSectionHeader(
            title: 'Disease pattern',
            margin: EdgeInsets.only(bottom: 10),
          ),

          _buildDiseasePattern(data),

          const SizedBox(height: 16),

          _buildFooterNote(),
        ],
      ),
    );
  }

  Widget _buildHealthSnapshot(Map<String, dynamic> data) {
    final double rate = _healthyRate(data);

    final Color color = _healthColor(rate);

    final String percentage = '${(rate * 100).toStringAsFixed(0)}%';

    return AppElevatedGlassCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 12,
                        vertical: 8,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.green.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(30),
                        border: Border.all(
                          color: AppColors.green.withValues(alpha: 0.45),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Text(
                            _cropEmoji(_selectedCrop),
                            style: const TextStyle(fontSize: 20, height: 1),
                          ),

                          const SizedBox(width: 8),

                          Flexible(
                            child: Text(
                              _cropLabel(_selectedCrop),
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AppColors.green,
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 12),

                    const Text(
                      'Crop health snapshot',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                      ),
                    ),

                    const SizedBox(height: 6),

                    Text(
                      _healthStatus(rate),
                      style: TextStyle(
                        color: color,
                        fontSize: 15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(width: 14),

              SizedBox(
                width: 96,
                height: 96,
                child: TweenAnimationBuilder<double>(
                  tween: Tween<double>(begin: 0, end: rate),
                  duration: const Duration(milliseconds: 850),
                  curve: Curves.easeOutCubic,
                  builder: (BuildContext context, double value, Widget? child) {
                    return Stack(
                      alignment: Alignment.center,
                      children: <Widget>[
                        SizedBox(
                          width: 92,
                          height: 92,
                          child: CircularProgressIndicator(
                            value: value,
                            strokeWidth: 8,
                            backgroundColor: AppColors.borderColor.withValues(
                              alpha: 0.45,
                            ),
                            valueColor: AlwaysStoppedAnimation<Color>(color),
                          ),
                        ),

                        Column(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Text(
                              percentage,
                              style: TextStyle(
                                color: color,
                                fontSize: 21,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const Text(
                              'healthy',
                              style: TextStyle(
                                color: AppColors.labelColor,
                                fontSize: 11,
                              ),
                            ),
                          ],
                        ),
                      ],
                    );
                  },
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: color.withValues(alpha: 0.34)),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Icon(_healthIcon(rate), color: color, size: 22),

                const SizedBox(width: 10),

                Expanded(
                  child: Text(
                    _summaryText(data),
                    style: const TextStyle(
                      color: Colors.white,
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

  Widget _buildMetricGrid(Map<String, dynamic> data) {
    final int total = _intValue(data['total_diagnoses']);

    final int healthy = _intValue(data['healthy_count']);

    final int diseased = _intValue(data['diseased_count']);

    final String diseasePercentage =
        '${(_diseaseRate(data) * 100).toStringAsFixed(0)}%';

    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double width = (constraints.maxWidth - 12) / 2;

        return Wrap(
          spacing: 12,
          runSpacing: 12,
          children: <Widget>[
            _buildMetricCard(
              width: width,
              title: 'Total scans',
              value: '$total',
              hint: 'Records included',
              icon: Icons.document_scanner_outlined,
              color: Colors.lightBlueAccent,
            ),
            _buildMetricCard(
              width: width,
              title: 'Healthy',
              value: '$healthy',
              hint: 'Healthy results',
              icon: Icons.eco_outlined,
              color: AppColors.green,
            ),
            _buildMetricCard(
              width: width,
              title: 'Disease signs',
              value: '$diseased',
              hint: 'Affected results',
              icon: Icons.pest_control_outlined,
              color: Colors.orangeAccent,
            ),
            _buildMetricCard(
              width: width,
              title: 'Disease share',
              value: diseasePercentage,
              hint: 'Of all scans',
              icon: Icons.pie_chart_outline_rounded,
              color: Colors.redAccent,
            ),
          ],
        );
      },
    );
  }

  Widget _buildMetricCard({
    required double width,
    required String title,
    required String value,
    required String hint,
    required IconData icon,
    required Color color,
  }) {
    return AppGlassCard(
      width: width,
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          AppIconBox(
            icon: icon,
            iconColor: color,
            size: 42,
            iconSize: 21,
            borderRadius: 13,
          ),

          const SizedBox(height: 12),

          Text(
            value,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 25,
              fontWeight: FontWeight.w900,
            ),
          ),

          const SizedBox(height: 3),

          Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 13,
              fontWeight: FontWeight.w800,
            ),
          ),

          const SizedBox(height: 3),

          Text(
            hint,
            style: const TextStyle(color: AppColors.labelColor, fontSize: 11),
          ),
        ],
      ),
    );
  }

  Widget _buildSpreadingAlert(Map<String, dynamic> data) {
    final Map<String, dynamic> alert = _spreadingAlert(data);

    final String disease = _cleanText(
      alert['disease_name'] ?? alert['disease_label'],
      fallback: 'A disease',
    );

    final int count = _intValue(alert['count']);

    final String backendMessage = _cleanText(alert['message_en'], fallback: '');

    final String message = backendMessage.isNotEmpty
        ? backendMessage
        : '$disease has appeared $count times '
              'in recent records. Inspect nearby '
              'plants for similar symptoms.';

    return AppGlassCard(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      backgroundColor: const Color(0xCC3A2114),
      borderColor: Colors.orangeAccent.withValues(alpha: 0.72),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const AppIconBox(
            icon: Icons.crisis_alert_rounded,
            iconColor: Colors.orangeAccent,
            size: 50,
            iconSize: 27,
            borderRadius: 15,
          ),

          const SizedBox(width: 13),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const Text(
                  'Repeated disease alert',
                  style: TextStyle(
                    color: Colors.orangeAccent,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),

                const SizedBox(height: 6),

                Text(
                  message,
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

  Widget _buildInsightCard(Map<String, dynamic> data) {
    final String commonDisease = _cleanText(data['most_common_disease']);

    return AppGlassCard(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              const AppIconBox(
                icon: Icons.lightbulb_outline_rounded,
                iconColor: AppColors.green,
                size: 48,
                iconSize: 24,
                borderRadius: 14,
              ),

              const SizedBox(width: 12),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    const Text(
                      'Main insight',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 16,
                        fontWeight: FontWeight.w800,
                      ),
                    ),

                    const SizedBox(height: 3),

                    Text(
                      commonDisease == 'Not available'
                          ? 'Based on your scan records'
                          : 'Most common: $commonDisease',
                      style: const TextStyle(
                        color: AppColors.green,
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 14),

          Text(
            _patternInsight(data),
            style: const TextStyle(
              color: AppColors.labelColor,
              fontSize: 13.5,
              height: 1.5,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionPlan(Map<String, dynamic> data) {
    final List<_AnalyticsAdvice> steps = _nextSteps(data);

    return Column(
      children: List<Widget>.generate(steps.length, (int index) {
        final _AnalyticsAdvice step = steps[index];

        return Padding(
          padding: EdgeInsets.only(bottom: index == steps.length - 1 ? 0 : 10),
          child: AppGlassCard(
            width: double.infinity,
            padding: const EdgeInsets.all(15),
            borderColor: step.color.withValues(alpha: 0.38),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Container(
                  width: 38,
                  height: 38,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: step.color,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    '${index + 1}',
                    style: const TextStyle(
                      color: AppUiTokens.darkText,
                      fontSize: 14,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),

                const SizedBox(width: 12),

                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Row(
                        children: <Widget>[
                          Icon(step.icon, color: step.color, size: 19),

                          const SizedBox(width: 7),

                          Expanded(
                            child: Text(
                              step.title,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 14,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 7),

                      Text(
                        step.message,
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
          ),
        );
      }),
    );
  }

  Widget _buildDiseasePattern(Map<String, dynamic> data) {
    final List<Map<String, dynamic>> diseases = _diseaseFrequency(data);

    if (diseases.isEmpty) {
      return AppGlassCard(
        width: double.infinity,
        padding: const EdgeInsets.all(22),
        child: const Column(
          children: <Widget>[
            AppIconBox(
              icon: Icons.query_stats_outlined,
              iconColor: AppColors.green,
              size: 58,
              iconSize: 29,
              borderRadius: 18,
            ),

            SizedBox(height: 14),

            Text(
              'No disease pattern yet',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
                fontWeight: FontWeight.w800,
              ),
            ),

            SizedBox(height: 7),

            Text(
              'No disease-frequency information '
              'was returned for this crop filter.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.labelColor,
                fontSize: 13,
                height: 1.45,
              ),
            ),
          ],
        ),
      );
    }

    int maximum = 1;

    for (final Map<String, dynamic> disease in diseases) {
      final int count = _intValue(disease['count']);

      if (count > maximum) {
        maximum = count;
      }
    }

    return AppGlassCard(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Text(
            'How often each disease appeared',
            style: TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
          ),

          const SizedBox(height: 5),

          const Text(
            'Longer bars mean the disease appeared '
            'more often in your diagnosis records.',
            style: TextStyle(
              color: AppColors.labelColor,
              fontSize: 12,
              height: 1.4,
            ),
          ),

          const SizedBox(height: 18),

          ...List<Widget>.generate(diseases.length, (int index) {
            final Map<String, dynamic> item = diseases[index];

            final String name = _cleanText(
              item['disease_name'] ?? item['disease'] ?? item['disease_label'],
              fallback: 'Unknown disease',
            );

            final int count = _intValue(item['count']);

            final double progress = (count / maximum)
                .clamp(0.0, 1.0)
                .toDouble();

            return Padding(
              padding: EdgeInsets.only(
                bottom: index == diseases.length - 1 ? 0 : 16,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          name,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),

                      const SizedBox(width: 10),

                      Text(
                        '$count ${count == 1 ? 'time' : 'times'}',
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
                    child: TweenAnimationBuilder<double>(
                      tween: Tween<double>(begin: 0, end: progress),
                      duration: Duration(milliseconds: 600 + (index * 100)),
                      curve: Curves.easeOutCubic,
                      builder:
                          (BuildContext context, double value, Widget? child) {
                            return LinearProgressIndicator(
                              value: value,
                              minHeight: 8,
                              backgroundColor: AppColors.borderColor.withValues(
                                alpha: 0.45,
                              ),
                              valueColor: const AlwaysStoppedAnimation<Color>(
                                AppColors.green,
                              ),
                            );
                          },
                    ),
                  ),
                ],
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildFooterNote() {
    return const AppGlassCard(
      width: double.infinity,
      padding: EdgeInsets.all(14),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(Icons.info_outline_rounded, color: AppColors.green, size: 21),

          SizedBox(width: 10),

          Expanded(
            child: Text(
              'Analytics summarizes your diagnosis '
              'history. It helps identify patterns, '
              'but treatment decisions should follow '
              'the full diagnosis result and local '
              'agricultural guidance.',
              style: TextStyle(
                color: AppColors.labelColor,
                fontSize: 12,
                height: 1.45,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showHelpSheet() {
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
              maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.82,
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
                children: <Widget>[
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
                    'How to use analytics',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 22,
                      fontWeight: FontWeight.w800,
                    ),
                  ),

                  const SizedBox(height: 8),

                  const Text(
                    'Use this screen to understand '
                    'patterns in your diagnosis history. '
                    'It does not replace the information '
                    'inside an individual diagnosis.',
                    style: TextStyle(
                      color: AppColors.labelColor,
                      fontSize: 13,
                      height: 1.45,
                    ),
                  ),

                  const SizedBox(height: 22),

                  _buildHelpPoint(
                    number: 1,
                    emoji: '🌾',
                    title: 'Choose a crop',
                    message:
                        'Select All Crops, Tomato, '
                        'Potato, or Bell Pepper to '
                        'filter your diagnosis records.',
                  ),

                  _buildHelpPoint(
                    number: 2,
                    emoji: '📊',
                    title: 'Read the health snapshot',
                    message:
                        'The percentage compares healthy '
                        'scans with all scans in the '
                        'selected records.',
                  ),

                  _buildHelpPoint(
                    number: 3,
                    emoji: '✅',
                    title: 'Follow the next steps',
                    message:
                        'Use the numbered instructions '
                        'to understand what you should '
                        'inspect or review next.',
                  ),

                  _buildHelpPoint(
                    number: 4,
                    emoji: '🔍',
                    title: 'Check repeated diseases',
                    message:
                        'The disease bars show which '
                        'diseases appeared most often '
                        'in your diagnosis history.',
                    isLast: true,
                  ),

                  const SizedBox(height: 22),

                  AppPrimaryButton(
                    label: 'UNDERSTOOD',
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

  Widget _buildHelpPoint({
    required int number,
    required String emoji,
    required String title,
    required String message,
    bool isLast = false,
  }) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          SizedBox(
            width: 38,
            child: Column(
              children: <Widget>[
                Container(
                  width: 34,
                  height: 34,
                  alignment: Alignment.center,
                  decoration: const BoxDecoration(
                    color: AppColors.green,
                    shape: BoxShape.circle,
                  ),
                  child: Text(
                    emoji,
                    style: const TextStyle(fontSize: 17, height: 1),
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
                children: <Widget>[
                  Text(
                    '$number. $title',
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

class _AnalyticsAdvice {
  const _AnalyticsAdvice({
    required this.title,
    required this.message,
    required this.icon,
    this.color = AppColors.green,
  });

  final String title;
  final String message;
  final IconData icon;
  final Color color;
}
