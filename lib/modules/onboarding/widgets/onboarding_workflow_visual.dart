import 'dart:async';
import 'package:code_lock/custom/colors/code_lock_color.dart';
import 'package:flutter/material.dart';

/// Interactive animated preview showing new users the 3 core steps inside
/// CodeLock: 1) Pick a Category, 2) Save Fields, 3) Star for Quick Access.
class OnboardingWorkflowVisual extends StatefulWidget {
  const OnboardingWorkflowVisual({Key? key}) : super(key: key);

  @override
  State<OnboardingWorkflowVisual> createState() =>
      _OnboardingWorkflowVisualState();
}

class _OnboardingWorkflowVisualState extends State<OnboardingWorkflowVisual> {
  int _activeStep = 0;
  Timer? _autoCycleTimer;

  static const _stepLabels = [
    MapEntry("1. Pick", Icons.grid_view_rounded),
    MapEntry("2. Save", Icons.edit_note_rounded),
    MapEntry("3. Star", Icons.star_rounded),
  ];

  @override
  void initState() {
    super.initState();
    _autoCycleTimer = Timer.periodic(const Duration(milliseconds: 2600), (_) {
      if (!mounted) return;
      setState(() {
        _activeStep = (_activeStep + 1) % 3;
      });
    });
  }

  @override
  void dispose() {
    _autoCycleTimer?.cancel();
    super.dispose();
  }

  void _selectStep(int index) {
    _autoCycleTimer?.cancel();
    setState(() {
      _activeStep = index;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: SizedBox(
        width: 306,
        height: 276,
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Interactive step selector pills
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(_stepLabels.length, (index) {
                final selected = _activeStep == index;
                final item = _stepLabels[index];
                return Expanded(
                  child: GestureDetector(
                    onTap: () => _selectStep(index),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      margin: const EdgeInsets.symmetric(horizontal: 4),
                      padding: const EdgeInsets.symmetric(
                          horizontal: 6, vertical: 7),
                      decoration: BoxDecoration(
                        color: selected
                            ? CodeLockColor.accentVibrant
                            : CodeLockColor.glassBg,
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: selected
                              ? CodeLockColor.accentVibrant
                              : CodeLockColor.glassBorder,
                          width: 1.1,
                        ),
                        boxShadow: selected
                            ? [
                                BoxShadow(
                                  color: CodeLockColor.accentVibrant
                                      .withValues(alpha: 0.3),
                                  blurRadius: 8,
                                  offset: const Offset(0, 3),
                                ),
                              ]
                            : [],
                      ),
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              item.value,
                              size: 13,
                              color: selected
                                  ? Colors.white
                                  : CodeLockColor.infoText,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              item.key,
                              style: TextStyle(
                                fontSize: 11,
                                fontWeight: FontWeight.w700,
                                color: selected
                                    ? Colors.white
                                    : CodeLockColor.infoText,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                );
              }),
            ),
            const SizedBox(height: 12),

            // Simulated in-app mini preview card
            Container(
              width: 294,
              height: 210,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color: CodeLockColor.accentVibrant.withValues(alpha: 0.32),
                  width: 1.5,
                ),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF0F172A).withValues(alpha: 0.08),
                    blurRadius: 24,
                    offset: const Offset(0, 10),
                  ),
                ],
              ),
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 280),
                child: _buildPreviewContent(),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPreviewContent() {
    switch (_activeStep) {
      case 0:
        return Column(
          key: const ValueKey('step_0'),
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Flexible(
                  child: Text(
                    "CATEGORIES",
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.8,
                      color: CodeLockColor.gray,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                  decoration: BoxDecoration(
                    color: CodeLockColor.accentVibrant.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    "12 Folders",
                    style: TextStyle(
                      fontSize: 9.5,
                      fontWeight: FontWeight.w700,
                      color: CodeLockColor.accentGradientEnd,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Expanded(
              child: Row(
                children: [
                  Expanded(
                    child: _miniCategoryTile(
                      icon: Icons.account_balance_rounded,
                      label: "Bank Accounts",
                      color: CodeLockColor.accentVibrant,
                      isHighlighted: true,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _miniCategoryTile(
                      icon: Icons.language_rounded,
                      label: "Web Logins",
                      color: CodeLockColor.accentSecondary,
                      isHighlighted: false,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Expanded(
              child: Row(
                children: [
                  Expanded(
                    child: _miniCategoryTile(
                      icon: Icons.credit_card_rounded,
                      label: "Credit Cards",
                      color: CodeLockColor.accentAmber,
                      isHighlighted: false,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: _miniCategoryTile(
                      icon: Icons.add_circle_outline_rounded,
                      label: "+ Custom",
                      color: CodeLockColor.accentPurple,
                      isHighlighted: false,
                    ),
                  ),
                ],
              ),
            ),
          ],
        );

      case 1:
        return Column(
          key: const ValueKey('step_1'),
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Icon(Icons.lock_rounded,
                    size: 14, color: CodeLockColor.accentSecondary),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    "Add Record • Web Logins",
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                      color: CodeLockColor.white,
                    ),
                  ),
                ),
              ],
            ),
            _miniFieldBox(label: "Title", value: "Gmail Account", masked: false),
            _miniFieldBox(
                label: "Password", value: "••••••••••••", masked: true),
            Row(
              children: [
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                  decoration: BoxDecoration(
                    color:
                        CodeLockColor.accentSecondary.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.edit_outlined,
                          size: 11, color: CodeLockColor.accentSecondary),
                      const SizedBox(width: 4),
                      Text(
                        "+ Custom Field",
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.w700,
                          color: CodeLockColor.accentSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                  decoration: BoxDecoration(
                    color: CodeLockColor.accentVibrant,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Text(
                    "Save",
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
              ],
            ),
          ],
        );

      default:
        return Column(
          key: const ValueKey('step_2'),
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Icon(Icons.star_rounded,
                    size: 15, color: CodeLockColor.accentAmber),
                const SizedBox(width: 5),
                Expanded(
                  child: Text(
                    "STARRED SHORTCUTS",
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      letterSpacing: 0.8,
                      color: CodeLockColor.accentAmber,
                    ),
                  ),
                ),
              ],
            ),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(
                  color: CodeLockColor.accentAmber.withValues(alpha: 0.45),
                ),
              ),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(7),
                    decoration: BoxDecoration(
                      color: CodeLockColor.accentAmber.withValues(alpha: 0.16),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(Icons.vpn_key_rounded,
                        size: 16, color: CodeLockColor.accentAmber),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          "Gmail Account",
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w700,
                            color: CodeLockColor.white,
                          ),
                        ),
                        Text(
                          "Tap anytime for 1-tap view & copy",
                          style: TextStyle(
                            fontSize: 10.5,
                            color: CodeLockColor.gray,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Icon(Icons.star_rounded,
                      size: 20, color: CodeLockColor.accentAmber),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
              decoration: BoxDecoration(
                color: CodeLockColor.accentVibrant.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Icon(Icons.content_paste_go_rounded,
                      size: 14, color: CodeLockColor.accentGradientEnd),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      "Copied passwords auto-clear safely",
                      style: TextStyle(
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                        color: CodeLockColor.accentGradientEnd,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
    }
  }

  Widget _miniCategoryTile({
    required IconData icon,
    required String label,
    required Color color,
    required bool isHighlighted,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: isHighlighted
            ? color.withValues(alpha: 0.1)
            : const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isHighlighted ? color : const Color(0xFFE2E8F0),
          width: isHighlighted ? 1.4 : 1,
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(6),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(9),
            ),
            child: Icon(icon, size: 15, color: color),
          ),
          const SizedBox(width: 7),
          Expanded(
            child: Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 10.5,
                fontWeight: FontWeight.w700,
                color: CodeLockColor.white,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _miniFieldBox({
    required String label,
    required String value,
    required bool masked,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  label,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 9.5,
                    fontWeight: FontWeight.w700,
                    color: CodeLockColor.gray,
                  ),
                ),
                const SizedBox(height: 1),
                Text(
                  value,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    letterSpacing: masked ? 1.5 : 0,
                    color: CodeLockColor.white,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Icon(
            masked ? Icons.visibility_off_outlined : Icons.check_circle_rounded,
            size: 15,
            color: CodeLockColor.accentVibrant,
          ),
        ],
      ),
    );
  }
}
