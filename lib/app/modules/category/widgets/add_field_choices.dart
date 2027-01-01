import 'package:code_lock/app/core/utils/detect_timer.dart';
import 'package:code_lock/app/core/values/code_lock_color.dart';
import 'package:code_lock/app/core/widgets/code_lock_text.dart';
import 'package:code_lock/app/modules/language/language_screen_controller.dart';
import 'package:flutter/material.dart';

typedef AddField = void Function(String name, int kind);

/// What to do on the page, for somebody who adds a first category.
class CategoryHint extends StatelessWidget {
  const CategoryHint({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: CodeLockColor.glassBg,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: CodeLockColor.accentVibrant.withValues(alpha: 0.28),
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.tips_and_updates_outlined,
            size: 19,
            color: CodeLockColor.accentVibrant,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              "Enter a category name, tap the icon on the left to customize it, then tap quick field presets or + Add New Field below.",
              style: TextStyle(
                fontSize: 12.5,
                height: 1.4,
                color: CodeLockColor.infoText,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Common fields that are added with one tap.
class QuickFields extends StatelessWidget {
  const QuickFields({Key? key, required this.onAdd}) : super(key: key);

  final AddField onAdd;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 8),
          child: CodeLockText(
            text: 'Quick Field Presets (Tap to add)',
            fontsize: 13,
            fontWeight: FontWeight.w700,
            color: CodeLockColor.white.withOpacity(0.65),
          ),
        ),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final preset in const [
              MapEntry("User Name", 1),
              MapEntry("Password", 2),
              MapEntry("Number / ID", 0),
              MapEntry("Email", 8),
              MapEntry("Website", 9),
              MapEntry("Notes", 10),
              MapEntry("Photo", 5),
            ])
              ActionChip(
                backgroundColor: CodeLockColor.glassBg,
                side: BorderSide(
                  color: CodeLockColor.accentVibrant.withValues(alpha: 0.35),
                ),
                avatar: Icon(
                  Icons.add_rounded,
                  size: 16,
                  color: CodeLockColor.accentVibrant,
                ),
                label: Text(
                  preset.key,
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w600,
                    color: CodeLockColor.white,
                  ),
                ),
                onPressed: () {
                  detectOnTap();
                  onAdd(preset.key, preset.value);
                },
              ),
          ],
        ),
      ],
    );
  }
}

/// Adds an empty field, once the fields above it are filled in.
class AddFieldLine extends StatelessWidget {
  const AddFieldLine({Key? key, required this.onAdd}) : super(key: key);

  final AddField onAdd;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(8),
        splashColor: CodeLockColor.accentVibrant.withOpacity(0.3),
        highlightColor: CodeLockColor.accentVibrant.withOpacity(0.1),
        onTap: () {
          detectOnTap();
          if (Form.of(context).validate()) {
            onAdd('', 0);
          }
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8.0),
          child: Row(
            mainAxisSize: MainAxisSize
                .min, // To keep ripple only around content if needed, but since it's in a column it might take full width. Using MainAxisSize.min for Row is good.
            children: [
              Icon(Icons.add_circle_outline,
                  color: CodeLockColor.white, size: 24),
              const SizedBox(width: 10),
              Text(
                allLanguages!.addNewField,
                style: TextStyle(
                  color: CodeLockColor.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
