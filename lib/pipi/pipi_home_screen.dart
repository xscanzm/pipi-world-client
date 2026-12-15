import 'dart:ffi' show Abi;
import 'dart:io';

import 'package:fl_clash/enum/enum.dart';
import 'package:fl_clash/models/models.dart';
import 'package:fl_clash/providers/providers.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'pipi_config.dart';
import 'pipi_controller.dart';
import 'pipi_dialogs.dart';
import 'pipi_models.dart';
import 'pipi_payment_modal.dart';
import 'pipi_platform.dart';
import 'pipi_widgets.dart';

enum _ActiveModal { none, payment, password, rotate, about }

class PipiHomeScreen extends ConsumerStatefulWidget {
  const PipiHomeScreen({super.key});

  @override
  ConsumerState<PipiHomeScreen> createState() => _PipiHomeScreenState();
}

class _PipiHomeScreenState extends ConsumerState<PipiHomeScreen> {
  _ActiveModal _modal = _ActiveModal.none;
  String _modalPlanKey = 'monthly';
  bool _testingDelay = false;

  void _openPayment(String planKey) {
    setState(() {
      _modalPlanKey = planKey;
      _modal = _ActiveModal.payment;
    });
  }

  Future<void> _runDelayTest(Group group) async {
    if (_testingDelay) return;
    setState(() => _testingDelay = true);
    try {
      await ref
          .read(proxiesActionProvider.notifier)
          .delayTest(group.all, group.testUrl);
    } finally {
      if (mounted) setState(() => _testingDelay = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = pipiPaletteOf(context, ref);
    final state = ref.watch(pipiStateProvider);
    final user = state.user;
    final isRunning = ref.watch(isStartProvider);
    final runTimeMs = ref.watch(runTimeProvider);
    final traffics = ref.watch(trafficsProvider);
    final latestTraffic = traffics.list.isNotEmpty
        ? traffics.list.last
        : const Traffic();
    final mode = ref.watch(patchClashConfigProvider.select((s) => s.mode));
    final sysProxy = ref.watch(
      networkSettingProvider.select((s) => s.systemProxy),
    );
    final tunEnabled = ref.watch(
      patchClashConfigProvider.select((s) => s.tun.enable),
    );
    final groups = ref.watch(groupsProvider);
    final delayMap = ref.watch(delayDataSourceProvider);
    final currentProfile = ref.watch(currentProfileProvider);

    Group? primaryGroup;
    for (final g in groups) {
      if (g.name == PipiConfig.primaryGroupName) {
        primaryGroup = g;
        break;
      }
    }
    primaryGroup ??= groups.where((g) => g.type == GroupType.Selector).firstOrNull;
    final selectedNode = primaryGroup == null
        ? ''
        : (currentProfile?.selectedMap[primaryGroup.name] ?? primaryGroup.now ?? '');

    final topPad = MediaQuery.paddingOf(context).top;
    final bottomPad = MediaQuery.paddingOf(context).bottom;

    return Stack(
      children: [
        Container(
          color: p.bg,
          child: Column(
            children: [
              // Top bar
              Container(
                padding: EdgeInsets.fromLTRB(18, topPad + 12, 18, 12),
                decoration: BoxDecoration(
                  color: p.surface,
                  border: Border(bottom: BorderSide(color: p.border)),
                ),
                child: Row(
                  children: [
                    PipiGlobeMark(size: 26, color: p.accent),
                    const SizedBox(width: 9),
                    Text(
                      PipiConfig.appDisplayName,
                      style: TextStyle(
                        color: p.text,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        decoration: TextDecoration.none,
                      ),
                    ),
                    if (user != null) ...[
                      const SizedBox(width: 10),
                      Flexible(
                        child: Text(
                          user.displayName.isNotEmpty
                              ? user.displayName
                              : user.username,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: p.textMuted,
                            fontSize: 13,
                            decoration: TextDecoration.none,
                          ),
                        ),
                      ),
                    ],
                    const Spacer(),
                    PipiButton(
                      label: state.busy ? '刷新中' : '刷新',
                      palette: p,
                      style: PipiButtonStyle.ghost,
                      compact: true,
                      disabled: state.busy,
                      onTap: () => ref
                          .read(pipiStateProvider.notifier)
                          .refreshAccount(autoSyncAndConnect: false),
                    ),
                    const SizedBox(width: 4),
                    PipiButton(
                      label: p.isDark ? '浅色' : '深色',
                      palette: p,
                      style: PipiButtonStyle.ghost,
                      compact: true,
                      onTap: () => togglePipiTheme(context, ref),
                    ),
                    const SizedBox(width: 4),
                    PipiButton(
                      label: '退出',
                      palette: p,
                      compact: true,
                      onTap: () => ref.read(pipiStateProvider.notifier).logout(),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: SingleChildScrollView(
                  padding: EdgeInsets.fromLTRB(18, 18, 18, bottomPad + 24),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 760),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          if (state.hasUpdate &&
                              state.bootstrap?.release != null) ...[
                            PipiAlertBanner(
                              text:
                                  '发现新版本 v${state.bootstrap!.release!.version}，建议更新获取更稳体验。',
                              bg: p.accentSoft,
                              fg: p.accent,
                              action: PipiButton(
                                label: '前往下载',
                                palette: p,
                                style: PipiButtonStyle.primary,
                                compact: true,
                                onTap: () {
                                  final rel = state.bootstrap!.release!;
                                  final url = Platform.isAndroid
                                      ? rel.androidArm64Url
                                      : Platform.isMacOS
                                      ? (Abi.current() == Abi.macosArm64
                                            ? rel.macosArm64Url
                                            : rel.macosAmd64Url)
                                      : rel.windowsSetupUrl;
                                  PipiPlatform.openExternalUrl(
                                    url.isNotEmpty
                                        ? url
                                        : PipiConfig.defaultApiBaseUrl,
                                  );
                                },
                              ),
                            ),
                            const SizedBox(height: 14),
                          ],
                          if (state.bootstrap != null &&
                              state.bootstrap!.announcement.isNotEmpty) ...[
                            PipiAlertBanner(
                              text: state.bootstrap!.announcement,
                              bg: p.surfaceTint,
                              fg: p.text,
                            ),
                            const SizedBox(height: 14),
                          ],
                          if (state.errorMessage.isNotEmpty) ...[
                            PipiAlertBanner(
                              text: state.errorMessage,
                              bg: p.dangerSoft,
                              fg: p.danger,
                            ),
                            const SizedBox(height: 14),
                          ],
                          if (state.statusHint.isNotEmpty) ...[
                            PipiAlertBanner(
                              text: state.statusHint,
                              bg: p.accentSoft,
                              fg: p.accent,
                            ),
                            const SizedBox(height: 14),
                          ],

                          // Body by user status
                          if (user == null)
                            _buildOfflineCard(p, isRunning, runTimeMs)
                          else if (user.isUnactivated)
                            _buildPlanSelection(p, state.plans, isRenewal: false)
                          else if (user.isPendingReview)
                            _buildPendingCard(p, user)
                          else ...[
                            _buildStatusNotices(p, user),
                            _buildConnectHero(
                              p: p,
                              user: user,
                              isRunning: isRunning,
                              runTimeMs: runTimeMs,
                              latestTraffic: latestTraffic,
                              mode: mode,
                              sysProxy: sysProxy,
                              tunEnabled: tunEnabled,
                              syncing: state.syncingProfile,
                            ),
                            if (user.isActive && primaryGroup != null) ...[
                              const SizedBox(height: 16),
                              _buildRouteCard(
                                p: p,
                                group: primaryGroup,
                                selectedNode: selectedNode,
                                delayMap: delayMap,
                              ),
                            ],
                            if (user.isExpired) ...[
                              const SizedBox(height: 16),
                              _buildPlanSelection(p, state.plans, isRenewal: true),
                            ],
                            const SizedBox(height: 16),
                            _buildAccountCard(p, user),
                          ],

                          const SizedBox(height: 16),
                          _buildToolsFooter(p, state),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
        if (_modal == _ActiveModal.payment)
          PipiPaymentModal(
            initialPlanKey: _modalPlanKey,
            onClose: () => setState(() => _modal = _ActiveModal.none),
          ),
        if (_modal == _ActiveModal.password)
          PipiChangePasswordModal(
            onClose: () => setState(() => _modal = _ActiveModal.none),
          ),
        if (_modal == _ActiveModal.rotate)
          PipiRotateSubModal(
            onClose: () => setState(() => _modal = _ActiveModal.none),
          ),
        if (_modal == _ActiveModal.about)
          PipiAboutModal(
            onClose: () => setState(() => _modal = _ActiveModal.none),
          ),
      ],
    );
  }

  Widget _buildOfflineCard(PipiPalette p, bool isRunning, int? runTimeMs) {
    return PipiCard(
      palette: p,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '暂时无法连接账号服务',
            style: TextStyle(
              color: p.text,
              fontSize: 16,
              fontWeight: FontWeight.w700,
              decoration: TextDecoration.none,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '如果本机已缓存过线路，你可以先直接尝试连接，或点右上角刷新状态。',
            style: TextStyle(
              color: p.textMuted,
              fontSize: 13.5,
              decoration: TextDecoration.none,
            ),
          ),
          const SizedBox(height: 16),
          PipiButton(
            label: isRunning
                ? '断开连接（${formatPipiDuration(runTimeMs)}）'
                : '使用缓存线路连接',
            palette: p,
            style: isRunning ? PipiButtonStyle.danger : PipiButtonStyle.primary,
            expand: true,
            onTap: () => ref.read(pipiStateProvider.notifier).toggleProxy(),
          ),
        ],
      ),
    );
  }

  Widget _buildPlanSelection(
    PipiPalette p,
    List<PipiPlan> plans, {
    required bool isRenewal,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          isRenewal ? '选择方案续费，恢复高速连接' : '选择方案，即刻连通',
          style: TextStyle(
            color: p.text,
            fontSize: 19,
            fontWeight: FontWeight.w700,
            decoration: TextDecoration.none,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          '选好套餐后微信扫码付款，管理员核对开通后客户端会自动为你拉取线路并连接。',
          style: TextStyle(
            color: p.textMuted,
            fontSize: 13.5,
            decoration: TextDecoration.none,
          ),
        ),
        const SizedBox(height: 14),
        LayoutBuilder(
          builder: (context, constraints) {
            final twoCol = constraints.maxWidth >= 560 && plans.length == 2;
            final cards = [
              for (final plan in plans)
                PipiCard(
                  palette: p,
                  highlighted: plan.key == 'yearly',
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            plan.name,
                            style: TextStyle(
                              color: p.text,
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              decoration: TextDecoration.none,
                            ),
                          ),
                          if (plan.badge.isNotEmpty) ...[
                            const SizedBox(width: 8),
                            PipiBadge(
                              label: plan.badge,
                              bg: p.accentSoft,
                              fg: p.accent,
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        '¥${plan.priceYuan} / ${plan.durationDays >= 360 ? "年" : "月"}',
                        style: TextStyle(
                          color: p.text,
                          fontSize: 26,
                          fontWeight: FontWeight.w700,
                          decoration: TextDecoration.none,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        plan.summary,
                        style: TextStyle(
                          color: p.textMuted,
                          fontSize: 13,
                          decoration: TextDecoration.none,
                        ),
                      ),
                      const SizedBox(height: 12),
                      for (final feat in plan.features)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 5),
                          child: Text(
                            '• $feat',
                            style: TextStyle(
                              color: p.text,
                              fontSize: 13.5,
                              decoration: TextDecoration.none,
                            ),
                          ),
                        ),
                      const SizedBox(height: 14),
                      PipiButton(
                        label: '选择${plan.name} · 扫码付款',
                        palette: p,
                        style: PipiButtonStyle.primary,
                        expand: true,
                        onTap: () => _openPayment(plan.key),
                      ),
                    ],
                  ),
                ),
            ];
            if (twoCol) {
              return Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(child: cards[0]),
                  const SizedBox(width: 14),
                  Expanded(child: cards[1]),
                ],
              );
            }
            return Column(
              children: [
                for (final (i, c) in cards.indexed) ...[
                  if (i > 0) const SizedBox(height: 14),
                  c,
                ],
              ],
            );
          },
        ),
      ],
    );
  }

  Widget _buildPendingCard(PipiPalette p, PipiUser user) {
    final planName = user.pendingPlan == 'yearly' ? '年度套餐（¥100）' : '月度套餐（¥10）';
    return PipiCard(
      palette: p,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      child: Column(
        children: [
          PipiBadge(label: '等待审核开通', bg: p.accentSoft, fg: p.accent),
          const SizedBox(height: 14),
          Text(
            '已收到你的付款通知，请稍等 1~2 分钟',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: p.text,
              fontSize: 18,
              fontWeight: FontWeight.w700,
              decoration: TextDecoration.none,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            '所选方案：$planName。管理员核对微信收款后将为你开通，本页面会自动检测，开通后会立刻拉取线路并自动连接。',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: p.textMuted,
              fontSize: 13.5,
              height: 1.6,
              decoration: TextDecoration.none,
            ),
          ),
          const SizedBox(height: 20),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            alignment: WrapAlignment.center,
            children: [
              PipiButton(
                label: '立即刷新状态',
                palette: p,
                style: PipiButtonStyle.primary,
                onTap: () => ref
                    .read(pipiStateProvider.notifier)
                    .refreshAccount(autoSyncAndConnect: true),
              ),
              PipiButton(
                label: '重新查看收款码',
                palette: p,
                onTap: () => _openPayment(
                  user.pendingPlan.isNotEmpty ? user.pendingPlan : 'monthly',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildStatusNotices(PipiPalette p, PipiUser user) {
    final days = user.daysRemaining;
    if (user.isActive && user.hasPendingRenewal) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: PipiAlertBanner(
          text: '已收到你的续费通知，管理员核对后将自动延长有效期。',
          bg: p.accentSoft,
          fg: p.accent,
        ),
      );
    }
    if (user.isActive && days != null && days <= 7) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: PipiAlertBanner(
          text: '账号将在 ${days < 0 ? 0 : days} 天后到期，可提前续费以免中断。',
          bg: p.warnSoft,
          fg: p.warn,
          action: PipiButton(
            label: '提前续费',
            palette: p,
            compact: true,
            onTap: () => _openPayment('monthly'),
          ),
        ),
      );
    }
    if (user.isQuotaExceeded) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: PipiAlertBanner(
          text: user.hasPendingRenewal
              ? '已收到你的续费通知，管理员核对后将为你恢复连接。'
              : '本期流量配额已用尽，连接已自动暂停。可扫码续费或等待下周期重置。',
          bg: user.hasPendingRenewal ? p.accentSoft : p.dangerSoft,
          fg: user.hasPendingRenewal ? p.accent : p.danger,
          action: user.hasPendingRenewal
              ? null
              : PipiButton(
                  label: '扫码续费',
                  palette: p,
                  style: PipiButtonStyle.primary,
                  compact: true,
                  onTap: () => _openPayment('monthly'),
                ),
        ),
      );
    }
    if (user.isDisabled) {
      return Padding(
        padding: const EdgeInsets.only(bottom: 14),
        child: PipiAlertBanner(
          text: '当前账号已停用，代理连接已暂停，请联系管理员了解详情。',
          bg: p.dangerSoft,
          fg: p.danger,
        ),
      );
    }
    return const SizedBox.shrink();
  }

  Widget _buildConnectHero({
    required PipiPalette p,
    required PipiUser user,
    required bool isRunning,
    required int? runTimeMs,
    required Traffic latestTraffic,
    required Mode mode,
    required bool sysProxy,
    required bool tunEnabled,
    required bool syncing,
  }) {
    final canConnect = user.isActive && !syncing;
    final statusColor = isRunning ? p.success : p.textMuted;
    final statusLabel = syncing
        ? '正在同步专属线路...'
        : isRunning
        ? '已连接 · ${formatPipiDuration(runTimeMs)}'
        : user.isActive
        ? '未连接 · 点击下方一键开启'
        : '当前账号不可连接';

    return PipiCard(
      palette: p,
      highlighted: isRunning,
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          PipiBadge(
            label: statusLabel,
            bg: isRunning ? p.successSoft : p.surfaceTint,
            fg: statusColor,
          ),
          const SizedBox(height: 18),
          MouseRegion(
            cursor: canConnect
                ? SystemMouseCursors.click
                : SystemMouseCursors.basic,
            child: GestureDetector(
              onTap: canConnect
                  ? () => ref.read(pipiStateProvider.notifier).toggleProxy()
                  : null,
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 220),
                width: 144,
                height: 144,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: !canConnect
                      ? p.surfaceTint
                      : isRunning
                      ? p.accent
                      : p.accentSoft,
                  border: Border.all(
                    color: canConnect ? p.accent : p.border,
                    width: 2.5,
                  ),
                ),
                alignment: Alignment.center,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      syncing
                          ? '同步中'
                          : isRunning
                          ? '已开启'
                          : '一键连接',
                      style: TextStyle(
                        color: !canConnect
                            ? p.textMuted
                            : isRunning
                            ? p.accentInk
                            : p.accent,
                        fontSize: 20,
                        fontWeight: FontWeight.w700,
                        decoration: TextDecoration.none,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      isRunning ? '点击断开' : '点击连接',
                      style: TextStyle(
                        color: !canConnect
                            ? p.textMuted
                            : isRunning
                            ? p.accentInk.withValues(alpha: 0.85)
                            : p.textMuted,
                        fontSize: 12.5,
                        decoration: TextDecoration.none,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          if (isRunning) ...[
            Text(
              '下行 ${formatPipiBytes(latestTraffic.down.toInt())}/s   ·   上行 ${formatPipiBytes(latestTraffic.up.toInt())}/s',
              style: TextStyle(
                color: p.textMuted,
                fontSize: 13,
                fontFeatures: const [FontFeature.tabularFigures()],
                decoration: TextDecoration.none,
              ),
            ),
            const SizedBox(height: 14),
          ],
          // Rule vs Global mode switcher
          Container(
            padding: const EdgeInsets.all(4),
            decoration: BoxDecoration(
              color: p.surfaceTint,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(color: p.border),
            ),
            child: Row(
              children: [
                Expanded(
                  child: _ModeBtn(
                    label: '智能分流（国内直连）',
                    active: mode == Mode.rule,
                    palette: p,
                    onTap: () => ref
                        .read(setupActionProvider.notifier)
                        .changeMode(Mode.rule),
                  ),
                ),
                Expanded(
                  child: _ModeBtn(
                    label: '全局代理',
                    active: mode == Mode.global,
                    palette: p,
                    onTap: () => ref
                        .read(setupActionProvider.notifier)
                        .changeMode(Mode.global),
                  ),
                ),
              ],
            ),
          ),
          if (Platform.isWindows || Platform.isMacOS) ...[
            const SizedBox(height: 12),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                PipiButton(
                  label: sysProxy ? '系统代理：已开' : '系统代理：已关',
                  palette: p,
                  compact: true,
                  style: sysProxy
                      ? PipiButtonStyle.primary
                      : PipiButtonStyle.secondary,
                  onTap: () => ref
                      .read(networkSettingProvider.notifier)
                      .update((s) => s.copyWith(systemProxy: !sysProxy)),
                ),
                const SizedBox(width: 8),
                PipiButton(
                  label: tunEnabled ? '增强 TUN：已开' : '增强 TUN：已关',
                  palette: p,
                  compact: true,
                  style: tunEnabled
                      ? PipiButtonStyle.primary
                      : PipiButtonStyle.secondary,
                  onTap: () => ref
                      .read(patchClashConfigProvider.notifier)
                      .update((s) => s.copyWith.tun(enable: !tunEnabled)),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildRouteCard({
    required PipiPalette p,
    required Group group,
    required String selectedNode,
    required DelayMap delayMap,
  }) {
    final testUrl = group.testUrl ?? '';
    return PipiCard(
      palette: p,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(
                '线路切换',
                style: TextStyle(
                  color: p.text,
                  fontSize: 15.5,
                  fontWeight: FontWeight.w700,
                  decoration: TextDecoration.none,
                ),
              ),
              const Spacer(),
              PipiButton(
                label: _testingDelay ? '测速中...' : '一键测速',
                palette: p,
                compact: true,
                disabled: _testingDelay,
                onTap: () => _runDelayTest(group),
              ),
            ],
          ),
          const SizedBox(height: 12),
          for (final proxy in group.all)
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: _RouteRow(
                name: proxy.name,
                selected: proxy.name == selectedNode,
                delay: delayMap[testUrl]?[proxy.name] ?? delayMap['']?[proxy.name],
                palette: p,
                onTap: () => ref
                    .read(proxiesActionProvider.notifier)
                    .changeProxyDebounce(group.name, proxy.name),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildAccountCard(PipiPalette p, PipiUser user) {
    final days = user.daysRemaining;
    final pct = (user.usageRatio * 100).toStringAsFixed(1);
    return PipiCard(
      palette: p,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(
                '账号与流量',
                style: TextStyle(
                  color: p.text,
                  fontSize: 15.5,
                  fontWeight: FontWeight.w700,
                  decoration: TextDecoration.none,
                ),
              ),
              const Spacer(),
              if (user.isActive || user.isQuotaExceeded || user.isExpired)
                PipiButton(
                  label: user.isActive ? '提前续费' : '立即续费',
                  palette: p,
                  compact: true,
                  onTap: () => _openPayment('monthly'),
                ),
            ],
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '有效期至',
                      style: TextStyle(
                        color: p.textMuted,
                        fontSize: 12.5,
                        decoration: TextDecoration.none,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      formatPipiDate(user.expiresAt),
                      style: TextStyle(
                        color: p.text,
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        decoration: TextDecoration.none,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      days == null
                          ? '长期有效'
                          : days > 0
                          ? '剩余约 $days 天'
                          : '已过有效期',
                      style: TextStyle(
                        color: p.textMuted,
                        fontSize: 12.5,
                        decoration: TextDecoration.none,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '本期已用流量',
                      style: TextStyle(
                        color: p.textMuted,
                        fontSize: 12.5,
                        decoration: TextDecoration.none,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      user.quotaBytes > 0
                          ? '${formatPipiBytes(user.totalUsedBytes)} / ${formatPipiBytes(user.quotaBytes)}'
                          : '${formatPipiBytes(user.totalUsedBytes)} / 不限',
                      style: TextStyle(
                        color: p.text,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        decoration: TextDecoration.none,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      user.quotaBytes > 0
                          ? '已用 $pct% · 剩余 ${formatPipiBytes(user.remainingBytes)}'
                          : '无流量上限',
                      style: TextStyle(
                        color: p.textMuted,
                        fontSize: 12.5,
                        decoration: TextDecoration.none,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          if (user.quotaBytes > 0) ...[
            const SizedBox(height: 12),
            ClipRRect(
              borderRadius: BorderRadius.circular(99),
              child: Container(
                height: 8,
                color: p.surfaceTint,
                alignment: Alignment.centerLeft,
                child: FractionallySizedBox(
                  widthFactor: user.usageRatio,
                  child: Container(
                    color: user.usageRatio >= 0.95
                        ? p.danger
                        : user.usageRatio >= 0.8
                        ? p.warn
                        : p.accent,
                  ),
                ),
              ),
            ),
          ],
          const SizedBox(height: 10),
          Text(
            '最多 ${user.limitIp > 0 ? "${user.limitIp} 个公网 IP" : "不限公网 IP"} 同时在线（同一 Wi-Fi 多设备只算 1 个）${user.resetDay > 0 ? " · 每月 ${user.resetDay} 日自动重置流量" : ""}',
            style: TextStyle(
              color: p.textMuted,
              fontSize: 12.5,
              decoration: TextDecoration.none,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildToolsFooter(PipiPalette p, PipiState state) {
    return PipiCard(
      palette: p,
      padding: const EdgeInsets.all(14),
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        alignment: WrapAlignment.spaceBetween,
        children: [
          PipiButton(
            label: state.autoConnectEnabled ? '登录后自动连：开' : '登录后自动连：关',
            palette: p,
            compact: true,
            onTap: () => ref
                .read(pipiStateProvider.notifier)
                .setAutoConnectEnabled(!state.autoConnectEnabled),
          ),
          PipiButton(
            label: '修改密码',
            palette: p,
            compact: true,
            onTap: () => setState(() => _modal = _ActiveModal.password),
          ),
          PipiButton(
            label: '重置连接',
            palette: p,
            compact: true,
            onTap: () => setState(() => _modal = _ActiveModal.rotate),
          ),
          PipiButton(
            label: '高级模式',
            palette: p,
            compact: true,
            onTap: () =>
                ref.read(pipiStateProvider.notifier).setShowAdvancedMode(true),
          ),
          PipiButton(
            label: '关于与开源',
            palette: p,
            compact: true,
            onTap: () => setState(() => _modal = _ActiveModal.about),
          ),
        ],
      ),
    );
  }
}

class _ModeBtn extends StatelessWidget {
  const _ModeBtn({
    required this.label,
    required this.active,
    required this.palette,
    required this.onTap,
  });

  final String label;
  final bool active;
  final PipiPalette palette;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(vertical: 9, horizontal: 8),
          decoration: BoxDecoration(
            color: active ? palette.surface : const Color(0x00000000),
            borderRadius: BorderRadius.circular(7),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: active ? palette.text : palette.textMuted,
              fontSize: 13,
              fontWeight: FontWeight.w600,
              decoration: TextDecoration.none,
            ),
          ),
        ),
      ),
    );
  }
}

class _RouteRow extends StatelessWidget {
  const _RouteRow({
    required this.name,
    required this.selected,
    required this.delay,
    required this.palette,
    required this.onTap,
  });

  final String name;
  final bool selected;
  final int? delay;
  final PipiPalette palette;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final delayText = delay == null
        ? ''
        : delay! < 0
        ? '超时'
        : '${delay!} ms';
    final delayColor = delay == null
        ? palette.textMuted
        : delay! < 0
        ? palette.danger
        : delay! < 200
        ? palette.success
        : palette.warn;

    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          decoration: BoxDecoration(
            color: selected ? palette.accentSoft : palette.bg,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: selected ? palette.accent : palette.border,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 8,
                height: 8,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: selected ? palette.accent : palette.border,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  name,
                  style: TextStyle(
                    color: palette.text,
                    fontSize: 14,
                    fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                    decoration: TextDecoration.none,
                  ),
                ),
              ),
              if (delayText.isNotEmpty)
                Text(
                  delayText,
                  style: TextStyle(
                    color: delayColor,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    decoration: TextDecoration.none,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
