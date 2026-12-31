import 'package:flutter/material.dart';
import 'package:<pkg>/src/config/res/config_imports.dart';
import 'package:<pkg>/src/config/themes/app_theme.dart';

/// The one file that differs between the redesign and the original.
/// `hook_base.txt` replaces it in the copy of the base branch.

// ADAPT: the flag the new palette reads.
void setDark(bool dark) => RtTheme.isDark = dark;

ThemeData previewTheme() => AppTheme.current;

/// Runs before every screen, after sign-in (permissions, capabilities, …).
Future<void> beforeScreen() async {}
