import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

import '../config/campus_config.dart';
import '../models/weather.dart';
import 'settings_controller.dart';

/// Error with a message that can be shown directly to the student.
class WeatherException implements Exception {
  const WeatherException(this.message, {this.isOffline = false});
  final String message;
  final bool isOffline;

  @override
  String toString() => message;
}

/// Fetches live campus weather from Open-Meteo (free, no API key).
class WeatherService {
  WeatherService({http.Client? client}) : _client = client ?? http.Client();

  final http.Client _client;

  static const String _host = 'api.open-meteo.com';
  static const Duration timeout = Duration(seconds: 12);

  Uri buildUri({
    double latitude = CampusConfig.latitude,
    double longitude = CampusConfig.longitude,
    TemperatureUnit unit = TemperatureUnit.celsius,
  }) {
    return Uri.https(_host, '/v1/forecast', {
      'latitude': latitude.toString(),
      'longitude': longitude.toString(),
      'current': 'temperature_2m,relative_humidity_2m,apparent_temperature,'
          'is_day,weather_code,wind_speed_10m',
      'daily': 'weather_code,temperature_2m_max,temperature_2m_min,'
          'precipitation_probability_max',
      'temperature_unit': unit.name, // "celsius" or "fahrenheit"
      'timezone': 'auto',
      'forecast_days': '7',
    });
  }

  Future<CampusWeather> fetchCampusWeather({
    TemperatureUnit unit = TemperatureUnit.celsius,
  }) async {
    final http.Response response;
    try {
      response = await _client.get(buildUri(unit: unit)).timeout(timeout);
    } on SocketException {
      throw const WeatherException(
        'No internet connection. Turn off airplane mode or connect to Wi-Fi, then try again.',
        isOffline: true,
      );
    } on http.ClientException {
      throw const WeatherException(
        'Could not reach the weather service. Check your internet connection.',
        isOffline: true,
      );
    } on TimeoutException {
      throw const WeatherException(
        'The weather service took too long to respond. Please try again.',
      );
    }

    if (response.statusCode != 200) {
      throw WeatherException(
        'The weather service returned an error (HTTP ${response.statusCode}). '
        'Please try again later.',
      );
    }

    try {
      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        throw const FormatException('Unexpected JSON root');
      }
      return CampusWeather.fromJson(decoded);
    } on FormatException {
      throw const WeatherException(
        'Received weather data in an unexpected format.',
      );
    }
  }

  void dispose() => _client.close();
}
