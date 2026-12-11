import 'package:flutter_test/flutter_test.dart';
import 'package:smart_campus/models/weather.dart';

import '../test_data.dart';

void main() {
  group('CampusWeather.fromJson', () {
    test('parses current conditions', () {
      final w = CampusWeather.fromJson(sampleWeatherJson());

      expect(w.timezone, 'Africa/Cairo');
      expect(w.temperatureUnit, '°C');
      expect(w.windSpeedUnit, 'km/h');
      expect(w.current.temperature, 21.4);
      expect(w.current.apparentTemperature, 20.1);
      expect(w.current.humidity, 52);
      expect(w.current.windSpeed, 11.2);
      expect(w.current.weatherCode, 2);
      expect(w.current.description, 'Partly cloudy');
      expect(w.current.isDay, isTrue);
      expect(w.current.time, DateTime(2026, 12, 7, 14, 0));
    });

    test('zips the parallel daily arrays into DailyForecast objects', () {
      final w = CampusWeather.fromJson(sampleWeatherJson());

      expect(w.daily, hasLength(3));
      expect(w.daily.first.date, DateTime(2026, 12, 7));
      expect(w.daily.first.maxTemperature, 23.0);
      expect(w.daily.first.minTemperature, 14.5);
      expect(w.daily[1].weatherCode, 61);
      expect(w.daily[1].description, 'Light rain');
      expect(w.daily[1].precipitationProbability, 70);
      expect(w.daily[2].precipitationProbability, isNull);
    });

    test('accepts integers where doubles are expected', () {
      final json = sampleWeatherJson();
      (json['current'] as Map)['temperature_2m'] = 20; // int, not double
      expect(CampusWeather.fromJson(json).current.temperature, 20.0);
    });

    test('throws FormatException when "current" is missing', () {
      expect(
        () => CampusWeather.fromJson({'timezone': 'UTC'}),
        throwsA(isA<FormatException>()),
      );
    });

    test('works without a daily block', () {
      final json = sampleWeatherJson()..remove('daily');
      expect(CampusWeather.fromJson(json).daily, isEmpty);
    });
  });

  test('WeatherCode.describe covers known and unknown codes', () {
    expect(WeatherCode.describe(0), 'Clear sky');
    expect(WeatherCode.describe(95), 'Thunderstorm');
    expect(WeatherCode.describe(1234), 'Unknown');
  });
}
