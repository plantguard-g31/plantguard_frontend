import 'package:flutter/material.dart';

import 'api_service.dart';
import 'app_colors.dart';
import 'history_detail_screen.dart';
import 'services/history_item_model.dart';
import 'widgets/shared_widgets.dart';

typedef HistoryLoader = Future<List<HistoryItemModel>> Function();

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({
    super.key,
    this.historyLoader = ApiService.getHistoryList,
  });

  final HistoryLoader historyLoader;

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  late Future<List<HistoryItemModel>> historyFuture;

  final Set<String> _deletingHistoryIds = <String>{};

  @override
  void initState() {
    super.initState();
    historyFuture = widget.historyLoader();
  }

  Future<void> refreshHistory() async {
    final Future<List<HistoryItemModel>> newFuture = widget.historyLoader();

    if (!mounted) {
      return;
    }

    setState(() {
      historyFuture = newFuture;
    });

    try {
      await newFuture;
    } catch (_) {
      // FutureBuilder displays the error state.
    }
  }

  Future<void> openHistoryDetail(HistoryItemModel item) async {
    if (_deletingHistoryIds.contains(item.id)) {
      return;
    }

    final bool? wasDeleted = await Navigator.push<bool>(
      context,
      MaterialPageRoute<bool>(
        builder: (BuildContext context) {
          return HistoryDetailScreen(historyId: item.id);
        },
      ),
    );

    if (!mounted) {
      return;
    }

    if (wasDeleted == true) {
      await refreshHistory();
    }
  }

  Future<void> confirmAndDeleteHistory(HistoryItemModel item) async {
    if (_deletingHistoryIds.contains(item.id)) {
      return;
    }

    final bool confirmed = await showAppConfirmationDialog(
      context: context,
      title: 'Delete History?',
      message:
          'Are you sure you want to delete the diagnosis for "${item.displayDisease}"?\n\nThis action cannot be undone.',
      confirmLabel: 'Delete',
      icon: Icons.delete_outline,
      isDestructive: true,
    );

    if (!confirmed || !mounted) {
      return;
    }

    setState(() {
      _deletingHistoryIds.add(item.id);
    });

    try {
      await ApiService.deleteHistoryItem(item.id);

      if (!mounted) {
        return;
      }

      final Future<List<HistoryItemModel>> newFuture = widget.historyLoader();

      setState(() {
        _deletingHistoryIds.remove(item.id);
        historyFuture = newFuture;
      });

      showAppSnackBar(context, 'History deleted successfully.');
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
      if (mounted && _deletingHistoryIds.contains(item.id)) {
        setState(() {
          _deletingHistoryIds.remove(item.id);
        });
      }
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
      appBar: AppPageAppBar(
        title: 'Diagnosis History',
        actions: <Widget>[
          IconButton(
            tooltip: 'Refresh history',
            onPressed: refreshHistory,
            icon: const Icon(Icons.refresh, color: AppColors.green),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: FutureBuilder<List<HistoryItemModel>>(
          future: historyFuture,
          builder:
              (
                BuildContext context,
                AsyncSnapshot<List<HistoryItemModel>> snapshot,
              ) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const AppLoadingView(
                    message: 'Loading diagnosis history...',
                  );
                }

                if (snapshot.hasError) {
                  return AppErrorView(
                    title: 'Could not load history',
                    message: snapshot.error.toString().replaceFirst(
                      'Exception: ',
                      '',
                    ),
                    onRetry: refreshHistory,
                  );
                }

                final List<HistoryItemModel> items =
                    snapshot.data ?? <HistoryItemModel>[];

                if (items.isEmpty) {
                  return _buildEmptyHistory();
                }

                return RefreshIndicator(
                  color: AppColors.green,
                  backgroundColor: AppColors.cardBg,
                  onRefresh: refreshHistory,
                  child: ListView.separated(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(16, 12, 16, 28),
                    itemCount: items.length,
                    separatorBuilder: (BuildContext context, int index) {
                      return const SizedBox(height: 12);
                    },
                    itemBuilder: (BuildContext context, int index) {
                      return _buildHistoryCard(items[index]);
                    },
                  ),
                );
              },
        ),
      ),
    );
  }

  Widget _buildHistoryCard(HistoryItemModel item) {
    final bool isHealthy = isHealthyItem(item);

    final String displayedStatus = isHealthy ? 'Healthy' : item.severity;

    final Color statusColor = severityColor(displayedStatus);

    final IconData statusIcon = severityIcon(displayedStatus);

    final bool isDeleting = _deletingHistoryIds.contains(item.id);

    return AppGlassCard(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      onTap: isDeleting
          ? null
          : () {
              openHistoryDetail(item);
            },
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: 50,
            height: 50,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: AppColors.green.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(15),
            ),
            child: Text(
              cropEmoji(item.cropType),
              style: const TextStyle(fontSize: 26, height: 1),
            ),
          ),

          const SizedBox(width: 13),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  item.displayDisease,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 15.5,
                    fontWeight: FontWeight.w800,
                    height: 1.3,
                  ),
                ),

                const SizedBox(height: 8),

                Row(
                  children: <Widget>[
                    Flexible(
                      child: Text(
                        item.displayCrop,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.labelColor,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),

                    const SizedBox(width: 8),

                    const CircleAvatar(
                      radius: 2.5,
                      backgroundColor: AppColors.labelColor,
                    ),

                    const SizedBox(width: 8),

                    Expanded(
                      child: Text(
                        item.displayDate,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.labelColor,
                          fontSize: 12,
                        ),
                      ),
                    ),
                  ],
                ),

                const SizedBox(height: 12),

                Wrap(
                  spacing: 8,
                  runSpacing: 8,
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

          const SizedBox(width: 6),

          Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              IconButton(
                tooltip: 'Delete history',
                onPressed: isDeleting
                    ? null
                    : () {
                        confirmAndDeleteHistory(item);
                      },
                icon: isDeleting
                    ? const SizedBox(
                        width: 22,
                        height: 22,
                        child: CircularProgressIndicator(
                          color: Colors.redAccent,
                          strokeWidth: 2.2,
                        ),
                      )
                    : const Icon(
                        Icons.delete_outline,
                        color: Colors.redAccent,
                        size: 24,
                      ),
              ),

              IconButton(
                tooltip: 'View details',
                onPressed: isDeleting
                    ? null
                    : () {
                        openHistoryDetail(item);
                      },
                icon: const Icon(
                  Icons.arrow_forward_ios,
                  color: AppColors.labelColor,
                  size: 16,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyHistory() {
    return RefreshIndicator(
      color: AppColors.green,
      backgroundColor: AppColors.cardBg,
      onRefresh: refreshHistory,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(24),
        children: const <Widget>[
          SizedBox(height: 90),
          AppEmptyView(
            title: 'No diagnoses yet',
            message:
                'Your completed plant diagnoses will appear here. Pull down to refresh.',
            icon: Icons.history,
          ),
        ],
      ),
    );
  }
}
