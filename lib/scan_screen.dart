import 'dart:io';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';

import 'api_service.dart';
import 'app_colors.dart';
import 'diagnosis_result_screen.dart';
import 'widgets/shared_widgets.dart';

class ScanScreen extends StatefulWidget {
  const ScanScreen({super.key});

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  final ImagePicker _picker = ImagePicker();

  File? _selectedImage;
  String? _selectedCropType;

  bool _isLoading = false;

  static const Map<String, String> _cropOptions = {
    'Tomato': 'tomato',
    'Potato': 'potato',
    'Bell Pepper': 'bell_pepper',
  };

  Future<void> _pickImage(ImageSource source) async {
    if (_isLoading) {
      return;
    }

    try {
      final XFile? image = await _picker.pickImage(
        source: source,
        imageQuality: 70,
        maxWidth: 1280,
        maxHeight: 1280,
      );

      if (image == null || !mounted) {
        return;
      }

      setState(() {
        _selectedImage = File(image.path);
        _selectedCropType = null;
      });
    } catch (_) {
      if (!mounted) {
        return;
      }

      _showError('Unable to select the image. Please try again.');
    }
  }

  void _removeSelectedImage() {
    if (_isLoading) {
      return;
    }

    setState(() {
      _selectedImage = null;
      _selectedCropType = null;
    });
  }

  Future<void> _diagnosePlant() async {
    if (_selectedImage == null) {
      _showError('Please select or capture a plant image first.');
      return;
    }

    if (_selectedCropType == null) {
      _showError('Please select the crop type before diagnosis.');
      return;
    }

    if (_isLoading) {
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final Map<String, dynamic> result = await ApiService.diagnosePlantImage(
        imagePath: _selectedImage!.path,
        cropType: _selectedCropType!,
      );

      if (!mounted) {
        return;
      }

      await Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => DiagnosisResultScreen(result: result),
        ),
      );

      if (!mounted) {
        return;
      }

      setState(() {
        _selectedImage = null;
        _selectedCropType = null;
      });
    } catch (error) {
      if (!mounted) {
        return;
      }

      _showError(error.toString().replaceFirst('Exception: ', ''));
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _showError(String message) {
    showAppSnackBar(context, message, isError: true);
  }

  void _showImageOptions() {
    if (_isLoading) {
      return;
    }

    showAppOptionsSheet(
      context: context,
      title: 'Select Leaf Image',
      subtitle:
          'Take a clear photo or choose an existing image from your gallery.',
      options: [
        AppSheetOption(
          icon: Icons.camera_alt,
          title: 'Take Photo',
          subtitle: 'Open the camera',
          onTap: () {
            _pickImage(ImageSource.camera);
          },
        ),
        AppSheetOption(
          icon: Icons.photo_library,
          title: 'Choose from Gallery',
          subtitle: 'Select an existing image',
          onTap: () {
            _pickImage(ImageSource.gallery);
          },
        ),
      ],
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
        appBar: AppPageAppBar(title: 'Scan Plant', onBack: _goBack),
        body: SafeArea(
          top: false,
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(18, 18, 18, 30),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                _buildUploadCard(),

                const SizedBox(height: 18),

                _buildImagePreview(),

                if (_selectedImage != null) ...[
                  const SizedBox(height: 18),

                  _buildCropCard(),

                  const SizedBox(height: 18),

                  _buildDiagnoseButton(),
                ],

                const SizedBox(height: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildUploadCard() {
    return AppElevatedGlassCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const AppStepHeader(
            step: 1,
            title: 'Upload a leaf image',
            subtitle: 'Take or choose a clear photo of one plant leaf.',
          ),

          const SizedBox(height: 20),

          Row(
            children: [
              Expanded(
                child: AppPrimaryButton(
                  label: 'CAMERA',
                  icon: Icons.camera_alt,
                  height: 50,
                  onPressed: _isLoading
                      ? null
                      : () {
                          _pickImage(ImageSource.camera);
                        },
                ),
              ),

              const SizedBox(width: 12),

              Expanded(
                child: AppOutlinedButton(
                  label: 'GALLERY',
                  icon: Icons.photo_library,
                  height: 50,
                  onPressed: _isLoading
                      ? null
                      : () {
                          _pickImage(ImageSource.gallery);
                        },
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildImagePreview() {
    return AppGlassCard(
      width: double.infinity,
      height: 300,
      padding: EdgeInsets.zero,
      borderRadius: 20,
      onTap: _isLoading ? null : _showImageOptions,
      child: _selectedImage == null
          ? _buildEmptyImagePreview()
          : _buildSelectedImagePreview(),
    );
  }

  Widget _buildEmptyImagePreview() {
    return const Center(
      child: Padding(
        padding: EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AppIconBox(
              icon: Icons.image_outlined,
              size: 76,
              iconSize: 40,
              borderRadius: 22,
              glow: true,
            ),

            SizedBox(height: 18),

            Text(
              'No photo selected',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white,
                fontSize: 17,
                fontWeight: FontWeight.w800,
              ),
            ),

            SizedBox(height: 7),

            Text(
              'Tap here to choose a clear plant leaf photo.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: AppColors.labelColor,
                fontSize: 13,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSelectedImagePreview() {
    return Stack(
      fit: StackFit.expand,
      children: [
        Image.file(
          _selectedImage!,
          fit: BoxFit.cover,
          errorBuilder:
              (BuildContext context, Object error, StackTrace? stackTrace) {
                return const Center(
                  child: AppEmptyView(
                    title: 'Image unavailable',
                    message: 'The selected image could not be displayed.',
                    icon: Icons.broken_image_outlined,
                    compact: true,
                  ),
                );
              },
        ),

        Positioned(
          top: 12,
          right: 12,
          child: Material(
            color: Colors.black.withValues(alpha: 0.72),
            shape: const CircleBorder(),
            child: IconButton(
              tooltip: 'Remove image',
              onPressed: _isLoading ? null : _removeSelectedImage,
              icon: const Icon(Icons.close, color: Colors.white, size: 22),
            ),
          ),
        ),

        Positioned(
          left: 12,
          bottom: 12,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.black.withValues(alpha: 0.72),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.edit_outlined, color: Colors.white, size: 16),

                SizedBox(width: 6),

                Text(
                  'Tap image to change',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCropCard() {
    return AppGlassCard(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const AppStepHeader(
            step: 2,
            title: 'What plant leaf is this?',
            subtitle:
                'Choose the correct crop so PlantGuard can return the matching diagnosis and treatment.',
          ),

          const SizedBox(height: 18),

          AppDropdownField<String>(
            key: ValueKey<String?>(_selectedCropType),
            initialValue: _selectedCropType,
            hintText: 'Select crop type',
            prefixIcon: Icons.grass,
            enabled: !_isLoading,
            items: _cropOptions.entries.map((MapEntry<String, String> entry) {
              return DropdownMenuItem<String>(
                value: entry.value,
                child: Text(entry.key),
              );
            }).toList(),
            onChanged: (String? value) {
              setState(() {
                _selectedCropType = value;
              });
            },
          ),
        ],
      ),
    );
  }

  Widget _buildDiagnoseButton() {
    final bool canDiagnose =
        _selectedImage != null && _selectedCropType != null && !_isLoading;

    String label = 'DIAGNOSE THIS LEAF';

    if (_selectedCropType == null) {
      label = 'SELECT CROP TO CONTINUE';
    }

    return AppPrimaryButton(
      label: label,
      loadingLabel: 'DIAGNOSING...',
      icon: Icons.eco,
      height: 56,
      isLoading: _isLoading,
      onPressed: canDiagnose ? _diagnosePlant : null,
    );
  }
}
