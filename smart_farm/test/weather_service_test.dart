import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_farm/services/weather_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  group('WeatherService Caching Tests', () {
    test('WeatherData serializes to JSON and deserializes accurately', () {
      final sample = WeatherData(
        temperature: 28.5,
        feelsLike: 30.2,
        humidity: 65.0,
        windSpeed: 14.2,
        uvIndex: 7.1,
        rainfall: 2.5,
        soilMoisturePct: 45.0,
        weatherCode: 1,
        condition: 'Partly Cloudy',
        cityName: 'Mysuru',
        forecast: [
          DailyForecast(
            day: 'Tomorrow',
            weatherCode: 2,
            maxTemp: 31.0,
            minTemp: 21.0,
            rainfall: 0.0,
            condition: 'Partly Cloudy',
          ),
        ],
      );

      final json = sample.toJson();
      final restored = WeatherData.fromJson(json);

      expect(restored.temperature, equals(28.5));
      expect(restored.feelsLike, equals(30.2));
      expect(restored.humidity, equals(65.0));
      expect(restored.windSpeed, equals(14.2));
      expect(restored.uvIndex, equals(7.1));
      expect(restored.rainfall, equals(2.5));
      expect(restored.soilMoisturePct, equals(45.0));
      expect(restored.weatherCode, equals(1));
      expect(restored.condition, equals('Partly Cloudy'));
      expect(restored.cityName, equals('Mysuru'));
      expect(restored.forecast.length, equals(1));
      expect(restored.forecast.first.day, equals('Tomorrow'));
      expect(restored.forecast.first.maxTemp, equals(31.0));
    });

    test('initCache reads from SharedPreferences without crashing', () async {
      await WeatherService.initCache();
      // Should succeed gracefully when empty
    });
  });
}
