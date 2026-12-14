import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'pipi_config.dart';
import 'pipi_controller.dart';
import 'pipi_models.dart';
import 'pipi_platform.dart';
import 'pipi_widgets.dart';

class PipiPaymentModal extends ConsumerStatefulWidget {
  const PipiPaymentModal({
    super.key,
    required this.initialPlanKey,
    required this.onClose,
  });

  final String initialPlanKey;
  final VoidCallback onClose;

  @override
  ConsumerState<PipiPaymentModal> createState() => _PipiPaymentModalState();
}

class _PipiPaymentModalState extends ConsumerState<PipiPaymentModal> {
  late String _selectedPlanKey;
  Uint8List? _qrBytes;
  bool _loadingQr = true;
  bool _submitting = false;
  String _toast = '';

  @override
  void initState() {
    super.initState();
    _selectedPlanKey = widget.initialPlanKey;
    _loadQr();
  }

  Future<void> _loadQr() async {
    setState(() => _loadingQr = true);
    try {
      final url = ref.read(pipiStateProvider).wechatPayQrUrl;
      final bytes = await ref.read(pipiStateProvider.notifier).api.fetchBytes(url);
      if (mounted) {
        setState(() {
          _qrBytes = bytes;
          _loadingQr = false;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _loadingQr = false);
    }
  }

  Future<void> _copyUsername(String username) async {
    await Clipboard.setData(ClipboardData(text: username));
    if (mounted) {
      setState(() => _toast = '已复制账号「$username」，微信付款备注直接粘贴即可');
    }
  }

  Future<void> _saveToGallery() async {
    final bytes = _qrBytes;
    if (bytes == null) {
      setState(() => _toast = '收款码还在加载中，请稍候');
      return;
    }
    final ok = await PipiPlatform.saveImageToGallery(
      bytes,
      fileName: 'pipi-wechat-pay.jpg',
    );
    if (mounted) {
      setState(
        () => _toast = ok
            ? '收款码已保存到相册（Pictures/PipiWorld），请打开微信扫一扫从相册选图'
            : '保存相册失败，请直接截图后打开微信扫一扫选图',
      );
    }
  }

  Future<void> _openWeChat() async {
    final ok = await PipiPlatform.openWeChatScan();
    if (!ok && mounted) {
      setState(() => _toast = '未自动唤起微信，请手动打开微信 → 扫一扫 → 右下角相册选图');
    }
  }

  Future<void> _submitClaim() async {
    setState(() {
      _submitting = true;
      _toast = '';
    });
    final err = await ref
        .read(pipiStateProvider.notifier)
        .claimPayment(_selectedPlanKey);
    if (!mounted) return;
    setState(() => _submitting = false);
    if (err != null) {
      setState(() => _toast = err);
    } else {
      widget.onClose();
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = pipiPaletteOf(context, ref);
    final state = ref.watch(pipiStateProvider);
    final plans = state.plans;
    final plan = plans.firstWhere(
      (item) => item.key == _selectedPlanKey,
      orElse: () => plans.first,
    );
    final username = state.user?.username ?? state.lastUsername;

    return PipiModalOverlay(
      palette: p,
      title: '微信扫码付款',
      onClose: widget.onClose,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              for (final (idx, item) in plans.indexed) ...[
                if (idx > 0) const SizedBox(width: 8),
                Expanded(
                  child: PipiButton(
                    label: '${item.name} ¥${item.priceYuan}',
                    palette: p,
                    compact: true,
                    style: item.key == plan.key
                        ? PipiButtonStyle.primary
                        : PipiButtonStyle.secondary,
                    onTap: () => setState(() => _selectedPlanKey = item.key),
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 12),
          PipiAlertBanner(
            text:
                '${plan.name}（${plan.quotaGb} GB / ${plan.durationDays} 天）· 应付 ¥${plan.priceYuan}',
            bg: p.accentSoft,
            fg: p.accent,
          ),
          const SizedBox(height: 14),
          Center(
            child: Container(
              width: 230,
              height: 230,
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFFFFFFF),
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: p.border),
              ),
              alignment: Alignment.center,
              child: _loadingQr
                  ? Text(
                      '正在加载收款码...',
                      style: TextStyle(
                        color: p.textMuted,
                        fontSize: 13,
                        decoration: TextDecoration.none,
                      ),
                    )
                  : _qrBytes != null
                  ? Image.memory(_qrBytes!, fit: BoxFit.contain)
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          '收款码加载失败',
                          style: TextStyle(
                            color: p.danger,
                            fontSize: 13,
                            decoration: TextDecoration.none,
                          ),
                        ),
                        const SizedBox(height: 8),
                        PipiButton(
                          label: '重试',
                          palette: p,
                          compact: true,
                          onTap: _loadQr,
                        ),
                      ],
                    ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            Platform.isAndroid
                ? '手机端请先点下方「保存收款码到相册」，再打开微信「扫一扫」→ 右下角相册选图。付款备注请填写账号「$username」。'
                : '请使用手机微信扫一扫上方收款码，建议在付款备注填写你的账号「$username」方便管理员核对。',
            textAlign: TextAlign.center,
            style: TextStyle(
              color: p.textMuted,
              fontSize: 13,
              height: 1.55,
              decoration: TextDecoration.none,
            ),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            alignment: WrapAlignment.center,
            children: [
              if (username.isNotEmpty)
                PipiButton(
                  label: '复制账号备注',
                  palette: p,
                  compact: true,
                  onTap: () => _copyUsername(username),
                ),
              if (Platform.isAndroid) ...[
                PipiButton(
                  label: '保存收款码到相册',
                  palette: p,
                  compact: true,
                  onTap: _saveToGallery,
                ),
                PipiButton(
                  label: '打开微信扫一扫',
                  palette: p,
                  compact: true,
                  onTap: _openWeChat,
                ),
              ],
            ],
          ),
          if (_toast.isNotEmpty) ...[
            const SizedBox(height: 10),
            PipiAlertBanner(
              text: _toast,
              bg: p.surfaceTint,
              fg: p.text,
            ),
          ],
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: PipiButton(
                  label: '暂不付款',
                  palette: p,
                  onTap: widget.onClose,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: PipiButton(
                  label: _submitting ? '提交中...' : '我已完成付款',
                  palette: p,
                  style: PipiButtonStyle.primary,
                  disabled: _submitting,
                  onTap: _submitClaim,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
