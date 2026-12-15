import 'package:fl_clash/pipi/pipi_models.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('PipiModels', () {
    test('parses PipiUser and computes usage and remaining bytes', () {
      final user = PipiUser.fromJson({
        'id': 7,
        'username': 'alice',
        'displayName': '爱丽丝',
        'role': 'user',
        'status': 'active',
        'xuiProvisioned': true,
        'pendingPlan': '',
        'paymentClaimedAt': 0,
        'quotaBytes': 100 * 1024 * 1024 * 1024,
        'resetDay': 15,
        'expiresAt': DateTime.now()
            .add(const Duration(days: 20))
            .millisecondsSinceEpoch,
        'limitIp': 2,
        'usedUpBytes': 1024 * 1024 * 1024,
        'usedDownBytes': 9 * 1024 * 1024 * 1024,
        'lastSyncedAt': 0,
      });

      expect(user.isActive, isTrue);
      expect(user.totalUsedBytes, 10 * 1024 * 1024 * 1024);
      expect(user.usageRatio, closeTo(0.1, 0.001));
      expect(user.daysRemaining, greaterThanOrEqualTo(19));
    });

    test('parses PipiBootstrap with release metadata', () {
      final bs = PipiBootstrap.fromJson({
        'appName': '皮皮看世界',
        'apiBaseUrls': ['https://ppwl.ccwu.cc'],
        'wechatPayQrUrl': 'https://ppwl.ccwu.cc/assets/wechat-pay.jpg',
        'announcement': '欢迎使用',
        'plans': [
          {
            'key': 'monthly',
            'name': '月度套餐',
            'priceYuan': 10,
            'quotaGb': 100,
            'durationDays': 30,
            'monthlyReset': false,
            'badge': '',
            'summary': '按月灵活启用',
            'features': ['100 GB'],
          },
        ],
        'release': {
          'version': '1.2.0',
          'minVersion': '1.0.0',
          'publishedAt': '2026-12-14T12:00:00Z',
          'releaseNotes': '优化连接',
          'downloads': {
            'windowsSetup': 'https://ppwl.ccwu.cc/downloads/latest/windows-setup',
            'windowsPortable':
                'https://ppwl.ccwu.cc/downloads/latest/windows-portable',
            'macosArm64': 'https://ppwl.ccwu.cc/downloads/latest/macos-arm64',
            'macosAmd64': 'https://ppwl.ccwu.cc/downloads/latest/macos-amd64',
            'androidArm64': 'https://ppwl.ccwu.cc/downloads/latest/android-arm64',
            'androidUniversal':
                'https://ppwl.ccwu.cc/downloads/latest/android-universal',
          },
        },
      });

      expect(bs.appName, '皮皮看世界');
      expect(bs.plans.length, 1);
      expect(bs.release?.version, '1.2.0');
      expect(bs.release?.macosArm64Url, contains('/macos-arm64'));
      expect(bs.release?.macosAmd64Url, contains('/macos-amd64'));
      expect(bs.release?.androidArm64Url, contains('/android-arm64'));
    });

    test('compares semver and formats bytes & duration', () {
      expect(compareSemver('1.0.0', '1.0.0'), 0);
      expect(compareSemver('1.0.1', '1.0.0'), greaterThan(0));
      expect(compareSemver('v1.2.0+5', '1.1.9'), greaterThan(0));
      expect(compareSemver('0.9.5', '1.0.0'), lessThan(0));
      expect(formatPipiBytes(0), '0 B');
      expect(formatPipiBytes(1024 * 1024 * 1024), '1.00 GB');
      expect(formatPipiDuration(3661000), '01:01:01');
    });
  });
}
