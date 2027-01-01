import 'package:flutter/material.dart';
import 'package:code_lock/app/data/services/ads/ad_service.dart';

/// Wraps a non-sensitive screen so that leaving it counts as a natural break.
///
/// Back buttons inside should call `Navigator.maybePop`, which takes the same
/// path as the system back gesture.
class NaturalBreakScope extends StatefulWidget {
  final String screenName;
  final Widget child;

  const NaturalBreakScope({
    Key? key,
    required this.screenName,
    required this.child,
  }) : super(key: key);

  @override
  State<NaturalBreakScope> createState() => _NaturalBreakScopeState();
}

class _NaturalBreakScopeState extends State<NaturalBreakScope> {
  bool _isLeaving = false;

  void _leave() {
    if (_isLeaving) return;
    _isLeaving = true;
    AdService.onNaturalBreak(
      screenName: widget.screenName,
      onProceed: () {
        _isLeaving = false;
        popIfCurrent();
      },
    );
  }

  /// Auto-lock can put the lock screen on top while an ad is open. Popping then
  /// would remove the lock, so only this screen itself is ever popped.
  @visibleForTesting
  void popIfCurrent() {
    if (!mounted) return;
    if (ModalRoute.of(context)?.isCurrent ?? false) {
      Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _leave();
      },
      child: widget.child,
    );
  }
}
