import 'dart:ui';
import 'package:code_lock/app/core/values/code_lock_color.dart';
import 'package:code_lock/app/core/utils/password_strength_helper.dart';
import 'package:code_lock/app/data/services/security/clipboard_service.dart';
import 'package:code_lock/app/core/theme/theme_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

class PasswordGeneratorSheet extends StatefulWidget {
  final Function(String)? onSelectPassword;

  const PasswordGeneratorSheet({Key? key, this.onSelectPassword})
      : super(key: key);

  static Future<void> show(BuildContext context,
      {Function(String)? onSelectPassword}) {
    return showModalBottomSheet(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) =>
          PasswordGeneratorSheet(onSelectPassword: onSelectPassword),
    );
  }

  @override
  State<PasswordGeneratorSheet> createState() => _PasswordGeneratorSheetState();
}

class _PasswordGeneratorSheetState extends State<PasswordGeneratorSheet> {
  double _length = 16;
  bool _includeUppercase = true;
  bool _includeLowercase = true;
  bool _includeNumbers = true;
  bool _includeSymbols = true;
  String _generatedPassword = "";

  @override
  void initState() {
    super.initState();
    _regenerate();
  }

  void _regenerate() {
    HapticFeedback.selectionClick();
    setState(() {
      _generatedPassword = PasswordStrengthHelper.generatePassword(
        length: _length.round(),
        uppercase: _includeUppercase,
        lowercase: _includeLowercase,
        numbers: _includeNumbers,
        symbols: _includeSymbols,
      );
    });
  }

  Widget _buildToggleRow({
    required String title,
    required String example,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: CodeLockColor.glassBg,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: CodeLockColor.glassBorder, width: 1),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                    color: CodeLockColor.white,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  example,
                  style: TextStyle(
                    fontSize: 12,
                    color: CodeLockColor.white.withOpacity(0.4),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Switch.adaptive(
            value: value,
            activeColor: CodeLockColor.accentVibrant,
            onChanged: (newVal) {
              // Ensure at least one toggle remains active
              int activeCount = (_includeUppercase ? 1 : 0) +
                  (_includeLowercase ? 1 : 0) +
                  (_includeNumbers ? 1 : 0) +
                  (_includeSymbols ? 1 : 0);

              if (!newVal && activeCount <= 1) {
                return;
              }
              onChanged(newVal);
              _regenerate();
            },
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Sunset Amber is too light for white text.
    final onAccent = ThemeController.contrastRatio(
                Colors.white, CodeLockColor.accentGradientEnd) >=
            4.5
        ? Colors.white
        : const Color(0xFF0F172A);
    final strength = PasswordStrengthHelper.checkStrength(_generatedPassword);

    return BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
      child: Container(
        padding: EdgeInsets.only(
          left: 20,
          right: 20,
          top: 16,
          bottom: MediaQuery.of(context).viewInsets.bottom + 20,
        ),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              CodeLockColor.cardGradientStart.withOpacity(0.96),
              CodeLockColor.cardGradientEnd.withOpacity(0.98),
            ],
          ),
          borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
          border: Border.all(color: CodeLockColor.glassBorder, width: 1.5),
        ),
        child: SafeArea(
          top: false,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Drag Handle
                Center(
                  child: Container(
                    width: 44,
                    height: 4,
                    decoration: BoxDecoration(
                      color: CodeLockColor.white.withOpacity(0.25),
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                // Title Row
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Expanded(
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(8),
                            decoration: BoxDecoration(
                              color:
                                  CodeLockColor.accentVibrant.withOpacity(0.18),
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Icon(
                              Icons.vpn_key_rounded,
                              color: CodeLockColor.accentVibrant,
                              size: 20,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Flexible(
                            child: Text(
                              "Password Generator",
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                color: CodeLockColor.white,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      icon: Icon(Icons.close_rounded,
                          color: CodeLockColor.white.withOpacity(0.6)),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ],
                ),
                const SizedBox(height: 16),

                // Generated Password Display Card
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  decoration: BoxDecoration(
                    color: CodeLockColor.glassBg,
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: strength.color.withOpacity(0.4),
                      width: 1.4,
                    ),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Expanded(
                            child: SelectableText(
                              _generatedPassword,
                              style: TextStyle(
                                fontFamily: 'monospace',
                                fontSize: 18,
                                fontWeight: FontWeight.w700,
                                letterSpacing: 1.2,
                                color: CodeLockColor.white,
                              ),
                            ),
                          ),
                          IconButton(
                            icon: Icon(
                              Icons.refresh_rounded,
                              color: CodeLockColor.accentVibrant,
                              size: 24,
                            ),
                            onPressed: _regenerate,
                            tooltip: "Regenerate",
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),

                      // Strength Progress Bar
                      ClipRRect(
                        borderRadius: BorderRadius.circular(6),
                        child: LinearProgressIndicator(
                          value: strength.percent,
                          minHeight: 5,
                          backgroundColor: CodeLockColor.white.withOpacity(0.1),
                          valueColor:
                              AlwaysStoppedAnimation<Color>(strength.color),
                        ),
                      ),
                      const SizedBox(height: 6),
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Flexible(
                            child: Text(
                              "Strength: ${strength.label}",
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                color: strength.color,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Text(
                            "${_length.round()} chars",
                            style: TextStyle(
                              fontSize: 12,
                              color: CodeLockColor.white.withOpacity(0.5),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 18),

                // Length Slider Header
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      "Password length",
                      style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        color: CodeLockColor.accentVibrant,
                        letterSpacing: 1.1,
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 3),
                      decoration: BoxDecoration(
                        color: CodeLockColor.accentVibrant.withOpacity(0.14),
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        "${_length.round()}",
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: CodeLockColor.accentVibrant,
                        ),
                      ),
                    ),
                  ],
                ),
                SliderTheme(
                  data: SliderTheme.of(context).copyWith(
                    activeTrackColor: CodeLockColor.accentVibrant,
                    inactiveTrackColor: CodeLockColor.white.withOpacity(0.12),
                    thumbColor: Colors.white,
                    trackHeight: 4,
                  ),
                  child: Slider(
                    value: _length,
                    min: 6,
                    max: 32,
                    divisions: 26,
                    onChanged: (val) {
                      setState(() {
                        _length = val;
                      });
                      _regenerate();
                    },
                  ),
                ),
                const SizedBox(height: 6),

                // Character Options
                _buildToggleRow(
                  title: "Uppercase Letters",
                  example: "A, B, C, D...",
                  value: _includeUppercase,
                  onChanged: (val) => setState(() => _includeUppercase = val),
                ),
                _buildToggleRow(
                  title: "Lowercase Letters",
                  example: "a, b, c, d...",
                  value: _includeLowercase,
                  onChanged: (val) => setState(() => _includeLowercase = val),
                ),
                _buildToggleRow(
                  title: "Numbers",
                  example: "0, 1, 2, 3...",
                  value: _includeNumbers,
                  onChanged: (val) => setState(() => _includeNumbers = val),
                ),
                _buildToggleRow(
                  title: "Special Symbols",
                  example: "! @ # \$ % & *",
                  value: _includeSymbols,
                  onChanged: (val) => setState(() => _includeSymbols = val),
                ),
                const SizedBox(height: 18),

                // Action Buttons
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        style: OutlinedButton.styleFrom(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 14),
                          side: BorderSide(
                              color: CodeLockColor.glassBorder, width: 1.4),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                          backgroundColor: CodeLockColor.glassBg,
                        ),
                        icon: Icon(Icons.copy_rounded,
                            size: 18, color: CodeLockColor.white),
                        label: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            "Copy Password",
                            style: TextStyle(
                              color: CodeLockColor.white,
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ),
                        onPressed: () {
                          ClipboardService.instance.copyWithAutoClear(
                            context,
                            text: _generatedPassword,
                            label: "Password",
                          );
                        },
                      ),
                    ),
                    if (widget.onSelectPassword != null) ...[
                      const SizedBox(width: 12),
                      Expanded(
                        child: Container(
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              colors: [
                                CodeLockColor.accentGradientStart,
                                CodeLockColor.accentGradientEnd,
                              ],
                            ),
                            borderRadius: BorderRadius.circular(16),
                          ),
                          child: ElevatedButton.icon(
                            style: ElevatedButton.styleFrom(
                              padding: const EdgeInsets.symmetric(vertical: 14),
                              backgroundColor: Colors.transparent,
                              shadowColor: Colors.transparent,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(16),
                              ),
                            ),
                            icon: Icon(Icons.check_rounded,
                                size: 18, color: onAccent),
                            label: Text(
                              "Use This",
                              style: TextStyle(
                                color: onAccent,
                                fontSize: 15,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                            onPressed: () {
                              widget.onSelectPassword!(_generatedPassword);
                              Navigator.pop(context);
                            },
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
