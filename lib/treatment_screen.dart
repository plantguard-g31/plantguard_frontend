import 'dart:async';

import 'package:flutter/material.dart';

import 'api_service.dart';
import 'app_colors.dart';
import 'treatment_detail_screen.dart';
import 'treatment_library_item_model.dart';
import 'widgets/shared_widgets.dart';

class TreatmentScreen extends StatefulWidget {
  const TreatmentScreen({super.key});

  @override
  State<TreatmentScreen> createState() => _TreatmentScreenState();
}

class _TreatmentScreenState extends State<TreatmentScreen> {
  final TextEditingController searchController = TextEditingController();

  Future<List<TreatmentLibraryItemModel>>? treatmentFuture;

  Timer? searchDebounce;

  String selectedCrop = 'all';

  static const List<String> _cropFilters = <String>[
    'all',
    'tomato',
    'potato',
    'bell_pepper',
  ];

  @override
  void initState() {
    super.initState();
    loadTreatments();
  }

  @override
  void dispose() {
    searchController.dispose();
    searchDebounce?.cancel();
    super.dispose();
  }

  void loadTreatments() {
    String? cropType;

    if (selectedCrop == 'tomato') {
      cropType = 'tomato';
    } else if (selectedCrop == 'potato') {
      cropType = 'potato';
    } else if (selectedCrop == 'bell_pepper') {
      cropType = 'bell_pepper';
    }

    setState(() {
      treatmentFuture = ApiService.getTreatmentLibrary(
        cropType: cropType,
        search: searchController.text.trim(),
      );
    });
  }

  void onSearchChanged(String value) {
    setState(() {});

    searchDebounce?.cancel();

    searchDebounce = Timer(const Duration(milliseconds: 500), () {
      loadTreatments();
    });
  }

  void changeCropFilter(String crop) {
    setState(() {
      selectedCrop = crop;
    });

    loadTreatments();
  }

  void clearSearch() {
    searchDebounce?.cancel();
    searchController.clear();
    loadTreatments();
  }

  void clearAllFilters() {
    searchDebounce?.cancel();
    searchController.clear();

    setState(() {
      selectedCrop = 'all';
    });

    loadTreatments();
  }

  Color severityColor(String severity) {
    final String value = severity.toLowerCase();

    if (value.contains('severe')) {
      return Colors.redAccent;
    }

    if (value.contains('moderate')) {
      return Colors.orangeAccent;
    }

    if (value.contains('mild')) {
      return AppColors.green;
    }

    return AppColors.labelColor;
  }

  String cropEmoji(String cropType) {
    final String crop = cropType.toLowerCase();

    if (crop.contains('tomato')) {
      return '🍅';
    }

    if (crop.contains('potato')) {
      return '🥔';
    }

    if (crop.contains('bell') || crop.contains('pepper')) {
      return '🫑';
    }

    if (crop.contains('all')) {
      return '🌾';
    }

    return '🌱';
  }

  String cropFilterLabel(String crop) {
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
        return crop.replaceAll('_', ' ');
    }
  }

  IconData severityIcon(String severity) {
    final String value = severity.toLowerCase();

    if (value.contains('severe')) {
      return Icons.crisis_alert_rounded;
    }

    if (value.contains('moderate')) {
      return Icons.warning_amber_rounded;
    }

    if (value.contains('mild')) {
      return Icons.eco_outlined;
    }

    return Icons.info_outline_rounded;
  }

  void openTreatmentDetail(TreatmentLibraryItemModel treatment) {
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (BuildContext context) {
          return TreatmentDetailScreen(treatment: treatment);
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppScreen(
      appBar: AppPageAppBar(
        title: 'Treatment Library',
        titleColor: AppColors.green,
        actions: <Widget>[
          IconButton(
            tooltip: 'Refresh treatments',
            onPressed: loadTreatments,
            icon: const Icon(Icons.refresh_rounded, color: AppColors.green),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: Column(
          children: <Widget>[
            Expanded(
              child: FutureBuilder<List<TreatmentLibraryItemModel>>(
                future: treatmentFuture,
                builder:
                    (
                      BuildContext context,
                      AsyncSnapshot<List<TreatmentLibraryItemModel>> snapshot,
                    ) {
                      return RefreshIndicator(
                        color: AppColors.green,
                        backgroundColor: AppColors.deepGreen,
                        onRefresh: () async {
                          loadTreatments();
                          await treatmentFuture;
                        },
                        child: CustomScrollView(
                          physics: const AlwaysScrollableScrollPhysics(),
                          slivers: <Widget>[
                            SliverPadding(
                              padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
                              sliver: SliverToBoxAdapter(
                                child: _buildHeroCard(),
                              ),
                            ),

                            SliverPadding(
                              padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                              sliver: SliverToBoxAdapter(
                                child: _buildSearchField(),
                              ),
                            ),

                            SliverPadding(
                              padding: const EdgeInsets.fromLTRB(0, 8, 0, 4),
                              sliver: SliverToBoxAdapter(
                                child: _buildCropFilters(),
                              ),
                            ),

                            ..._buildTreatmentSlivers(snapshot),
                          ],
                        ),
                      );
                    },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeroCard() {
    return AppElevatedGlassCard(
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              AppIconBox(
                icon: Icons.medical_information_outlined,
                iconColor: AppColors.green,
                size: 60,
                iconSize: 31,
                borderRadius: 18,
                glow: true,
              ),

              SizedBox(width: 14),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    AppStatusChip(
                      text: 'Treatment Guide',
                      color: AppColors.green,
                      icon: Icons.menu_book_outlined,
                    ),

                    SizedBox(height: 10),

                    Text(
                      'Find crop treatments',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        height: 1.2,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 15),

          const Text(
            'Search verified treatment information by disease and crop. Open a treatment to review dosage, application timing, safety instructions, and harvest guidance.',
            style: TextStyle(
              color: AppColors.labelColor,
              fontSize: 13,
              height: 1.5,
            ),
          ),

          const SizedBox(height: 16),

          Row(
            children: <Widget>[
              Expanded(
                child: _buildSupportedCrop(emoji: '🍅', label: 'Tomato'),
              ),

              const SizedBox(width: 8),

              Expanded(
                child: _buildSupportedCrop(emoji: '🥔', label: 'Potato'),
              ),

              const SizedBox(width: 8),

              Expanded(
                child: _buildSupportedCrop(emoji: '🫑', label: 'Pepper'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSupportedCrop({required String emoji, required String label}) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.green.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(13),
        border: Border.all(color: AppColors.green.withValues(alpha: 0.25)),
      ),
      child: Column(
        children: <Widget>[
          Text(emoji, style: const TextStyle(fontSize: 23, height: 1)),

          const SizedBox(height: 6),

          Text(
            label,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSearchField() {
    final bool hasSearch = searchController.text.trim().isNotEmpty;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const AppSectionHeader(
          title: 'Search treatments',
          margin: EdgeInsets.only(bottom: 9),
        ),

        Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: AppColors.green.withValues(alpha: 0.05),
                blurRadius: 12,
                spreadRadius: 1,
              ),
            ],
          ),
          child: TextField(
            controller: searchController,
            onChanged: onSearchChanged,
            onSubmitted: (_) {
              searchDebounce?.cancel();
              loadTreatments();
            },
            textInputAction: TextInputAction.search,
            style: const TextStyle(color: Colors.white, fontSize: 14),
            decoration: InputDecoration(
              hintText: 'Search by disease name...',
              hintStyle: const TextStyle(
                color: AppColors.hintColor,
                fontSize: 14,
              ),
              prefixIcon: const Icon(
                Icons.search_rounded,
                color: AppColors.green,
              ),
              suffixIcon: hasSearch
                  ? IconButton(
                      tooltip: 'Clear search',
                      onPressed: clearSearch,
                      icon: const Icon(
                        Icons.close_rounded,
                        color: AppColors.labelColor,
                      ),
                    )
                  : null,
              filled: true,
              fillColor: AppColors.inputBg.withValues(alpha: 0.82),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 16,
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(color: AppColors.borderColor),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: const BorderSide(
                  color: AppColors.green,
                  width: 1.5,
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCropFilters() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 16),
          child: AppSectionHeader(
            title: 'Filter by crop',
            margin: EdgeInsets.only(bottom: 9),
          ),
        ),

        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(
            children: List<Widget>.generate(_cropFilters.length, (int index) {
              final String crop = _cropFilters[index];

              return Padding(
                padding: EdgeInsets.only(
                  right: index == _cropFilters.length - 1 ? 0 : 9,
                ),
                child: _filterButton(crop: crop),
              );
            }),
          ),
        ),
      ],
    );
  }

  Widget _filterButton({required String crop}) {
    final bool isSelected = selectedCrop == crop;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          changeCropFilter(crop);
        },
        borderRadius: BorderRadius.circular(30),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 220),
          curve: Curves.easeOut,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          decoration: BoxDecoration(
            color: isSelected
                ? AppColors.green.withValues(alpha: 0.16)
                : AppColors.inputBg.withValues(alpha: 0.74),
            borderRadius: BorderRadius.circular(30),
            border: Border.all(
              color: isSelected ? AppColors.green : AppColors.borderColor,
              width: isSelected ? 1.5 : 1,
            ),
            boxShadow: isSelected
                ? <BoxShadow>[
                    BoxShadow(
                      color: AppColors.green.withValues(alpha: 0.14),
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
                cropEmoji(crop),
                style: const TextStyle(fontSize: 20, height: 1),
              ),

              const SizedBox(width: 8),

              Text(
                cropFilterLabel(crop),
                style: TextStyle(
                  color: isSelected ? AppColors.green : Colors.white,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w700,
                ),
              ),

              if (isSelected) ...<Widget>[
                const SizedBox(width: 7),
                const Icon(
                  Icons.check_circle_rounded,
                  color: AppColors.green,
                  size: 16,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _buildTreatmentSlivers(
    AsyncSnapshot<List<TreatmentLibraryItemModel>> snapshot,
  ) {
    if (snapshot.connectionState == ConnectionState.waiting) {
      return <Widget>[
        const SliverFillRemaining(
          hasScrollBody: false,
          child: _TreatmentLoadingView(),
        ),
      ];
    }

    if (snapshot.hasError) {
      final String message = snapshot.error.toString().replaceFirst(
        'Exception: ',
        '',
      );

      return <Widget>[
        SliverFillRemaining(hasScrollBody: false, child: _errorView(message)),
      ];
    }

    final List<TreatmentLibraryItemModel> items =
        snapshot.data ?? <TreatmentLibraryItemModel>[];

    if (items.isEmpty) {
      return <Widget>[
        SliverFillRemaining(hasScrollBody: false, child: _emptyView()),
      ];
    }

    return <Widget>[
      SliverPadding(
        padding: const EdgeInsets.fromLTRB(16, 19, 16, 10),
        sliver: SliverToBoxAdapter(child: _buildResultsHeader(items.length)),
      ),

      SliverPadding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 30),
        sliver: SliverList.separated(
          itemCount: items.length,
          separatorBuilder: (BuildContext context, int index) {
            return const SizedBox(height: 12);
          },
          itemBuilder: (BuildContext context, int index) {
            return _treatmentCard(items[index]);
          },
        ),
      ),
    ];
  }

  Widget _buildResultsHeader(int count) {
    return Row(
      children: <Widget>[
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const Text(
                'Available treatments',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),

              const SizedBox(height: 4),

              Text(
                '$count ${count == 1 ? 'treatment' : 'treatments'} found',
                style: const TextStyle(
                  color: AppColors.labelColor,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),

        Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 7),
          decoration: BoxDecoration(
            color: AppColors.green.withValues(alpha: 0.10),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.green.withValues(alpha: 0.42)),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                cropEmoji(selectedCrop),
                style: const TextStyle(fontSize: 17, height: 1),
              ),

              const SizedBox(width: 6),

              Text(
                cropFilterLabel(selectedCrop),
                style: const TextStyle(
                  color: AppColors.green,
                  fontSize: 11,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _treatmentCard(TreatmentLibraryItemModel item) {
    final Color color = severityColor(item.severity);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: () {
          openTreatmentDetail(item);
        },
        borderRadius: BorderRadius.circular(18),
        child: AppGlassCard(
          width: double.infinity,
          padding: const EdgeInsets.all(15),
          borderColor: color.withValues(alpha: 0.34),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Container(
                    width: 54,
                    height: 54,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppColors.inputBg.withValues(alpha: 0.82),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(
                        color: AppColors.green.withValues(alpha: 0.36),
                      ),
                    ),
                    child: Text(
                      cropEmoji(item.cropType),
                      style: const TextStyle(fontSize: 28, height: 1),
                    ),
                  ),

                  const SizedBox(width: 13),

                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          item.displayDisease,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 15.5,
                            fontWeight: FontWeight.w800,
                            height: 1.3,
                          ),
                        ),

                        const SizedBox(height: 8),

                        Wrap(
                          spacing: 7,
                          runSpacing: 7,
                          children: <Widget>[
                            _cropBadge(item.displayCrop),
                            _severityBadge(item.displaySeverity, color),
                          ],
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(width: 8),

                  Container(
                    width: 34,
                    height: 34,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppColors.green.withValues(alpha: 0.08),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: AppColors.green.withValues(alpha: 0.26),
                      ),
                    ),
                    child: const Icon(
                      Icons.arrow_forward_rounded,
                      color: AppColors.green,
                      size: 18,
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 14),

              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppColors.inputBg.withValues(alpha: 0.56),
                  borderRadius: BorderRadius.circular(13),
                  border: Border.all(
                    color: AppColors.borderColor.withValues(alpha: 0.85),
                  ),
                ),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Icon(
                      Icons.medical_services_outlined,
                      color: color,
                      size: 20,
                    ),

                    const SizedBox(width: 9),

                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          const Text(
                            'Recommended treatment',
                            style: TextStyle(
                              color: AppColors.labelColor,
                              fontSize: 10.5,
                              fontWeight: FontWeight.w700,
                            ),
                          ),

                          const SizedBox(height: 4),

                          Text(
                            item.pesticideName,
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 12.5,
                              height: 1.35,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 11),

              Row(
                children: <Widget>[
                  Icon(
                    severityIcon(item.displaySeverity),
                    color: color,
                    size: 17,
                  ),

                  const SizedBox(width: 7),

                  Expanded(
                    child: Text(
                      'Tap to view dosage, timing, safety, and harvest details',
                      style: TextStyle(
                        color: color,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _cropBadge(String text) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: AppColors.green.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.green.withValues(alpha: 0.32)),
      ),
      child: Text(
        text,
        style: const TextStyle(
          color: AppColors.green,
          fontSize: 10.5,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }

  Widget _severityBadge(String text, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withValues(alpha: 0.70)),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(severityIcon(text), color: color, size: 13),

          const SizedBox(width: 5),

          Text(
            text,
            style: TextStyle(
              color: color,
              fontSize: 10.5,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  Widget _emptyView() {
    final bool hasFilters =
        selectedCrop != 'all' || searchController.text.trim().isNotEmpty;

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 30, 24, 30),
        child: AppGlassCard(
          width: double.infinity,
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const AppIconBox(
                icon: Icons.search_off_rounded,
                iconColor: AppColors.green,
                size: 66,
                iconSize: 34,
                borderRadius: 20,
              ),

              const SizedBox(height: 17),

              const Text(
                'No treatments found',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 20,
                  fontWeight: FontWeight.w800,
                ),
              ),

              const SizedBox(height: 8),

              Text(
                hasFilters
                    ? 'Try another disease name or remove the selected crop filter.'
                    : 'No treatment information is currently available.',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.labelColor,
                  fontSize: 13,
                  height: 1.45,
                ),
              ),

              if (hasFilters) ...<Widget>[
                const SizedBox(height: 19),

                AppOutlinedButton(
                  label: 'CLEAR FILTERS',
                  icon: Icons.filter_alt_off_rounded,
                  onPressed: clearAllFilters,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  Widget _errorView(String message) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 30, 24, 30),
        child: AppGlassCard(
          width: double.infinity,
          padding: const EdgeInsets.all(24),
          borderColor: Colors.redAccent.withValues(alpha: 0.42),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const AppIconBox(
                icon: Icons.error_outline_rounded,
                iconColor: Colors.redAccent,
                size: 66,
                iconSize: 34,
                borderRadius: 20,
              ),

              const SizedBox(height: 17),

              const Text(
                'Unable to load treatments',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 19,
                  fontWeight: FontWeight.w800,
                ),
              ),

              const SizedBox(height: 9),

              Text(
                message,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: AppColors.labelColor,
                  fontSize: 13,
                  height: 1.45,
                ),
              ),

              const SizedBox(height: 20),

              AppPrimaryButton(
                label: 'TRY AGAIN',
                icon: Icons.refresh_rounded,
                onPressed: loadTreatments,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TreatmentLoadingView extends StatelessWidget {
  const _TreatmentLoadingView();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            SizedBox(
              width: 42,
              height: 42,
              child: CircularProgressIndicator(
                color: AppColors.green,
                strokeWidth: 3,
              ),
            ),

            SizedBox(height: 17),

            Text(
              'Loading treatment library...',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white,
                fontSize: 15,
                fontWeight: FontWeight.w700,
              ),
            ),

            SizedBox(height: 6),

            Text(
              'Preparing treatment and safety information.',
              textAlign: TextAlign.center,
              style: TextStyle(color: AppColors.labelColor, fontSize: 12.5),
            ),
          ],
        ),
      ),
    );
  }
}
