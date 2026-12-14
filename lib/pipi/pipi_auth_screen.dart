import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'pipi_config.dart';
import 'pipi_controller.dart';
import 'pipi_widgets.dart';

class PipiAuthScreen extends ConsumerStatefulWidget {
  const PipiAuthScreen({super.key});

  @override
  ConsumerState<PipiAuthScreen> createState() => _PipiAuthScreenState();
}

class _PipiAuthScreenState extends ConsumerState<PipiAuthScreen> {
  bool _isRegister = false;
  final _loginUserCtrl = TextEditingController();
  final _loginPwdCtrl = TextEditingController();
  final _regUserCtrl = TextEditingController();
  final _regDisplayCtrl = TextEditingController();
  final _regPwdCtrl = TextEditingController();
  final _regPwd2Ctrl = TextEditingController();
  String _localError = '';

  static final _usernameRe = RegExp(r'^[a-zA-Z0-9_-]{3,32}$');

  @override
  void initState() {
    super.initState();
    final saved = ref.read(pipiStateProvider).lastUsername;
    if (saved.isNotEmpty) {
      _loginUserCtrl.text = saved;
    }
  }

  @override
  void dispose() {
    _loginUserCtrl.dispose();
    _loginPwdCtrl.dispose();
    _regUserCtrl.dispose();
    _regDisplayCtrl.dispose();
    _regPwdCtrl.dispose();
    _regPwd2Ctrl.dispose();
    super.dispose();
  }

  Future<void> _submitLogin() async {
    final username = _loginUserCtrl.text.trim();
    final password = _loginPwdCtrl.text;
    if (username.isEmpty || password.isEmpty) {
      setState(() => _localError = '请输入账号和密码');
      return;
    }
    setState(() => _localError = '');
    final err = await ref
        .read(pipiStateProvider.notifier)
        .login(username: username, password: password);
    if (err != null && mounted) {
      setState(() => _localError = err);
    }
  }

  Future<void> _submitRegister() async {
    final username = _regUserCtrl.text.trim();
    final display = _regDisplayCtrl.text.trim();
    final pwd = _regPwdCtrl.text;
    final pwd2 = _regPwd2Ctrl.text;
    if (!_usernameRe.hasMatch(username)) {
      setState(() => _localError = '账号需为 3~32 位字母、数字、下划线或短横线');
      return;
    }
    if (pwd.length < 6) {
      setState(() => _localError = '密码长度至少为 6 位');
      return;
    }
    if (pwd != pwd2) {
      setState(() => _localError = '两次输入的密码不一致');
      return;
    }
    setState(() => _localError = '');
    final err = await ref
        .read(pipiStateProvider.notifier)
        .register(username: username, displayName: display, password: pwd);
    if (err != null && mounted) {
      setState(() => _localError = err);
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = pipiPaletteOf(context, ref);
    final state = ref.watch(pipiStateProvider);
    final errText = _localError.isNotEmpty ? _localError : state.errorMessage;
    final topPad = MediaQuery.paddingOf(context).top;

    return Container(
      color: p.bg,
      child: Column(
        children: [
          Padding(
            padding: EdgeInsets.fromLTRB(20, topPad + 14, 20, 10),
            child: Row(
              children: [
                PipiGlobeMark(size: 28, color: p.accent),
                const SizedBox(width: 10),
                Text(
                  PipiConfig.appDisplayName,
                  style: TextStyle(
                    color: p.text,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    decoration: TextDecoration.none,
                  ),
                ),
                const Spacer(),
                PipiButton(
                  label: p.isDark ? '浅色模式' : '深色模式',
                  palette: p,
                  style: PipiButtonStyle.ghost,
                  compact: true,
                  onTap: () => togglePipiTheme(context, ref),
                ),
              ],
            ),
          ),
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 420),
                  child: PipiCard(
                    palette: p,
                    padding: const EdgeInsets.all(26),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          PipiConfig.appDisplayName,
                          style: TextStyle(
                            color: p.text,
                            fontSize: 22,
                            fontWeight: FontWeight.w700,
                            decoration: TextDecoration.none,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          _isRegister
                              ? '30 秒创建专属账号，无需邀请码，开通后自动连接。'
                              : '登录你的专属账号，登录后自动拉取线路并连接。',
                          style: TextStyle(
                            color: p.textMuted,
                            fontSize: 13.5,
                            height: 1.5,
                            decoration: TextDecoration.none,
                          ),
                        ),
                        const SizedBox(height: 18),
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
                                child: _TabPill(
                                  label: '登录',
                                  active: !_isRegister,
                                  palette: p,
                                  onTap: () => setState(() {
                                    _isRegister = false;
                                    _localError = '';
                                  }),
                                ),
                              ),
                              Expanded(
                                child: _TabPill(
                                  label: '注册账号',
                                  active: _isRegister,
                                  palette: p,
                                  onTap: () => setState(() {
                                    _isRegister = true;
                                    _localError = '';
                                  }),
                                ),
                              ),
                            ],
                          ),
                        ),
                        if (errText.isNotEmpty) ...[
                          const SizedBox(height: 14),
                          PipiAlertBanner(
                            text: errText,
                            bg: p.dangerSoft,
                            fg: p.danger,
                          ),
                        ],
                        if (state.statusHint.isNotEmpty) ...[
                          const SizedBox(height: 14),
                          PipiAlertBanner(
                            text: state.statusHint,
                            bg: p.accentSoft,
                            fg: p.accent,
                          ),
                        ],
                        const SizedBox(height: 18),
                        if (!_isRegister) ...[
                          PipiInputField(
                            label: '账号',
                            controller: _loginUserCtrl,
                            palette: p,
                            placeholder: '请输入用户名',
                          ),
                          const SizedBox(height: 14),
                          PipiInputField(
                            label: '密码',
                            controller: _loginPwdCtrl,
                            palette: p,
                            placeholder: '请输入密码',
                            obscureText: true,
                            onSubmitted: _submitLogin,
                          ),
                          const SizedBox(height: 20),
                          PipiButton(
                            label: state.busy ? '登录中...' : '登录并连接',
                            palette: p,
                            style: PipiButtonStyle.primary,
                            expand: true,
                            disabled: state.busy,
                            onTap: _submitLogin,
                          ),
                        ] else ...[
                          PipiInputField(
                            label: '账号（3~32 位字母、数字、下划线或短横线）',
                            controller: _regUserCtrl,
                            palette: p,
                            placeholder: '例如 xiaoming',
                          ),
                          const SizedBox(height: 12),
                          PipiInputField(
                            label: '称呼（选填）',
                            controller: _regDisplayCtrl,
                            palette: p,
                            placeholder: '例如 小明',
                          ),
                          const SizedBox(height: 12),
                          PipiInputField(
                            label: '设置密码（至少 6 位）',
                            controller: _regPwdCtrl,
                            palette: p,
                            placeholder: '请输入密码',
                            obscureText: true,
                          ),
                          const SizedBox(height: 12),
                          PipiInputField(
                            label: '确认密码',
                            controller: _regPwd2Ctrl,
                            palette: p,
                            placeholder: '请再次输入密码',
                            obscureText: true,
                            onSubmitted: _submitRegister,
                          ),
                          const SizedBox(height: 20),
                          PipiButton(
                            label: state.busy ? '注册中...' : '立即注册',
                            palette: p,
                            style: PipiButtonStyle.primary,
                            expand: true,
                            disabled: state.busy,
                            onTap: _submitRegister,
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _TabPill extends StatelessWidget {
  const _TabPill({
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
          padding: const EdgeInsets.symmetric(vertical: 9),
          decoration: BoxDecoration(
            color: active ? palette.surface : const Color(0x00000000),
            borderRadius: BorderRadius.circular(7),
          ),
          alignment: Alignment.center,
          child: Text(
            label,
            style: TextStyle(
              color: active ? palette.text : palette.textMuted,
              fontSize: 13.5,
              fontWeight: FontWeight.w600,
              decoration: TextDecoration.none,
            ),
          ),
        ),
      ),
    );
  }
}
