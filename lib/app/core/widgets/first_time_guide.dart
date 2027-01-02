import 'dart:math' as math;
import 'package:code_lock/app/core/values/code_lock_color.dart';
import 'package:code_lock/app/data/models/get_catmain.dart';
import 'package:code_lock/app/modules/home/home_screen_controller.dart';
import 'package:code_lock/app/data/services/vault/vault_insights_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Descriptor for a single step in the interactive Home spotlight walkthrough.
class CoachStepData {
  final GlobalKey? targetKey;
  final String title;
  final String description;
  final IconData icon;
  final Color accentColor;
  final double targetBorderRadius;
  final EdgeInsets targetPadding;

  const CoachStepData({
    this.targetKey,
    required this.title,
    required this.description,
    required this.icon,
    required this.accentColor,
    this.targetBorderRadius = 18,
    this.targetPadding = const EdgeInsets.all(6),
  });
}

/// Interactive spotlight coach-mark overlay that highlights live widgets on
/// [HomeScreen] and walks first-time users through core actions step-by-step.
class HomeCoachTourOverlay {
  static final ValueNotifier<bool> isShowing = ValueNotifier<bool>(false);

  static OverlayEntry? show(
    BuildContext context, {
    required List<CoachStepData> steps,
    VoidCallback? onComplete,
  }) {
    if (steps.isEmpty) {
      onComplete?.call();
      return null;
    }

    final overlayState = Overlay.maybeOf(context, rootOverlay: true);
    if (overlayState == null) {
      onComplete?.call();
      return null;
    }

    late OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => _CoachTourOverlayView(
        steps: steps,
        onCovered: () {
          if (entry.mounted) {
            entry.remove();
          }
        },
        onFinish: () {
          if (entry.mounted) {
            entry.remove();
          }
          onComplete?.call();
        },
      ),
    );

    overlayState.insert(entry);
    return entry;
  }
}

class _CoachTourOverlayView extends StatefulWidget {
  final List<CoachStepData> steps;
  final VoidCallback onFinish;

  /// Called when another screen, such as the lock screen, covers the page.
  final VoidCallback onCovered;

  const _CoachTourOverlayView({
    required this.steps,
    required this.onCovered,
    required this.onFinish,
  });

  @override
  State<_CoachTourOverlayView> createState() => _CoachTourOverlayViewState();
}

class _CoachTourOverlayViewState extends State<_CoachTourOverlayView>
    with SingleTickerProviderStateMixin {
  int _currentIndex = 0;
  late final AnimationController _pulseController;
  Offset? _lastTargetPosition;
  bool _targetMoved = false;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1400),
    )
      ..addListener(_followTarget)
      ..repeat(reverse: true);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) HomeCoachTourOverlay.isShowing.value = true;
      _ensureCurrentTargetVisible();
    });
  }

  /// The page can move under the guide, for example when an ad space closes, so
  /// the highlight follows its target and scrolls it back once it settles.
  void _followTarget() {
    final targetContext = widget.steps[_currentIndex].targetKey?.currentContext;
    if (targetContext == null) return;
    if (ModalRoute.of(targetContext)?.isCurrent == false) {
      _pulseController.stop();
      widget.onCovered();
      return;
    }
    final ro = targetContext.findRenderObject();
    if (ro is! RenderBox || !ro.hasSize || !ro.attached) return;
    final position = ro.localToGlobal(Offset.zero);
    if (_lastTargetPosition != null && position != _lastTargetPosition) {
      _targetMoved = true;
      setState(() {});
    } else if (_targetMoved) {
      _targetMoved = false;
      _ensureCurrentTargetVisible();
    }
    _lastTargetPosition = position;
  }

  void _ensureCurrentTargetVisible() {
    if (!mounted) return;
    final targetContext = widget.steps[_currentIndex].targetKey?.currentContext;
    if (targetContext == null) return;
    final ro = targetContext.findRenderObject();
    if (ro is! RenderBox || !ro.hasSize || !ro.attached) return;
    final screenHeight = MediaQuery.of(context).size.height;
    final dy = ro.localToGlobal(Offset.zero).dy;
    if (dy < 60 || dy + ro.size.height > screenHeight - 80) {
      Scrollable.ensureVisible(
        targetContext,
        duration: const Duration(milliseconds: 240),
        curve: Curves.easeOutCubic,
        alignment: 0.25,
      ).then((_) {
        if (mounted) setState(() {});
      });
    }
  }

  @override
  void dispose() {
    _pulseController.dispose();
    WidgetsBinding.instance.addPostFrameCallback(
        (_) => HomeCoachTourOverlay.isShowing.value = false);
    super.dispose();
  }

  Rect? _resolveTargetRect(CoachStepData step, Size screenSize) {
    final targetContext = step.targetKey?.currentContext;
    if (targetContext == null) return null;
    final renderObject = targetContext.findRenderObject();
    if (renderObject is! RenderBox ||
        !renderObject.hasSize ||
        !renderObject.attached) {
      return null;
    }

    final topLeft = renderObject.localToGlobal(Offset.zero);
    final rawRect = topLeft & renderObject.size;
    final padded = Rect.fromLTRB(
      math.max(4.0, rawRect.left - step.targetPadding.left),
      math.max(4.0, rawRect.top - step.targetPadding.top),
      math.min(
          screenSize.width - 4.0, rawRect.right + step.targetPadding.right),
      math.min(
          screenSize.height - 4.0, rawRect.bottom + step.targetPadding.bottom),
    );
    if (padded.width <= 0 || padded.height <= 0) return null;
    return padded;
  }

  void _nextStep() {
    HapticFeedback.selectionClick();
    if (_currentIndex < widget.steps.length - 1) {
      setState(() => _currentIndex++);
      WidgetsBinding.instance
          .addPostFrameCallback((_) => _ensureCurrentTargetVisible());
    } else {
      widget.onFinish();
    }
  }

  void _prevStep() {
    HapticFeedback.selectionClick();
    if (_currentIndex > 0) {
      setState(() => _currentIndex--);
      WidgetsBinding.instance
          .addPostFrameCallback((_) => _ensureCurrentTargetVisible());
    }
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final screenSize = media.size;
    final safePadding = media.padding;
    final step = widget.steps[_currentIndex];
    final targetRect = _resolveTargetRect(step, screenSize);
    final isLast = _currentIndex == widget.steps.length - 1;

    // Position the instruction card in the half opposite the spotlight target.
    const double cardHorizontalMargin = 20;
    const double estimatedCardHeight = 250;
    double cardTop;
    if (targetRect == null) {
      cardTop = (screenSize.height - estimatedCardHeight) / 2;
    } else if (targetRect.center.dy < screenSize.height * 0.48) {
      cardTop = math.min(
        targetRect.bottom + 18,
        screenSize.height - safePadding.bottom - estimatedCardHeight - 16,
      );
    } else {
      cardTop = math.max(
        safePadding.top + 16,
        targetRect.top - estimatedCardHeight - 18,
      );
    }

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) return;
        if (_currentIndex > 0) {
          _prevStep();
        } else {
          widget.onFinish();
        }
      },
      child: Material(
        color: Colors.transparent,
        child: Stack(
          children: [
            // Dim scrim with rounded spotlight hole
            Positioned.fill(
              child: GestureDetector(
                behavior: HitTestBehavior.opaque,
                onTap: () {},
                child: AnimatedBuilder(
                  animation: _pulseController,
                  builder: (context, _) {
                    return CustomPaint(
                      painter: _SpotlightScrimPainter(
                        targetRect: targetRect,
                        borderRadius: step.targetBorderRadius,
                        accentColor: step.accentColor,
                        pulseValue: _pulseController.value,
                      ),
                    );
                  },
                ),
              ),
            ),

            // Floating Coach Card
            Positioned(
              left: cardHorizontalMargin,
              right: cardHorizontalMargin,
              top: cardTop,
              child: AnimatedSwitcher(
                duration: const Duration(milliseconds: 220),
                child: Container(
                  key: ValueKey<int>(_currentIndex),
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: step.accentColor.withValues(alpha: 0.35),
                      width: 1.5,
                    ),
                  ),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Header: Step badge + Skip
                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                                horizontal: 10, vertical: 5),
                            decoration: BoxDecoration(
                              color: step.accentColor.withValues(alpha: 0.12),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: step.accentColor.withValues(alpha: 0.3),
                                width: 1,
                              ),
                            ),
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Icon(step.icon,
                                    size: 14, color: step.accentColor),
                                const SizedBox(width: 6),
                                Text(
                                  "STEP ${_currentIndex + 1} OF ${widget.steps.length}",
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w800,
                                    letterSpacing: 0.8,
                                    color: step.accentColor,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          TextButton(
                            onPressed: widget.onFinish,
                            style: TextButton.styleFrom(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 10, vertical: 4),
                              minimumSize: Size.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                            child: Text(
                              "Skip",
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w600,
                                color: CodeLockColor.gray,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      Text(
                        step.title,
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                          color: CodeLockColor.white,
                          height: 1.25,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        step.description,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                          color: CodeLockColor.infoText,
                          height: 1.45,
                        ),
                      ),
                      const SizedBox(height: 18),

                      // Progress dots + Navigation buttons
                      Row(
                        children: [
                          Row(
                            children: List.generate(widget.steps.length, (i) {
                              final active = i == _currentIndex;
                              return AnimatedContainer(
                                duration: const Duration(milliseconds: 220),
                                margin: const EdgeInsets.only(right: 5),
                                width: active ? 20 : 7,
                                height: 7,
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(6),
                                  color: active
                                      ? step.accentColor
                                      : const Color(0xFFCBD5E1),
                                ),
                              );
                            }),
                          ),
                          const Spacer(),
                          if (_currentIndex > 0) ...[
                            TextButton(
                              onPressed: _prevStep,
                              style: TextButton.styleFrom(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 12, vertical: 10),
                              ),
                              child: Text(
                                "Back",
                                style: TextStyle(
                                  color: CodeLockColor.gray,
                                  fontWeight: FontWeight.w700,
                                  fontSize: 14,
                                ),
                              ),
                            ),
                            const SizedBox(width: 6),
                          ],
                          ElevatedButton.icon(
                            onPressed: _nextStep,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: step.accentColor,
                              foregroundColor: Colors.white,
                              elevation: 0,
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 16, vertical: 11),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            icon: Icon(
                              isLast
                                  ? Icons.check_rounded
                                  : Icons.arrow_forward_rounded,
                              size: 18,
                            ),
                            label: Text(
                              isLast ? "Got It!" : "Next",
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SpotlightScrimPainter extends CustomPainter {
  final Rect? targetRect;
  final double borderRadius;
  final Color accentColor;
  final double pulseValue;

  _SpotlightScrimPainter({
    required this.targetRect,
    required this.borderRadius,
    required this.accentColor,
    required this.pulseValue,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final fullPath = Path()
      ..addRect(Rect.fromLTWH(0, 0, size.width, size.height));
    final scrimPaint = Paint()
      ..color = const Color(0xFF0F172A).withValues(alpha: 0.72);

    if (targetRect == null) {
      canvas.drawPath(fullPath, scrimPaint);
      return;
    }

    final holeRRect =
        RRect.fromRectAndRadius(targetRect!, Radius.circular(borderRadius));
    final holePath = Path()..addRRect(holeRRect);
    final maskedPath =
        Path.combine(PathOperation.difference, fullPath, holePath);
    canvas.drawPath(maskedPath, scrimPaint);

    // Subtle glowing ring around highlighted widget
    final ringExpand = 2.0 + (pulseValue * 4.0);
    final ringRRect = RRect.fromRectAndRadius(
      targetRect!.inflate(ringExpand),
      Radius.circular(borderRadius + ringExpand),
    );
    final ringPaint = Paint()
      ..color = accentColor.withValues(alpha: 0.45 + (0.4 * (1 - pulseValue)))
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.4;
    canvas.drawRRect(ringRRect, ringPaint);
  }

  @override
  bool shouldRepaint(covariant _SpotlightScrimPainter oldDelegate) {
    return oldDelegate.targetRect != targetRect ||
        oldDelegate.pulseValue != pulseValue ||
        oldDelegate.accentColor != accentColor;
  }
}

/// Actionable quick-start card displayed on [HomeScreen] for new users with 0 saved
/// records so they immediately know what to do and can start with one tap.
class QuickStartGuideCard extends StatelessWidget {
  final List<CatMainModel> categories;
  final VoidCallback onDismiss;
  final VoidCallback onStartTour;
  final ValueChanged<CatMainModel> onQuickAddCategory;
  final VoidCallback onCreateCategory;

  const QuickStartGuideCard({
    Key? key,
    required this.categories,
    required this.onDismiss,
    required this.onStartTour,
    required this.onQuickAddCategory,
    required this.onCreateCategory,
  }) : super(key: key);

  List<CatMainModel> _pickStarterCategories() {
    if (categories.isEmpty) return [];
    const preferredKeywords = [
      'web login',
      'bank',
      'credit card',
      'email',
      'login',
      'passport',
    ];
    final List<CatMainModel> picked = [];
    for (final keyword in preferredKeywords) {
      for (final cat in categories) {
        final name = (cat.catName ?? '').toLowerCase();
        if (name.contains(keyword) && !picked.contains(cat)) {
          picked.add(cat);
          break;
        }
      }
      if (picked.length >= 3) break;
    }
    if (picked.length < 3) {
      for (final cat in categories) {
        if (!picked.contains(cat)) {
          picked.add(cat);
        }
        if (picked.length >= 3) break;
      }
    }
    return picked;
  }

  @override
  Widget build(BuildContext context) {
    final starterCats = _pickStarterCategories();

    return Padding(
      padding: const EdgeInsets.only(left: 20, right: 20, bottom: 16),
      child: Container(
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: CodeLockColor.glassBg,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: CodeLockColor.accentVibrant.withValues(alpha: 0.32),
            width: 1.4,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header row
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: CodeLockColor.accentVibrant.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    Icons.lightbulb_outline_rounded,
                    size: 20,
                    color: CodeLockColor.accentVibrant,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "New Here? Start in 3 Easy Steps",
                        style: TextStyle(
                          fontSize: 15.5,
                          fontWeight: FontWeight.w800,
                          color: CodeLockColor.white,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        "Your vault stays on your device",
                        style: TextStyle(
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: CodeLockColor.gray,
                        ),
                      ),
                    ],
                  ),
                ),
                InkWell(
                  onTap: onStartTour,
                  borderRadius: BorderRadius.circular(10),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                    decoration: BoxDecoration(
                      color:
                          CodeLockColor.accentSecondary.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(10),
                      border: Border.all(
                        color: CodeLockColor.accentSecondary
                            .withValues(alpha: 0.3),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.play_circle_outline_rounded,
                          size: 14,
                          color: CodeLockColor.accentSecondary,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          "Tour",
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: CodeLockColor.accentSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                InkWell(
                  onTap: onDismiss,
                  borderRadius: BorderRadius.circular(10),
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: Icon(
                      Icons.close_rounded,
                      size: 18,
                      color: CodeLockColor.gray,
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 14),

            // 3 Clear Mini-Steps
            _buildMiniStep(
              stepNum: "1",
              title: "Pick a category below",
              subtitle: "Like Web Logins, Bank Accounts, or Credit Cards.",
              color: CodeLockColor.accentVibrant,
            ),
            const SizedBox(height: 8),
            _buildMiniStep(
              stepNum: "2",
              title: "Tap Add Record & save",
              subtitle:
                  "Need extra fields? Use Edit (pencil) inside any category.",
              color: CodeLockColor.accentSecondary,
            ),
            const SizedBox(height: 8),
            _buildMiniStep(
              stepNum: "3",
              title: "Star favorites & back up",
              subtitle:
                  "Star key items for quick access and save a backup in Settings.",
              color: CodeLockColor.accentAmber,
            ),

            const SizedBox(height: 14),
            Divider(color: CodeLockColor.glassBorder, height: 1),
            const SizedBox(height: 12),

            Text(
              "QUICK START — ADD YOUR FIRST RECORD",
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.9,
                color: CodeLockColor.gray,
              ),
            ),
            const SizedBox(height: 10),

            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                ...starterCats.map(
                  (cat) => InkWell(
                    onTap: () => onQuickAddCategory(cat),
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 11, vertical: 8),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          colors: [
                            CodeLockColor.accentVibrant.withValues(alpha: 0.14),
                            CodeLockColor.accentSecondary
                                .withValues(alpha: 0.08),
                          ],
                        ),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: CodeLockColor.accentVibrant
                              .withValues(alpha: 0.3),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Image(
                            image: AssetImage(listOfIcon(cat.imgId.toString())),
                            width: 15,
                            height: 15,
                            color: CodeLockColor.accentGradientEnd,
                          ),
                          const SizedBox(width: 6),
                          Text(
                            "+ ${cat.catName ?? 'Record'}",
                            style: TextStyle(
                              fontSize: 12.5,
                              fontWeight: FontWeight.w700,
                              color: CodeLockColor.white,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                InkWell(
                  onTap: onCreateCategory,
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 11, vertical: 8),
                    decoration: BoxDecoration(
                      color: CodeLockColor.homelistback,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: CodeLockColor.glassBorder),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.create_new_folder_outlined,
                          size: 15,
                          color: CodeLockColor.infoText,
                        ),
                        const SizedBox(width: 6),
                        Text(
                          "Custom Category",
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: CodeLockColor.infoText,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMiniStep({
    required String stepNum,
    required String title,
    required String subtitle,
    required Color color,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 22,
          height: 22,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: color.withValues(alpha: 0.15),
            shape: BoxShape.circle,
            border: Border.all(color: color.withValues(alpha: 0.4), width: 1),
          ),
          child: Text(
            stepNum,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              color: color,
            ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: RichText(
            text: TextSpan(
              children: [
                TextSpan(
                  text: "$title — ",
                  style: TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.w700,
                    color: CodeLockColor.white,
                  ),
                ),
                TextSpan(
                  text: subtitle,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                    color: CodeLockColor.infoText,
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Modal bottom sheet opened from Home's `+` icon so new users can choose
/// between adding a record to an existing category or creating a new category.
class QuickAddActionSheet {
  static Future<void> show(
    BuildContext context, {
    required List<CatMainModel> categories,
    required ValueChanged<CatMainModel> onSelectCategory,
    required VoidCallback onCreateCategory,
    ValueChanged<QuickTemplatePreset>? onSelectTemplate,
  }) {
    return showModalBottomSheet(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        return Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(sheetCtx).size.height * 0.72,
          ),
          decoration: BoxDecoration(
            color: CodeLockColor.bgGradientStart,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            border: Border.all(color: CodeLockColor.glassBorder, width: 1.2),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 12),
                Container(
                  width: 44,
                  height: 5,
                  decoration: BoxDecoration(
                    color: CodeLockColor.gray.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                const SizedBox(height: 16),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Column(
                    children: [
                      Text(
                        "What would you like to add?",
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                          color: CodeLockColor.white,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        "Pick a category to save a record, or create a new folder",
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 13,
                          color: CodeLockColor.gray,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Divider(color: CodeLockColor.glassBorder, height: 1),
                Flexible(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.all(20),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        if (onSelectTemplate != null) ...[
                          Text(
                            "1-TAP QUICK TEMPLATES",
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.9,
                              color: CodeLockColor.gray,
                            ),
                          ),
                          const SizedBox(height: 10),
                          SizedBox(
                            height: 44,
                            child: ListView.separated(
                              scrollDirection: Axis.horizontal,
                              itemCount:
                                  VaultInsightsService.quickTemplates.length,
                              separatorBuilder: (_, __) =>
                                  const SizedBox(width: 8),
                              itemBuilder: (_, idx) {
                                final preset =
                                    VaultInsightsService.quickTemplates[idx];
                                return InkWell(
                                  onTap: () {
                                    Navigator.pop(sheetCtx);
                                    onSelectTemplate(preset);
                                  },
                                  borderRadius: BorderRadius.circular(12),
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(
                                        horizontal: 12, vertical: 8),
                                    decoration: BoxDecoration(
                                      color: CodeLockColor.accentVibrant
                                          .withValues(alpha: 0.12),
                                      borderRadius: BorderRadius.circular(12),
                                      border: Border.all(
                                        color: CodeLockColor.accentVibrant
                                            .withValues(alpha: 0.35),
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        Icon(
                                          preset.icon,
                                          size: 16,
                                          color: CodeLockColor.accentVibrant,
                                        ),
                                        const SizedBox(width: 6),
                                        Text(
                                          preset.title,
                                          style: TextStyle(
                                            fontSize: 13,
                                            fontWeight: FontWeight.w700,
                                            color: CodeLockColor.white,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                          ),
                          const SizedBox(height: 16),
                        ],
                        // Option 1: Create New Category
                        InkWell(
                          onTap: () {
                            Navigator.pop(sheetCtx);
                            onCreateCategory();
                          },
                          borderRadius: BorderRadius.circular(18),
                          child: Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              gradient: LinearGradient(
                                colors: [
                                  CodeLockColor.accentVibrant
                                      .withValues(alpha: 0.14),
                                  CodeLockColor.accentSecondary
                                      .withValues(alpha: 0.08),
                                ],
                              ),
                              borderRadius: BorderRadius.circular(18),
                              border: Border.all(
                                color: CodeLockColor.accentVibrant
                                    .withValues(alpha: 0.32),
                              ),
                            ),
                            child: Row(
                              children: [
                                Container(
                                  padding: const EdgeInsets.all(10),
                                  decoration: BoxDecoration(
                                    gradient: LinearGradient(
                                      colors: [
                                        CodeLockColor.accentGradientStart,
                                        CodeLockColor.accentGradientEnd,
                                      ],
                                    ),
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  child: const Icon(
                                    Icons.create_new_folder_rounded,
                                    color: Colors.white,
                                    size: 22,
                                  ),
                                ),
                                const SizedBox(width: 14),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        "Create New Category",
                                        style: TextStyle(
                                          fontSize: 15.5,
                                          fontWeight: FontWeight.w700,
                                          color: CodeLockColor.white,
                                        ),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        "Make a custom folder with your own fields",
                                        style: TextStyle(
                                          fontSize: 12.5,
                                          color: CodeLockColor.infoText,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                Icon(
                                  Icons.chevron_right_rounded,
                                  color: CodeLockColor.gray,
                                ),
                              ],
                            ),
                          ),
                        ),

                        if (categories.isNotEmpty) ...[
                          const SizedBox(height: 18),
                          Text(
                            "Or add a record to a category",
                            style: TextStyle(
                              fontSize: 11.5,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.9,
                              color: CodeLockColor.gray,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 10,
                            runSpacing: 10,
                            children: categories.map((cat) {
                              return InkWell(
                                onTap: () {
                                  Navigator.pop(sheetCtx);
                                  onSelectCategory(cat);
                                },
                                borderRadius: BorderRadius.circular(14),
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                      horizontal: 12, vertical: 10),
                                  decoration: BoxDecoration(
                                    color: CodeLockColor.glassBg,
                                    borderRadius: BorderRadius.circular(14),
                                    border: Border.all(
                                      color: CodeLockColor.glassBorder,
                                      width: 1.2,
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Image(
                                        image: AssetImage(
                                            listOfIcon(cat.imgId.toString())),
                                        width: 18,
                                        height: 18,
                                        color: CodeLockColor.accentVibrant,
                                      ),
                                      const SizedBox(width: 8),
                                      Text(
                                        cat.catName ?? "Category",
                                        style: TextStyle(
                                          fontSize: 13.5,
                                          fontWeight: FontWeight.w600,
                                          color: CodeLockColor.white,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              );
                            }).toList(),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

/// Modal bottom sheet summarizing how CodeLock works and allowing users to
/// replay the interactive spotlight tour anytime.
class HowItWorksSheet {
  static Future<void> show(
    BuildContext context, {
    VoidCallback? onReplayTour,
  }) {
    return showModalBottomSheet(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        return Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(sheetCtx).size.height * 0.78,
          ),
          decoration: BoxDecoration(
            color: CodeLockColor.bgGradientStart,
            borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
            border: Border.all(color: CodeLockColor.glassBorder, width: 1.2),
          ),
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const SizedBox(height: 12),
                Container(
                  width: 44,
                  height: 5,
                  decoration: BoxDecoration(
                    color: CodeLockColor.gray.withValues(alpha: 0.3),
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
                const SizedBox(height: 16),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 20),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.help_outline_rounded,
                        color: CodeLockColor.accentVibrant,
                        size: 22,
                      ),
                      const SizedBox(width: 8),
                      Text(
                        "How CodeLock Works",
                        style: TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w800,
                          color: CodeLockColor.white,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Divider(color: CodeLockColor.glassBorder, height: 1),
                Flexible(
                  child: SingleChildScrollView(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(20, 20, 20, 12),
                    child: Column(
                      children: [
                        _buildGuideRow(
                          icon: Icons.folder_copy_rounded,
                          color: CodeLockColor.accentVibrant,
                          title: "1. Categories Hold Your Records",
                          subtitle:
                              "Tap any category (Bank Accounts, Web Logins, Credit Cards) to open it, then tap Add Record to store entries.",
                        ),
                        const SizedBox(height: 12),
                        _buildGuideRow(
                          icon: Icons.edit_note_rounded,
                          color: CodeLockColor.accentSecondary,
                          title: "2. Customize Any Category Fields",
                          subtitle:
                              "Inside any category, tap the pencil (Edit) icon in the top bar to add extra fields like PIN, Image, Date, or Notes.",
                        ),
                        const SizedBox(height: 12),
                        _buildGuideRow(
                          icon: Icons.star_rounded,
                          color: CodeLockColor.accentAmber,
                          title: "3. Star Key Items for Instant Access",
                          subtitle:
                              "Tap the star icon on important records so they appear right at the top of your Home screen.",
                        ),
                        const SizedBox(height: 12),
                        _buildGuideRow(
                          icon: Icons.cloud_done_rounded,
                          color: CodeLockColor.accentBlue,
                          title: "4. Back Up & Stay Safe",
                          subtitle:
                              "Open Settings to back up to Google Drive, export a .cdlk file, generate strong passwords, or audit weak ones.",
                        ),
                      ],
                    ),
                  ),
                ),
                if (onReplayTour != null)
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                    child: SizedBox(
                      width: double.infinity,
                      height: 50,
                      child: ElevatedButton.icon(
                        onPressed: () {
                          Navigator.pop(sheetCtx);
                          onReplayTour();
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: CodeLockColor.accentGradientEnd,
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        icon: const Icon(Icons.auto_awesome_rounded, size: 20),
                        label: const FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            "Start Interactive Home Tour",
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  static Widget _buildGuideRow({
    required IconData icon,
    required Color color,
    required String title,
    required String subtitle,
  }) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: CodeLockColor.glassBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: CodeLockColor.glassBorder, width: 1.1),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: CodeLockColor.white,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: TextStyle(
                    fontSize: 13,
                    color: CodeLockColor.infoText,
                    height: 1.4,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
