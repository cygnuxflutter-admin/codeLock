import 'package:code_lock/app/data/models/get_titles.dart';
import 'package:code_lock/app/core/values/code_lock_color.dart';
import 'package:code_lock/app/core/widgets/code_lock_container.dart';
import 'package:flutter/material.dart';
import 'package:code_lock/app/modules/home/home_screen_controller.dart';

/// A line of records to open with one tap.
class RecordShelf extends StatelessWidget {
  const RecordShelf({
    Key? key,
    required this.controller,
    required this.title,
    required this.icon,
    required this.iconColor,
    required this.records,
    required this.onOpen,
    this.hasArrow = false,
  }) : super(key: key);

  final HomeScreenController controller;
  final String title;
  final IconData icon;
  final Color iconColor;
  final List<TitleModel> records;
  final ValueChanged<TitleModel> onOpen;
  final bool hasArrow;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 16, color: iconColor),
            const SizedBox(width: 6),
            Text(
              title,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: CodeLockColor.white,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 46,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: records.length,
            separatorBuilder: (_, __) => const SizedBox(width: 8),
            itemBuilder: (_, index) => _record(records[index]),
          ),
        ),
      ],
    );
  }

  Widget _record(TitleModel record) {
    final spec = CategoryVisualSpec.resolve(
      controller.categoryNameFor(record.catId),
      imgId: controller.categoryImgIdFor(record.catId),
    );
    return InkWell(
      onTap: () => onOpen(record),
      borderRadius: BorderRadius.circular(13),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
        decoration: BoxDecoration(
          color: CodeLockColor.glassBg,
          borderRadius: BorderRadius.circular(13),
          border: Border.all(
            color: spec.primary.withValues(alpha: 0.34),
            width: 1.15,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(spec.vectorIcon ?? Icons.lock_rounded,
                size: 16, color: spec.primary),
            const SizedBox(width: 7),
            Text(
              record.titleName ?? 'Item',
              style: TextStyle(
                color: CodeLockColor.white,
                fontWeight: FontWeight.w600,
                fontSize: 13.5,
              ),
            ),
            if (hasArrow) ...[
              const SizedBox(width: 6),
              Icon(
                Icons.arrow_forward_ios_rounded,
                size: 11,
                color: CodeLockColor.white.withOpacity(0.4),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
