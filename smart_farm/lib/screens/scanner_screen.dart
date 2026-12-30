import 'dart:io';
import 'dart:ui';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import 'package:smart_farm/services/ai_scanner_service.dart';
import 'package:smart_farm/services/crop_ml_service.dart';
import 'package:smart_farm/services/auth_service.dart';
import 'package:smart_farm/screens/scan_history_screen.dart';
import 'package:smart_farm/services/translation_service.dart';
import 'package:smart_farm/widgets/farm_loader.dart';
import 'package:smart_farm/widgets/fast_page_route.dart';

class ScannerScreen extends StatefulWidget {
  const ScannerScreen({super.key});

  @override
  State<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends State<ScannerScreen> {
  final ImagePicker _picker = ImagePicker();
  final AiScannerService _aiService = AiScannerService();
  bool _isScanning = false;
  final bool _offlineMode = false;
  String? _scanResult;
  CropScanResult? _scanResultObj;
  File? _scannedImage;

  final String _selectedCrop = 'Auto Detect';

  Future<void> _scanImage(ImageSource source) async {
    try {
      final XFile? image = await _picker.pickImage(
        source: source,
        maxWidth: 1024,
        maxHeight: 1024,
        imageQuality: 82,
      );
      if (image == null) return;

      setState(() {
        _isScanning = true;
        _scannedImage = File(image.path);
        _scanResult = null;
        _scanResultObj = null;
      });

      final resultObj = await _aiService.scanAndDiagnoseCrop(
        _scannedImage!,
        selectedCrop: _selectedCrop,
        offlineMode: _offlineMode,
      );
      final cleanedResult = _cleanText(resultObj.fullDiagnosisText);

      // Save to history in background
      _saveScanHistory(_scannedImage!, resultObj, cleanedResult);

      if (mounted) {
        setState(() {
          _scanResultObj = resultObj;
          _scanResult = cleanedResult;
        });
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Error scanning image: $e')),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isScanning = false;
        });
      }
    }
  }

  Future<void> _saveScanHistory(File imageFile, CropScanResult resultObj, String resultText) async {
    try {
      final scanId = const Uuid().v4();
      final now = DateTime.now();
      String uid = (await AuthService.getUserId()) ?? FirebaseAuth.instance.currentUser?.uid ?? '';

      if (uid.isEmpty) {
        final email = await AuthService.getUserEmail();
        if (email != null && email.isNotEmpty) {
          try {
            final query = await FirebaseFirestore.instance.collection('users').where('email', isEqualTo: email.trim()).limit(1).get();
            if (query.docs.isNotEmpty) {
              uid = query.docs.first.id;
            }
          } catch (_) {}
        }
      }

      final scanData = {
        'id': scanId,
        'type': 'leaf_scan',
        'result': resultText,
        'cropName': resultObj.cropName,
        'condition': resultObj.condition,
        'confidence': resultObj.confidence,
        'imagePath': imageFile.path,
        'timestamp': now.toIso8601String(),
      };

      // 1. Save to local device cache so scans are immediately visible in history
      try {
        final prefs = await SharedPreferences.getInstance();
        final rawList = prefs.getStringList('local_scans_cache') ?? [];
        rawList.insert(0, json.encode(scanData));
        if (rawList.length > 50) rawList.removeLast();
        await prefs.setStringList('local_scans_cache', rawList);
      } catch (e) {
        debugPrint('Failed to save to local scans cache: $e');
      }

      // 2. Persist to Cloud Firestore under permanent user account
      if (uid.isNotEmpty) {
        await FirebaseFirestore.instance
            .collection('users')
            .doc(uid)
            .collection('scans')
            .doc(scanId)
            .set({
          'id': scanId,
          'type': 'leaf_scan',
          'result': resultText,
          'cropName': resultObj.cropName,
          'condition': resultObj.condition,
          'confidence': resultObj.confidence,
          'imagePath': imageFile.path,
          'timestamp': now,
        });
      }
    } catch (e) {
      debugPrint('Failed to save scan to history: $e');
    }
  }

  String _cleanText(String text) {
    return text
        .replaceAll(RegExp(r'\*\*'), '')
        .replaceAll(RegExp(r'###'), '')
        .replaceAll(RegExp(r'##'), '')
        .replaceAll(RegExp(r'#'), '')
        .trim();
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<String>(
      valueListenable: TranslationService.currentLanguage,
      builder: (context, currentLang, _) {
        return Scaffold(
          backgroundColor: Colors.black,
          body: Stack(
            children: [
              // Background Image with subtle blur
              Positioned.fill(
                child: Image.asset(
                  'assets/images/farm_bg.jpg',
                  fit: BoxFit.cover,
                ),
              ),
              Positioned.fill(
                child: BackdropFilter(
                  filter: ImageFilter.blur(sigmaX: 5, sigmaY: 5),
                  child: Container(color: Colors.black.withValues(alpha: 0.45)),
                ),
              ),

              // Main Content
              SafeArea(
                child: _scanResult != null
                    ? _buildResultView(currentLang)
                    : _buildScannerView(currentLang),
              ),

              // Back Button (Top Left)
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Builder(
                    builder: (context) {
                      final canPop = Navigator.canPop(context);
                      if (!canPop) return const SizedBox.shrink();

                      return GestureDetector(
                        onTap: () => Navigator.maybePop(context),
                        child: Container(
                          padding: const EdgeInsets.all(8),
                          decoration: const BoxDecoration(
                            color: Colors.black45,
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(Icons.arrow_back, color: Colors.white),
                        ),
                      );
                    },
                  ),
                ),
              ),

              // Top Right: Scan History icon only
              SafeArea(
                child: Align(
                  alignment: Alignment.topRight,
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: GestureDetector(
                      onTap: () {
                        Navigator.push(context, FastPageRoute(page: const ScanHistoryScreen()));
                      },
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: const BoxDecoration(
                          color: Colors.black45,
                          shape: BoxShape.circle,
                        ),
                        child: const Icon(Icons.history, color: Colors.white),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  /// Clean, modern Scanner View without clutter
  Widget _buildScannerView(String currentLang) {
    return Column(
      children: [
        const SizedBox(height: 32),
        Text(
          TranslationService.translate('scan_crop'),
          style: const TextStyle(
            color: Colors.white,
            fontSize: 26,
            fontWeight: FontWeight.bold,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          TranslationService.translate('align_leaf_hint'),
          style: const TextStyle(color: Colors.white70, fontSize: 13),
        ),
        const Spacer(),

        // Clean Viewfinder Frame
        Center(
          child: SizedBox(
            width: 280,
            height: 280,
            child: Stack(
              children: [
                CustomPaint(
                  size: const Size(280, 280),
                  painter: ScannerFramePainter(),
                ),
                if (_isScanning)
                  Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const FarmLoader(size: 56, color: Color(0xFF28A745)),
                        const SizedBox(height: 16),
                        Text(
                          TranslationService.translate('analyzing_leaf'),
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ),
        const Spacer(),

        // Action Buttons
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 28),
          child: Column(
            children: [
              ElevatedButton.icon(
                onPressed: _isScanning ? null : () => _scanImage(ImageSource.camera),
                icon: const Icon(Icons.camera_alt, color: Colors.white),
                label: Text(
                  TranslationService.translate('scan_with_camera'),
                  style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF28A745),
                  minimumSize: const Size(double.infinity, 52),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                onPressed: _isScanning ? null : () => _scanImage(ImageSource.gallery),
                icon: const Icon(Icons.photo_library_outlined, color: Colors.white),
                label: Text(
                  TranslationService.translate('upload_from_gallery'),
                  style: const TextStyle(color: Colors.white, fontSize: 16),
                ),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: Colors.white60),
                  minimumSize: const Size(double.infinity, 52),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                ),
              ),
              const SizedBox(height: 18),

              // Helpful Tips
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.wb_sunny_outlined, color: Colors.white70, size: 15),
                  const SizedBox(width: 5),
                  Text(TranslationService.translate('good_lighting'), style: const TextStyle(color: Colors.white70, fontSize: 12)),
                  const SizedBox(width: 24),
                  const Icon(Icons.center_focus_weak, color: Colors.white70, size: 15),
                  const SizedBox(width: 5),
                  Text(TranslationService.translate('clear_focus'), style: const TextStyle(color: Colors.white70, fontSize: 12)),
                ],
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ],
    );
  }

  /// Clean, readable Result View
  Widget _buildResultView(String currentLang) {
    final resultObj = _scanResultObj;
    final isHealthy = resultObj?.isHealthy ?? false;
    final localizedCropName = resultObj?.getLocalizedCropName(currentLang) ?? "";
    final localizedCondition = resultObj?.getLocalizedCondition(currentLang) ?? "Inspection Complete";
    final localizedSymptoms = resultObj?.getLocalizedSymptoms(currentLang) ?? "";
    final localizedCause = resultObj?.getLocalizedCause(currentLang) ?? "";
    final localizedOrganic = resultObj?.getLocalizedOrganicTreatment(currentLang) ?? "";
    final localizedChemical = resultObj?.getLocalizedChemicalTreatment(currentLang) ?? "";
    final localizedPrevention = resultObj?.getLocalizedPrevention(currentLang) ?? "";

    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const SizedBox(height: 36),

          // Header Status Bar
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Expanded(
                child: Text(
                  resultObj != null
                      ? "$localizedCropName ${TranslationService.translate('diagnosis')}"
                      : TranslationService.translate('analysis_result'),
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                decoration: BoxDecoration(
                  color: isHealthy ? const Color(0xFF28A745) : Colors.orangeAccent,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  isHealthy
                      ? TranslationService.translate('healthy')
                      : TranslationService.translate('attention_needed'),
                  style: const TextStyle(
                    color: Colors.black,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),

          // Scanned Image
          if (_scannedImage != null)
            ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Container(
                height: 200,
                width: double.infinity,
                decoration: BoxDecoration(
                  color: Colors.white10,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: Image.file(_scannedImage!, fit: BoxFit.cover),
              ),
            ),
          if (_scannedImage != null) const SizedBox(height: 16),

          // Condition Name Card
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.white12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  TranslationService.translate('identified_condition'),
                  style: const TextStyle(
                    color: Colors.white54,
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    letterSpacing: 0.5,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  localizedCondition,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                if (resultObj != null) ...[
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Icon(
                        resultObj.source == ScanSource.geminiVision
                            ? Icons.cloud_done_outlined
                            : Icons.phone_android_outlined,
                        size: 14,
                        color: resultObj.source == ScanSource.geminiVision
                            ? Colors.lightBlueAccent
                            : Colors.amberAccent,
                      ),
                      const SizedBox(width: 6),
                      Expanded(
                        child: Text(
                          resultObj.fallbackReason != null
                              ? '${resultObj.sourceBadgeLabel} (Fallback: ${resultObj.fallbackReason})'
                              : resultObj.sourceBadgeLabel,
                          style: TextStyle(
                            color: resultObj.source == ScanSource.geminiVision
                                ? Colors.lightBlueAccent
                                : Colors.white70,
                            fontSize: 11,
                          ),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 14),

          // Top Candidates Breakdown (PlantAi Multi-Class Breakdown)
          if (resultObj != null && resultObj.topPredictions != null && resultObj.topPredictions!.length > 1) ...[
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.06),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.white12),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    TranslationService.translate('top_predicted_candidates'),
                    style: const TextStyle(
                      color: Colors.white54,
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 8),
                  ...resultObj.topPredictions!.map((pred) {
                    final percent = (pred.confidence * 100).toStringAsFixed(1);
                    return Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Row(
                        children: [
                          Expanded(
                            child: Text(
                              "${pred.getLocalizedPlant(currentLang)} ${pred.getLocalizedCondition(currentLang)}",
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 13,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                            decoration: BoxDecoration(
                              color: pred.isHealthy ? Colors.green.withValues(alpha: 0.25) : Colors.orange.withValues(alpha: 0.25),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              "$percent%",
                              style: TextStyle(
                                color: pred.isHealthy ? Colors.greenAccent : Colors.orangeAccent,
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  }),
                ],
              ),
            ),
            const SizedBox(height: 14),
          ],

          // Structured Guidance
          if (resultObj != null && (localizedSymptoms.isNotEmpty && localizedSymptoms != 'N/A')) ...[
            _buildDiagnosisCard(
              title: TranslationService.translate('symptoms_and_cause'),
              icon: Icons.search,
              color: Colors.amberAccent,
              content: "$localizedSymptoms\n\n${TranslationService.translate('cause_label')} $localizedCause",
            ),
            const SizedBox(height: 12),
            if (!resultObj.isHealthy && localizedOrganic != 'N/A' && localizedOrganic.isNotEmpty) ...[
              _buildDiagnosisCard(
                title: TranslationService.translate('organic_treatment'),
                icon: Icons.eco,
                color: const Color(0xFF28A745),
                content: localizedOrganic,
              ),
              const SizedBox(height: 12),
              _buildDiagnosisCard(
                title: TranslationService.translate('chemical_treatment'),
                icon: Icons.science,
                color: Colors.lightBlueAccent,
                content: localizedChemical,
              ),
              const SizedBox(height: 12),
            ],
            if (localizedPrevention.isNotEmpty && localizedPrevention != 'N/A') ...[
              _buildDiagnosisCard(
                title: TranslationService.translate('prevention_management'),
                icon: Icons.shield,
                color: Colors.tealAccent,
                content: localizedPrevention,
              ),
            ],
          ] else ...[
            Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.08),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: Colors.white24),
              ),
              child: Text(
                _scanResult ?? "",
                style: const TextStyle(color: Colors.white, fontSize: 14, height: 1.45),
              ),
            ),
          ],
          const SizedBox(height: 28),

          // Scan Another Button
          ElevatedButton(
            onPressed: () {
              setState(() {
                _scanResult = null;
                _scanResultObj = null;
                _scannedImage = null;
              });
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF28A745),
              minimumSize: const Size(double.infinity, 52),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: Text(
              TranslationService.translate('scan_another_crop'),
              style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
            ),
          ),
          const SizedBox(height: 30),
        ],
      ),
    );
  }

  Widget _buildDiagnosisCard({
    required String title,
    required IconData icon,
    required Color color,
    required String content,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: color.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 20),
              const SizedBox(width: 8),
              Text(
                title,
                style: TextStyle(color: color, fontSize: 15, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            content,
            style: const TextStyle(color: Colors.white, fontSize: 13.5, height: 1.4),
          ),
        ],
      ),
    );
  }
}

class ScannerFramePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = const Color(0xFF28A745)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 4.0;

    const double cornerLength = 40.0;
    const double radius = 16.0;

    // Top-left
    canvas.drawPath(
      Path()
        ..moveTo(0, cornerLength)
        ..lineTo(0, radius)
        ..arcToPoint(const Offset(radius, 0), radius: const Radius.circular(radius))
        ..lineTo(cornerLength, 0),
      paint,
    );

    // Top-right
    canvas.drawPath(
      Path()
        ..moveTo(size.width - cornerLength, 0)
        ..lineTo(size.width - radius, 0)
        ..arcToPoint(Offset(size.width, radius), radius: const Radius.circular(radius))
        ..lineTo(size.width, cornerLength),
      paint,
    );

    // Bottom-left
    canvas.drawPath(
      Path()
        ..moveTo(0, size.height - cornerLength)
        ..lineTo(0, size.height - radius)
        ..arcToPoint(Offset(radius, size.height), radius: const Radius.circular(radius))
        ..lineTo(cornerLength, size.height),
      paint,
    );

    // Bottom-right
    canvas.drawPath(
      Path()
        ..moveTo(size.width - cornerLength, size.height)
        ..lineTo(size.width - radius, size.height)
        ..arcToPoint(Offset(size.width, size.height - radius), radius: const Radius.circular(radius))
        ..lineTo(size.width, size.height - cornerLength),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
