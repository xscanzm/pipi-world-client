import 'dart:math' as math;

import 'package:fl_clash/providers/providers.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:prism_ui/prism_ui.dart' show ThemeMode;

import 'pipi_config.dart';

PipiPalette pipiPaletteOf(BuildContext context, WidgetRef ref) {
  final themeMode = ref.watch(
    themeSettingProvider.select((s) => s.themeMode),
  );
  final platformBrightness = MediaQuery.platformBrightnessOf(context);
  final isDark = switch (themeMode) {
    ThemeMode.dark => true,
    ThemeMode.light => false,
    ThemeMode.system => platformBrightness == Brightness.dark,
  };
  return isDark ? PipiPalette.dark : PipiPalette.light;
}

void togglePipiTheme(BuildContext context, WidgetRef ref) {
  final isDark = pipiPaletteOf(context, ref).isDark;
  ref
      .read(themeSettingProvider.notifier)
      .update(
        (s) => s.copyWith(themeMode: isDark ? ThemeMode.light : ThemeMode.dark),
      );
}

class PipiGlobeMark extends StatelessWidget {
  const PipiGlobeMark({super.key, this.size = 32, required this.color});

  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      size: Size.square(size),
      painter: _PipiGlobePainter(color),
    );
  }
}

class _PipiGlobePainter extends CustomPainter {
  _PipiGlobePainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final r = size.width * 0.36;

    final fillPaint = Paint()
      ..color = color.withValues(alpha: 0.14)
      ..style = PaintingStyle.fill;
    canvas.drawCircle(Offset(cx, cy), r, fillPaint);

    final stroke = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.3, size.width * 0.05)
      ..strokeCap = StrokeCap.round;

    final thinStroke = Paint()
      ..color = color.withValues(alpha: 0.65)
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.0, size.width * 0.036)
      ..strokeCap = StrokeCap.round;

    canvas.drawCircle(Offset(cx, cy), r, stroke);
    canvas.drawOval(
      Rect.fromCenter(center: Offset(cx, cy), width: r, height: r * 2),
      thinStroke,
    );
    canvas.drawLine(Offset(cx - r, cy), Offset(cx + r, cy), thinStroke);
    canvas.drawLine(Offset(cx, cy - r), Offset(cx, cy + r), thinStroke);

    final beacon = Offset(cx + r * 0.85, cy - r * 0.72);
    canvas.drawCircle(
      beacon,
      size.width * 0.11,
      Paint()..color = color.withValues(alpha: 0.28),
    );
    canvas.drawCircle(
      beacon,
      size.width * 0.06,
      Paint()..color = color,
    );
  }

  @override
  bool shouldRepaint(covariant _PipiGlobePainter oldDelegate) =>
      oldDelegate.color != color;
}

class PipiCard extends StatelessWidget {
  const PipiCard({
    super.key,
    required this.palette,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.highlighted = false,
  });

  final PipiPalette palette;
  final Widget child;
  final EdgeInsetsGeometry padding;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: highlighted ? palette.accent : palette.border,
          width: highlighted ? 1.5 : 1,
        ),
      ),
      child: child,
    );
  }
}

enum PipiButtonStyle { primary, secondary, ghost, danger }

class PipiButton extends StatefulWidget {
  const PipiButton({
    super.key,
    required this.label,
    required this.palette,
    required this.onTap,
    this.style = PipiButtonStyle.secondary,
    this.disabled = false,
    this.compact = false,
    this.expand = false,
  });

  final String label;
  final PipiPalette palette;
  final VoidCallback? onTap;
  final PipiButtonStyle style;
  final bool disabled;
  final bool compact;
  final bool expand;

  @override
  State<PipiButton> createState() => _PipiButtonState();
}

class _PipiButtonState extends State<PipiButton> {
  bool _hovered = false;
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    final enabled = !widget.disabled && widget.onTap != null;

    Color bg;
    Color fg;
    Color borderColor;
    switch (widget.style) {
      case PipiButtonStyle.primary:
        bg = p.accent;
        fg = p.accentInk;
        borderColor = p.accent;
      case PipiButtonStyle.danger:
        bg = p.dangerSoft;
        fg = p.danger;
        borderColor = p.danger.withValues(alpha: 0.35);
      case PipiButtonStyle.ghost:
        bg = _hovered ? p.surfaceTint : const Color(0x00000000);
        fg = p.textMuted;
        borderColor = const Color(0x00000000);
      case PipiButtonStyle.secondary:
        bg = _hovered ? p.surfaceTint : p.surface;
        fg = p.text;
        borderColor = p.border;
    }

    if (_pressed && enabled) {
      bg = bg.withValues(alpha: 0.85);
    }

    final child = AnimatedOpacity(
      duration: const Duration(milliseconds: 140),
      opacity: enabled ? 1.0 : 0.5,
      child: Container(
        width: widget.expand ? double.infinity : null,
        padding: widget.compact
            ? const EdgeInsets.symmetric(horizontal: 12, vertical: 7)
            : const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(10),
          border: Border.all(color: borderColor),
        ),
        alignment: Alignment.center,
        child: Text(
          widget.label,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: fg,
            fontSize: widget.compact ? 13 : 14.5,
            fontWeight: FontWeight.w600,
            decoration: TextDecoration.none,
          ),
        ),
      ),
    );

    return MouseRegion(
      cursor: enabled ? SystemMouseCursors.click : SystemMouseCursors.basic,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() {
        _hovered = false;
        _pressed = false;
      }),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: enabled ? (_) => setState(() => _pressed = true) : null,
        onTapUp: enabled ? (_) => setState(() => _pressed = false) : null,
        onTapCancel: enabled ? () => setState(() => _pressed = false) : null,
        onTap: enabled ? widget.onTap : null,
        child: child,
      ),
    );
  }
}

class PipiInputField extends StatefulWidget {
  const PipiInputField({
    super.key,
    required this.label,
    required this.controller,
    required this.palette,
    this.placeholder = '',
    this.obscureText = false,
    this.onSubmitted,
  });

  final String label;
  final TextEditingController controller;
  final PipiPalette palette;
  final String placeholder;
  final bool obscureText;
  final VoidCallback? onSubmitted;

  @override
  State<PipiInputField> createState() => _PipiInputFieldState();
}

class _PipiInputFieldState extends State<PipiInputField> {
  final FocusNode _focusNode = FocusNode();
  bool _focused = false;

  @override
  void initState() {
    super.initState();
    _focusNode.addListener(_handleFocus);
    widget.controller.addListener(_handleText);
  }

  void _handleFocus() {
    if (mounted) setState(() => _focused = _focusNode.hasFocus);
  }

  void _handleText() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _focusNode.removeListener(_handleFocus);
    widget.controller.removeListener(_handleText);
    _focusNode.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.palette;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.label,
          style: TextStyle(
            color: p.textMuted,
            fontSize: 13,
            fontWeight: FontWeight.w500,
            decoration: TextDecoration.none,
          ),
        ),
        const SizedBox(height: 6),
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: () => _focusNode.requestFocus(),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 11),
            decoration: BoxDecoration(
              color: p.bg,
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                color: _focused ? p.accent : p.border,
                width: _focused ? 1.5 : 1,
              ),
            ),
            child: Stack(
              alignment: Alignment.centerLeft,
              children: [
                if (widget.controller.text.isEmpty &&
                    widget.placeholder.isNotEmpty)
                  Text(
                    widget.placeholder,
                    style: TextStyle(
                      color: p.textMuted.withValues(alpha: 0.65),
                      fontSize: 14.5,
                      decoration: TextDecoration.none,
                    ),
                  ),
                EditableText(
                  controller: widget.controller,
                  focusNode: _focusNode,
                  obscureText: widget.obscureText,
                  maxLines: 1,
                  style: TextStyle(
                    color: p.text,
                    fontSize: 14.5,
                    decoration: TextDecoration.none,
                  ),
                  cursorColor: p.accent,
                  backgroundCursorColor: p.surfaceTint,
                  selectionColor: p.accentSoft,
                  onSubmitted: (_) => widget.onSubmitted?.call(),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class PipiAlertBanner extends StatelessWidget {
  const PipiAlertBanner({
    super.key,
    required this.text,
    required this.bg,
    required this.fg,
    this.action,
  });

  final String text;
  final Color bg;
  final Color fg;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                color: fg,
                fontSize: 13.5,
                height: 1.45,
                decoration: TextDecoration.none,
              ),
            ),
          ),
          if (action != null) ...[
            const SizedBox(width: 10),
            action!,
          ],
        ],
      ),
    );
  }
}

class PipiBadge extends StatelessWidget {
  const PipiBadge({
    super.key,
    required this.label,
    required this.bg,
    required this.fg,
  });

  final String label;
  final Color bg;
  final Color fg;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: fg,
          fontSize: 12.5,
          fontWeight: FontWeight.w600,
          decoration: TextDecoration.none,
        ),
      ),
    );
  }
}

class PipiModalOverlay extends StatelessWidget {
  const PipiModalOverlay({
    super.key,
    required this.palette,
    required this.title,
    required this.onClose,
    required this.child,
    this.maxWidth = 440,
  });

  final PipiPalette palette;
  final String title;
  final VoidCallback onClose;
  final Widget child;
  final double maxWidth;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Positioned.fill(
          child: GestureDetector(
            onTap: onClose,
            child: Container(color: const Color(0x880B1215)),
          ),
        ),
        Center(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxWidth: maxWidth,
                maxHeight: MediaQuery.sizeOf(context).height * 0.88,
              ),
              child: Container(
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: palette.surface,
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(color: palette.border),
                ),
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              title,
                              style: TextStyle(
                                color: palette.text,
                                fontSize: 17,
                                fontWeight: FontWeight.w700,
                                decoration: TextDecoration.none,
                              ),
                            ),
                          ),
                          PipiButton(
                            label: '关闭',
                            palette: palette,
                            compact: true,
                            onTap: onClose,
                          ),
                        ],
                      ),
                      const SizedBox(height: 16),
                      child,
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
