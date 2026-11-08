import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Global app settings — use AppSettings.instance to access anywhere.
class AppSettings {
  AppSettings._();
  static final AppSettings instance = AppSettings._();

  // Theme
  final themeMode = ValueNotifier<ThemeMode>(ThemeMode.dark);

  // Language
  final language = ValueNotifier<String>('English');

  static const Map<String, Locale> localeMap = {
    'English'  : Locale('en', 'US'),
    'Hindi'    : Locale('hi', 'IN'),
    'Gujarati' : Locale('gu', 'IN'),
    'Marathi'  : Locale('mr', 'IN'),
    'Tamil'    : Locale('ta', 'IN'),
    'Telugu'   : Locale('te', 'IN'),
  };

  Locale get currentLocale => localeMap[language.value] ?? const Locale('en', 'US');

  // Number format: 'indian' | 'international'
  final numberFormat = ValueNotifier<String>('indian');

  // Decimal places
  final decimalPlaces = ValueNotifier<int>(2);

  // Premium / ad-free status
  final isPremium = ValueNotifier<bool>(false);

  // ── FIX FUN-01: Persist all settings across app restarts ────────────────
  //
  // BEFORE: Only isPremium was read/written via SharedPreferences.
  //   language, numberFormat, decimalPlaces, and themeMode were in-memory only.
  //   Changing language to Hindi or format to International reset on every restart.
  //
  // AFTER: All 4 user-visible settings are persisted to SharedPreferences and
  //   restored at startup alongside isPremium.

  /// Call once at startup (before runApp) to restore all saved settings.
  Future<void> loadPremiumStatus() async {
    final prefs = await SharedPreferences.getInstance();

    // Premium status
    isPremium.value = prefs.getBool('is_premium') ?? false;

    // Restore persisted user preferences
    language.value = prefs.getString('language') ?? 'English';
    numberFormat.value = prefs.getString('number_format') ?? 'indian';
    decimalPlaces.value = prefs.getInt('decimal_places') ?? 2;

    final themeName = prefs.getString('theme_mode') ?? 'dark';
    themeMode.value = switch (themeName) {
      'light'  => ThemeMode.light,
      'system' => ThemeMode.system,
      _        => ThemeMode.dark,
    };
  }

  /// Persists premium state locally and notifies all listeners.
  Future<void> setPremium(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('is_premium', value);
    isPremium.value = value;
  }

  /// Persists the current language setting.
  Future<void> setLanguage(String value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('language', value);
    language.value = value;
  }

  /// Persists the number format ('indian' | 'international').
  Future<void> setNumberFormat(String value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('number_format', value);
    numberFormat.value = value;
  }

  /// Persists the decimal places setting.
  Future<void> setDecimalPlaces(int value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('decimal_places', value);
    decimalPlaces.value = value;
  }

  /// Persists the theme mode.
  Future<void> setThemeMode(ThemeMode value) async {
    final prefs = await SharedPreferences.getInstance();
    final name = switch (value) {
      ThemeMode.light  => 'light',
      ThemeMode.system => 'system',
      _                => 'dark',
    };
    await prefs.setString('theme_mode', name);
    themeMode.value = value;
  }

  // History of recent calculations
  final history = ValueNotifier<List<HistoryEntry>>([]);

  void addHistory(HistoryEntry entry) {
    final list = List<HistoryEntry>.from(history.value);
    list.insert(0, entry);
    if (list.length > 50) list.removeLast(); // keep max 50
    history.value = list;
  }

  void clearHistory() {
    history.value = [];
  }

  // Combine listeners so screens can rebuild on language, number format, or decimal changes
  Listenable get updateListener => Listenable.merge([language, numberFormat, decimalPlaces]);

  // ── FIX FUN-02: Negative number comma formatting ──────────────────────────
  //
  // BEFORE (INCORRECT): _addCommas iterated whole string including leading '-',
  //   producing corrupted output like '-,000' or '-1,0,0,000'.
  //
  // AFTER (CORRECT): Strip leading minus sign, format the absolute value, then
  //   re-prefix with '-'.
  String _addCommas(String whole) {
    // Handle negative sign: strip it, format absolute value, re-attach.
    final isNegative = whole.startsWith('-');
    final digits = isNegative ? whole.substring(1) : whole;

    final buf = StringBuffer();
    int c = 0;
    if (numberFormat.value == 'indian') {
      for (int i = digits.length - 1; i >= 0; i--) {
        if (c == 3 || (c > 3 && (c - 3) % 2 == 0)) buf.write(',');
        buf.write(digits[i]);
        c++;
      }
    } else {
      for (int i = digits.length - 1; i >= 0; i--) {
        if (c > 0 && c % 3 == 0) buf.write(',');
        buf.write(digits[i]);
        c++;
      }
    }
    final formatted = buf.toString().split('').reversed.join();
    return isNegative ? '-$formatted' : formatted;
  }

  /// 1.5L / 2.5Cr with Rupee symbol (ignores decimal setting for brevity)
  String formatShort(double v) {
    if (v >= 10000000) return '₹${(v / 10000000).toStringAsFixed(2)} Cr';
    if (v >= 100000)   return '₹${(v / 100000).toStringAsFixed(2)} L';
    if (v >= 1000)     return '₹${(v / 1000).toStringAsFixed(1)} K';
    return '₹${v.toStringAsFixed(0)}';
  }

  /// 1.5L / 2.5Cr without Rupee symbol
  String formatShortWord(double v) {
    if (v >= 10000000) return '${(v / 10000000).toStringAsFixed(2)}Cr';
    if (v >= 100000)   return '${(v / 100000).toStringAsFixed(2)}L';
    if (v >= 1000)     return '${(v / 1000).toStringAsFixed(1)}K';
    return v.toStringAsFixed(0);
  }

  /// Full number without Rupee symbol, respecting decimal places
  String formatNumber(double v, {bool noDecimals = false}) {
    final dp = noDecimals ? 0 : decimalPlaces.value;
    final s = v.toStringAsFixed(dp);
    final parts = s.split('.');
    final whole = _addCommas(parts[0]);
    final dec = parts.length > 1 && dp > 0 ? '.${parts[1]}' : '';
    return '$whole$dec';
  }

  /// Format a rupee value respecting current settings
  String formatRupee(double v, {bool noDecimals = false}) {
    return '₹ ${formatNumber(v, noDecimals: noDecimals)}';
  }
}

class HistoryEntry {
  final String calculator;
  final String result;
  final String detail;
  final DateTime time;
  const HistoryEntry({
    required this.calculator,
    required this.result,
    required this.detail,
    required this.time,
  });
}
