import 'package:flutter_test/flutter_test.dart';
import 'package:smart_farm/data/plant_ai_model_data.dart';
import 'package:smart_farm/data/plant_ai_translations.dart';
import 'package:smart_farm/services/crop_ml_service.dart';
import 'package:smart_farm/services/translation_service.dart';

void main() {
  group('Offline Scanner Multilingual Localization Tests', () {
    test('Verify Apple Scab (Class 0) in English, Hindi, and Kannada', () {
      // 1. English
      final en = PlantAiModelData.getLocalized(0, 'English');
      expect(en.plant, 'Apple');
      expect(en.condition, 'scab');
      expect(en.symptoms, contains('Dark olive-green'));

      // 2. Hindi
      final hi = PlantAiModelData.getLocalized(0, 'हिंदी');
      expect(hi.plant, 'सेब');
      expect(hi.condition, 'पपड़ी रोग (स्कैब)');
      expect(hi.symptoms, contains('पत्तियों और फलों'));
      expect(hi.cause, contains('Venturia inaequalis'));

      // 3. Kannada
      final kn = PlantAiModelData.getLocalized(0, 'ಕನ್ನಡ');
      expect(kn.plant, 'ಸೇಬು');
      expect(kn.condition, 'ಸ್ಕ್ಯಾಬ್ ರೋಗ');
      expect(kn.symptoms, contains('ಎಲೆಗಳು ಮತ್ತು ಹಣ್ಣುಗಳ ಮೇಲೆ'));
      expect(kn.cause, contains('Venturia inaequalis'));
    });

    test('Verify Tomato Healthy (Class 38) in English, Hindi, and Kannada', () {
      final en = PlantAiModelData.getLocalized(38, 'English');
      expect(en.plant, 'Tomato');
      expect(en.condition, 'healthy');

      final hi = PlantAiModelData.getLocalized(38, 'हिंदी');
      expect(hi.plant, 'टमाटर');
      expect(hi.condition, 'स्वस्थ');
      expect(hi.chemicalTreatment, contains('किसी रासायनिक'));

      final kn = PlantAiModelData.getLocalized(38, 'ಕನ್ನಡ');
      expect(kn.plant, 'ಟೊಮೆಟೊ');
      expect(kn.condition, 'ಆರೋಗ್ಯಕರ');
      expect(kn.chemicalTreatment, contains('ಯಾವುದೇ ರಾಸಾಯನಿಕ'));
    });

    test('Verify CropScanResult dynamic localization upon language change', () {
      const result = CropScanResult(
        cropName: 'Apple',
        condition: 'scab',
        isHealthy: false,
        confidence: 0.95,
        isInModelData: true,
        source: ScanSource.deepLearningModel,
        cause: 'Venturia inaequalis',
        symptoms: 'Dark spots',
        organicTreatment: 'Neem oil',
        chemicalTreatment: 'Fungicide',
        prevention: 'Prune trees',
        fullDiagnosisText: '',
        classIndex: 0,
      );

      // In English
      expect(result.getLocalizedCropName('English'), 'Apple');
      expect(result.getLocalizedCondition('English'), 'scab');

      // Switch to Hindi
      expect(result.getLocalizedCropName('हिंदी'), 'सेब');
      expect(result.getLocalizedCondition('हिंदी'), 'पपड़ी रोग (स्कैब)');

      // Switch to Kannada
      expect(result.getLocalizedCropName('ಕನ್ನಡ'), 'ಸೇಬು');
      expect(result.getLocalizedCondition('ಕನ್ನಡ'), 'ಸ್ಕ್ಯಾಬ್ ರೋಗ');
    });

    test('Verify crop name selector translations', () {
      expect(PlantAiTranslations.getLocalizedCropName('Apple', 'हिंदी'), 'सेब');
      expect(PlantAiTranslations.getLocalizedCropName('Apple', 'ಕನ್ನಡ'), 'ಸೇಬು');
      expect(PlantAiTranslations.getLocalizedCropName('Tomato', 'हिंदी'), 'टमाटर');
      expect(PlantAiTranslations.getLocalizedCropName('Tomato', 'ಕನ್ನಡ'), 'ಟೊಮೆಟೊ');
      expect(PlantAiTranslations.getLocalizedCropName('Potato', 'हिंदी'), 'आलू');
      expect(PlantAiTranslations.getLocalizedCropName('Potato', 'ಕನ್ನಡ'), 'ಆಲೂಗಡ್ಡೆ');
      expect(PlantAiTranslations.getLocalizedCropName('Corn', 'हिंदी'), 'मकई');
      expect(PlantAiTranslations.getLocalizedCropName('Corn', 'ಕನ್ನಡ'), 'ಜೋಳ');
      expect(PlantAiTranslations.getLocalizedCropName('Auto Detect', 'हिंदी'), 'स्वतः पहचान');
      expect(PlantAiTranslations.getLocalizedCropName('Auto Detect', 'ಕನ್ನಡ'), 'ಸ್ವಯಂ ಪತ್ತೆ');
    });

    test('Verify TranslationService scanner UI keys in all 3 languages', () {
      TranslationService.currentLanguage.value = 'English';
      expect(TranslationService.translate('diagnosis'), 'Diagnosis');
      expect(TranslationService.translate('identified_condition'), 'IDENTIFIED CONDITION');
      expect(TranslationService.translate('top_predicted_candidates'), 'TOP PREDICTED CANDIDATES');
      expect(TranslationService.translate('symptoms_and_cause'), 'Symptoms & Cause');

      TranslationService.currentLanguage.value = 'हिंदी';
      expect(TranslationService.translate('diagnosis'), 'निदान');
      expect(TranslationService.translate('identified_condition'), 'पहचानी गई स्थिति');
      expect(TranslationService.translate('top_predicted_candidates'), 'शीर्ष संभावित उम्मीदवार');
      expect(TranslationService.translate('symptoms_and_cause'), 'लक्षण एवं कारण');

      TranslationService.currentLanguage.value = 'ಕನ್ನಡ';
      expect(TranslationService.translate('diagnosis'), 'ರೋಗನಿರ್ಣಯ');
      expect(TranslationService.translate('identified_condition'), 'ಗುರುತಿಸಲಾದ ಸ್ಥಿತಿ');
      expect(TranslationService.translate('top_predicted_candidates'), 'ಪ್ರಮುಖ ಸಂಭಾವ್ಯ ರೋಗನಿರ್ಣಯಗಳು');
      expect(TranslationService.translate('symptoms_and_cause'), 'ಲಕ್ಷಣಗಳು ಮತ್ತು ಕಾರಣ');
    });
  });
}
