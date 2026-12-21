import 'dart:ui';
import 'package:code_lock/custom/colors/code_lock_color.dart';
import 'package:code_lock/widget/code_lock_container.dart';
import 'package:flutter/material.dart';

class InfoCell extends StatelessWidget {
  InfoCell({
    required this.TitleName,
    this.categoryName,
    this.imgId,
    this.onEdit,
    this.onDelete,
    this.isFavorite = false,
    this.onToggleFavorite,
    Key? key,
  }) : super(key: key);

  final String TitleName;
  final String? categoryName;
  final String? imgId;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;
  final bool isFavorite;
  final VoidCallback? onToggleFavorite;

  @override
  Widget build(BuildContext context) {
    final isDark = CodeLockColor.isDark;
    final spec = CategoryVisualSpec.resolve(
      categoryName ?? '',
      imgId: imgId,
    );
    final palette = spec.palette(isDark);
    final isPaymentCard = spec.usesDarkPaymentSurface;

    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: palette.shadowColor,
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(18),
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: 10, sigmaY: 10),
          child: Container(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
                colors: palette.surfaceGradient,
              ),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: palette.borderColor,
                width: 1.2,
              ),
            ),
            child: Stack(
              children: [
                Positioned.fill(
                  child: CustomPaint(
                    painter: CategoryCardMotifPainter(
                      spec: spec,
                      isDark: isDark,
                      isCompactList: true,
                    ),
                  ),
                ),
                Padding(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  child: Row(
                    children: [
                      // Category-matched Leading Icon Container
                      CategoryBadgeIcon(
                        spec: spec,
                        palette: palette,
                        fallbackIcon: Icons.lock_rounded,
                        iconSize: 20,
                        padding: 10,
                        radius: 14,
                      ),
                      const SizedBox(width: 12),
                      // Title and encrypted label
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              TitleName.trim().isEmpty ? "- -" : TitleName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 17,
                                fontWeight: FontWeight.w600,
                                color: palette.titleColor,
                                letterSpacing: 0.3,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Row(
                              children: [
                                Container(
                                  width: 6,
                                  height: 6,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: palette.dotColor,
                                  ),
                                ),
                                const SizedBox(width: 6),
                                Expanded(
                                  child: Text(
                                    "Encrypted Record",
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w500,
                                      color: palette.subtitleColor,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      if (onToggleFavorite != null)
                        IconButton(
                          onPressed: onToggleFavorite,
                          tooltip: isFavorite ? "Starred" : "Star Record",
                          padding: const EdgeInsets.all(6),
                          constraints: const BoxConstraints(
                            minWidth: 36,
                            minHeight: 36,
                          ),
                          visualDensity: VisualDensity.compact,
                          icon: Icon(
                            isFavorite
                                ? Icons.star_rounded
                                : Icons.star_outline_rounded,
                            color: isFavorite
                                ? CodeLockColor.accentAmber
                                : (isPaymentCard
                                    ? Colors.white.withValues(alpha: 0.55)
                                    : CodeLockColor.white.withValues(alpha: 0.35)),
                            size: 20,
                          ),
                        ),
                      if (onEdit != null || onDelete != null) ...[
                        const SizedBox(width: 4),
                        Container(
                          decoration: BoxDecoration(
                            color: isPaymentCard
                                ? Colors.white.withValues(alpha: 0.14)
                                : CodeLockColor.white.withValues(alpha: 0.06),
                            shape: BoxShape.circle,
                          ),
                          child: IconButton(
                            padding: const EdgeInsets.all(6),
                            constraints: const BoxConstraints(
                              minWidth: 36,
                              minHeight: 36,
                            ),
                            visualDensity: VisualDensity.compact,
                            onPressed: () {
                              showModalBottomSheet(
                                context: context,
                                useSafeArea: true,
                                backgroundColor: Colors.transparent,
                                isScrollControlled: true,
                                builder: (context) => Container(
                                  padding: const EdgeInsets.only(
                                      top: 20, bottom: 16),
                                  decoration: BoxDecoration(
                                    color: CodeLockColor.isDark
                                        ? const Color(0xFF131B2E)
                                        : Colors.white,
                                    borderRadius: const BorderRadius.vertical(
                                        top: Radius.circular(28)),
                                    border: Border.all(
                                      color: CodeLockColor.glassBorder,
                                      width: 1.2,
                                    ),
                                  ),
                                  child: SafeArea(
                                    top: false,
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      children: [
                                        // Bottom sheet handle
                                        Container(
                                          width: 40,
                                          height: 4,
                                          margin:
                                              const EdgeInsets.only(bottom: 20),
                                          decoration: BoxDecoration(
                                            color: CodeLockColor.white
                                                .withValues(alpha: 0.2),
                                            borderRadius:
                                                BorderRadius.circular(2),
                                          ),
                                        ),
                                        Padding(
                                          padding: const EdgeInsets.symmetric(
                                              horizontal: 20),
                                          child: Row(
                                            children: [
                                              Container(
                                                padding: const EdgeInsets.all(12),
                                                decoration: BoxDecoration(
                                                  color: spec.primary
                                                      .withValues(alpha: 0.14),
                                                  borderRadius:
                                                      BorderRadius.circular(14),
                                                ),
                                                child: Icon(
                                                  spec.vectorIcon ??
                                                      Icons.description_outlined,
                                                  color: spec.primary,
                                                  size: 24,
                                                ),
                                              ),
                                              const SizedBox(width: 14),
                                              Expanded(
                                                child: Text(
                                                  TitleName.trim().isEmpty
                                                      ? "- -"
                                                      : TitleName,
                                                  maxLines: 1,
                                                  overflow: TextOverflow.ellipsis,
                                                  style: TextStyle(
                                                    color: CodeLockColor.white,
                                                    fontSize: 19,
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                                ),
                                              ),
                                            ],
                                          ),
                                        ),
                                        const SizedBox(height: 16),
                                        Divider(
                                            color: CodeLockColor.white
                                                .withValues(alpha: 0.08),
                                            thickness: 1,
                                            height: 1),
                                        if (onEdit != null) ...[
                                          ListTile(
                                            leading: Container(
                                              padding: const EdgeInsets.all(8),
                                              decoration: BoxDecoration(
                                                color: CodeLockColor.accentBlue
                                                    .withValues(alpha: 0.12),
                                                borderRadius:
                                                    BorderRadius.circular(10),
                                              ),
                                              child: Icon(Icons.edit_rounded,
                                                  color: CodeLockColor.accentBlue,
                                                  size: 20),
                                            ),
                                            title: Text("Edit Record",
                                                style: TextStyle(
                                                    color: CodeLockColor.white,
                                                    fontSize: 16,
                                                    fontWeight: FontWeight.w600)),
                                            onTap: () {
                                              Navigator.pop(context);
                                              onEdit!();
                                            },
                                          ),
                                          Divider(
                                              color: CodeLockColor.white
                                                  .withValues(alpha: 0.08),
                                              thickness: 1,
                                              height: 1),
                                        ],
                                        if (onDelete != null) ...[
                                          ListTile(
                                            leading: Container(
                                              padding: const EdgeInsets.all(8),
                                              decoration: BoxDecoration(
                                                color: CodeLockColor.accentRose
                                                    .withValues(alpha: 0.12),
                                                borderRadius:
                                                    BorderRadius.circular(10),
                                              ),
                                              child: Icon(
                                                  Icons.delete_outline_rounded,
                                                  color: CodeLockColor.accentRose,
                                                  size: 20),
                                            ),
                                            title: Text("Delete Record",
                                                style: TextStyle(
                                                    color:
                                                        CodeLockColor.accentRose,
                                                    fontSize: 16,
                                                    fontWeight: FontWeight.w600)),
                                            onTap: () {
                                              Navigator.pop(context);
                                              onDelete!();
                                            },
                                          ),
                                          Divider(
                                              color: CodeLockColor.white
                                                  .withValues(alpha: 0.08),
                                              thickness: 1,
                                              height: 1),
                                        ],
                                        ListTile(
                                          leading: Container(
                                            padding: const EdgeInsets.all(8),
                                            decoration: BoxDecoration(
                                              color: CodeLockColor.white
                                                  .withValues(alpha: 0.08),
                                              borderRadius:
                                                  BorderRadius.circular(10),
                                            ),
                                            child: Icon(Icons.close_rounded,
                                                color: CodeLockColor.white
                                                    .withValues(alpha: 0.7),
                                                size: 20),
                                          ),
                                          title: Text("Cancel",
                                              style: TextStyle(
                                                  color: CodeLockColor.white
                                                      .withValues(alpha: 0.7),
                                                  fontSize: 16,
                                                  fontWeight: FontWeight.w500)),
                                          onTap: () {
                                            Navigator.pop(context);
                                          },
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              );
                            },
                            icon: Icon(
                              Icons.more_vert_rounded,
                              color: isPaymentCard
                                  ? Colors.white.withValues(alpha: 0.85)
                                  : CodeLockColor.white.withValues(alpha: 0.7),
                              size: 20,
                            ),
                            splashRadius: 20,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
