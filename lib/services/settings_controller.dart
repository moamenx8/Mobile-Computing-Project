import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum TemperatureUnit { celsius, fahrenheit }

/// App settings saved with SharedPreferences and restored on every start.
///
/// Settings: theme mode (system / light / dark) and temperature unit.
class SettingsController extends ChangeNotifier {
  SettingsController(this._prefs) {
    _themeMode = _readThemeMode();
    _temperatureUnit = _readTemperatureUnit();
  }

  static const String themeModeKey = 'theme_mode';
  static const String temperatureUnitKey = 'temperature_unit';

  final SharedPreferences _prefs;

  late ThemeMode _themeMode;
  late TemperatureUnit _temperatureUnit;

  ThemeMode get themeMode => _themeMode;
  TemperatureUnit get temperatureUnit => _temperatureUnit;

  Future<void> setThemeMode(ThemeMode mode) async {
    if (mode == _themeMode) return;
    _themeMode = mode;
    notifyListeners(); // update the UI immediately
    await _prefs.setString(themeModeKey, mode.name);
  }

  Future<void> setTemperatureUnit(TemperatureUnit unit) async {
    if (unit == _temperatureUnit) return;
    _temperatureUnit = unit;
    notifyListeners();
    await _prefs.setString(temperatureUnitKey, unit.name);
  }

  ThemeMode _readThemeMode() {
    final saved = _prefs.getString(themeModeKey);
    return ThemeMode.values.firstWhere(
      (m) => m.name == saved,
      orElse: () => ThemeMode.system,
    );
  }

  TemperatureUnit _readTemperatureUnit() {
    final saved = _prefs.getString(temperatureUnitKey);
    return TemperatureUnit.values.firstWhere(
      (u) => u.name == saved,
      orElse: () => TemperatureUnit.celsius,
    );
  }
}
