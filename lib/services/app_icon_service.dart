import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import '../theme/register_theme.dart';

/// Switches the Android launcher `<activity-alias>` icon to match the active theme.
class AppIconService {
  AppIconService._();
  static final AppIconService instance = AppIconService._();

  static const MethodChannel _channel = MethodChannel('register/app_icon');

  static String aliasForTheme(
    RegisterThemeId themeId,
    Brightness systemBrightness,
  ) {
    return switch (themeId) {
      RegisterThemeId.system => systemBrightness == Brightness.dark
          ? 'AliasArchivalDark'
          : 'AliasArchivalPaper',
      RegisterThemeId.archivalPaper => 'AliasArchivalPaper',
      RegisterThemeId.archivalDark => 'AliasArchivalDark',
      RegisterThemeId.maroonFolio => 'AliasMaroonFolio',
      RegisterThemeId.militaryLog => 'AliasMilitaryLog',
      RegisterThemeId.saddleLeather => 'AliasSaddleLeather',
      RegisterThemeId.brushedSteel => 'AliasBrushedSteel',
    };
  }

  Future<void> syncForTheme(
    RegisterThemeId themeId,
    Brightness systemBrightness,
  ) async {
    if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
    final alias = aliasForTheme(themeId, systemBrightness);
    try {
      await _channel.invokeMethod<void>('setIcon', {'alias': alias});
    } catch (_) {
      // Ignore on unsupported environments (e.g., unit tests).
    }
  }
}
