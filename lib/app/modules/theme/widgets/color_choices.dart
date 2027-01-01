import 'package:code_lock/app/core/values/code_lock_color.dart';
import 'package:code_lock/app/core/utils/detect_timer.dart';
import 'package:code_lock/app/core/theme/theme_controller.dart';
import 'package:code_lock/app/modules/theme/widgets/code_lock_color_picker_sheet.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:code_lock/app/modules/theme/pro_themes.dart';

/// Opens the color picker, after the video when the Pro colors are locked.
void pickThemeColor(
  BuildContext context, {
  required String title,
  required Color initialColor,
  required List<ThemeColorPreset> presets,
  required Future<void> Function(Color) onPick,
}) {
  ProThemes.use(context, isLocked: ProThemes.isPickerLocked, action: () async {
    detectOnTap();
    final picked = await CodeLockColorPickerSheet.show(
      context,
      title: title,
      initialColor: initialColor,
      quickSwatches: presets.map((preset) => preset.color).toList(),
    );
    if (picked != null) await onPick(picked);
  });
}

/// A row with "Auto", the ready colors and the picker.
class ColorChoices extends StatelessWidget {
  const ColorChoices({
    Key? key,
    required this.accent,
    required this.chosen,
    required this.presets,
    required this.isPresetLocked,
    required this.pickerTitle,
    required this.pickerStart,
    required this.onChange,
  }) : super(key: key);

  final Color accent;

  /// Null while the color follows the theme.
  final Color? chosen;
  final List<ThemeColorPreset> presets;
  final bool Function(int index) isPresetLocked;
  final String pickerTitle;

  /// Where the picker starts when nothing is chosen.
  final Color pickerStart;
  final Future<void> Function(Color?) onChange;

  bool _isChosen(ThemeColorPreset preset) =>
      chosen?.toARGB32() == preset.color.toARGB32();

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: Row(
        children: [
          _ColorChip(
            label: 'Auto',
            color: null,
            selected: chosen == null,
            accent: accent,
            onTap: () => onChange(null),
          ),
          for (int i = 0; i < presets.length; i++) _preset(context, i),
          _PickerChip(
            accent: accent,
            locked: ProThemes.isPickerLocked,
            selected: chosen != null && !presets.any(_isChosen),
            onTap: () => pickThemeColor(
              context,
              title: pickerTitle,
              initialColor: chosen ?? pickerStart,
              presets: presets,
              onPick: onChange,
            ),
          ),
        ],
      ),
    );
  }

  Widget _preset(BuildContext context, int index) {
    final preset = presets[index];
    final isLocked = ProThemes.isGated && isPresetLocked(index);
    return _ColorChip(
      label: preset.name,
      color: preset.color,
      locked: isLocked,
      selected: _isChosen(preset),
      accent: accent,
      onTap: () => ProThemes.use(context,
          isLocked: isLocked, action: () => onChange(preset.color)),
    );
  }
}

/// One color, or "Auto" when there is none.
class _ColorChip extends StatelessWidget {
  const _ColorChip({
    Key? key,
    required this.label,
    required this.color,
    required this.selected,
    required this.accent,
    required this.onTap,
    this.locked = false,
  }) : super(key: key);

  final String label;
  final Color? color;
  final bool selected;
  final Color accent;
  final VoidCallback onTap;
  final bool locked;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: GestureDetector(
        onTap: () {
          detectOnTap();
          HapticFeedback.selectionClick();
          onTap();
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
          decoration: BoxDecoration(
            color: selected
                ? accent.withValues(alpha: 0.14)
                : (CodeLockColor.isDark
                    ? Colors.white.withValues(alpha: 0.04)
                    : const Color(0xFFF8FAFC)),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? accent : CodeLockColor.glassBorder,
              width: selected ? 1.5 : 1.1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (color != null)
                Container(
                  width: 15,
                  height: 15,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: CodeLockColor.glassBorder,
                      width: 1,
                    ),
                  ),
                )
              else
                Icon(Icons.auto_awesome_rounded, size: 15, color: accent),
              const SizedBox(width: 7),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                  color: CodeLockColor.white,
                ),
              ),
              if (locked) ...[
                const SizedBox(width: 5),
                Icon(
                  Icons.lock_rounded,
                  size: 12,
                  color: CodeLockColor.infoText,
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Opens the picker for a color of one's own.
class _PickerChip extends StatelessWidget {
  const _PickerChip({
    Key? key,
    required this.accent,
    required this.selected,
    required this.onTap,
    this.locked = false,
  }) : super(key: key);

  final Color accent;
  final bool selected;
  final VoidCallback onTap;
  final bool locked;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
        decoration: BoxDecoration(
          color: selected
              ? accent.withValues(alpha: 0.14)
              : (CodeLockColor.isDark
                  ? Colors.white.withValues(alpha: 0.04)
                  : const Color(0xFFF8FAFC)),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
            color: selected ? accent : CodeLockColor.glassBorder,
            width: selected ? 1.5 : 1.1,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.colorize_rounded, size: 15, color: accent),
            const SizedBox(width: 6),
            Text(
              'Custom',
              style: TextStyle(
                fontSize: 12,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                color: CodeLockColor.white,
              ),
            ),
            if (locked) ...[
              const SizedBox(width: 5),
              Icon(
                Icons.lock_rounded,
                size: 12,
                color: CodeLockColor.infoText,
              ),
            ],
          ],
        ),
      ),
    );
  }
}
