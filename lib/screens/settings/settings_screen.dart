import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../services/settings_controller.dart';
import '../../widgets/brand.dart';

/// App settings saved with SharedPreferences.
///
/// Options are ChoiceChips inside a Wrap, so with a very large font size they
/// move onto a new line instead of being pushed off the screen.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  static const _themeOptions = [
    (ThemeMode.system, Icons.brightness_auto, 'System'),
    (ThemeMode.light, Icons.light_mode, 'Light'),
    (ThemeMode.dark, Icons.dark_mode, 'Dark'),
  ];

  static const _unitOptions = [
    (TemperatureUnit.celsius, 'Celsius °C'),
    (TemperatureUnit.fahrenheit, 'Fahrenheit °F'),
  ];

  @override
  Widget build(BuildContext context) {
    final settings = context.watch<SettingsController>();
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('Appearance', style: theme.textTheme.titleMedium),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (mode, icon, label) in _themeOptions)
                ChoiceChip(
                  avatar: Icon(icon),
                  label: Text(label),
                  selected: settings.themeMode == mode,
                  onSelected: (_) => settings.setThemeMode(mode),
                ),
            ],
          ),
          const SizedBox(height: 28),
          Text('Temperature unit', style: theme.textTheme.titleMedium),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              for (final (unit, label) in _unitOptions)
                ChoiceChip(
                  label: Text(label),
                  selected: settings.temperatureUnit == unit,
                  onSelected: (_) => settings.setTemperatureUnit(unit),
                ),
            ],
          ),
          const SizedBox(height: 28),
          Card(
            child: ListTile(
              leading: const Icon(Icons.save_outlined),
              title: const Text('Saved on this device'),
              subtitle: const Text(
                'These settings are stored with SharedPreferences and are '
                'restored automatically the next time you open the app.',
              ),
              iconColor: theme.colorScheme.primary,
            ),
          ),
          const SizedBox(height: 8),
          const AboutListTile(
            icon: Icon(Icons.info_outline),
            applicationName: AppBrand.name,
            applicationIcon: BrandLogo(size: 48),
            applicationVersion: '1.0.0',
            applicationLegalese: 'Mobile Computing final project',
          ),
        ],
      ),
    );
  }
}
