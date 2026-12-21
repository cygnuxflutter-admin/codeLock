import 'package:code_lock/custom/colors/code_lock_color.dart';
import 'package:code_lock/widget/code_lock_banner_ad.dart';
import 'package:code_lock/widget/code_lock_exit_dialog.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import '../onboarding_controller.dart';
import 'onboarding_step_data.dart';

/// Shared scaffold for each individual onboarding screen (1/4 .. 4/4).
class OnboardingStepScaffold extends StatefulWidget {
  final int stepIndex;

  const OnboardingStepScaffold({
    Key? key,
    required this.stepIndex,
  }) : super(key: key);

  @override
  State<OnboardingStepScaffold> createState() => _OnboardingStepScaffoldState();
}

class _OnboardingStepScaffoldState extends State<OnboardingStepScaffold> {
  final Object _stepToken = Object();
  late final OnboardingController _controller;
  dynamic _routeArguments;

  @override
  void initState() {
    super.initState();
    _controller = OnboardingController.to;
    _controller.registerMountedStep(widget.stepIndex, _stepToken);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _routeArguments ??=
        ModalRoute.of(context)?.settings.arguments ?? Get.arguments;
  }

  @override
  void dispose() {
    _controller.unregisterMountedStep(_stepToken);
    super.dispose();
  }

  bool get _isFirstStep => widget.stepIndex == 0;
  bool get _isLastStep => widget.stepIndex == OnboardingController.totalPages - 1;
  bool get _isFromSettings =>
      _controller.isFromSettings(arguments: _routeArguments);

  void _handleBackPress() {
    if (!_isFirstStep || _isFromSettings) {
      _controller.previousScreen();
    } else {
      CodeLockExitDialog.show(context);
    }
  }

  @override
  Widget build(BuildContext context) {
    final step = OnboardingStepData.forStep(widget.stepIndex);
    final badgeColor = step.badgeColorBuilder();

    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        _handleBackPress();
      },
      child: Scaffold(
        body: Container(
          width: double.infinity,
          height: double.infinity,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                CodeLockColor.bgGradientStart,
                CodeLockColor.bgGradientEnd,
              ],
            ),
          ),
          child: SafeArea(
            child: Column(
              children: [
                _buildTopBar(step),
                Expanded(
                  child: _buildStepBody(step, badgeColor),
                ),
                _buildBottomControls(step),
                CodeLockBannerAd(screenName: step.screenName),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTopBar(OnboardingStepData step) {
    final showBack = !_isFirstStep || _isFromSettings;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 18.0, vertical: 10.0),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          showBack
              ? InkWell(
                  onTap: _handleBackPress,
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: CodeLockColor.glassBg,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color: CodeLockColor.glassBorder,
                        width: 1,
                      ),
                    ),
                    child: Icon(
                      Icons.arrow_back_ios_new_rounded,
                      size: 16,
                      color: CodeLockColor.white,
                    ),
                  ),
                )
              : const SizedBox(width: 36),
          RichText(
            text: TextSpan(
              children: [
                TextSpan(
                  text: "CODE",
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 2.0,
                    color: CodeLockColor.white,
                  ),
                ),
                TextSpan(
                  text: "LOCK",
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 2.0,
                    color: CodeLockColor.accentVibrant,
                  ),
                ),
              ],
            ),
          ),
          _isFromSettings
              ? InkWell(
                  onTap: _controller.launchLiveHomeTour,
                  borderRadius: BorderRadius.circular(12),
                  child: Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: CodeLockColor.accentVibrant.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(
                        color:
                            CodeLockColor.accentVibrant.withValues(alpha: 0.35),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.play_circle_outline_rounded,
                          size: 14,
                          color: CodeLockColor.accentGradientEnd,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          "Live Tour",
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: CodeLockColor.accentGradientEnd,
                          ),
                        ),
                      ],
                    ),
                  ),
                )
              : Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                  decoration: BoxDecoration(
                    color: CodeLockColor.glassBg,
                    borderRadius: BorderRadius.circular(10),
                    border: Border.all(
                      color: CodeLockColor.glassBorder,
                    ),
                  ),
                  child: Text(
                    "${widget.stepIndex + 1}/${OnboardingController.totalPages}",
                    style: TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.w700,
                      color: CodeLockColor.gray,
                    ),
                  ),
                ),
        ],
      ),
    );
  }

  Widget _buildStepBody(OnboardingStepData step, Color badgeColor) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Expanded(
            flex: 6,
            child: Center(
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: step.visualBuilder(),
              ),
            ),
          ),
          Expanded(
            flex: 5,
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.start,
                children: [
                  Container(
                    padding:
                        const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                    decoration: BoxDecoration(
                      color: badgeColor.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(20),
                      border: Border.all(
                        color: badgeColor.withValues(alpha: 0.3),
                        width: 1,
                      ),
                    ),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(step.badgeIcon, size: 13, color: badgeColor),
                          const SizedBox(width: 6),
                          Text(
                            step.badgeText,
                            style: TextStyle(
                              color: badgeColor,
                              fontSize: 11,
                              fontWeight: FontWeight.w800,
                              letterSpacing: 0.8,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    step.title,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 25,
                      fontWeight: FontWeight.w800,
                      height: 1.22,
                      color: CodeLockColor.white,
                      letterSpacing: -0.3,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8.0),
                    child: Text(
                      step.description,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 13.5,
                        fontWeight: FontWeight.w500,
                        height: 1.45,
                        color: CodeLockColor.white.withValues(alpha: 0.65),
                        letterSpacing: 0.2,
                      ),
                    ),
                  ),
                  if (step.highlights.isNotEmpty) ...[
                    const SizedBox(height: 14),
                    Wrap(
                      alignment: WrapAlignment.center,
                      spacing: 6,
                      runSpacing: 6,
                      children: step.highlights.map((label) {
                        return Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 10, vertical: 5),
                          decoration: BoxDecoration(
                            color: CodeLockColor.glassBg,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: badgeColor.withValues(alpha: 0.25),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.check_circle_rounded,
                                size: 12,
                                color: badgeColor,
                              ),
                              const SizedBox(width: 5),
                              Text(
                                label,
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w700,
                                  color: CodeLockColor.white,
                                ),
                              ),
                            ],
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
    );
  }

  Widget _buildBottomControls(OnboardingStepData step) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24.0, vertical: 16.0),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: List.generate(OnboardingController.totalPages, (index) {
              final isActive = widget.stepIndex == index;
              return GestureDetector(
                key: ValueKey('onboarding_dot_$index'),
                onTap: () => _controller.goToStep(
                  index,
                  currentStepIndex: widget.stepIndex,
                  arguments: _routeArguments,
                ),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 300),
                  curve: Curves.easeOutCubic,
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  width: isActive ? 28 : 8,
                  height: 8,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(10),
                    gradient: isActive
                        ? LinearGradient(
                            colors: [
                              CodeLockColor.accentGradientStart,
                              CodeLockColor.accentGradientEnd,
                            ],
                          )
                        : null,
                    color: isActive
                        ? null
                        : (CodeLockColor.isDark
                            ? const Color(0xFF1E293B)
                            : const Color(0xFFCBD5E1)),
                    boxShadow: isActive
                        ? [
                            BoxShadow(
                              color: CodeLockColor.accentVibrant
                                  .withValues(alpha: 0.4),
                              blurRadius: 8,
                              offset: const Offset(0, 2),
                            )
                          ]
                        : [],
                  ),
                ),
              );
            }),
          ),
          const SizedBox(height: 20),
          _isLastStep
              ? (_isFromSettings
                  ? _buildSettingsCompletionActions(step)
                  : _buildGetStartedButton(step))
              : _buildNextButton(),
        ],
      ),
    );
  }

  Widget _buildNextButton() {
    return Container(
      key: const ValueKey("next_button"),
      width: double.infinity,
      height: 54,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [
            CodeLockColor.accentGradientStart,
            CodeLockColor.accentGradientEnd,
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: CodeLockColor.accentVibrant.withValues(alpha: 0.35),
            blurRadius: 14,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => _controller.goToNextScreen(
            widget.stepIndex,
            arguments: _routeArguments,
          ),
          child: const Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                "Next",
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                  letterSpacing: 0.5,
                ),
              ),
              SizedBox(width: 8),
              Icon(
                Icons.arrow_forward_rounded,
                color: Colors.white,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGetStartedButton(OnboardingStepData step) {
    return Container(
      key: const ValueKey("get_started_button"),
      width: double.infinity,
      height: 56,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        gradient: LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: [
            CodeLockColor.accentGradientStart,
            CodeLockColor.accentGradientEnd,
          ],
        ),
        boxShadow: [
          BoxShadow(
            color: CodeLockColor.accentVibrant.withValues(alpha: 0.45),
            blurRadius: 18,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () => _controller.completeOnboarding(
            screenName: step.screenName,
            arguments: _routeArguments,
          ),
          child: const Padding(
            padding: EdgeInsets.symmetric(horizontal: 12),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.lock_open_rounded,
                    color: Colors.white,
                    size: 22,
                  ),
                  SizedBox(width: 10),
                  Text(
                    "Get Started • Set Up Vault",
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w800,
                      fontSize: 16,
                      letterSpacing: 0.6,
                    ),
                  ),
                  SizedBox(width: 8),
                  Icon(
                    Icons.arrow_forward_rounded,
                    color: Colors.white,
                    size: 20,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSettingsCompletionActions(OnboardingStepData step) {
    return Column(
      key: const ValueKey("settings_tour_actions"),
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: double.infinity,
          height: 54,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            gradient: LinearGradient(
              begin: Alignment.centerLeft,
              end: Alignment.centerRight,
              colors: [
                CodeLockColor.accentGradientStart,
                CodeLockColor.accentGradientEnd,
              ],
            ),
            boxShadow: [
              BoxShadow(
                color: CodeLockColor.accentVibrant.withValues(alpha: 0.4),
                blurRadius: 16,
                offset: const Offset(0, 5),
              ),
            ],
          ),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: _controller.launchLiveHomeTour,
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 12),
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        Icons.explore_rounded,
                        color: Colors.white,
                        size: 20,
                      ),
                      SizedBox(width: 8),
                      Text(
                        "Launch Live Home Tour",
                        style: TextStyle(
                          color: Colors.white,
                          fontWeight: FontWeight.w800,
                          fontSize: 15.5,
                          letterSpacing: 0.4,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 8),
        TextButton(
          onPressed: () => _controller.completeOnboarding(
            screenName: step.screenName,
            arguments: _routeArguments,
          ),
          style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            minimumSize: Size.zero,
            tapTargetSize: MaterialTapTargetSize.shrinkWrap,
          ),
          child: Text(
            "Done • Back to Settings",
            style: TextStyle(
              color: CodeLockColor.gray,
              fontSize: 13,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
      ],
    );
  }
}
