import 'package:code_lock/app/core/values/code_lock_color.dart';
import 'package:flutter/material.dart';

/// The one launch screen design. The native launch screen, the splash screen
/// and the loading step all place the mark at the same spot and size, so
/// opening the app reads as a single still image.
class BrandLaunchView extends StatelessWidget {
  const BrandLaunchView({Key? key, this.showProgress = false})
      : super(key: key);

  final bool showProgress;

  static const double markSize = 96;

  @override
  Widget build(BuildContext context) {
    final bool still = MediaQuery.of(context).disableAnimations;
    return ColoredBox(
      color: CodeLockColor.bgGradientStart,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Center(
            child: Image.asset(
              'assets/AppIcon/logo_transparent.png',
              width: markSize,
              height: markSize,
              semanticLabel: 'CodeLock',
            ),
          ),
          Align(
            alignment: Alignment.center,
            child: Padding(
              padding: const EdgeInsets.only(top: markSize + 110),
              child: TweenAnimationBuilder<double>(
                tween: Tween(begin: still ? 1 : 0, end: 1),
                duration: const Duration(milliseconds: 320),
                curve: Curves.easeOut,
                builder: (context, value, child) =>
                    Opacity(opacity: value, child: child),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'CodeLock',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.4,
                        color: CodeLockColor.white,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Your private vault',
                      style: TextStyle(
                        fontSize: 15,
                        color: CodeLockColor.infoText,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          if (showProgress)
            Align(
              alignment: Alignment.bottomCenter,
              child: SafeArea(
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 40),
                  child: SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.4,
                      color: CodeLockColor.accentVibrant,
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
