import 'package:code_lock/app/modules/safety/simple_mode.dart';
import 'package:code_lock/app/core/widgets/code_lock_nav_bar.dart';
import 'package:code_lock/app/core/values/code_lock_color.dart';
import 'package:flutter/material.dart';

/// A titled card that holds related settings rows with thin dividers.
class SettingsGroup extends StatelessWidget {
  const SettingsGroup({Key? key, this.title, required this.children})
      : super(key: key);

  final String? title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (title != null)
          Padding(
            padding: const EdgeInsets.only(left: 4, top: 16, bottom: 6),
            child: Text(
              title!,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: CodeLockColor.infoText,
              ),
            ),
          ),
        Material(
          color: CodeLockColor.cardGradientStart,
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
            side: BorderSide(color: CodeLockColor.glassBorder),
          ),
          child: Column(
            children: [
              for (int i = 0; i < children.length; i++) ...[
                if (i > 0)
                  Divider(
                    height: 1,
                    thickness: 1,
                    indent: 62,
                    color: CodeLockColor.glassBorder,
                  ),
                children[i],
              ],
            ],
          ),
        ),
      ],
    );
  }
}

/// Shared frame of the settings screens: top bar, background and scroll area.
class SettingsScaffold extends StatelessWidget {
  const SettingsScaffold({
    Key? key,
    required this.title,
    required this.onBack,
    required this.children,
    this.bottomBar,
    this.tab,
  }) : super(key: key);

  final String title;
  final VoidCallback onBack;
  final List<Widget> children;

  /// Shown under the scroll area, for example a banner ad.
  final Widget? bottomBar;

  /// Set for a main screen, which has the navigation bar.
  final HomeTab? tab;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      bottomNavigationBar: tab == null
          ? bottomBar
          : Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                if (bottomBar != null)
                  MediaQuery.removePadding(
                    context: context,
                    removeBottom: !SimpleMode.isOn,
                    // Space between an ad and the buttons below it.
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: bottomBar,
                    ),
                  ),
                CodeLockNavBar(current: tab!),
              ],
            ),
      appBar: AppBar(
        elevation: 0,
        backgroundColor: Colors.transparent,
        leading: Padding(
          padding: const EdgeInsets.only(left: 16.0),
          child: Center(
            child: InkWell(
              onTap: onBack,
              borderRadius: BorderRadius.circular(12),
              child: Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: CodeLockColor.glassBg,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: CodeLockColor.glassBorder,
                    width: 1.2,
                  ),
                ),
                child: Icon(
                  Icons.arrow_back_ios_new_rounded,
                  semanticLabel: 'Back',
                  size: 18,
                  color: CodeLockColor.white,
                ),
              ),
            ),
          ),
        ),
        centerTitle: true,
        title: Text(
          title,
          style: TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.w700,
            color: CodeLockColor.white,
          ),
        ),
      ),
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
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
            child: Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 760),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: children,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
