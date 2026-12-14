import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'pipi_config.dart';
import 'pipi_controller.dart';
import 'pipi_platform.dart';
import 'pipi_widgets.dart';

class PipiChangePasswordModal extends ConsumerStatefulWidget {
  const PipiChangePasswordModal({super.key, required this.onClose});

  final VoidCallback onClose;

  @override
  ConsumerState<PipiChangePasswordModal> createState() =>
      _PipiChangePasswordModalState();
}

class _PipiChangePasswordModalState
    extends ConsumerState<PipiChangePasswordModal> {
  final _oldCtrl = TextEditingController();
  final _newCtrl = TextEditingController();
  bool _saving = false;
  String _error = '';

  @override
  void dispose() {
    _oldCtrl.dispose();
    _newCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_oldCtrl.text.isEmpty || _newCtrl.text.length < 6) {
      setState(() => _error = '请填写当前密码，且新密码至少 6 位');
      return;
    }
    setState(() {
      _saving = true;
      _error = '';
    });
    final err = await ref
        .read(pipiStateProvider.notifier)
        .changePassword(oldPassword: _oldCtrl.text, newPassword: _newCtrl.text);
    if (!mounted) return;
    setState(() => _saving = false);
    if (err != null) {
      setState(() => _error = err);
    } else {
      widget.onClose();
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = pipiPaletteOf(context, ref);
    return PipiModalOverlay(
      palette: p,
      title: '修改登录密码',
      onClose: widget.onClose,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (_error.isNotEmpty) ...[
            PipiAlertBanner(text: _error, bg: p.dangerSoft, fg: p.danger),
            const SizedBox(height: 12),
          ],
          PipiInputField(
            label: '当前密码',
            controller: _oldCtrl,
            palette: p,
            obscureText: true,
          ),
          const SizedBox(height: 12),
          PipiInputField(
            label: '新密码（至少 6 位）',
            controller: _newCtrl,
            palette: p,
            obscureText: true,
            onSubmitted: _submit,
          ),
          const SizedBox(height: 18),
          PipiButton(
            label: _saving ? '保存中...' : '保存新密码',
            palette: p,
            style: PipiButtonStyle.primary,
            expand: true,
            disabled: _saving,
            onTap: _submit,
          ),
        ],
      ),
    );
  }
}

class PipiRotateSubModal extends ConsumerStatefulWidget {
  const PipiRotateSubModal({super.key, required this.onClose});

  final VoidCallback onClose;

  @override
  ConsumerState<PipiRotateSubModal> createState() => _PipiRotateSubModalState();
}

class _PipiRotateSubModalState extends ConsumerState<PipiRotateSubModal> {
  bool _working = false;

  Future<void> _confirm() async {
    setState(() => _working = true);
    await ref.read(pipiStateProvider.notifier).rotateSubToken();
    if (mounted) widget.onClose();
  }

  @override
  Widget build(BuildContext context) {
    final p = pipiPaletteOf(context, ref);
    return PipiModalOverlay(
      palette: p,
      title: '重置专属连接',
      onClose: widget.onClose,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            '重置后，旧的专属订阅链接会立即作废。本客户端会自动静默同步最新连接；如果你还在其他设备手动导入过旧链接，需重新登录或更新。确定要重置吗？',
            style: TextStyle(
              color: p.textMuted,
              fontSize: 13.5,
              height: 1.6,
              decoration: TextDecoration.none,
            ),
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: PipiButton(
                  label: '取消',
                  palette: p,
                  onTap: widget.onClose,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: PipiButton(
                  label: _working ? '重置中...' : '确认重置',
                  palette: p,
                  style: PipiButtonStyle.danger,
                  disabled: _working,
                  onTap: _confirm,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class PipiAboutModal extends ConsumerWidget {
  const PipiAboutModal({super.key, required this.onClose});

  final VoidCallback onClose;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final p = pipiPaletteOf(context, ref);
    final state = ref.watch(pipiStateProvider);
    return PipiModalOverlay(
      palette: p,
      title: '关于 ${PipiConfig.appDisplayName}',
      onClose: onClose,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '当前版本：v${state.currentAppVersion}',
            style: TextStyle(
              color: p.text,
              fontSize: 14,
              fontWeight: FontWeight.w600,
              decoration: TextDecoration.none,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            '本客户端基于开源项目 FlClash（Mihomo / Clash.Meta 内核）按 GNU GPL-3.0 协议二次开发，完整保留上游版权与开源条款。',
            style: TextStyle(
              color: p.textMuted,
              fontSize: 13.5,
              height: 1.6,
              decoration: TextDecoration.none,
            ),
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              PipiButton(
                label: '客户端开源仓库',
                palette: p,
                compact: true,
                onTap: () => PipiPlatform.openExternalUrl(PipiConfig.repoUrl),
              ),
              PipiButton(
                label: '上游 FlClash',
                palette: p,
                compact: true,
                onTap: () => PipiPlatform.openExternalUrl(PipiConfig.upstreamUrl),
              ),
              PipiButton(
                label: '皮皮看世界官网',
                palette: p,
                compact: true,
                onTap: () =>
                    PipiPlatform.openExternalUrl(PipiConfig.defaultApiBaseUrl),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
