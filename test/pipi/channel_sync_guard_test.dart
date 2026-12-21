import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Android channel & branding guards', () {
    test(
      'Dart packageName, Android applicationId, and CHANNEL_NAMESPACE stay aligned',
      () {
        final constantDart = File('lib/common/constant.dart').readAsStringSync();
        final dartPkgMatch = RegExp(
          r"const\s+packageName\s*=\s*'([^']+)'",
        ).firstMatch(constantDart);
        expect(
          dartPkgMatch,
          isNotNull,
          reason:
              'Could not find `const packageName` in lib/common/constant.dart',
        );
        final dartPkg = dartPkgMatch!.group(1)!;

        final gradleKts =
            File('android/app/build.gradle.kts').readAsStringSync();
        final appIdMatch = RegExp(
          r'applicationId\s*=\s*"([^"]+)"',
        ).firstMatch(gradleKts);
        final namespaceMatch = RegExp(
          r'namespace\s*=\s*"([^"]+)"',
        ).firstMatch(gradleKts);
        expect(appIdMatch, isNotNull);
        expect(namespaceMatch, isNotNull);
        final appId = appIdMatch!.group(1)!;
        final androidNamespace = namespaceMatch!.group(1)!;

        expect(
          appId,
          dartPkg,
          reason:
              'android/app/build.gradle.kts applicationId ($appId) must match '
              'lib/common/constant.dart packageName ($dartPkg).',
        );

        final componentsKt = File(
          'android/common/src/main/java/com/follow/clash/common/Components.kt',
        ).readAsStringSync();
        final ktPkgMatch = RegExp(
          r'const\s+val\s+PACKAGE_NAME\s*=\s*"([^"]+)"',
        ).firstMatch(componentsKt);
        final ktChannelNsMatch = RegExp(
          r'const\s+val\s+CHANNEL_NAMESPACE\s*=\s*"([^"]+)"',
        ).firstMatch(componentsKt);

        expect(ktPkgMatch?.group(1), androidNamespace,
            reason:
                'Components.PACKAGE_NAME must match android.namespace ($androidNamespace) '
                'so ComponentName resolves MainActivity/QuickActionActivity/Receiver.');
        expect(ktChannelNsMatch?.group(1), dartPkg,
            reason:
                'Components.CHANNEL_NAMESPACE must match Dart packageName ($dartPkg) '
                'so MethodChannel/EventChannel calls do not throw MissingPluginException.');
      },
    );

    test(
      'Every Android plugin channel uses Components.CHANNEL_NAMESPACE or explicit cc.ccwu.pipiworld',
      () {
        final constantDart = File('lib/common/constant.dart').readAsStringSync();
        final dartPkg = RegExp(
          r"const\s+packageName\s*=\s*'([^']+)'",
        ).firstMatch(constantDart)!.group(1)!;

        // Collect all Dart channel suffixes declared under $packageName/...
        final dartChannels = <String>{};
        final escapedPkg = RegExp.escape(dartPkg);
        final dartChannelRe = RegExp(
          '[\'"](?:\\\$packageName|$escapedPkg)/([^\'"]+)[\'"]',
        );
        for (final entity in Directory('lib').listSync(recursive: true)) {
          if (entity is! File || !entity.path.endsWith('.dart')) continue;
          final text = entity.readAsStringSync();
          for (final m in dartChannelRe.allMatches(text)) {
            dartChannels.add(m.group(1)!);
          }
        }
        expect(dartChannels, isNotEmpty);

        // Ensure Android Kotlin plugins never register channels under Components.PACKAGE_NAME or com.follow.clash
        final pluginDir = Directory('android/app/src/main/kotlin');
        final ktFiles = pluginDir
            .listSync(recursive: true)
            .whereType<File>()
            .where((f) => f.path.endsWith('.kt'));

        final foundAndroidChannels = <String>{};
        for (final file in ktFiles) {
          final text = file.readAsStringSync();
          expect(
            text.contains(r'${Components.PACKAGE_NAME}/'),
            isFalse,
            reason:
                '${file.path} uses Components.PACKAGE_NAME for a Flutter channel! '
                'Change it to Components.CHANNEL_NAMESPACE.',
          );
          expect(
            text.contains('com.follow.clash/'),
            isFalse,
            reason:
                '${file.path} hardcodes legacy com.follow.clash/ channel! '
                'Change it to Components.CHANNEL_NAMESPACE.',
          );
          for (final m in RegExp(
            r'(?:\$\{Components\.CHANNEL_NAMESPACE\}|' +
                RegExp.escape(dartPkg) +
                r')/([a-zA-Z0-9_/]+)',
          ).allMatches(text)) {
            foundAndroidChannels.add(m.group(1)!);
          }
        }

        // Every Dart channel targeting Android plugins must have a matching Android registration
        for (final ch in dartChannels) {
          expect(
            foundAndroidChannels.contains(ch),
            isTrue,
            reason:
                'Dart declares channel "$dartPkg/$ch" but no Kotlin file registers '
                'Components.CHANNEL_NAMESPACE/$ch (or "$dartPkg/$ch"). '
                'Found Android channels: $foundAndroidChannels',
          );
        }
      },
    );

    test('Startup error and notification texts use PipiWorld branding', () {
      final zhL10n = File('lib/l10n/l10n_zh.dart').readAsStringSync();
      final zhArb = File('arb/intl_zh.arb').readAsStringSync();
      final enL10n = File('lib/l10n/l10n_en.dart').readAsStringSync();
      final enArb = File('arb/intl_en.arb').readAsStringSync();
      final notifModule = File(
        'android/service/src/main/java/com/follow/clash/service/modules/NotificationModule.kt',
      ).readAsStringSync();
      final notifParams = File(
        'android/service/src/main/java/com/follow/clash/service/models/NotificationParams.kt',
      ).readAsStringSync();

      for (final pair in {
        'lib/l10n/l10n_zh.dart': zhL10n,
        'arb/intl_zh.arb': zhArb,
        'lib/l10n/l10n_en.dart': enL10n,
        'arb/intl_en.arb': enArb,
      }.entries) {
        final match = RegExp(
          pair.key.endsWith('.arb')
              ? r'"initFailedTip"\s*:\s*"([^"]+)"'
              : r'String get initFailedTip =>\s*([\s\S]*?);',
        ).firstMatch(pair.value);
        expect(match, isNotNull, reason: 'Missing initFailedTip in ${pair.key}');
        expect(
          match!.group(1)!.contains('FlClash'),
          isFalse,
          reason: '${pair.key} initFailedTip still mentions FlClash!',
        );
      }
      expect(notifModule.contains('setContentTitle("FlClash")'), isFalse);
      expect(notifParams.contains('val title: String = "FlClash"'), isFalse);
    });
  });
}
