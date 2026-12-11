import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../config/campus_config.dart';
import '../../models/class_session.dart';
import '../../models/weather.dart';
import '../../services/settings_controller.dart';
import '../../services/weather_service.dart';
import '../../widgets/status_view.dart';

/// Live campus weather from the Open-Meteo REST API + campus facilities.
class CampusInfoScreen extends StatefulWidget {
  const CampusInfoScreen({super.key});

  @override
  State<CampusInfoScreen> createState() => _CampusInfoScreenState();
}

class _CampusInfoScreenState extends State<CampusInfoScreen> {
  CampusWeather? _weather;
  WeatherException? _error;
  bool _loading = false;
  DateTime? _updatedAt;
  TemperatureUnit? _loadedUnit;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Load on first build, and again if the unit setting changes.
    // (Provider.of with listen: true is allowed here; context.watch is not.)
    final unit = Provider.of<SettingsController>(context).temperatureUnit;
    if (unit != _loadedUnit) {
      _loadedUnit = unit;
      // No setState here: the framework is about to call build() anyway.
      _loading = true;
      _error = null;
      _fetch();
    }
  }

  /// Used by the refresh button, pull-to-refresh and "Try again".
  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    await _fetch();
  }

  Future<void> _fetch() async {
    try {
      final weather = await context
          .read<WeatherService>()
          .fetchCampusWeather(unit: _loadedUnit ?? TemperatureUnit.celsius);
      if (!mounted) return;
      setState(() {
        _weather = weather;
        _updatedAt = DateTime.now();
      });
    } on WeatherException catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Campus info'),
        actions: [
          IconButton(
            tooltip: 'Refresh weather',
            onPressed: _loading ? null : _load,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: RefreshIndicator(onRefresh: _load, child: _buildBody(context)),
    );
  }

  Widget _buildBody(BuildContext context) {
    // 1) Loading for the first time -> spinner.
    if (_loading && _weather == null) {
      return const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(semanticsLabel: 'Loading weather'),
            SizedBox(height: 16),
            Text('Getting live campus weather…'),
          ],
        ),
      );
    }

    // 2) Failed and nothing to show -> clear error + retry.
    if (_error != null && _weather == null) {
      return StatusView(
        icon: _error!.isOffline ? Icons.wifi_off : Icons.cloud_off,
        isError: true,
        title: _error!.isOffline ? 'You are offline' : 'Weather unavailable',
        message: _error!.message,
        actionLabel: 'Try again',
        onAction: _load,
      );
    }

    final weather = _weather!;
    return ListView(
      physics: const AlwaysScrollableScrollPhysics(),
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
      children: [
        // A refresh failed but we still have older data: keep it, say so.
        if (_error != null)
          Card(
            color: Theme.of(context).colorScheme.errorContainer,
            child: ListTile(
              leading: const Icon(Icons.wifi_off),
              title: const Text('Showing the last loaded weather'),
              subtitle: Text(_error!.message),
            ),
          ),
        if (_loading) const LinearProgressIndicator(),
        _CurrentWeatherCard(weather: weather, updatedAt: _updatedAt),
        const SizedBox(height: 16),
        Text('7-day forecast', style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 4),
        Card(
          child: Column(
            children: [
              for (final day in weather.daily)
                _ForecastRow(day: day, unit: weather.temperatureUnit),
            ],
          ),
        ),
        const SizedBox(height: 16),
        Text('Campus facilities',
            style: Theme.of(context).textTheme.titleMedium),
        const SizedBox(height: 4),
        for (final f in CampusConfig.facilities)
          Card(
            child: ListTile(
              leading: const Icon(Icons.apartment_outlined),
              title: Text(f.name),
              subtitle: Text('${f.hours}\n${f.location}'),
              isThreeLine: true,
            ),
          ),
        const SizedBox(height: 8),
        Text(
          'Weather data by Open-Meteo.com (CC BY 4.0)',
          textAlign: TextAlign.center,
          style: Theme.of(context).textTheme.bodySmall,
        ),
      ],
    );
  }
}

class _CurrentWeatherCard extends StatelessWidget {
  const _CurrentWeatherCard({required this.weather, required this.updatedAt});

  final CampusWeather weather;
  final DateTime? updatedAt;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final c = weather.current;
    final unit = weather.temperatureUnit;
    final updated = updatedAt == null
        ? ''
        : 'Updated ${ClassSession.formatMinutes(updatedAt!.hour * 60 + updatedAt!.minute)}';

    return Card(
      color: scheme.primaryContainer,
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              CampusConfig.campusName,
              style: theme.textTheme.titleMedium
                  ?.copyWith(color: scheme.onPrimaryContainer),
            ),
            const SizedBox(height: 12),
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 16,
              runSpacing: 8,
              children: [
                Icon(weatherIcon(c.weatherCode, isDay: c.isDay),
                    size: 56, color: scheme.onPrimaryContainer),
                Text(
                  '${c.temperature.round()}$unit',
                  semanticsLabel:
                      '${c.temperature.round()} degrees, ${c.description}',
                  style: theme.textTheme.displayMedium
                      ?.copyWith(color: scheme.onPrimaryContainer),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              c.description,
              style: theme.textTheme.titleLarge
                  ?.copyWith(color: scheme.onPrimaryContainer),
            ),
            const SizedBox(height: 16),
            Wrap(
              spacing: 16,
              runSpacing: 8,
              children: [
                _Metric(
                  icon: Icons.thermostat,
                  text: 'Feels like ${c.apparentTemperature.round()}$unit',
                ),
                _Metric(icon: Icons.water_drop_outlined, text: 'Humidity ${c.humidity}%'),
                _Metric(
                  icon: Icons.air,
                  text: 'Wind ${c.windSpeed.round()} ${weather.windSpeedUnit}',
                ),
              ],
            ),
            if (updated.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text(
                updated,
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: scheme.onPrimaryContainer),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class _Metric extends StatelessWidget {
  const _Metric({required this.icon, required this.text});

  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) {
    final color = Theme.of(context).colorScheme.onPrimaryContainer;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 20, color: color),
        const SizedBox(width: 6),
        Flexible(child: Text(text, style: TextStyle(color: color))),
      ],
    );
  }
}

class _ForecastRow extends StatelessWidget {
  const _ForecastRow({required this.day, required this.unit});

  final DailyForecast day;
  final String unit;

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final isToday = day.date.year == now.year &&
        day.date.month == now.month &&
        day.date.day == now.day;
    final label = isToday ? 'Today' : ClassSession.weekdayName(day.date.weekday);
    final rain = day.precipitationProbability;

    return ListTile(
      leading: Icon(weatherIcon(day.weatherCode)),
      title: Text(label),
      subtitle: Text(
        rain == null ? day.description : '${day.description} · $rain% rain',
      ),
      trailing: Text(
        '${day.maxTemperature.round()}° / ${day.minTemperature.round()}°',
        semanticsLabel:
            'High ${day.maxTemperature.round()}, low ${day.minTemperature.round()} $unit',
        style: Theme.of(context).textTheme.titleSmall,
      ),
    );
  }
}

/// Maps a WMO weather code to a Material icon.
IconData weatherIcon(int code, {bool isDay = true}) {
  if (code == 0 || code == 1) {
    return isDay ? Icons.wb_sunny : Icons.nightlight_round;
  }
  if (code == 2) return Icons.wb_cloudy_outlined;
  if (code == 3) return Icons.cloud;
  if (code == 45 || code == 48) return Icons.foggy;
  if (code >= 51 && code <= 67) return Icons.grain;
  if (code >= 71 && code <= 77) return Icons.ac_unit;
  if (code >= 80 && code <= 82) return Icons.umbrella;
  if (code >= 85 && code <= 86) return Icons.ac_unit;
  if (code >= 95) return Icons.thunderstorm;
  return Icons.help_outline;
}
