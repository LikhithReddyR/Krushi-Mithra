import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:smart_farm/data/mock_machinery_data.dart';
import 'package:smart_farm/models/machine_model.dart';
import 'package:smart_farm/screens/krishi_yard_categories_screen.dart';
import 'package:smart_farm/screens/krishi_yard_variants_screen.dart';
import 'package:smart_farm/screens/rent_screen.dart';
import 'package:smart_farm/services/cart_service.dart';
import 'package:smart_farm/services/translation_service.dart';
import 'package:smart_farm/widgets/machinery_cards.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('Kṛṣi Yard Data Models & Mock Data', () {
    test('MockMachineryData contains 8 categories with nested variants', () {
      expect(MockMachineryData.categories.length, equals(8));

      final categoryNames = MockMachineryData.categories.map((c) => c.name).toList();
      expect(categoryNames, contains('Tractors'));
      expect(categoryNames, contains('Telescopic Boom Lift'));
      expect(categoryNames, contains('Road Rollers'));
      expect(categoryNames, contains('Backhoe Loaders'));
      expect(categoryNames, contains('Excavators'));
      expect(categoryNames, contains('Mini Excavators'));
      expect(categoryNames, contains('Concrete Transit Mixers'));
      expect(categoryNames, contains('Tipper'));

      for (final cat in MockMachineryData.categories) {
        expect(cat.variants.isNotEmpty, isTrue, reason: '${cat.name} should have variants');
        for (final v in cat.variants) {
          expect(v.pricePerDay, greaterThan(0));
          expect(v.pricePerWeek, greaterThan(v.pricePerDay));
          expect(v.pricePerMonth, greaterThan(v.pricePerWeek));
          expect(v.label.isNotEmpty, isTrue);
        }
      }
    });

    test('MachineVariant and MachineCategory serialize to/from Map cleanly', () {
      const variant = MachineVariant(
        id: 'test-v1',
        categoryId: 'tractors',
        label: '50 HP',
        imageUrl: 'https://example.com/test.jpg',
        pricePerDay: 1500,
        pricePerWeek: 9000,
        pricePerMonth: 30000,
        brand: 'John Deere',
      );

      final map = variant.toMap();
      final fromMap = MachineVariant.fromMap(map);
      expect(fromMap.id, equals('test-v1'));
      expect(fromMap.pricePerDay, equals(1500));
      expect(fromMap.brand, equals('John Deere'));
    });
  });

  group('Kṛṣi Yard Widget Rendering & Cart Integration', () {
    setUp(() {
      CartService.instance.clearCart();
    });

    testWidgets('MachineCategoryCard displays name, count badge and fires onTap',
        (WidgetTester tester) async {
      bool tapped = false;
      final category = MockMachineryData.categories.first;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MachineCategoryCard(
              category: category,
              onTap: () {
                tapped = true;
              },
            ),
          ),
        ),
      );

      expect(find.text(category.name), findsOneWidget);
      expect(find.text('${category.variants.length} Models Available'), findsOneWidget);

      await tester.tap(find.text(category.name));
      await tester.pump();
      expect(tapped, isTrue);
    });

    testWidgets('MachineVariantCard displays label and 3 price rows',
        (WidgetTester tester) async {
      final variant = MockMachineryData.categories.first.variants.first;
      bool cartClicked = false;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: MachineVariantCard(
              variant: variant,
              onAddToCart: () {
                cartClicked = true;
              },
            ),
          ),
        ),
      );

      expect(find.text(variant.label), findsOneWidget);
      expect(find.textContaining('day'), findsWidgets);
      expect(find.textContaining('/wk'), findsWidgets);
      expect(find.textContaining('/mo'), findsWidgets);
      expect(find.text('Book Now'), findsOneWidget);

      await tester.tap(find.text('Book Now'));
      await tester.pump();
      expect(cartClicked, isTrue);
    });

    test('Tractor variants have distinct images and rates scaled strictly by HP', () {
      final tractors = MockMachineryData.categories.firstWhere((c) => c.id == 'tractors');
      expect(tractors.variants.length, equals(5));

      // Assert price increases strictly with HP tiers
      for (int i = 0; i < tractors.variants.length - 1; i++) {
        expect(
          tractors.variants[i + 1].pricePerDay,
          greaterThan(tractors.variants[i].pricePerDay),
          reason: '${tractors.variants[i + 1].label} should cost more than ${tractors.variants[i].label}',
        );
      }

      // Assert distinct images
      final imageSet = tractors.variants.map((v) => v.imageUrl).toSet();
      expect(imageSet.length, equals(tractors.variants.length),
          reason: 'Every tractor variant should have its own distinct image');
    });

    test('All equipment categories (booms, rollers, loaders, excavators, mixers, tippers) have distinct images', () {
      for (final category in MockMachineryData.categories) {
        final variantImages = category.variants.map((v) => v.imageUrl).toSet();
        expect(
          variantImages.length,
          equals(category.variants.length),
          reason: 'Every variant in "${category.name}" must have a distinct image',
        );
      }
    });

    testWidgets('KrishiYardCategoriesScreen renders app bar with location subtitle',
        (WidgetTester tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: KrishiYardCategoriesScreen(initialLocation: 'Hyderabad'),
        ),
      );
      await tester.pump();

      expect(find.text('Machinery for Rent'), findsOneWidget);
      expect(find.text('in Hyderabad'), findsOneWidget);
      expect(find.text('Tractors'), findsOneWidget);
    });

    testWidgets('KrishiYardVariantsScreen renders category name in app bar',
        (WidgetTester tester) async {
      final category = MockMachineryData.categories.first;
      await tester.pumpWidget(
        MaterialApp(
          home: KrishiYardVariantsScreen(
            category: category,
            location: 'Hyderabad',
          ),
        ),
      );
      await tester.pump();

      expect(find.text(category.name), findsWidgets);
      expect(find.text('in Hyderabad'), findsOneWidget);
      expect(find.text(category.variants.first.label), findsOneWidget);
    });

    test('Machinery categories and booking keys translate into Kannada and Hindi correctly', () {
      // 1. Kannada (ಕನ್ನಡ)
      TranslationService.currentLanguage.value = 'ಕನ್ನಡ';
      final tractorCategory = MockMachineryData.categories.firstWhere((c) => c.id == 'tractors');
      expect(tractorCategory.localizedName, equals('ಟ್ರಾಕ್ಟರುಗಳು'));
      expect(TranslationService.translate('farm_dispatch_booking'), equals('ಕೃಷಿ ಜಮೀನು ರವಾನೆ ಮತ್ತು ಬುಕಿಂಗ್'));
      expect(TranslationService.translate('booking_confirmed_title'), equals('ಬುಕಿಂಗ್ ದೃಢೀಕರಿಸಲಾಗಿದೆ!'));
      expect(TranslationService.translate('transparent_fare_breakdown'), equals('ಸ್ಪಷ್ಟ ದರ ವಿವರಣೆ'));
      expect(TranslationService.translate('wide_paved_road'), equals('ಅಗಲವಾದ ಡಾಂಬರು/ಕಾಂಕ್ರೀಟ್ ರಸ್ತೆ'));
      expect(TranslationService.translate('narrow_mud_path'), equals('ಕಿರಿದಾದ ಮಣ್ಣಿನ ರಸ್ತೆ'));

      // 2. Hindi (हिंदी)
      TranslationService.currentLanguage.value = 'हिंदी';
      expect(tractorCategory.localizedName, equals('ट्रैक्टर'));
      expect(TranslationService.translate('farm_dispatch_booking'), equals('खेत प्रेषण और बुकिंग'));
      expect(TranslationService.translate('booking_confirmed_title'), equals('बुकिंग की पुष्टि हो गई!'));
      expect(TranslationService.translate('transparent_fare_breakdown'), equals('पारदर्शी किराया विवरण'));
      expect(TranslationService.translate('wide_paved_road'), equals('चौड़ी पक्की सड़क'));
      expect(TranslationService.translate('narrow_mud_path'), equals('सकरा कच्चा रास्ता'));

      // 3. English (Reset)
      TranslationService.currentLanguage.value = 'English';
      expect(tractorCategory.localizedName, equals('Tractors'));
      expect(TranslationService.translate('farm_dispatch_booking'), equals('Farm Dispatch & Booking'));
      expect(TranslationService.translate('booking_confirmed_title'), equals('Booking Confirmed!'));
    });

    testWidgets('RentScreen and Machinery cards render with NO overflow on narrow 320px width',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(320, 640);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      // Test in Kannada (longer strings)
      TranslationService.currentLanguage.value = 'ಕನ್ನಡ';

      await tester.pumpWidget(
        const MaterialApp(
          home: RentScreen(),
        ),
      );
      await tester.pump();

      // Ensure no flutter overflow errors occurred
      expect(tester.takeException(), isNull);
      expect(find.byType(RentScreen), findsOneWidget);

      // Reset language
      TranslationService.currentLanguage.value = 'English';
    });
  });
}
