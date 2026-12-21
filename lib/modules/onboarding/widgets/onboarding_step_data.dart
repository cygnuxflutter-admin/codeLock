import 'package:code_lock/custom/colors/code_lock_color.dart';
import 'package:flutter/material.dart';
import 'onboarding_pin_lock_visual.dart';
import 'onboarding_security_visual.dart';
import 'onboarding_tools_visual.dart';
import 'onboarding_workflow_visual.dart';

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
      badgeText: "ZERO-KNOWLEDGE SECURITY",
      badgeIcon: Icons.shield_rounded,
      badgeColorBuilder: () => CodeLockColor.accentVibrant,
      title: "Military-Grade\nAES-256 Vault",
      description:
          "Your passwords, secret codes, and private documents are fortified with end-to-end AES-256 encryption. Only you hold the key.",
      highlights: const [
        "Offline Encrypted",
        "Zero Tracking",
        "Auto-Lock Timer",
      ],
    ),
    OnboardingStepData(
      stepIndex: 1,
      screenName: 'onboarding_screen_2',
      visualBuilder: () => const OnboardingWorkflowVisual(),
      badgeText: "HOW IT WORKS • 3 STEPS",
      badgeIcon: Icons.touch_app_rounded,
      badgeColorBuilder: () => CodeLockColor.accentSecondary,
      title: "Pick Category, Save &\nStar Favorites",
      description:
          "Tap any of 12 ready-made categories, save entries with custom fields, and star key items for 1-tap Home shortcuts. Tap the tabs above to preview.",
      highlights: const [
        "12 Categories",
        "Custom Fields",
        "Star Shortcuts",
      ],
    ),
    OnboardingStepData(
      stepIndex: 2,
      screenName: 'onboarding_screen_3',
      visualBuilder: () => const OnboardingPinLockVisual(),
      badgeText: "PIN & PASSWORD LOCK",
      badgeIcon: Icons.pin_rounded,
      badgeColorBuilder: () => CodeLockColor.accentAmber,
      title: "Master Passcode &\nPassword Security",
      description:
          "Protect your vault with a fast 4-digit PIN or custom master password, plus auto-lock and screenshot blocking for total privacy.",
      highlights: const [
        "4-Digit Fast PIN",
        "Strong Password",
        "Screen Security",
      ],
    ),
    OnboardingStepData(
      stepIndex: 3,
      screenName: 'onboarding_screen_4',
      visualBuilder: () => const OnboardingToolsVisual(),
      badgeText: "TOOLS & SAFE BACKUP",
      badgeIcon: Icons.auto_awesome_rounded,
      badgeColorBuilder: () => CodeLockColor.accentBlue,
      title: "Generate, Audit &\nBack Up Safely",
      description:
          "Create strong random passwords, scan for weak or reused ones, and export encrypted backups to Google Drive or an offline .cdlk file.",
      highlights: const [
        "Password Generator",
        "Security Audit",
        "Drive & .cdlk",
      ],
    ),
  ];

  static OnboardingStepData forStep(int stepIndex) {
    final safeIndex = stepIndex.clamp(0, steps.length - 1);
    return steps[safeIndex];
  }
}
