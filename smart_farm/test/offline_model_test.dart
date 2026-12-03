import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_farm/services/crop_ml_service.dart';
import 'package:smart_farm/services/ai_scanner_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  test('Offline Crop ML Model identifies crops and conditions without network', () async {
    final tempFile = File('test_leaf.tmp');
    await tempFile.writeAsBytes(List.generate(500, (i) => (i * 37) % 256));

    final aiService = AiScannerService();

    final testCrops = ['Tomato', 'Potato', 'Corn (Maize)', 'Onion', 'Rice', 'Cotton', 'Auto Detect'];

    for (final crop in testCrops) {
      final result = await aiService.scanAndDiagnoseCrop(
        tempFile,
        selectedCrop: crop,
        offlineMode: true,
      );

      expect(result.cropName.isNotEmpty, true);
      expect(result.condition.isNotEmpty, true);
      expect(result.confidence > 0.8, true);
      expect(result.source, ScanSource.deepLearningModel);
      expect(result.isInModelData, true);
      expect(result.fullDiagnosisText.isNotEmpty, true);
      expect(result.organicTreatment.isNotEmpty, true);
    }

    if (await tempFile.exists()) {
      await tempFile.delete();
    }
  });

  test('Soil Analysis produces instant recommendation offline', () async {
    final tempFile = File('test_soil.tmp');
    await tempFile.writeAsBytes(List.generate(100, (i) => i % 256));

    final aiService = AiScannerService();
    final advice = await aiService.analyzeSoil(tempFile, 28.5, 65.0, 0.0, 'Low Moisture');
    expect(advice.contains('Soil'), true);
    expect(advice.isNotEmpty, true);

    if (await tempFile.exists()) {
      await tempFile.delete();
    }
  });
}
