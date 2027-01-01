import 'package:code_lock/app/core/values/code_lock_color.dart';
import 'package:code_lock/app/core/widgets/first_time_guide.dart';
import 'package:flutter/material.dart';

/// What the tour points at, in this order.
List<CoachStepData> homeTourSteps({
  required GlobalKey category,
  required GlobalKey add,
  required GlobalKey lock,
  required GlobalKey settings,
}) =>
    [
      CoachStepData(
        targetKey: category,
        title: "1. Tap Any Category to Save Info",
        description:
            "Choose Bank Accounts, Web Logins, Credit Cards, or any category to view and store entries inside.",
        icon: Icons.folder_open_rounded,
        accentColor: CodeLockColor.accentVibrant,
        targetBorderRadius: 22,
      ),
      CoachStepData(
        targetKey: add,
        title: "2. Quick Add Records or Folders",
        description:
            "Tap + anytime to quickly save a new record in any category, or create a brand-new custom category.",
        icon: Icons.add_circle_outline_rounded,
        accentColor: CodeLockColor.accentSecondary,
        targetBorderRadius: 14,
      ),
      CoachStepData(
        targetKey: lock,
        title: "3. Instant Vault Lock",
        description:
            "Tap the Lock button anytime to immediately lock your screen whenever you step away.",
        icon: Icons.lock_outline_rounded,
        accentColor: CodeLockColor.accentAmber,
        targetBorderRadius: 14,
      ),
      CoachStepData(
        targetKey: settings,
        title: "4. Password Tools & Safe Backup",
        description:
            "Open Settings to generate strong passwords, run a security audit, or back up your vault.",
        icon: Icons.settings_outlined,
        accentColor: CodeLockColor.accentPurple,
        targetBorderRadius: 14,
      ),
    ];
