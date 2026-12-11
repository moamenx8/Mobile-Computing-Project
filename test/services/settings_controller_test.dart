import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smart_campus/services/settings_controller.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  test('defaults: system theme and Celsius', () async {
    final settings = SettingsController(await SharedPreferences.getInstance());
    expect(settings.themeMode, ThemeMode.system);
    expect(settings.temperatureUnit, TemperatureUnit.celsius);
  });

  test('settings are restored after an app restart', () async {
    final prefs = await SharedPreferences.getInstance();
    final first = SettingsController(prefs);
    await first.setThemeMode(ThemeMode.dark);
    await first.setTemperatureUnit(TemperatureUnit.fahrenheit);

    // A new controller = what happens when the app starts again.
    final afterRestart = SettingsController(prefs);
    expect(afterRestart.themeMode, ThemeMode.dark);
    expect(afterRestart.temperatureUnit, TemperatureUnit.fahrenheit);
    expect(prefs.getString(SettingsController.themeModeKey), 'dark');
  });

  test('notifies listeners so the UI updates immediately', () async {
    final settings = SettingsController(await SharedPreferences.getInstance());
    var calls = 0;
    settings.addListener(() => calls++);
    await settings.setThemeMode(ThemeMode.light);
    await settings.setThemeMode(ThemeMode.light); // no change -> no notify
    expect(calls, 1);
  });

  test('ignores corrupted saved values', () async {
    SharedPreferences.setMockInitialValues({
      SettingsController.themeModeKey: 'purple',
    });
    final settings = SettingsController(await SharedPreferences.getInstance());
    expect(settings.themeMode, ThemeMode.system);
  });
}
