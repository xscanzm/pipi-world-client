import 'dart:math' as math;

class PipiUser {
  const PipiUser({
    required this.id,
    required this.username,
    required this.displayName,
    required this.role,
    required this.status,
    required this.xuiProvisioned,
    required this.pendingPlan,
    required this.paymentClaimedAt,
    required this.quotaBytes,
    required this.resetDay,
    required this.expiresAt,
    required this.limitIp,
    required this.usedUpBytes,
    required this.usedDownBytes,
    required this.lastSyncedAt,
  });

  final int id;
  final String username;
  final String displayName;
  final String role;
  final String status;
  final bool xuiProvisioned;
  final String pendingPlan;
  final int paymentClaimedAt;
  final int quotaBytes;
  final int resetDay;
  final int expiresAt;
  final int limitIp;
  final int usedUpBytes;
  final int usedDownBytes;
  final int lastSyncedAt;

  bool get isActive => status == 'active';
  bool get isUnactivated => status == 'unactivated';
  bool get isPendingReview => status == 'pending_review';
  bool get isExpired => status == 'expired';
  bool get isQuotaExceeded => status == 'quota_exceeded';
  bool get isDisabled => status == 'disabled';
  bool get hasPendingRenewal => pendingPlan.isNotEmpty;

  int get totalUsedBytes => usedUpBytes + usedDownBytes;
  int get remainingBytes => math.max(0, quotaBytes - totalUsedBytes);

  double get usageRatio {
    if (quotaBytes <= 0) return 0;
    return (totalUsedBytes / quotaBytes).clamp(0.0, 1.0);
  }

  int? get daysRemaining {
    if (expiresAt <= 0) return null;
    final diff = expiresAt - DateTime.now().millisecondsSinceEpoch;
    return (diff / 86400000).ceil();
  }

  factory PipiUser.fromJson(Map<String, dynamic> json) {
    return PipiUser(
      id: (json['id'] as num?)?.toInt() ?? 0,
      username: (json['username'] as String?) ?? '',
      displayName: (json['displayName'] as String?) ?? '',
      role: (json['role'] as String?) ?? 'user',
      status: (json['status'] as String?) ?? 'unactivated',
      xuiProvisioned: json['xuiProvisioned'] == true,
      pendingPlan: (json['pendingPlan'] as String?) ?? '',
      paymentClaimedAt: (json['paymentClaimedAt'] as num?)?.toInt() ?? 0,
      quotaBytes: (json['quotaBytes'] as num?)?.toInt() ?? 0,
      resetDay: (json['resetDay'] as num?)?.toInt() ?? 0,
      expiresAt: (json['expiresAt'] as num?)?.toInt() ?? 0,
      limitIp: (json['limitIp'] as num?)?.toInt() ?? 2,
      usedUpBytes: (json['usedUpBytes'] as num?)?.toInt() ?? 0,
      usedDownBytes: (json['usedDownBytes'] as num?)?.toInt() ?? 0,
      lastSyncedAt: (json['lastSyncedAt'] as num?)?.toInt() ?? 0,
    );
  }
}

class PipiMeResponse {
  const PipiMeResponse({
    required this.user,
    required this.clashSubUrl,
    required this.base64SubUrl,
  });

  final PipiUser user;
  final String clashSubUrl;
  final String base64SubUrl;

  factory PipiMeResponse.fromJson(Map<String, dynamic> json) {
    return PipiMeResponse(
      user: PipiUser.fromJson(
        Map<String, dynamic>.from((json['user'] as Map?) ?? const {}),
      ),
      clashSubUrl: (json['clashSubUrl'] as String?) ?? '',
      base64SubUrl: (json['base64SubUrl'] as String?) ?? '',
    );
  }
}

class PipiPlan {
  const PipiPlan({
    required this.key,
    required this.name,
    required this.priceYuan,
    required this.quotaGb,
    required this.durationDays,
    required this.monthlyReset,
    required this.badge,
    required this.summary,
    required this.features,
  });

  final String key;
  final String name;
  final int priceYuan;
  final int quotaGb;
  final int durationDays;
  final bool monthlyReset;
  final String badge;
  final String summary;
  final List<String> features;

  factory PipiPlan.fromJson(Map<String, dynamic> json) {
    final rawFeatures = json['features'];
    return PipiPlan(
      key: (json['key'] as String?) ?? 'monthly',
      name: (json['name'] as String?) ?? '',
      priceYuan: (json['priceYuan'] as num?)?.toInt() ?? 0,
      quotaGb: (json['quotaGb'] as num?)?.toInt() ?? 100,
      durationDays: (json['durationDays'] as num?)?.toInt() ?? 30,
      monthlyReset: json['monthlyReset'] == true,
      badge: (json['badge'] as String?) ?? '',
      summary: (json['summary'] as String?) ?? '',
      features: rawFeatures is List
          ? rawFeatures.map((e) => e.toString()).toList()
          : const [],
    );
  }

  static const List<PipiPlan> defaults = [
    PipiPlan(
      key: 'monthly',
      name: '月度套餐',
      priceYuan: 10,
      quotaGb: 100,
      durationDays: 30,
      monthlyReset: false,
      badge: '',
      summary: '按月灵活启用，随时续期',
      features: [
        '每月 100 GB 高速流量',
        '有效期 30 天，到期自动结束',
        '首尔高速主线路与 443 穿透备用',
        '最多 2 个公网 IP 同时在线',
      ],
    ),
    PipiPlan(
      key: 'yearly',
      name: '年度套餐',
      priceYuan: 100,
      quotaGb: 100,
      durationDays: 365,
      monthlyReset: true,
      badge: '年付立省 ¥20',
      summary: '长期省心使用，折合 ¥8.3 / 月',
      features: [
        '每月 100 GB（每月自动重置）',
        '有效期 365 天，省去频繁续费',
        '首尔高速主线路与 443 穿透备用',
        '最多 2 个公网 IP 同时在线',
      ],
    ),
  ];
}

class PipiReleaseInfo {
  const PipiReleaseInfo({
    required this.version,
    required this.minVersion,
    required this.publishedAt,
    required this.releaseNotes,
    required this.windowsSetupUrl,
    required this.windowsPortableUrl,
    required this.macosArm64Url,
    required this.macosAmd64Url,
    required this.androidArm64Url,
    required this.androidUniversalUrl,
  });

  final String version;
  final String minVersion;
  final String publishedAt;
  final String releaseNotes;
  final String windowsSetupUrl;
  final String windowsPortableUrl;
  final String macosArm64Url;
  final String macosAmd64Url;
  final String androidArm64Url;
  final String androidUniversalUrl;

  factory PipiReleaseInfo.fromJson(Map<String, dynamic> json) {
    final downloads = Map<String, dynamic>.from(
      (json['downloads'] as Map?) ?? const {},
    );
    return PipiReleaseInfo(
      version: (json['version'] as String?) ?? '',
      minVersion: (json['minVersion'] as String?) ?? '',
      publishedAt: (json['publishedAt'] as String?) ?? '',
      releaseNotes: (json['releaseNotes'] as String?) ?? '',
      windowsSetupUrl: (downloads['windowsSetup'] as String?) ?? '',
      windowsPortableUrl: (downloads['windowsPortable'] as String?) ?? '',
      macosArm64Url: (downloads['macosArm64'] as String?) ?? '',
      macosAmd64Url: (downloads['macosAmd64'] as String?) ?? '',
      androidArm64Url: (downloads['androidArm64'] as String?) ?? '',
      androidUniversalUrl: (downloads['androidUniversal'] as String?) ?? '',
    );
  }
}

class PipiBootstrap {
  const PipiBootstrap({
    required this.appName,
    required this.apiBaseUrls,
    required this.wechatPayQrUrl,
    required this.announcement,
    required this.plans,
    this.release,
  });

  final String appName;
  final List<String> apiBaseUrls;
  final String wechatPayQrUrl;
  final String announcement;
  final List<PipiPlan> plans;
  final PipiReleaseInfo? release;

  factory PipiBootstrap.fromJson(Map<String, dynamic> json) {
    final rawUrls = json['apiBaseUrls'];
    final rawPlans = json['plans'];
    final rawRelease = json['release'];
    return PipiBootstrap(
      appName: (json['appName'] as String?) ?? '皮皮看世界',
      apiBaseUrls: rawUrls is List
          ? rawUrls.map((e) => e.toString()).where((e) => e.isNotEmpty).toList()
          : const ['https://ppwl.ccwu.cc'],
      wechatPayQrUrl:
          (json['wechatPayQrUrl'] as String?) ??
          'https://ppwl.ccwu.cc/assets/wechat-pay.jpg',
      announcement: (json['announcement'] as String?) ?? '',
      plans: rawPlans is List && rawPlans.isNotEmpty
          ? rawPlans
                .whereType<Map>()
                .map((e) => PipiPlan.fromJson(Map<String, dynamic>.from(e)))
                .toList()
          : PipiPlan.defaults,
      release: rawRelease is Map
          ? PipiReleaseInfo.fromJson(Map<String, dynamic>.from(rawRelease))
          : null,
    );
  }
}

int compareSemver(String a, String b) {
  List<int> parse(String raw) {
    final cleaned = raw.trim().replaceFirst(RegExp(r'^[vV]'), '').split('+')[0].split('-')[0];
    final parts = cleaned.split('.');
    return List.generate(3, (i) {
      if (i >= parts.length) return 0;
      return int.tryParse(parts[i]) ?? 0;
    });
  }

  final pa = parse(a);
  final pb = parse(b);
  for (var i = 0; i < 3; i++) {
    if (pa[i] != pb[i]) return pa[i].compareTo(pb[i]);
  }
  return 0;
}

String formatPipiBytes(int bytes) {
  if (bytes <= 0) return '0 B';
  const units = ['B', 'KB', 'MB', 'GB', 'TB'];
  final idx = math.min(
    units.length - 1,
    (math.log(bytes) / math.log(1024)).floor(),
  );
  final val = bytes / math.pow(1024, idx);
  return '${val.toStringAsFixed(idx >= 2 ? 2 : 0)} ${units[idx]}';
}

String formatPipiDate(int epochMs) {
  if (epochMs <= 0) return '长期有效';
  final dt = DateTime.fromMillisecondsSinceEpoch(epochMs).toLocal();
  final m = dt.month.toString().padLeft(2, '0');
  final d = dt.day.toString().padLeft(2, '0');
  return '${dt.year}-$m-$d';
}

String formatPipiDuration(int? ms) {
  if (ms == null || ms <= 0) return '00:00:00';
  final sec = ms ~/ 1000;
  final h = (sec ~/ 3600).toString().padLeft(2, '0');
  final m = ((sec % 3600) ~/ 60).toString().padLeft(2, '0');
  final s = (sec % 60).toString().padLeft(2, '0');
  return '$h:$m:$s';
}
