import 'package:flutter/material.dart';

/// App-wide theme mode. Settings screen changes it; main.dart listens to it.
final ValueNotifier<ThemeMode> themeMode = ValueNotifier(ThemeMode.light);
