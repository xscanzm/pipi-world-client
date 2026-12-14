import 'package:flutter/widgets.dart';

class PipiConfig {
  static const String appDisplayName = '皮皮看世界';
  static const String defaultApiBaseUrl = 'https://ppwl.ccwu.cc';
  static const String managedProfileLabel = '皮皮看世界';
  static const String primaryGroupName = '皮皮看世界';
  static const String repoUrl = 'https://github.com/xscanzm/pipi-world-client';
  static const String upstreamUrl = 'https://github.com/concord-net/FlClash';

  static const String keyAccessToken = 'pipi_access_token';
  static const String keyLastUsername = 'pipi_last_username';
  static const String keyCachedBaseUrls = 'pipi_cached_base_urls';
  static const String keyManagedProfileId = 'pipi_managed_profile_id';
  static const String keyLastSyncedSubUrl = 'pipi_last_synced_sub_url';
  static const String keyAutoConnect = 'pipi_auto_connect';
  static const String keyShowAdvanced = 'pipi_show_advanced';

  static const Duration pendingPollInterval = Duration(seconds: 12);
}

class PipiPalette {
  const PipiPalette({
    required this.isDark,
    required this.bg,
    required this.surface,
    required this.surfaceTint,
    required this.border,
    required this.text,
    required this.textMuted,
    required this.accent,
    required this.accentSoft,
    required this.accentInk,
    required this.success,
    required this.successSoft,
    required this.warn,
    required this.warnSoft,
    required this.danger,
    required this.dangerSoft,
  });

  final bool isDark;
  final Color bg;
  final Color surface;
  final Color surfaceTint;
  final Color border;
  final Color text;
  final Color textMuted;
  final Color accent;
  final Color accentSoft;
  final Color accentInk;
  final Color success;
  final Color successSoft;
  final Color warn;
  final Color warnSoft;
  final Color danger;
  final Color dangerSoft;

  static const light = PipiPalette(
    isDark: false,
    bg: Color(0xFFF5F6F4),
    surface: Color(0xFFFFFFFF),
    surfaceTint: Color(0xFFEDF1EF),
    border: Color(0xFFDDE3DF),
    text: Color(0xFF0F1D22),
    textMuted: Color(0xFF4C5E66),
    accent: Color(0xFF0D6E6E),
    accentSoft: Color(0x180D6E6E),
    accentInk: Color(0xFFFFFFFF),
    success: Color(0xFF15803D),
    successSoft: Color(0x1C15803D),
    warn: Color(0xFFB45309),
    warnSoft: Color(0x1FB45309),
    danger: Color(0xFFB91C1C),
    dangerSoft: Color(0x1AB91C1C),
  );

  static const dark = PipiPalette(
    isDark: true,
    bg: Color(0xFF0B1215),
    surface: Color(0xFF111B20),
    surfaceTint: Color(0xFF17242B),
    border: Color(0xFF22323B),
    text: Color(0xFFEDF2F0),
    textMuted: Color(0xFF95A8B1),
    accent: Color(0xFF2DD4BF),
    accentSoft: Color(0x1F2DD4BF),
    accentInk: Color(0xFF06201E),
    success: Color(0xFF4ADE80),
    successSoft: Color(0x244ADE80),
    warn: Color(0xFFFBBF24),
    warnSoft: Color(0x26FBBF24),
    danger: Color(0xFFF87171),
    dangerSoft: Color(0x26F87171),
  );

  static PipiPalette of(BuildContext context, Brightness brightness) {
    return brightness == Brightness.dark ? dark : light;
  }
}
