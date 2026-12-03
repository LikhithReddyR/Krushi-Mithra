import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_farm/services/translation_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('TranslationService Tests', () {
    test('Language normalization handles English, Hindi, and Kannada variations', () {
      expect(TranslationService.normalizeLanguage('English'), equals('English'));
      expect(TranslationService.normalizeLanguage('english'), equals('English'));

      expect(TranslationService.normalizeLanguage('Hindi'), equals('हिंदी'));
      expect(TranslationService.normalizeLanguage('hindi'), equals('हिंदी'));
      expect(TranslationService.normalizeLanguage('हिंदी'), equals('हिंदी'));
      expect(TranslationService.normalizeLanguage('hi'), equals('हिंदी'));

      expect(TranslationService.normalizeLanguage('Kannada'), equals('ಕನ್ನಡ'));
      expect(TranslationService.normalizeLanguage('kannada'), equals('ಕನ್ನಡ'));
      expect(TranslationService.normalizeLanguage('ಕನ್ನಡ'), equals('ಕನ್ನಡ'));
      expect(TranslationService.normalizeLanguage('kn'), equals('ಕನ್ನಡ'));
      expect(TranslationService.normalizeLanguage('ಕನ್ನಡ (Kannada)'), equals('ಕನ್ನಡ'));
    });

    test('TranslationService persists language choice to SharedPreferences', () async {
      await TranslationService.changeLanguage('ಕನ್ನಡ');
      expect(TranslationService.currentLanguage.value, equals('ಕನ್ನಡ'));

      // Check SharedPreferences
      final prefs = await SharedPreferences.getInstance();
      expect(prefs.getString('selected_app_language'), equals('ಕನ್ನಡ'));

      // Re-initialize from SharedPreferences
      TranslationService.currentLanguage.value = 'English';
      await TranslationService.init();
      expect(TranslationService.currentLanguage.value, equals('ಕನ್ನಡ'));
    });

    test('English translations work for all core keys', () async {
      await TranslationService.changeLanguage('English');
      expect(TranslationService.translate('home'), equals('Home'));
      expect(TranslationService.translate('weather'), equals('Weather'));
      expect(TranslationService.translate('my_profile'), equals('My Profile'));
      expect(TranslationService.translate('reminders'), equals('Reminders'));
      expect(TranslationService.translate('locate_farm'), equals('Locate Farm'));
      expect(TranslationService.translate('watch_videos'), equals('Watch Videos'));
      expect(TranslationService.translate('change_language'), equals('Change Language'));
      expect(TranslationService.translate('dark_mode'), equals('Dark Mode'));
      expect(TranslationService.translate('my_orders'), equals('My Orders'));
    });

    test('Kannada translations work accurately for all core keys', () async {
      await TranslationService.changeLanguage('ಕನ್ನಡ');
      expect(TranslationService.translate('home'), equals('ಮುಖಪುಟ'));
      expect(TranslationService.translate('weather'), equals('ಹವಾಮಾನ'));
      expect(TranslationService.translate('my_profile'), equals('ನನ್ನ ಪ್ರೊಫೈಲ್'));
      expect(TranslationService.translate('reminders'), equals('ಜ್ಞಾಪನೆಗಳು'));
      expect(TranslationService.translate('locate_farm'), equals('ಜಮೀನು ಪತ್ತೆ'));
      expect(TranslationService.translate('watch_videos'), equals('ವೀಡಿಯೊಗಳು'));
      expect(TranslationService.translate('change_language'), equals('ಭಾಷೆ ಬದಲಾಯಿಸಿ'));
      expect(TranslationService.translate('dark_mode'), equals('ಡಾರ್ಕ್ ಮೋಡ್'));
      expect(TranslationService.translate('my_orders'), equals('ನನ್ನ ಆರ್ಡರ್‌ಗಳು'));
      expect(TranslationService.translate('namaste'), equals('ನಮಸ್ಕಾರ'));
      expect(TranslationService.translate('karnataka_hub'), equals('ಕರ್ನಾಟಕ ಮಂಡಿ ಹಬ್'));
      expect(TranslationService.translate('sell_crop'), equals('ಬೆಳೆ ಮಾರಿ'));
      expect(TranslationService.translate('seeds'), equals('ಬೀಜಗಳು'));
      expect(TranslationService.translate('fertilizers'), equals('ರಸಗೊಬ್ಬರಗಳು'));
      expect(TranslationService.translate('pesticides'), equals('ಕೀಟನಾಶಕಗಳು'));
      expect(TranslationService.translate('krushi_angadi'), equals('ಕೃಷಿ ಅಂಗಡಿ'));
      expect(TranslationService.translate('machinery_rental'), equals('ಯಂತ್ರೋಪಕರಣಗಳ ಬಾಡಿಗೆ'));
      expect(TranslationService.translateProductName('Arka Rakshak Tomato F1'), equals('ಅರ್ಕಾ ರಕ್ಷಕ್ ಟೊಮೆಟೊ F1 ಬೀಜಗಳು'));
      expect(TranslationService.translateBrand('IIHR'), equals('ಐಐಎಚ್‌ಆರ್ (IIHR)'));
    });

    test('Hindi translations work accurately for all core keys', () async {
      await TranslationService.changeLanguage('हिंदी');
      expect(TranslationService.translate('home'), equals('होम'));
      expect(TranslationService.translate('weather'), equals('मौसम'));
      expect(TranslationService.translate('my_profile'), equals('मेरी प्रोफ़ाइल'));
      expect(TranslationService.translate('reminders'), equals('अनुस्मारक'));
      expect(TranslationService.translate('locate_farm'), equals('खेत खोजें'));
      expect(TranslationService.translate('watch_videos'), equals('वीडियो देखें'));
      expect(TranslationService.translate('change_language'), equals('भाषा बदलें'));
      expect(TranslationService.translate('dark_mode'), equals('डार्क मोड'));
      expect(TranslationService.translate('my_orders'), equals('मेरे ऑर्डर'));
      expect(TranslationService.translate('namaste'), equals('नमस्ते'));
      expect(TranslationService.translate('karnataka_hub'), equals('कर्नाटक हब'));
      expect(TranslationService.translate('sell_crop'), equals('फसल बेचें'));
    });
  });
}
