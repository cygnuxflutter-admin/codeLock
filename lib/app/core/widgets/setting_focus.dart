import 'package:code_lock/app/core/values/code_lock_color.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Scrolls to [child] once when a screen opens for it, and marks it for a
/// moment. It only points: nothing is pressed or changed.
class SettingFocus extends StatefulWidget {
  const SettingFocus({Key? key, required this.isTarget, required this.child})
      : super(key: key);

  final bool isTarget;
  final Widget child;

  /// Arguments that open a settings screen at the row with the key [row].
  static Map<String, String> on(String row) => {'focusSetting': row};

  /// The row the current screen was opened for. Read it in `initState`:
  /// later screens replace the arguments.
  static String? get requested {
    final arguments = Get.arguments;
    return arguments is Map ? arguments['focusSetting'] as String? : null;
  }

  @override
  State<SettingFocus> createState() => _SettingFocusState();
}

class _SettingFocusState extends State<SettingFocus>
    with SingleTickerProviderStateMixin {
  AnimationController? _mark;

  static final _strength = TweenSequence<double>([
    TweenSequenceItem(tween: Tween(begin: 0, end: 1), weight: 10),
    TweenSequenceItem(tween: Tween(begin: 1, end: 0.35), weight: 15),
    TweenSequenceItem(tween: Tween(begin: 0.35, end: 1), weight: 15),
    TweenSequenceItem(tween: ConstantTween(1), weight: 40),
    TweenSequenceItem(tween: Tween(begin: 1, end: 0), weight: 20),
  ]);

  @override
  void initState() {
    super.initState();
    if (!widget.isTarget) return;
    _mark = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 3200),
      animationBehavior: AnimationBehavior.preserve,
    );
    WidgetsBinding.instance.addPostFrameCallback((_) => _show());
  }

  Future<void> _show() async {
    if (!mounted) return;
    final isStill = MediaQuery.of(context).disableAnimations;
    await Scrollable.ensureVisible(
      context,
      alignment: 0.3,
      duration: isStill ? Duration.zero : const Duration(milliseconds: 450),
      curve: Curves.easeInOut,
    );
    if (mounted) _mark!.forward();
  }

  @override
  void dispose() {
    _mark?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final mark = _mark;
    if (mark == null) return widget.child;
    return AnimatedBuilder(
      animation: mark,
      child: widget.child,
      builder: (context, child) {
        final strength = _strength.evaluate(mark);
        final color = CodeLockColor.accentVibrant;
        return DecoratedBox(
          key: const Key('setting_focus_mark'),
          position: DecorationPosition.foreground,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.14 * strength),
            border: Border.all(
                color: color.withValues(alpha: strength), width: 2.5),
            borderRadius: BorderRadius.circular(14),
          ),
          child: child,
        );
      },
    );
  }
}

/// Tells the rows below which one the screen was opened for.
class SettingFocusScope extends InheritedWidget {
  const SettingFocusScope({Key? key, required this.row, required Widget child})
      : super(key: key, child: child);

  final String? row;

  static bool isFor(BuildContext context, Key? key) {
    final row =
        context.dependOnInheritedWidgetOfExactType<SettingFocusScope>()?.row;
    return row != null && key == Key(row);
  }

  @override
  bool updateShouldNotify(SettingFocusScope oldWidget) => row != oldWidget.row;
}
