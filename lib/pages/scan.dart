import 'package:fl_clash/ui/ui.dart';
import 'package:flutter/widgets.dart';

class ScanPage extends StatelessWidget {
  const ScanPage({super.key});

  @override
  Widget build(BuildContext context) {
    final colorScheme = context.colorScheme;
    return Surface(
      color: colorScheme.surface,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '当前版本已精简扫码组件，请直接登录皮皮看世界账号自动同步线路，或返回手动粘贴订阅链接。',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: colorScheme.onSurface,
                  fontSize: 15,
                  height: 1.6,
                  decoration: TextDecoration.none,
                ),
              ),
              const SizedBox(height: 16),
              TonalButton(
                label: '返回',
                onPressed: () => Navigator.of(context).pop<String>(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
