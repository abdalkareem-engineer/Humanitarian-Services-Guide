import 'package:flutter/material.dart';

/// Holds the app's current language. [MyApp] rebuilds MaterialApp
/// whenever this changes (via ValueListenableBuilder in main.dart), so
/// any screen can switch the language just by setting
/// `appLocaleNotifier.value = Locale('en')` — no navigation, state
/// management package, or InheritedWidget plumbing required.
final ValueNotifier<Locale> appLocaleNotifier = ValueNotifier(const Locale('ar'));