import 'dart:async';
import 'dart:io';

import 'package:fl_clash/common/common.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:fl_clash/state.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'pipi_api.dart';
import 'pipi_config.dart';
import 'pipi_models.dart';

class PipiState {
  const PipiState({
    this.initialized = false,
    this.busy = false,
    this.syncingProfile = false,
    this.accessToken = '',
    this.lastUsername = '',
    this.user,
    this.clashSubUrl = '',
    this.bootstrap,
    this.autoConnectEnabled = true,
    this.showAdvancedMode = false,
    this.statusHint = '',
    this.errorMessage = '',
  });

  final bool initialized;
  final bool busy;
  final bool syncingProfile;
  final String accessToken;
  final String lastUsername;
  final PipiUser? user;
  final String clashSubUrl;
  final PipiBootstrap? bootstrap;
  final bool autoConnectEnabled;
  final bool showAdvancedMode;
  final String statusHint;
  final String errorMessage;

  bool get isAuthenticated => accessToken.isNotEmpty;

  List<PipiPlan> get plans => bootstrap?.plans ?? PipiPlan.defaults;

  String get wechatPayQrUrl =>
      bootstrap?.wechatPayQrUrl ??
      '${PipiConfig.defaultApiBaseUrl}/assets/wechat-pay.jpg';

  String get currentAppVersion => globalState.packageInfo.version;

  bool get hasUpdate {
    final latest = bootstrap?.release?.version ?? '';
    if (latest.isEmpty) return false;
    return compareSemver(latest, currentAppVersion) > 0;
  }

  PipiState copyWith({
    bool? initialized,
    bool? busy,
    bool? syncingProfile,
    String? accessToken,
    String? lastUsername,
    PipiUser? user,
    bool clearUser = false,
    String? clashSubUrl,
    PipiBootstrap? bootstrap,
    bool? autoConnectEnabled,
    bool? showAdvancedMode,
    String? statusHint,
    String? errorMessage,
  }) {
    return PipiState(
      initialized: initialized ?? this.initialized,
      busy: busy ?? this.busy,
      syncingProfile: syncingProfile ?? this.syncingProfile,
      accessToken: accessToken ?? this.accessToken,
      lastUsername: lastUsername ?? this.lastUsername,
      user: clearUser ? null : (user ?? this.user),
      clashSubUrl: clashSubUrl ?? this.clashSubUrl,
      bootstrap: bootstrap ?? this.bootstrap,
      autoConnectEnabled: autoConnectEnabled ?? this.autoConnectEnabled,
      showAdvancedMode: showAdvancedMode ?? this.showAdvancedMode,
      statusHint: statusHint ?? this.statusHint,
      errorMessage: errorMessage ?? this.errorMessage,
    );
  }
}

final pipiStateProvider = NotifierProvider<PipiController, PipiState>(
  PipiController.new,
);

class PipiController extends Notifier<PipiState> {
  final PipiApi _api = PipiApi();
  Timer? _pollTimer;
  bool _initStarted = false;

  PipiApi get api => _api;

  @override
  PipiState build() {
    ref.onDispose(() {
      _pollTimer?.cancel();
      _pollTimer = null;
    });
    return const PipiState();
  }

  Future<void> ensureInitialized() async {
    if (_initStarted) return;
    _initStarted = true;
    await _loadInitialState();
  }

  Future<void> _loadInitialState() async {
    final prefs = await SharedPreferences.getInstance();
    final savedToken = prefs.getString(PipiConfig.keyAccessToken) ?? '';
    final savedUser = prefs.getString(PipiConfig.keyLastUsername) ?? '';
    final cachedUrls = prefs.getStringList(PipiConfig.keyCachedBaseUrls);
    final autoConnect = prefs.getBool(PipiConfig.keyAutoConnect) ?? true;
    final showAdvanced = prefs.getBool(PipiConfig.keyShowAdvanced) ?? false;
    final lastSubUrl = prefs.getString(PipiConfig.keyLastSyncedSubUrl) ?? '';

    if (cachedUrls != null && cachedUrls.isNotEmpty) {
      _api.updateBaseUrls(cachedUrls);
    }

    state = state.copyWith(
      accessToken: savedToken,
      lastUsername: savedUser,
      clashSubUrl: lastSubUrl,
      autoConnectEnabled: autoConnect,
      showAdvancedMode: showAdvanced,
    );

    unawaited(_loadBootstrap(prefs));

    if (savedToken.isNotEmpty) {
      await refreshAccount(autoSyncAndConnect: true, silent: true);
    }

    state = state.copyWith(initialized: true);
  }

  Future<void> _loadBootstrap(SharedPreferences prefs) async {
    try {
      final bs = await _api.fetchBootstrap();
      if (bs.apiBaseUrls.isNotEmpty) {
        await prefs.setStringList(PipiConfig.keyCachedBaseUrls, bs.apiBaseUrls);
      }
      state = state.copyWith(bootstrap: bs);
    } catch (_) {
      // Non-fatal; fallback defaults remain active
    }
  }

  Future<void> setShowAdvancedMode(bool value) async {
    state = state.copyWith(showAdvancedMode: value);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(PipiConfig.keyShowAdvanced, value);
  }

  Future<void> setAutoConnectEnabled(bool value) async {
    state = state.copyWith(autoConnectEnabled: value);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(PipiConfig.keyAutoConnect, value);
  }

  void clearMessages() {
    if (state.errorMessage.isNotEmpty || state.statusHint.isNotEmpty) {
      state = state.copyWith(errorMessage: '', statusHint: '');
    }
  }

  Future<String?> login({
    required String username,
    required String password,
  }) async {
    state = state.copyWith(busy: true, errorMessage: '', statusHint: '');
    try {
      final res = await _api.login(username: username, password: password);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(PipiConfig.keyAccessToken, res.accessToken);
      await prefs.setString(PipiConfig.keyLastUsername, res.user.username);
      state = state.copyWith(
        busy: false,
        accessToken: res.accessToken,
        lastUsername: res.user.username,
        user: res.user,
      );
      await refreshAccount(autoSyncAndConnect: true, silent: false);
      return null;
    } on PipiApiException catch (e) {
      state = state.copyWith(busy: false, errorMessage: e.message);
      return e.message;
    } catch (e) {
      final msg = '登录失败：$e';
      state = state.copyWith(busy: false, errorMessage: msg);
      return msg;
    }
  }

  Future<String?> register({
    required String username,
    required String displayName,
    required String password,
  }) async {
    state = state.copyWith(busy: true, errorMessage: '', statusHint: '');
    try {
      final res = await _api.register(
        username: username,
        displayName: displayName,
        password: password,
      );
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(PipiConfig.keyAccessToken, res.accessToken);
      await prefs.setString(PipiConfig.keyLastUsername, res.user.username);
      state = state.copyWith(
        busy: false,
        accessToken: res.accessToken,
        lastUsername: res.user.username,
        user: res.user,
      );
      await refreshAccount(autoSyncAndConnect: false, silent: true);
      return null;
    } on PipiApiException catch (e) {
      state = state.copyWith(busy: false, errorMessage: e.message);
      return e.message;
    } catch (e) {
      final msg = '注册失败：$e';
      state = state.copyWith(busy: false, errorMessage: msg);
      return msg;
    }
  }

  Future<void> refreshAccount({
    bool autoSyncAndConnect = false,
    bool silent = false,
  }) async {
    final token = state.accessToken;
    if (token.isEmpty) return;
    if (!silent) {
      state = state.copyWith(busy: true, errorMessage: '');
    }
    try {
      final me = await _api.fetchMe(token);
      final prevStatus = state.user?.status;
      state = state.copyWith(
        busy: false,
        user: me.user,
        clashSubUrl: me.clashSubUrl,
        errorMessage: '',
      );

      _syncPolling(me.user);

      if (!me.user.isActive) {
        await _disconnectIfRunning();
        return;
      }

      final justActivated =
          prevStatus != null && prevStatus != 'active' && me.user.isActive;
      if (me.clashSubUrl.isNotEmpty) {
        await syncSubscriptionAndConnect(
          subUrl: me.clashSubUrl,
          autoConnect: autoSyncAndConnect || justActivated,
          forceRefresh: justActivated,
        );
      }
    } on PipiApiException catch (e) {
      if (e.isUnauthorized) {
        await _clearLocalSessionOnly();
        state = state.copyWith(
          busy: false,
          errorMessage: '登录已失效，请重新登录',
        );
      } else {
        state = state.copyWith(
          busy: false,
          errorMessage: silent ? state.errorMessage : e.message,
        );
      }
    } catch (e) {
      state = state.copyWith(
        busy: false,
        errorMessage: silent ? state.errorMessage : '刷新状态失败：$e',
      );
    }
  }

  void _syncPolling(PipiUser user) {
    final shouldPoll = user.isPendingReview || user.hasPendingRenewal;
    if (shouldPoll && _pollTimer == null) {
      _pollTimer = Timer.periodic(PipiConfig.pendingPollInterval, (_) {
        unawaited(refreshAccount(autoSyncAndConnect: true, silent: true));
      });
    } else if (!shouldPoll && _pollTimer != null) {
      _pollTimer?.cancel();
      _pollTimer = null;
    }
  }

  Future<void> _waitCoreReady() async {
    for (var i = 0; i < 40; i++) {
      if (ref.read(initProvider)) return;
      await Future<void>.delayed(const Duration(milliseconds: 250));
    }
  }

  Future<void> _disconnectIfRunning() async {
    if (ref.read(isStartProvider)) {
      try {
        await ref.read(setupActionProvider.notifier).setRunning(false);
      } catch (_) {}
    }
  }

  Future<void> syncSubscriptionAndConnect({
    required String subUrl,
    required bool autoConnect,
    bool forceRefresh = false,
  }) async {
    if (subUrl.isEmpty) return;
    if (state.syncingProfile) return;
    state = state.copyWith(syncingProfile: true, statusHint: '正在同步专属线路...');
    try {
      await _waitCoreReady();
      final prefs = await SharedPreferences.getInstance();
      final savedProfileId = prefs.getInt(PipiConfig.keyManagedProfileId);
      final savedSubUrl = prefs.getString(PipiConfig.keyLastSyncedSubUrl) ?? '';

      final profiles = ref.read(profilesProvider);
      Profile? managed = profiles.getProfile(savedProfileId);
      managed ??= profiles
          .where((p) => p.label == PipiConfig.managedProfileLabel)
          .firstOrNull;

      final needsUpdate =
          forceRefresh || managed == null || managed.url != subUrl || savedSubUrl != subUrl;

      if (needsUpdate) {
        // Delete stale managed profiles if url changed
        if (managed != null && managed.url != subUrl) {
          final staleId = managed.id;
          managed = null;
          await ref.read(profilesActionProvider.notifier).deleteProfile(staleId);
        }

        final target =
            managed ??
            Profile.normal(
              label: PipiConfig.managedProfileLabel,
              url: subUrl,
            );
        await ref
            .read(profilesActionProvider.notifier)
            .updateProfile(target, showLoading: false);
        ref.read(currentProfileIdProvider.notifier).value = target.id;
        await prefs.setInt(PipiConfig.keyManagedProfileId, target.id);
        await prefs.setString(PipiConfig.keyLastSyncedSubUrl, subUrl);
        await ref.read(setupActionProvider.notifier).applyProfile(force: true);
        unawaited(ref.read(proxiesActionProvider.notifier).updateGroups());
      } else {
        if (ref.read(currentProfileIdProvider) != managed.id) {
          ref.read(currentProfileIdProvider.notifier).value = managed.id;
          await ref.read(setupActionProvider.notifier).applyProfile(force: true);
        }
        if (ref.read(groupsProvider).isEmpty) {
          unawaited(ref.read(proxiesActionProvider.notifier).updateGroups());
        }
      }

      // Ensure Windows has safe default System Proxy enabled when neither system proxy nor TUN is active
      if (Platform.isWindows) {
        final sysProxy = ref.read(networkSettingProvider).systemProxy;
        final tunEnabled = ref.read(patchClashConfigProvider).tun.enable;
        if (!sysProxy && !tunEnabled) {
          ref
              .read(networkSettingProvider.notifier)
              .update((s) => s.copyWith(systemProxy: true));
        }
      }

      state = state.copyWith(syncingProfile: false, statusHint: '');

      if (autoConnect && state.autoConnectEnabled && !ref.read(isStartProvider)) {
        await connectProxy();
      }
    } catch (e) {
      state = state.copyWith(
        syncingProfile: false,
        statusHint: '',
        errorMessage: '同步线路失败：$e',
      );
    }
  }

  Future<void> connectProxy() async {
    final user = state.user;
    if (user != null && !user.isActive) {
      state = state.copyWith(errorMessage: '账号当前未处于可用状态，请先开通或续费');
      return;
    }
    state = state.copyWith(errorMessage: '', statusHint: '正在连接...');
    try {
      await _waitCoreReady();
      if (ref.read(currentProfileIdProvider) == null &&
          state.clashSubUrl.isNotEmpty) {
        await syncSubscriptionAndConnect(
          subUrl: state.clashSubUrl,
          autoConnect: false,
          forceRefresh: true,
        );
      }
      if (Platform.isWindows) {
        final sysProxy = ref.read(networkSettingProvider).systemProxy;
        final tunEnabled = ref.read(patchClashConfigProvider).tun.enable;
        if (!sysProxy && !tunEnabled) {
          ref
              .read(networkSettingProvider.notifier)
              .update((s) => s.copyWith(systemProxy: true));
        }
      }
      await ref
          .read(setupActionProvider.notifier)
          .setRunning(true, initialize: !ref.read(initProvider));
      unawaited(ref.read(proxiesActionProvider.notifier).updateGroups());
      state = state.copyWith(statusHint: '');
    } catch (e) {
      state = state.copyWith(
        statusHint: '',
        errorMessage: Platform.isAndroid
            ? '未能启动连接，请在系统弹窗中允许 VPN 权限后重试'
            : '启动连接失败：$e',
      );
    }
  }

  Future<void> disconnectProxy() async {
    state = state.copyWith(statusHint: '');
    try {
      await ref.read(setupActionProvider.notifier).setRunning(false);
    } catch (e) {
      state = state.copyWith(errorMessage: '断开连接失败：$e');
    }
  }

  Future<void> toggleProxy() async {
    if (ref.read(isStartProvider)) {
      await disconnectProxy();
    } else {
      await connectProxy();
    }
  }

  Future<String?> claimPayment(String planKey) async {
    final token = state.accessToken;
    if (token.isEmpty) return '请先登录';
    state = state.copyWith(busy: true, errorMessage: '');
    try {
      final updated = await _api.claimPayment(token, planKey);
      state = state.copyWith(
        busy: false,
        user: updated,
        statusHint: '已提交付款通知，管理员核对后将自动为你开通并连接',
      );
      _syncPolling(updated);
      return null;
    } on PipiApiException catch (e) {
      state = state.copyWith(busy: false, errorMessage: e.message);
      return e.message;
    } catch (e) {
      final msg = '提交失败：$e';
      state = state.copyWith(busy: false, errorMessage: msg);
      return msg;
    }
  }

  Future<String?> rotateSubToken() async {
    final token = state.accessToken;
    if (token.isEmpty) return '请先登录';
    state = state.copyWith(busy: true, errorMessage: '');
    try {
      await _api.rotateSubToken(token);
      await refreshAccount(autoSyncAndConnect: ref.read(isStartProvider), silent: false);
      state = state.copyWith(busy: false, statusHint: '专属链接已重置并自动同步到本机');
      return null;
    } on PipiApiException catch (e) {
      state = state.copyWith(busy: false, errorMessage: e.message);
      return e.message;
    } catch (e) {
      final msg = '重置失败：$e';
      state = state.copyWith(busy: false, errorMessage: msg);
      return msg;
    }
  }

  Future<String?> changePassword({
    required String oldPassword,
    required String newPassword,
  }) async {
    final token = state.accessToken;
    if (token.isEmpty) return '请先登录';
    try {
      await _api.changePassword(
        token,
        oldPassword: oldPassword,
        newPassword: newPassword,
      );
      await _clearLocalSessionOnly();
      state = state.copyWith(statusHint: '密码已修改，请使用新密码登录');
      return null;
    } on PipiApiException catch (e) {
      return e.message;
    } catch (e) {
      return '修改密码失败：$e';
    }
  }

  Future<void> logout() async {
    final token = state.accessToken;
    await _disconnectIfRunning();
    if (token.isNotEmpty) {
      await _api.logout(token);
    }
    await _clearLocalSessionOnly();
  }

  Future<void> _clearLocalSessionOnly() async {
    _pollTimer?.cancel();
    _pollTimer = null;
    await _disconnectIfRunning();

    final prefs = await SharedPreferences.getInstance();
    final managedId = prefs.getInt(PipiConfig.keyManagedProfileId);
    if (managedId != null) {
      try {
        await ref.read(profilesActionProvider.notifier).deleteProfile(managedId);
      } catch (_) {}
    }
    // Also clean any profile labeled 皮皮看世界
    for (final p in List<Profile>.from(ref.read(profilesProvider))) {
      if (p.label == PipiConfig.managedProfileLabel) {
        try {
          await ref.read(profilesActionProvider.notifier).deleteProfile(p.id);
        } catch (_) {}
      }
    }

    await prefs.remove(PipiConfig.keyAccessToken);
    await prefs.remove(PipiConfig.keyManagedProfileId);
    await prefs.remove(PipiConfig.keyLastSyncedSubUrl);

    state = state.copyWith(
      accessToken: '',
      clearUser: true,
      clashSubUrl: '',
      showAdvancedMode: false,
      busy: false,
      syncingProfile: false,
      statusHint: '',
    );
  }
}
