import 'dart:async';
import 'dart:math' as math;

import 'package:code_lock/app/routes/app_routes.dart';
import 'package:code_lock/app/core/values/code_lock_color.dart';
import 'package:code_lock/app/core/utils/detect_timer.dart';
import 'package:code_lock/app/modules/home/home_screen_controller.dart';
import 'package:code_lock/app/modules/passcode/master_password_screen.dart';
import 'package:code_lock/app/modules/assistant/assistant_agreement.dart';
import 'package:code_lock/app/data/services/storage/shared_pref.dart';
import 'package:code_lock/app/data/services/security/security_service.dart';
import 'package:code_lock/app/core/widgets/first_time_guide.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Knows which screens are open, so the button shows only where it may.
class AssistantButtonObserver extends NavigatorObserver {
  final List<Route<dynamic>> _routes = [];

  /// Goes up each time another screen, sheet or dialog comes to the top.
  final ValueNotifier<int> changes = ValueNotifier<int>(0);

  /// Screens that come before the lock is open or before Home, that ask for a
  /// passcode or that replace the whole vault.
  static final Set<String> _without = {
    AppRoutes.SplashScreen,
    AppRoutes.LoadingScreen,
    AppRoutes.PolicyScreen,
    AppRoutes.StartScreen,
    AppRoutes.PremiumScreen,
    AppRoutes.MasterPassword,
    AppRoutes.ChangeCodeLockScreen,
    AppRoutes.restoreScreen,
    ...AppRoutes.onboardingRoutes,
  };

  /// False over a dialog or sheet, and on screens the assistant has opened:
  /// there it is one step back.
  bool get isAllowedHere {
    if (_routes.isEmpty) return false;
    final top = _routes.last;
    return top is PageRoute &&
        !_without.contains(top.settings.name) &&
        !_routes.any(
            (route) => route.settings.name == AppRoutes.VaultAssistantScreen);
  }

  /// The screen the user is on, also when a dialog is open over it.
  String? get topScreen {
    for (final route in _routes.reversed) {
      if (route is PageRoute) return route.settings.name;
    }
    return null;
  }

  void _changed() {
    // Routes also change while widgets are being built.
    WidgetsBinding.instance.addPostFrameCallback((_) => changes.value++);
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  @override
  void didPush(Route route, Route? previousRoute) {
    _routes.add(route);
    _changed();
  }

  @override
  void didPop(Route route, Route? previousRoute) {
    _routes.remove(route);
    _changed();
  }

  @override
  void didRemove(Route route, Route? previousRoute) {
    _routes.remove(route);
    _changed();
  }

  @override
  void didReplace({Route? newRoute, Route? oldRoute}) {
    final place = oldRoute == null ? -1 : _routes.indexOf(oldRoute);
    if (place >= 0) _routes.removeAt(place);
    if (newRoute != null) {
      _routes.insert(place >= 0 ? place : _routes.length, newRoute);
    }
    _changed();
  }
}

/// Put on every ad. The assistant button never comes close to one, because a
/// tap meant for the button must never land on an ad.
mixin KeepsAssistantAway<T extends StatefulWidget> on State<T> {
  static final Set<KeepsAssistantAway> _all = {};

  ModalRoute<dynamic>? _route;

  @override
  void initState() {
    super.initState();
    _all.add(this);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _route = ModalRoute.of(context);
  }

  @override
  void dispose() {
    _all.remove(this);
    super.dispose();
  }

  /// Where ads are on the screen that is on top.
  static List<Rect> get _areas {
    final areas = <Rect>[];
    for (final ad in _all) {
      if (!ad.mounted || ad._route?.isCurrent == false) continue;
      final box = ad.context.findRenderObject();
      if (box is! RenderBox || !box.attached || !box.hasSize) continue;
      if (box.size.isEmpty) continue;
      areas.add(box.localToGlobal(Offset.zero) & box.size);
    }
    return areas;
  }
}

/// For screens that show something the assistant can change.
mixin RefreshesAfterAssistant<T extends StatefulWidget> on State<T> {
  @override
  void initState() {
    super.initState();
    AssistantButton.closed.addListener(onAssistantClosed);
  }

  @override
  void dispose() {
    AssistantButton.closed.removeListener(onAssistantClosed);
    super.dispose();
  }

  void onAssistantClosed() {
    if (mounted) setState(() {});
  }
}

/// Lays a small button that opens the Vault Assistant over the whole app. It
/// sits at the side, and the user can drag it up, down or to the other side.
class AssistantButton extends StatefulWidget {
  const AssistantButton({Key? key, required this.observer, required this.child})
      : super(key: key);

  final AssistantButtonObserver observer;
  final Widget child;

  /// Goes up when the user is back from the assistant.
  static final ValueNotifier<int> closed = ValueNotifier<int>(0);

  static const double size = 48;

  /// The smallest space between the button and an ad.
  static const double adGap = 40;

  @override
  State<AssistantButton> createState() => _AssistantButtonState();
}

class _AssistantButtonState extends State<AssistantButton>
    with SingleTickerProviderStateMixin {
  late final AnimationController _arrival;
  late final Listenable _reasons = Listenable.merge([
    widget.observer.changes,
    AssistantAgreement.changes,
    HomeCoachTourOverlay.isShowing,
  ]);

  Timer? _wait;
  Timer? _hideLabel;
  bool _isShown = false;
  bool _hasLabel = false;
  bool _wasLabelShown = false;
  bool _mustArrive = true;
  bool _isRight = !LocalData.isAssistantButtonLeft;

  /// Top edge as a part of the free height, as the user left it.
  double _place = LocalData.getAssistantButtonPlace;
  double _top = 0;
  Offset? _dragged;
  Rect? _edge;
  List<Rect> _ads = const [];

  @override
  void initState() {
    super.initState();
    _arrival = AnimationController(
        vsync: this, duration: const Duration(milliseconds: 1500));
    _reasons.addListener(_restart);
    WidgetsBinding.instance.addPostFrameCallback(_afterFrame);
    _restart();
  }

  @override
  void dispose() {
    _reasons.removeListener(_restart);
    _wait?.cancel();
    _hideLabel?.cancel();
    _arrival.dispose();
    super.dispose();
  }

  bool get _isAllowed =>
      LocalData.getIsLogin == true &&
      !LocalData.isAssistantTurnedOff &&
      !MasterPassword.isLockVisible &&
      !HomeCoachTourOverlay.isShowing.value &&
      widget.observer.isAllowedHere;

  /// Another screen: go away, and arrive again once it stands still.
  void _restart() {
    if (!mounted) return;
    _mustArrive = true;
    _hide();
    _waitThenShow();
  }

  void _hide() {
    if (!_isShown && !_hasLabel && _dragged == null) return;
    setState(() {
      _isShown = false;
      _hasLabel = false;
      _dragged = null;
    });
  }

  void _waitThenShow() {
    _wait?.cancel();
    _wait = Timer(const Duration(milliseconds: 400), _show);
  }

  double get _lowest => _limits.last;

  /// The highest and the lowest top edge.
  List<double> get _limits {
    final media = MediaQuery.of(context);
    final first = media.padding.top + 72;
    return [
      first,
      math.max(
          first,
          media.size.height -
              math.max(media.padding.bottom, media.viewPadding.bottom) -
              88 -
              AssistantButton.size),
    ];
  }

  bool _isNearAd(double top, bool isRight, List<Rect> ads) {
    final width = MediaQuery.of(context).size.width;
    final area = Rect.fromLTWH(isRight ? width - AssistantButton.size : 0, top,
            AssistantButton.size, AssistantButton.size)
        .inflate(AssistantButton.adGap);
    return ads.any(area.overlaps);
  }

  void _show() {
    if (!mounted || !_isAllowed) return;
    final wanted = _limits.first + (_lowest - _limits.first) * _place;
    double? top;
    for (double step = 0; step <= _lowest; step += 8) {
      for (final candidate in [wanted + step, wanted - step]) {
        if (candidate < _limits.first || candidate > _lowest) continue;
        if (_isNearAd(candidate, _isRight, _ads)) continue;
        top = candidate;
        break;
      }
      if (top != null) break;
    }
    // Ads take the whole side: no button.
    if (top == null) return;

    final isStill = MediaQuery.of(context).disableAnimations;
    setState(() {
      _top = top!;
      _isShown = true;
      _hasLabel = !_wasLabelShown && !isStill;
    });
    if (_hasLabel) {
      _wasLabelShown = true;
      _hideLabel?.cancel();
      _hideLabel = Timer(const Duration(milliseconds: 3200), () {
        if (mounted) setState(() => _hasLabel = false);
      });
    }
    if (isStill || !_mustArrive) {
      _arrival.value = 1;
    } else {
      _arrival.forward(from: 0);
    }
    _mustArrive = false;
  }

  /// Runs after each frame, so it sees every scroll and every ad that loads.
  void _afterFrame(Duration _) {
    if (!mounted) return;
    WidgetsBinding.instance.addPostFrameCallback(_afterFrame);
    _keepEdge();
    final ads = KeepsAssistantAway._areas;
    final hasMoved = !listEquals(ads, _ads);
    _ads = ads;
    if (!hasMoved) return;
    if (_isShown && _dragged == null && _isNearAd(_top, _isRight, ads)) {
      _hide();
    }
    if (!_isShown) _waitThenShow();
  }

  /// Pulling the button in from the side must move it, not go back.
  void _keepEdge() {
    if (_dragged != null) return;
    final media = MediaQuery.of(context);
    Rect? edge;
    if (_isShown && media.viewInsets.bottom == 0) {
      final scale = media.devicePixelRatio;
      edge = Rect.fromLTWH(
          _isRight ? (media.size.width - AssistantButton.size) * scale : 0,
          _top * scale,
          AssistantButton.size * scale,
          AssistantButton.size * scale);
    }
    if (edge == _edge) return;
    _edge = edge;
    SecurityService.keepBackGestureOff(edge);
  }

  Future<void> _open() async {
    // The button goes one frame after the lock comes: a tap in between must
    // not open the vault on top of it.
    if (!_isAllowed) return;
    detectOnTap();
    await Get.toNamed(AppRoutes.VaultAssistantScreen);
    if (Get.isRegistered<HomeScreenController>()) {
      Get.find<HomeScreenController>().refreshVaultInsights();
    }
    AssistantButton.closed.value++;
  }

  void _drag(DragUpdateDetails details) {
    final media = MediaQuery.of(context);
    final from = _dragged ??
        Offset(_isRight ? media.size.width - AssistantButton.size : 0, _top);
    final to = from + details.delta;
    setState(() {
      _hasLabel = false;
      _dragged = Offset(
        to.dx.clamp(0.0, media.size.width - AssistantButton.size),
        to.dy.clamp(_limits.first, _lowest),
      );
    });
  }

  void _drop(DragEndDetails _) {
    final place = _dragged;
    if (place == null) return;
    final width = MediaQuery.of(context).size.width;
    final height = _lowest - _limits.first;
    _isRight = place.dx + AssistantButton.size / 2 > width / 2;
    _place = height <= 0 ? 0 : (place.dy - _limits.first) / height;
    LocalData.setAssistantButton(isLeft: !_isRight, place: _place);
    _dragged = null;
    // Finds the free place nearest to where it was dropped.
    _show();
  }

  @override
  Widget build(BuildContext context) {
    final isTyping = MediaQuery.of(context).viewInsets.bottom > 0;
    final dragged = _dragged;
    return Stack(
      fit: StackFit.expand,
      children: [
        widget.child,
        if (_isShown && !isTyping)
          Positioned(
            top: dragged?.dy ?? _top,
            left: dragged?.dx ?? (_isRight ? null : 0),
            right: dragged == null && _isRight ? 0 : null,
            child: _buildButton(),
          ),
      ],
    );
  }

  Widget _buildButton() {
    final accent = CodeLockColor.accentGradientEnd;
    const round = Radius.circular(AssistantButton.size / 2);
    final shape = _dragged != null
        ? const BorderRadius.all(round)
        : _isRight
            ? const BorderRadius.horizontal(left: round)
            : const BorderRadius.horizontal(right: round);
    const icon =
        Icon(Icons.question_answer_rounded, size: 23, color: Colors.white);
    const label = Text(
      'Vault Assistant',
      style: TextStyle(
        fontSize: 14,
        fontWeight: FontWeight.w700,
        color: Colors.white,
        decoration: TextDecoration.none,
      ),
    );

    return AnimatedBuilder(
      animation: _arrival,
      builder: (context, child) {
        // In from the side, then two soft waves of light.
        final slide =
            Curves.easeOutBack.transform((_arrival.value / 0.3).clamp(0, 1));
        final wave = ((_arrival.value - 0.3) / 0.7).clamp(0.0, 1.0);
        final glow = wave == 0 || wave == 1
            ? 0.0
            : math.sin(wave * math.pi * 2).abs() * (1 - wave * 0.4);
        return Transform.translate(
          offset: Offset(
              (1 - slide) * AssistantButton.size * (_isRight ? 1 : -1), 0),
          child: DecoratedBox(
            decoration: BoxDecoration(
              borderRadius: shape,
              boxShadow: [
                const BoxShadow(
                    color: Color(0x40000000),
                    blurRadius: 8,
                    offset: Offset(0, 2)),
                if (glow > 0)
                  BoxShadow(
                    color: accent.withValues(alpha: 0.55 * glow),
                    blurRadius: 22 * glow,
                    spreadRadius: 9 * glow,
                  ),
              ],
            ),
            child: child,
          ),
        );
      },
      child: Semantics(
        // Without this the whole screen counts as the button for a screen
        // reader.
        container: true,
        button: true,
        label: 'Vault Assistant',
        excludeSemantics: true,
        onTap: _open,
        child: GestureDetector(
          key: const Key('assistant_button'),
          behavior: HitTestBehavior.opaque,
          onTap: _open,
          onPanUpdate: _drag,
          onPanEnd: _drop,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 220),
            height: AssistantButton.size,
            constraints: const BoxConstraints(minWidth: AssistantButton.size),
            decoration: BoxDecoration(
              borderRadius: shape,
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: [CodeLockColor.accentGradientStart, accent],
              ),
              border: Border.all(color: Colors.white, width: 1.5),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                if (_hasLabel) const SizedBox(width: 14),
                icon,
                if (_hasLabel) ...const [
                  SizedBox(width: 8),
                  label,
                  SizedBox(width: 14),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
