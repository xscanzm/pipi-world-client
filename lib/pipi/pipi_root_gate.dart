import 'dart:async';

import 'package:fl_clash/pages/pages.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'pipi_auth_screen.dart';
import 'pipi_config.dart';
import 'pipi_controller.dart';
import 'pipi_home_screen.dart';
import 'pipi_widgets.dart';

class PipiRootGate extends ConsumerStatefulWidget {
  const PipiRootGate({super.key});

  @override
  ConsumerState<PipiRootGate> createState() => _PipiRootGateState();
}

class _PipiRootGateState extends ConsumerState<PipiRootGate> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(ref.read(pipiStateProvider.notifier).ensureInitialized());
    });
  }

  @override
  Widget build(BuildContext context) {
    final state = ref.watch(pipiStateProvider);
    final p = pipiPaletteOf(context, ref);

    if (!state.initialized) {
      return Container(
        color: p.bg,
        alignment: Alignment.center,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            PipiGlobeMark(size: 56, color: p.accent),
            const SizedBox(height: 14),
            Text(
              PipiConfig.appDisplayName,
              style: TextStyle(
                color: p.text,
                fontSize: 19,
                fontWeight: FontWeight.w700,
                decoration: TextDecoration.none,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              '正在初始化连接环境...',
              style: TextStyle(
                color: p.textMuted,
                fontSize: 13.5,
                decoration: TextDecoration.none,
              ),
            ),
          ],
        ),
      );
    }

    if (!state.isAuthenticated) {
      return const PipiAuthScreen();
    }

    if (state.showAdvancedMode) {
      final topPad = MediaQuery.paddingOf(context).top;
      return Column(
        children: [
          Container(
            padding: EdgeInsets.fromLTRB(14, topPad + 6, 14, 6),
            decoration: BoxDecoration(
              color: p.surface,
              border: Border(bottom: BorderSide(color: p.border)),
            ),
            child: Row(
              children: [
                Text(
                  '高级模式 · 完整 FlClash 面板',
                  style: TextStyle(
                    color: p.textMuted,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    decoration: TextDecoration.none,
                  ),
                ),
                const Spacer(),
                PipiButton(
                  label: '返回极简界面',
                  palette: p,
                  style: PipiButtonStyle.primary,
                  compact: true,
                  onTap: () => ref
                      .read(pipiStateProvider.notifier)
                      .setShowAdvancedMode(false),
                ),
              ],
            ),
          ),
          const Expanded(child: HomePage()),
        ],
      );
    }

    return const PipiHomeScreen();
  }
}
