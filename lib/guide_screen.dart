import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'widgets/shared_widgets.dart';

class GuideScreen extends StatefulWidget {
  const GuideScreen({super.key});

  @override
  State<GuideScreen> createState() => _GuideScreenState();
}

class _GuideScreenState extends State<GuideScreen> {
  final ScrollController _scrollController = ScrollController();

  final GlobalKey _howItWorksKey = GlobalKey();
  final GlobalKey _photoTipsKey = GlobalKey();
  final GlobalKey _resultGuideKey = GlobalKey();
  final GlobalKey _faqKey = GlobalKey();

  int _selectedSection = 0;

  static const List<_GuideSectionOption> _sections = <_GuideSectionOption>[
    _GuideSectionOption(
      label: 'Quick Start',
      icon: Icons.play_circle_outline_rounded,
    ),
    _GuideSectionOption(label: 'Photo Tips', icon: Icons.add_a_photo_outlined),
    _GuideSectionOption(label: 'Your Result', icon: Icons.fact_check_outlined),
    _GuideSectionOption(label: 'FAQs', icon: Icons.help_outline_rounded),
  ];

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToSection({required GlobalKey key, required int index}) {
    setState(() {
      _selectedSection = index;
    });

    final BuildContext? sectionContext = key.currentContext;

    if (sectionContext == null) {
      return;
    }

    Scrollable.ensureVisible(
      sectionContext,
      duration: const Duration(milliseconds: 550),
      curve: Curves.easeOutCubic,
      alignment: 0.05,
    );
  }

  @override
  Widget build(BuildContext context) {
    return AppScreen(
      appBar: AppPageAppBar(
        title: 'PlantGuard Guide',
        titleColor: AppColors.green,
        actions: <Widget>[
          IconButton(
            tooltip: 'Quick guide',
            onPressed: _showQuickGuide,
            icon: const Icon(
              Icons.auto_awesome_outlined,
              color: AppColors.green,
            ),
          ),
        ],
      ),
      body: SafeArea(
        top: false,
        child: SingleChildScrollView(
          controller: _scrollController,
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              _buildHeroCard(),

              const SizedBox(height: 16),

              _buildSectionNavigation(),

              const SizedBox(height: 26),

              Container(key: _howItWorksKey, child: _buildHowItWorksSection()),

              const SizedBox(height: 28),

              Container(key: _photoTipsKey, child: _buildPhotoTipsSection()),

              const SizedBox(height: 28),

              Container(
                key: _resultGuideKey,
                child: _buildResultGuideSection(),
              ),

              const SizedBox(height: 26),

              _buildSafetyReminder(),

              const SizedBox(height: 26),

              _buildSupportedCrops(),

              const SizedBox(height: 28),

              Container(key: _faqKey, child: _buildFaqSection()),

              const SizedBox(height: 22),

              _buildFinalNote(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHeroCard() {
    return AppElevatedGlassCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              AppIconBox(
                icon: Icons.eco_rounded,
                iconColor: AppColors.green,
                size: 66,
                iconSize: 35,
                borderRadius: 20,
                glow: true,
              ),

              SizedBox(width: 15),

              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    AppStatusChip(
                      text: 'Farmer Guide',
                      color: AppColors.green,
                      icon: Icons.menu_book_outlined,
                    ),

                    SizedBox(height: 12),

                    Text(
                      'Get a clearer plant diagnosis',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 23,
                        height: 1.2,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),

          const SizedBox(height: 16),

          const Text(
            'Learn how to capture a useful leaf photo, understand the AI result, and follow treatment instructions safely.',
            style: TextStyle(
              color: AppColors.labelColor,
              fontSize: 13.5,
              height: 1.5,
            ),
          ),

          const SizedBox(height: 18),

          AppPrimaryButton(
            label: 'VIEW QUICK GUIDE',
            icon: Icons.play_circle_outline_rounded,
            onPressed: _showQuickGuide,
          ),
        ],
      ),
    );
  }

  Widget _buildSectionNavigation() {
    return AppGlassCard(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Text(
            'Jump to a section',
            style: TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.w800,
            ),
          ),

          const SizedBox(height: 11),

          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: List<Widget>.generate(_sections.length, (int index) {
                final _GuideSectionOption section = _sections[index];

                final bool isSelected = _selectedSection == index;

                return Padding(
                  padding: EdgeInsets.only(
                    right: index == _sections.length - 1 ? 0 : 9,
                  ),
                  child: Material(
                    color: Colors.transparent,
                    child: InkWell(
                      borderRadius: BorderRadius.circular(30),
                      onTap: () {
                        switch (index) {
                          case 0:
                            _scrollToSection(key: _howItWorksKey, index: index);
                            break;

                          case 1:
                            _scrollToSection(key: _photoTipsKey, index: index);
                            break;

                          case 2:
                            _scrollToSection(
                              key: _resultGuideKey,
                              index: index,
                            );
                            break;

                          case 3:
                            _scrollToSection(key: _faqKey, index: index);
                            break;
                        }
                      },
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        curve: Curves.easeOut,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                        decoration: BoxDecoration(
                          color: isSelected
                              ? AppColors.green.withValues(alpha: 0.16)
                              : AppColors.inputBg.withValues(alpha: 0.70),
                          borderRadius: BorderRadius.circular(30),
                          border: Border.all(
                            color: isSelected
                                ? AppColors.green
                                : AppColors.borderColor,
                            width: isSelected ? 1.4 : 1,
                          ),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: <Widget>[
                            Icon(
                              section.icon,
                              color: isSelected
                                  ? AppColors.green
                                  : AppColors.labelColor,
                              size: 18,
                            ),

                            const SizedBox(width: 7),

                            Text(
                              section.label,
                              style: TextStyle(
                                color: isSelected
                                    ? AppColors.green
                                    : Colors.white,
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHowItWorksSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const AppSectionHeader(
          title: 'How PlantGuard works',
          margin: EdgeInsets.only(bottom: 7),
        ),

        const Text(
          'Complete these four steps for every diagnosis.',
          style: TextStyle(
            color: AppColors.labelColor,
            fontSize: 13,
            height: 1.45,
          ),
        ),

        const SizedBox(height: 15),

        _buildStepCard(
          number: 1,
          icon: Icons.agriculture_outlined,
          title: 'Choose the correct crop',
          description:
              'Select Tomato, Potato, or Bell Pepper before taking the photo.',
          detail:
              'The selected crop helps PlantGuard compare the image with the correct disease categories. Choosing the wrong crop may produce an unrelated diagnosis.',
        ),

        const SizedBox(height: 10),

        _buildStepCard(
          number: 2,
          icon: Icons.add_a_photo_outlined,
          title: 'Capture one affected leaf',
          description:
              'Keep the leaf close, bright, steady, and clearly visible.',
          detail:
              'Photograph one leaf at a time. Make sure the affected spots, color changes, or damaged area can be seen clearly.',
        ),

        const SizedBox(height: 10),

        _buildStepCard(
          number: 3,
          icon: Icons.auto_awesome_outlined,
          title: 'Wait for AI analysis',
          description:
              'PlantGuard checks the image and prepares the likely result.',
          detail:
              'The app analyses visible leaf symptoms and returns the likely disease, confidence score, severity, and alternative predictions.',
        ),

        const SizedBox(height: 10),

        _buildStepCard(
          number: 4,
          icon: Icons.fact_check_outlined,
          title: 'Review the complete result',
          description:
              'Read treatment, dosage, timing, and safety—not only the disease name.',
          detail:
              'Check every section of the diagnosis before applying treatment. Follow the dosage, application timing, safety instructions, and pre-harvest interval.',
        ),
      ],
    );
  }

  Widget _buildStepCard({
    required int number,
    required IconData icon,
    required String title,
    required String description,
    required String detail,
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
          tilePadding: const EdgeInsets.fromLTRB(14, 7, 14, 7),
          childrenPadding: const EdgeInsets.fromLTRB(68, 0, 16, 16),
          iconColor: AppColors.green,
          collapsedIconColor: AppColors.labelColor,
          leading: Container(
            width: 42,
            height: 42,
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
          title: Row(
            children: <Widget>[
              Icon(icon, color: AppColors.green, size: 20),

              const SizedBox(width: 8),

              Expanded(
                child: Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          ),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              description,
              style: const TextStyle(
                color: AppColors.labelColor,
                fontSize: 12.5,
                height: 1.4,
              ),
            ),
          ),
          children: <Widget>[
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                detail,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  height: 1.5,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPhotoTipsSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const AppSectionHeader(
          title: 'Take a better leaf photo',
          margin: EdgeInsets.only(bottom: 7),
        ),

        const Text(
          'A clear image helps the AI see the important symptoms.',
          style: TextStyle(
            color: AppColors.labelColor,
            fontSize: 13,
            height: 1.45,
          ),
        ),

        const SizedBox(height: 15),

        const AppGlassCard(
          width: double.infinity,
          padding: EdgeInsets.all(16),
          child: Column(
            children: <Widget>[
              _PhotoChecklistRow(
                icon: Icons.wb_sunny_outlined,
                title: 'Use natural daylight',
                message: 'Avoid dark rooms, heavy shadows, and strong glare.',
              ),
              _PhotoChecklistRow(
                icon: Icons.center_focus_strong_rounded,
                title: 'Focus on the affected area',
                message:
                    'The spots, mold, curling, or color change should be visible.',
              ),
              _PhotoChecklistRow(
                icon: Icons.zoom_in_rounded,
                title: 'Move close to the leaf',
                message: 'The leaf should fill most of the camera frame.',
              ),
              _PhotoChecklistRow(
                icon: Icons.motion_photos_off_outlined,
                title: 'Keep the phone steady',
                message: 'Wait for the camera to focus before capturing.',
              ),
              _PhotoChecklistRow(
                icon: Icons.filter_1_outlined,
                title: 'Photograph one leaf',
                message: 'Avoid showing many overlapping leaves.',
              ),
              _PhotoChecklistRow(
                icon: Icons.water_drop_outlined,
                title: 'Avoid water and dust',
                message: 'Water drops and dirt can hide real symptoms.',
                showDivider: false,
              ),
            ],
          ),
        ),

        const SizedBox(height: 14),

        _buildPhotoComparisonCard(),
      ],
    );
  }

  Widget _buildPhotoComparisonCard() {
    return AppGlassCard(
      width: double.infinity,
      padding: const EdgeInsets.all(15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Text(
            'Photo quality example',
            style: TextStyle(
              color: Colors.white,
              fontSize: 15,
              fontWeight: FontWeight.w800,
            ),
          ),

          const SizedBox(height: 5),

          const Text(
            'Compare these conditions before submitting the image.',
            style: TextStyle(
              color: AppColors.labelColor,
              fontSize: 12,
              height: 1.4,
            ),
          ),

          const SizedBox(height: 15),

          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: _buildPhotoQualityBox(
                  icon: Icons.check_circle_rounded,
                  title: 'Good photo',
                  points: const <String>[
                    'Bright',
                    'Close',
                    'Sharp',
                    'One leaf',
                  ],
                  color: AppColors.green,
                ),
              ),

              const SizedBox(width: 12),

              Expanded(
                child: _buildPhotoQualityBox(
                  icon: Icons.cancel_rounded,
                  title: 'Poor photo',
                  points: const <String>[
                    'Dark',
                    'Blurry',
                    'Far away',
                    'Many leaves',
                  ],
                  color: Colors.redAccent,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildPhotoQualityBox({
    required IconData icon,
    required String title,
    required List<String> points,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: color.withValues(alpha: 0.55)),
      ),
      child: Column(
        children: <Widget>[
          AppIconBox(
            icon: icon,
            iconColor: color,
            size: 48,
            iconSize: 26,
            borderRadius: 15,
          ),

          const SizedBox(height: 10),

          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: color,
              fontSize: 14,
              fontWeight: FontWeight.w800,
            ),
          ),

          const SizedBox(height: 9),

          ...points.map((String point) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                children: <Widget>[
                  Icon(
                    icon == Icons.check_circle_rounded
                        ? Icons.check_rounded
                        : Icons.close_rounded,
                    color: color,
                    size: 14,
                  ),

                  const SizedBox(width: 5),

                  Expanded(
                    child: Text(
                      point,
                      style: const TextStyle(
                        color: AppColors.labelColor,
                        fontSize: 11,
                      ),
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

  Widget _buildResultGuideSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const AppSectionHeader(
          title: 'Understand your diagnosis',
          margin: EdgeInsets.only(bottom: 7),
        ),

        const Text(
          'Open each item to learn what the information means.',
          style: TextStyle(
            color: AppColors.labelColor,
            fontSize: 13,
            height: 1.45,
          ),
        ),

        const SizedBox(height: 15),

        _buildResultExplanation(
          icon: Icons.eco_outlined,
          title: 'Disease name',
          summary: 'The main disease predicted from the leaf photo.',
          detail:
              'Compare the disease name with the symptoms visible on the leaf. Review the alternative predictions when they are available.',
          color: AppColors.green,
        ),

        const SizedBox(height: 10),

        _buildResultExplanation(
          icon: Icons.donut_large_rounded,
          title: 'Confidence score',
          summary: 'Shows how certain the AI is about its prediction.',
          detail:
              'Higher confidence means the image more closely matches the predicted disease. Retake the photo when confidence is low or the result seems unclear.',
          color: Colors.lightBlueAccent,
        ),

        const SizedBox(height: 10),

        _buildResultExplanation(
          icon: Icons.warning_amber_rounded,
          title: 'Severity level',
          summary: 'Shows whether the condition is mild, moderate, or severe.',
          detail:
              'Severity helps determine the suggested dosage. Follow the returned treatment information instead of choosing a dosage only from appearance.',
          color: Colors.orangeAccent,
        ),

        const SizedBox(height: 10),

        _buildResultExplanation(
          icon: Icons.medical_services_outlined,
          title: 'Treatment and dosage',
          summary: 'Shows the suggested product and amount to use.',
          detail:
              'Read the pesticide and dosage together. Do not increase the amount unless a qualified agricultural professional recommends it.',
          color: AppColors.green,
        ),

        const SizedBox(height: 10),

        _buildResultExplanation(
          icon: Icons.schedule_outlined,
          title: 'Application timing',
          summary: 'Explains when and how often treatment should be applied.',
          detail:
              'Correct timing improves treatment effectiveness. Follow the returned interval and avoid spraying during unsuitable weather.',
          color: Colors.purpleAccent,
        ),

        const SizedBox(height: 10),

        _buildResultExplanation(
          icon: Icons.health_and_safety_outlined,
          title: 'Safety instructions',
          summary: 'Shows handling precautions and harvest restrictions.',
          detail:
              'Use suitable protection, avoid unsafe exposure, and respect the pre-harvest interval before collecting the crop.',
          color: Colors.orangeAccent,
        ),
      ],
    );
  }

  Widget _buildResultExplanation({
    required IconData icon,
    required String title,
    required String summary,
    required String detail,
    required Color color,
  }) {
    return AppGlassCard(
      width: double.infinity,
      padding: EdgeInsets.zero,
      borderColor: color.withValues(alpha: 0.38),
      child: Theme(
        data: ThemeData.dark().copyWith(
          dividerColor: Colors.transparent,
          splashColor: color.withValues(alpha: 0.06),
          highlightColor: color.withValues(alpha: 0.04),
        ),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 5),
          childrenPadding: const EdgeInsets.fromLTRB(78, 0, 16, 16),
          iconColor: color,
          collapsedIconColor: AppColors.labelColor,
          leading: AppIconBox(
            icon: icon,
            iconColor: color,
            size: 48,
            iconSize: 24,
            borderRadius: 15,
          ),
          title: Text(
            title,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 14.5,
              fontWeight: FontWeight.w800,
            ),
          ),
          subtitle: Padding(
            padding: const EdgeInsets.only(top: 5),
            child: Text(
              summary,
              style: const TextStyle(
                color: AppColors.labelColor,
                fontSize: 12.5,
                height: 1.4,
              ),
            ),
          ),
          children: <Widget>[
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                detail,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 13,
                  height: 1.5,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSafetyReminder() {
    return AppGlassCard(
      width: double.infinity,
      padding: const EdgeInsets.all(17),
      backgroundColor: const Color(0xCC3A2A12),
      borderColor: Colors.orangeAccent.withValues(alpha: 0.70),
      child: const Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          AppIconBox(
            icon: Icons.health_and_safety_outlined,
            iconColor: Colors.orangeAccent,
            size: 52,
            iconSize: 27,
            borderRadius: 16,
          ),

          SizedBox(width: 13),

          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  'Safety comes first',
                  style: TextStyle(
                    color: Colors.orangeAccent,
                    fontSize: 16,
                    fontWeight: FontWeight.w800,
                  ),
                ),

                SizedBox(height: 7),

                Text(
                  'Read all safety instructions before spraying. Use suitable protection and follow the pre-harvest interval before collecting crops.',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 13,
                    height: 1.5,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSupportedCrops() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const AppSectionHeader(
          title: 'Supported crops',
          margin: EdgeInsets.only(bottom: 10),
        ),

        AppGlassCard(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          child: Row(
            children: <Widget>[
              const Expanded(
                child: _CropItem(emoji: '🍅', label: 'Tomato'),
              ),

              Container(width: 1, height: 56, color: AppColors.borderColor),

              const Expanded(
                child: _CropItem(emoji: '🥔', label: 'Potato'),
              ),

              Container(width: 1, height: 56, color: AppColors.borderColor),

              const Expanded(
                child: _CropItem(emoji: '🫑', label: 'Bell Pepper'),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildFaqSection() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        const AppSectionHeader(
          title: 'Frequently asked questions',
          margin: EdgeInsets.only(bottom: 10),
        ),

        _buildFaqCard(
          question: 'What should I do if the diagnosis seems wrong?',
          answer:
              'Take another photo in better lighting. Keep one affected leaf close to the camera and make sure the symptoms are clearly visible.',
        ),

        const SizedBox(height: 10),

        _buildFaqCard(
          question: 'What should I do when confidence is low?',
          answer:
              'Retake the photo with better focus and lighting. Remove distracting objects from the frame. Consult a local agricultural expert when the result remains unclear.',
        ),

        const SizedBox(height: 10),

        _buildFaqCard(
          question: 'Does PlantGuard need an internet connection?',
          answer:
              'Yes. An internet connection is required to upload the image and receive the diagnosis and treatment information.',
        ),

        const SizedBox(height: 10),

        _buildFaqCard(
          question: 'Which crops does PlantGuard support?',
          answer:
              'PlantGuard currently supports Tomato, Potato, and Bell Pepper diagnosis.',
        ),

        const SizedBox(height: 10),

        _buildFaqCard(
          question: 'Is my diagnosis history saved?',
          answer:
              'Yes. Completed diagnoses are saved in Diagnosis History so you can review previous crop-health records.',
        ),

        const SizedBox(height: 10),

        _buildFaqCard(
          question: 'What should I do after applying the treatment?',
          answer:
              'Continue monitoring the affected plant and nearby plants. Follow the recommended treatment interval, avoid exceeding the dosage, and scan the leaf again later to check whether the condition is improving.',
        ),
      ],
    );
  }

  Widget _buildFaqCard({required String question, required String answer}) {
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
          tilePadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 4),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          iconColor: AppColors.green,
          collapsedIconColor: AppColors.labelColor,
          leading: const AppIconBox(
            icon: Icons.question_answer_outlined,
            iconColor: AppColors.green,
            size: 42,
            iconSize: 21,
            borderRadius: 13,
          ),
          title: Text(
            question,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 14,
              height: 1.35,
              fontWeight: FontWeight.w800,
            ),
          ),
          children: <Widget>[
            Align(
              alignment: Alignment.centerLeft,
              child: Text(
                answer,
                style: const TextStyle(
                  color: AppColors.labelColor,
                  fontSize: 13,
                  height: 1.5,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFinalNote() {
    return const AppGlassCard(
      width: double.infinity,
      padding: EdgeInsets.all(15),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(Icons.info_outline_rounded, color: AppColors.green, size: 22),

          SizedBox(width: 10),

          Expanded(
            child: Text(
              'PlantGuard supports crop monitoring and diagnosis. Seek qualified agricultural guidance when symptoms continue, spread quickly, or remain unclear.',
              style: TextStyle(
                color: AppColors.labelColor,
                fontSize: 12,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showQuickGuide() {
    if (!mounted) {
      return;
    }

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
              maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.84,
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

                  const Row(
                    children: <Widget>[
                      AppIconBox(
                        icon: Icons.auto_awesome_rounded,
                        iconColor: AppColors.green,
                        size: 56,
                        iconSize: 29,
                        borderRadius: 17,
                        glow: true,
                      ),

                      SizedBox(width: 13),

                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              'Diagnosis in four steps',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 21,
                                fontWeight: FontWeight.w800,
                              ),
                            ),

                            SizedBox(height: 4),

                            Text(
                              'Quick guide for new users',
                              style: TextStyle(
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

                  const SizedBox(height: 22),

                  const AppGlassCard(
                    width: double.infinity,
                    padding: EdgeInsets.all(17),
                    child: Column(
                      children: <Widget>[
                        _QuickGuidePoint(
                          number: 1,
                          title: 'Select the crop',
                          message: 'Choose Tomato, Potato, or Bell Pepper.',
                        ),
                        _QuickGuidePoint(
                          number: 2,
                          title: 'Capture one affected leaf',
                          message:
                              'Use natural light and keep the image clear and focused.',
                        ),
                        _QuickGuidePoint(
                          number: 3,
                          title: 'Review the diagnosis',
                          message:
                              'Check the disease name, confidence score, and severity.',
                        ),
                        _QuickGuidePoint(
                          number: 4,
                          title: 'Read treatment and safety',
                          message:
                              'Follow dosage, timing, safety, and harvest instructions.',
                          isLast: true,
                        ),
                      ],
                    ),
                  ),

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
}

class _GuideSectionOption {
  const _GuideSectionOption({required this.label, required this.icon});

  final String label;
  final IconData icon;
}

class _PhotoChecklistRow extends StatelessWidget {
  const _PhotoChecklistRow({
    required this.icon,
    required this.title,
    required this.message,
    this.showDivider = true,
  });

  final IconData icon;
  final String title;
  final String message;
  final bool showDivider;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: <Widget>[
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            const Icon(
              Icons.check_circle_rounded,
              color: AppColors.green,
              size: 21,
            ),

            const SizedBox(width: 11),

            Icon(icon, color: AppColors.green, size: 21),

            const SizedBox(width: 10),

            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    title,
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 14,
                      fontWeight: FontWeight.w800,
                    ),
                  ),

                  const SizedBox(height: 4),

                  Text(
                    message,
                    style: const TextStyle(
                      color: AppColors.labelColor,
                      fontSize: 12.5,
                      height: 1.4,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),

        if (showDivider)
          const Padding(
            padding: EdgeInsets.symmetric(vertical: 13),
            child: Divider(color: AppColors.borderColor, height: 1),
          ),
      ],
    );
  }
}

class _CropItem extends StatelessWidget {
  const _CropItem({required this.emoji, required this.label});

  final String emoji;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: <Widget>[
        Text(emoji, style: const TextStyle(fontSize: 31, height: 1)),

        const SizedBox(height: 9),

        Text(
          label,
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class _QuickGuidePoint extends StatelessWidget {
  const _QuickGuidePoint({
    required this.number,
    required this.title,
    required this.message,
    this.isLast = false,
  });

  final int number;
  final String title;
  final String message;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          SizedBox(
            width: 34,
            child: Column(
              children: <Widget>[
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
                children: <Widget>[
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
