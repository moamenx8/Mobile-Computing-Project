import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:smart_campus/services/settings_controller.dart';
import 'package:smart_campus/services/weather_service.dart';

import '../test_data.dart';

void main() {
  group('WeatherService', () {
    test('builds the Open-Meteo URL with the chosen unit', () {
      final uri = WeatherService(client: MockClient((_) async => http.Response('', 200)))
          .buildUri(unit: TemperatureUnit.fahrenheit);

      expect(uri.host, 'api.open-meteo.com');
      expect(uri.path, '/v1/forecast');
      expect(uri.queryParameters['temperature_unit'], 'fahrenheit');
      expect(uri.queryParameters['timezone'], 'auto');
      expect(uri.queryParameters['current'], contains('weather_code'));
      expect(uri.queryParameters['daily'], contains('temperature_2m_max'));
    });

    test('returns a parsed model on HTTP 200', () async {
      final service = WeatherService(
        client: MockClient((request) async => http.Response(
              jsonEncode(sampleWeatherJson()),
              200,
              headers: {'content-type': 'application/json; charset=utf-8'},
            )),
      );

      final weather = await service.fetchCampusWeather();
      expect(weather.current.temperature, 21.4);
      expect(weather.daily, hasLength(3));
    });

    test('reports no internet on SocketException', () async {
      final service = WeatherService(
        client: MockClient((_) => throw const SocketException('Failed host lookup')),
      );

      await expectLater(
        service.fetchCampusWeather(),
        throwsA(isA<WeatherException>()
            .having((e) => e.isOffline, 'isOffline', isTrue)
            .having((e) => e.message, 'message', contains('No internet'))),
      );
    });

    test('reports a connection problem on ClientException', () async {
      final service = WeatherService(
        client: MockClient((_) => throw http.ClientException('Connection closed')),
      );

      await expectLater(
        service.fetchCampusWeather(),
        throwsA(isA<WeatherException>()
            .having((e) => e.isOffline, 'isOffline', isTrue)),
      );
    });

    test('reports the HTTP status on a server error', () async {
      final service = WeatherService(
        client: MockClient((_) async => http.Response('oops', 503)),
      );

      await expectLater(
        service.fetchCampusWeather(),
        throwsA(isA<WeatherException>()
            .having((e) => e.message, 'message', contains('503'))
            .having((e) => e.isOffline, 'isOffline', isFalse)),
      );
    });

    test('reports invalid JSON clearly', () async {
      final service = WeatherService(
        client: MockClient((_) async => http.Response('<html>not json</html>', 200)),
      );

      await expectLater(
        service.fetchCampusWeather(),
        throwsA(isA<WeatherException>()
            .having((e) => e.message, 'message', contains('unexpected format'))),
      );
    });
  });
}
