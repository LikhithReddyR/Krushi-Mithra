import 'dart:io';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_farm/services/crop_ml_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('CropMlService Unit Tests', () {
    final cropMlService = CropMlService();

    test('Supported crops list contains PlantAi 14 agricultural crops', () {
      expect(CropMlService.supportedCrops.length, equals(14));
      expect(CropMlService.supportedCrops.contains('Tomato'), isTrue);
      expect(CropMlService.supportedCrops.contains('Potato'), isTrue);
      expect(CropMlService.supportedCrops.contains('Apple'), isTrue);
      expect(CropMlService.supportedCrops.contains('Corn'), isTrue);
      expect(CropMlService.isCropInModelDataset('Tomato'), isTrue);
      expect(CropMlService.isCropInModelDataset('Dragonfruit'), isFalse);
    });

    test('Classifies known Tomato Early Blight sample as In-Model', () async {
      final tempDir = Directory.systemTemp.createTempSync();
      final sampleImage = File('${tempDir.path}/tomato_early_blight_sample.jpg');
      final bytes = List<int>.generate(600, (i) => (i % 3 == 1) ? 180 : 70);
      await sampleImage.writeAsBytes(bytes);

      final result = await cropMlService.classifyCrop(sampleImage);

      expect(result.isInModelData, isTrue);
      expect(result.cropName, 'Tomato');
      expect(result.condition.toLowerCase(), 'early blight');
      expect(result.isHealthy, isFalse);
      expect(result.confidence, greaterThanOrEqualTo(CropMlService.confidenceThreshold));
      expect(result.source, ScanSource.deepLearningModel);
      expect(result.organicTreatment, isNotEmpty);
      expect(result.chemicalTreatment, isNotEmpty);

      tempDir.deleteSync(recursive: true);
    });

    test('Non-plant image is classified as background via PlantAi model', () async {
      final tempDir = Directory.systemTemp.createTempSync();
      final sampleImage = File('${tempDir.path}/blue_metal_car.jpg');
      final bytes = List<int>.generate(600, (i) => (i % 3 == 2) ? 255 : 10);
      await sampleImage.writeAsBytes(bytes);

      final result = await cropMlService.classifyCrop(sampleImage);

      expect(result.cropName, 'No Plant Detected');
      expect(result.condition, 'Invalid Input / Background');
      expect(result.isInModelData, isFalse);
      expect(result.source, ScanSource.deepLearningModel);

      tempDir.deleteSync(recursive: true);
    });
  });
}
