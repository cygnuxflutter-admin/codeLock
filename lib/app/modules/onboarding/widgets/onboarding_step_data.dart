import 'package:code_lock/app/core/values/code_lock_color.dart';
import 'package:flutter/material.dart';
import 'package:code_lock/app/modules/onboarding/widgets/onboarding_security_visual.dart';

class OnboardingStepData {
  final int stepIndex;
  final String screenName;
  final Widget Function() visualBuilder;
  final String badgeText;
  final IconData badgeIcon;
  final Color Function() badgeColorBuilder;
  final String title;
  final String description;
  final List<String> highlights;

  const OnboardingStepData({
    required this.stepIndex,
    required this.screenName,
    required this.visualBuilder,
    required this.badgeText,
    required this.badgeIcon,
    required this.badgeColorBuilder,
    required this.title,
    required this.description,
    required this.highlights,
  });

  static final List<OnboardingStepData> steps = [
    OnboardingStepData(
      stepIndex: 0,
      screenName: 'onboarding_screen',
      visualBuilder: () => const OnboardingSecurityVisual(),
      badgeText: "Private by design",
      badgeIcon: Icons.shield_rounded,
      badgeColorBuilder: () => CodeLockColor.accentVibrant,
      title: "One vault for\nwhat matters",
      description:
          "Keep passwords, cards, codes and documents on your own device, behind a passcode only you know.",
      highlights: const [
        "Stored on device",
        "Encrypted passwords",
        "Auto-Lock Timer",
      ],
    ),
  ];

  static OnboardingStepData forStep(int stepIndex) {
    final safeIndex = stepIndex.clamp(0, steps.length - 1);
    return steps[safeIndex];
  }
}
