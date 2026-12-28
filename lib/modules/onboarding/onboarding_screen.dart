import 'package:flutter/material.dart';
import 'widgets/onboarding_step_scaffold.dart';

class OnboardingScreen extends StatelessWidget {
  const OnboardingScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return const OnboardingStepScaffold(stepIndex: 0);
  }
}
