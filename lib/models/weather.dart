/// Dart models for the Open-Meteo forecast API response.
///
/// Example request:
/// https://api.open-meteo.com/v1/forecast?latitude=30.04&longitude=31.24
///   &current=temperature_2m,relative_humidity_2m,apparent_temperature,
///            is_day,weather_code,wind_speed_10m
///   &daily=weather_code,temperature_2m_max,temperature_2m_min,
///          precipitation_probability_max
///   &timezone=auto&forecast_days=7
class CampusWeather {
  const CampusWeather({
    required this.timezone,
    required this.current,
    required this.daily,
    required this.temperatureUnit,
    required this.windSpeedUnit,
  });

  final String timezone;
  final CurrentWeather current;
  final List<DailyForecast> daily;

  /// e.g. "°C" or "°F" — taken from the API's own `current_units`.
  final String temperatureUnit;

  /// e.g. "km/h".
  final String windSpeedUnit;

  factory CampusWeather.fromJson(Map<String, dynamic> json) {
    final current = json['current'];
    if (current is! Map) {
      throw const FormatException('Missing "current" block in weather data.');
    }
    final currentUnits = json['current_units'] is Map
        ? Map<String, dynamic>.from(json['current_units'] as Map)
        : const <String, dynamic>{};

    return CampusWeather(
      timezone: (json['timezone'] ?? '').toString(),
      current: CurrentWeather.fromJson(Map<String, dynamic>.from(current)),
      daily: json['daily'] is Map
          ? DailyForecast.listFromJson(
              Map<String, dynamic>.from(json['daily'] as Map))
          : const [],
      temperatureUnit: (currentUnits['temperature_2m'] ?? '°C').toString(),
      windSpeedUnit: (currentUnits['wind_speed_10m'] ?? 'km/h').toString(),
    );
  }
}

class CurrentWeather {
  const CurrentWeather({
    required this.time,
    required this.temperature,
    required this.apparentTemperature,
    required this.humidity,
    required this.windSpeed,
    required this.weatherCode,
    required this.isDay,
  });

  final DateTime time;
  final double temperature;
  final double apparentTemperature;
  final int humidity;
  final double windSpeed;
  final int weatherCode;
  final bool isDay;

  String get description => WeatherCode.describe(weatherCode);

  factory CurrentWeather.fromJson(Map<String, dynamic> json) => CurrentWeather(
        time: DateTime.tryParse((json['time'] ?? '').toString()) ??
            DateTime.now(),
        temperature: _toDouble(json['temperature_2m']),
        apparentTemperature: _toDouble(json['apparent_temperature']),
        humidity: _toDouble(json['relative_humidity_2m']).round(),
        windSpeed: _toDouble(json['wind_speed_10m']),
        weatherCode: _toDouble(json['weather_code']).toInt(),
        isDay: _toDouble(json['is_day'], fallback: 1) == 1,
      );
}

class DailyForecast {
  const DailyForecast({
    required this.date,
    required this.weatherCode,
    required this.maxTemperature,
    required this.minTemperature,
    this.precipitationProbability,
  });

  final DateTime date;
  final int weatherCode;
  final double maxTemperature;
  final double minTemperature;

  /// Percent (0–100); may be null if the API has no value for that day.
  final int? precipitationProbability;

  String get description => WeatherCode.describe(weatherCode);

  /// Open-Meteo returns daily data as parallel arrays
  /// (`time[i]`, `weather_code[i]`, ...). This zips them into objects.
  static List<DailyForecast> listFromJson(Map<String, dynamic> daily) {
    final times = (daily['time'] as List?) ?? const [];
    final codes = (daily['weather_code'] as List?) ?? const [];
    final maxes = (daily['temperature_2m_max'] as List?) ?? const [];
    final mins = (daily['temperature_2m_min'] as List?) ?? const [];
    final rain = (daily['precipitation_probability_max'] as List?) ?? const [];

    final result = <DailyForecast>[];
    for (var i = 0; i < times.length; i++) {
      final date = DateTime.tryParse(times[i].toString());
      if (date == null) continue;
      result.add(DailyForecast(
        date: date,
        weatherCode: i < codes.length ? _toDouble(codes[i]).toInt() : 0,
        maxTemperature: i < maxes.length ? _toDouble(maxes[i]) : 0,
        minTemperature: i < mins.length ? _toDouble(mins[i]) : 0,
        precipitationProbability:
            i < rain.length && rain[i] != null ? _toDouble(rain[i]).round() : null,
      ));
    }
    return result;
  }
}

/// WMO weather interpretation codes used by Open-Meteo.
class WeatherCode {
  WeatherCode._();

  static String describe(int code) {
    switch (code) {
      case 0:
        return 'Clear sky';
      case 1:
        return 'Mainly clear';
      case 2:
        return 'Partly cloudy';
      case 3:
        return 'Overcast';
      case 45:
      case 48:
        return 'Fog';
      case 51:
      case 53:
      case 55:
        return 'Drizzle';
      case 56:
      case 57:
        return 'Freezing drizzle';
      case 61:
        return 'Light rain';
      case 63:
        return 'Rain';
      case 65:
        return 'Heavy rain';
      case 66:
      case 67:
        return 'Freezing rain';
      case 71:
      case 73:
      case 75:
      case 77:
        return 'Snow';
      case 80:
      case 81:
      case 82:
        return 'Rain showers';
      case 85:
      case 86:
        return 'Snow showers';
      case 95:
        return 'Thunderstorm';
      case 96:
      case 99:
        return 'Thunderstorm with hail';
      default:
        return 'Unknown';
    }
  }
}

double _toDouble(Object? value, {double fallback = 0}) {
  if (value is num) return value.toDouble();
  if (value is String) return double.tryParse(value) ?? fallback;
  return fallback;
}
