import 'package:code_lock/custom/colors/code_lock_color.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Zero-dependency interactive HSV + Hex color picker presented as a modal sheet.
class CodeLockColorPickerSheet extends StatefulWidget {
  final String title;
  final Color initialColor;
  final List<Color> quickSwatches;
  final ValueChanged<Color> onColorSelected;

  const CodeLockColorPickerSheet({
    super.key,
    required this.title,
    required this.initialColor,
    required this.onColorSelected,
    this.quickSwatches = const [
      Color(0xFF00D285),
      Color(0xFF4F46E5),
      Color(0xFF06B6D4),
      Color(0xFF8B5CF6),
      Color(0xFFFFB020),
      Color(0xFFFF4D4F),
      Color(0xFF3B82F6),
      Color(0xFF0F172A),
      Color(0xFFF8FAFC),
    ],
  });

  static Future<Color?> show(
    BuildContext context, {
    required String title,
    required Color initialColor,
    List<Color>? quickSwatches,
  }) {
    return showModalBottomSheet<Color>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => CodeLockColorPickerSheet(
        title: title,
        initialColor: initialColor,
        quickSwatches: quickSwatches ??
            const [
              Color(0xFF00D285),
              Color(0xFF4F46E5),
              Color(0xFF06B6D4),
              Color(0xFF8B5CF6),
              Color(0xFFFFB020),
              Color(0xFFFF4D4F),
              Color(0xFF3B82F6),
              Color(0xFF0F172A),
              Color(0xFFF8FAFC),
            ],
        onColorSelected: (color) => Navigator.of(ctx).pop(color),
      ),
    );
  }

  @override
  State<CodeLockColorPickerSheet> createState() =>
      _CodeLockColorPickerSheetState();
}

class _CodeLockColorPickerSheetState extends State<CodeLockColorPickerSheet> {
  late HSVColor _hsv;
  late TextEditingController _hexController;
  bool _hexError = false;

  @override
  void initState() {
    super.initState();
    _hsv = HSVColor.fromColor(widget.initialColor);
    _hexController = TextEditingController(
      text: _toHex(_hsv.toColor()),
    );
  }

  @override
  void dispose() {
    _hexController.dispose();
    super.dispose();
  }

  String _toHex(Color color) {
    final argb = color.toARGB32().toRadixString(16).padLeft(8, '0').toUpperCase();
    return argb.substring(2);
  }

  void _updateFromHsv(HSVColor next) {
    setState(() {
      _hsv = next;
      _hexError = false;
      _hexController.text = _toHex(next.toColor());
    });
  }

  void _onHexSubmitted(String value) {
    final cleaned = value.trim().replaceAll('#', '').toUpperCase();
    if (!RegExp(r'^[0-9A-F]{6}$').hasMatch(cleaned)) {
      setState(() => _hexError = true);
      return;
    }
    final parsed = Color(int.parse('FF$cleaned', radix: 16));
    setState(() {
      _hsv = HSVColor.fromColor(parsed);
      _hexError = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final Color current = _hsv.toColor();
    final Color onPreview =
        ThemeData.estimateBrightnessForColor(current) == Brightness.dark
            ? Colors.white
            : const Color(0xFF0F172A);

    return Padding(
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: Container(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 24),
        decoration: BoxDecoration(
          color: CodeLockColor.isDark ? const Color(0xFF131B2E) : Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          border: Border.all(color: CodeLockColor.glassBorder, width: 1.2),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 42,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 16),
                    decoration: BoxDecoration(
                      color: CodeLockColor.white.withValues(alpha: 0.2),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                Row(
                  children: [
                    Container(
                      width: 38,
                      height: 38,
                      decoration: BoxDecoration(
                        color: current,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: CodeLockColor.glassBorder,
                          width: 1.5,
                        ),
                      ),
                      child: Icon(Icons.colorize_rounded,
                          size: 18, color: onPreview),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.title,
                            style: TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.w700,
                              color: CodeLockColor.white,
                            ),
                          ),
                          Text(
                            '#${_toHex(current)}',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: CodeLockColor.infoText,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      onPressed: () => Navigator.of(context).pop(),
                      icon: Icon(
                        Icons.close_rounded,
                        color: CodeLockColor.white.withValues(alpha: 0.6),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // 2D Saturation & Value Spectrum Box
                _SaturationValueBoard(
                  hsv: _hsv,
                  onChanged: (s, v) {
                    _updateFromHsv(_hsv.withSaturation(s).withValue(v));
                  },
                ),
                const SizedBox(height: 16),

                // Hue Rainbow Bar
                _HueSliderBar(
                  hue: _hsv.hue,
                  onChanged: (hue) {
                    _updateFromHsv(_hsv.withHue(hue));
                  },
                ),
                const SizedBox(height: 18),

                // Hex Input + Live Swatch
                Row(
                  children: [
                    Expanded(
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 14),
                        decoration: BoxDecoration(
                          color: CodeLockColor.isDark
                              ? Colors.white.withValues(alpha: 0.05)
                              : const Color(0xFFF8FAFC),
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: _hexError
                                ? CodeLockColor.accentRose
                                : CodeLockColor.glassBorder,
                            width: 1.2,
                          ),
                        ),
                        child: TextField(
                          controller: _hexController,
                          maxLength: 6,
                          inputFormatters: [
                            FilteringTextInputFormatter.allow(
                                RegExp(r'[0-9a-fA-F]')),
                          ],
                          style: TextStyle(
                            color: CodeLockColor.white,
                            fontWeight: FontWeight.w700,
                            letterSpacing: 1.2,
                          ),
                          decoration: InputDecoration(
                            counterText: '',
                            prefixText: '# ',
                            prefixStyle: TextStyle(
                              color: CodeLockColor.infoText,
                              fontWeight: FontWeight.w700,
                            ),
                            hintText: '00D285',
                            hintStyle: TextStyle(color: CodeLockColor.hinttext),
                            border: InputBorder.none,
                          ),
                          onChanged: _onHexSubmitted,
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    SizedBox(
                      height: 48,
                      child: ElevatedButton(
                        onPressed: () {
                          HapticFeedback.selectionClick();
                          widget.onColorSelected(current);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: current,
                          foregroundColor: onPreview,
                          elevation: 0,
                          padding: const EdgeInsets.symmetric(horizontal: 20),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text(
                          'Apply',
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            fontSize: 15,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                if (_hexError) ...[
                  const SizedBox(height: 6),
                  Text(
                    'Enter a valid 6-digit hex color (e.g. 00D285)',
                    style: TextStyle(
                      color: CodeLockColor.accentRose,
                      fontSize: 12,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ],
                const SizedBox(height: 16),

                // Quick Swatches
                Text(
                  'Quick Swatches',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    color: CodeLockColor.infoText,
                  ),
                ),
                const SizedBox(height: 10),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: widget.quickSwatches.map((swatch) {
                    final selected =
                        swatch.toARGB32() == current.toARGB32();
                    final checkColor =
                        ThemeData.estimateBrightnessForColor(swatch) ==
                                Brightness.dark
                            ? Colors.white
                            : const Color(0xFF0F172A);
                    return GestureDetector(
                      onTap: () {
                        HapticFeedback.selectionClick();
                        _updateFromHsv(HSVColor.fromColor(swatch));
                      },
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: swatch,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: selected
                                ? CodeLockColor.white
                                : CodeLockColor.glassBorder,
                            width: selected ? 2.4 : 1.2,
                          ),
                        ),
                        child: selected
                            ? Icon(Icons.check_rounded,
                                size: 18, color: checkColor)
                            : null,
                      ),
                    );
                  }).toList(),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SaturationValueBoard extends StatelessWidget {
  final HSVColor hsv;
  final void Function(double saturation, double value) onChanged;

  const _SaturationValueBoard({
    required this.hsv,
    required this.onChanged,
  });

  void _handleGesture(Offset localPosition, Size size) {
    final s = (localPosition.dx / size.width).clamp(0.0, 1.0);
    final v = (1.0 - (localPosition.dy / size.height)).clamp(0.0, 1.0);
    onChanged(s, v);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = Size(constraints.maxWidth, 168);
        final thumbX = hsv.saturation * size.width;
        final thumbY = (1.0 - hsv.value) * size.height;

        return GestureDetector(
          onPanDown: (details) => _handleGesture(details.localPosition, size),
          onPanUpdate: (details) => _handleGesture(details.localPosition, size),
          child: SizedBox(
            width: size.width,
            height: size.height,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(18),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: CustomPaint(
                      painter: _SaturationValuePainter(hue: hsv.hue),
                    ),
                  ),
                  Positioned(
                    left: (thumbX - 11).clamp(0.0, size.width - 22),
                    top: (thumbY - 11).clamp(0.0, size.height - 22),
                    child: Container(
                      width: 22,
                      height: 22,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: hsv.toColor(),
                        border: Border.all(color: Colors.white, width: 3),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.35),
                            blurRadius: 6,
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _SaturationValuePainter extends CustomPainter {
  final double hue;

  _SaturationValuePainter({required this.hue});

  @override
  void paint(Canvas canvas, Size size) {
    final rect = Offset.zero & size;
    final pureHue = HSVColor.fromAHSV(1.0, hue, 1.0, 1.0).toColor();

    final satPaint = Paint()
      ..shader = LinearGradient(
        colors: [Colors.white, pureHue],
      ).createShader(rect);
    canvas.drawRect(rect, satPaint);

    final valPaint = Paint()
      ..shader = const LinearGradient(
        begin: Alignment.topCenter,
        end: Alignment.bottomCenter,
        colors: [Colors.transparent, Colors.black],
      ).createShader(rect);
    canvas.drawRect(rect, valPaint);
  }

  @override
  bool shouldRepaint(covariant _SaturationValuePainter oldDelegate) =>
      oldDelegate.hue != hue;
}

class _HueSliderBar extends StatelessWidget {
  final double hue;
  final ValueChanged<double> onChanged;

  const _HueSliderBar({
    required this.hue,
    required this.onChanged,
  });

  void _handleGesture(Offset localPosition, double width) {
    final ratio = (localPosition.dx / width).clamp(0.0, 1.0);
    onChanged(ratio * 360.0);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final thumbX = (hue / 360.0) * width;

        return GestureDetector(
          onPanDown: (details) => _handleGesture(details.localPosition, width),
          onPanUpdate: (details) =>
              _handleGesture(details.localPosition, width),
          child: SizedBox(
            width: width,
            height: 28,
            child: Stack(
              alignment: Alignment.centerLeft,
              children: [
                Container(
                  height: 16,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    gradient: const LinearGradient(
                      colors: [
                        Color(0xFFFF0000),
                        Color(0xFFFFFF00),
                        Color(0xFF00FF00),
                        Color(0xFF00FFFF),
                        Color(0xFF0000FF),
                        Color(0xFFFF00FF),
                        Color(0xFFFF0000),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  left: (thumbX - 13).clamp(0.0, width - 26),
                  child: Container(
                    width: 26,
                    height: 26,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: HSVColor.fromAHSV(1.0, hue, 1.0, 1.0).toColor(),
                      border: Border.all(color: Colors.white, width: 3),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.3),
                          blurRadius: 6,
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}
