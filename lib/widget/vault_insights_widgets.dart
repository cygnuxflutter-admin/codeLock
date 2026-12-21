import 'package:code_lock/custom/colors/code_lock_color.dart';
import 'package:code_lock/models/get_database/get_titles.dart';
import 'package:code_lock/services/vault_insights_service.dart';
import 'package:code_lock/services/vault_share_helper.dart';
import 'package:code_lock/widget/code_lock_container.dart';
import 'package:flutter/material.dart';

/// Compact dashboard bar surfacing Vault Health score, upcoming expiry alerts,
/// and backup freshness reminders directly on [HomeScreen].
class VaultRetentionStrip extends StatelessWidget {
  const VaultRetentionStrip({
    Key? key,
    required this.summary,
    required this.totalRecords,
    required this.onTapHealth,
    required this.onTapExpiry,
    required this.onTapBackup,
  }) : super(key: key);

  final VaultInsightsSummary summary;
  final int totalRecords;
  final VoidCallback onTapHealth;
  final VoidCallback onTapExpiry;
  final VoidCallback onTapBackup;

  @override
  Widget build(BuildContext context) {
    final score = summary.healthScore;
    final Color healthColor = score >= 80
        ? CodeLockColor.accentVibrant
        : (score >= 50 ? CodeLockColor.accentAmber : CodeLockColor.accentRose);

    final ExpiringRecordItem? topExpiry =
        summary.expiringItems.isNotEmpty ? summary.expiringItems.first : null;

    return Padding(
      padding: const EdgeInsets.only(left: 20, right: 20, bottom: 14),
      child: Column(
        children: [
          Row(
            children: [
              // Vault Health Score Pill
              Expanded(
                child: InkWell(
                  key: const Key('home_vault_health_chip'),
                  onTap: onTapHealth,
                  borderRadius: BorderRadius.circular(14),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 12, vertical: 10),
                    decoration: BoxDecoration(
                      color: CodeLockColor.glassBg,
                      borderRadius: BorderRadius.circular(14),
                      border: Border.all(
                        color: healthColor.withValues(alpha: 0.35),
                        width: 1.2,
                      ),
                    ),
                    child: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: healthColor.withValues(alpha: 0.14),
                            borderRadius: BorderRadius.circular(9),
                          ),
                          child: Icon(
                            Icons.verified_user_rounded,
                            size: 16,
                            color: healthColor,
                          ),
                        ),
                        const SizedBox(width: 9),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                'Vault Health',
                                style: TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                  color: CodeLockColor.infoText,
                                ),
                              ),
                              Text(
                                '$score% Protected',
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  fontSize: 13.5,
                                  fontWeight: FontWeight.w800,
                                  color: healthColor,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          Icons.chevron_right_rounded,
                          size: 18,
                          color: CodeLockColor.gray,
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              if (summary.hasBackupReminder) ...[
                const SizedBox(width: 10),
                Expanded(
                  child: InkWell(
                    key: const Key('home_backup_nudge_chip'),
                    onTap: onTapBackup,
                    borderRadius: BorderRadius.circular(14),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: CodeLockColor.glassBg,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(
                          color:
                              CodeLockColor.accentAmber.withValues(alpha: 0.4),
                          width: 1.2,
                        ),
                      ),
                      child: Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.all(6),
                            decoration: BoxDecoration(
                              color: CodeLockColor.accentAmber
                                  .withValues(alpha: 0.14),
                              borderRadius: BorderRadius.circular(9),
                            ),
                            child: Icon(
                              Icons.cloud_upload_outlined,
                              size: 16,
                              color: CodeLockColor.accentAmber,
                            ),
                          ),
                          const SizedBox(width: 9),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  summary.daysSinceBackup == null
                                      ? 'Backup Needed'
                                      : 'Backup Overdue',
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w600,
                                    color: CodeLockColor.infoText,
                                  ),
                                ),
                                Text(
                                  summary.daysSinceBackup == null
                                      ? 'Protect $totalRecords item${totalRecords == 1 ? '' : 's'}'
                                      : '${summary.daysSinceBackup}d ago',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: TextStyle(
                                    fontSize: 13.5,
                                    fontWeight: FontWeight.w800,
                                    color: CodeLockColor.accentAmber,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
            ],
          ),

          if (topExpiry != null) ...[
            const SizedBox(height: 10),
            InkWell(
              key: const Key('home_expiry_alert_card'),
              onTap: onTapExpiry,
              borderRadius: BorderRadius.circular(14),
              child: Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
                decoration: BoxDecoration(
                  color: (topExpiry.isExpired
                          ? CodeLockColor.accentRose
                          : CodeLockColor.accentAmber)
                      .withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: (topExpiry.isExpired
                            ? CodeLockColor.accentRose
                            : CodeLockColor.accentAmber)
                        .withValues(alpha: 0.35),
                    width: 1.2,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      topExpiry.isExpired
                          ? Icons.event_busy_rounded
                          : Icons.event_available_rounded,
                      size: 20,
                      color: topExpiry.isExpired
                          ? CodeLockColor.accentRose
                          : CodeLockColor.accentAmber,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            '${topExpiry.titleName} • ${topExpiry.fieldName}',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: 13.5,
                              fontWeight: FontWeight.w700,
                              color: CodeLockColor.white,
                            ),
                          ),
                          Text(
                            '${topExpiry.statusLabel} (${topExpiry.rawValue})',
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: topExpiry.isExpired
                                  ? CodeLockColor.accentRose
                                  : CodeLockColor.accentAmber,
                            ),
                          ),
                        ],
                      ),
                    ),
                    if (summary.expiringItems.length > 1)
                      Container(
                        padding: const EdgeInsets.symmetric(
                            horizontal: 8, vertical: 3),
                        margin: const EdgeInsets.only(right: 4),
                        decoration: BoxDecoration(
                          color: CodeLockColor.glassBg,
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Text(
                          '+${summary.expiringItems.length - 1}',
                          style: TextStyle(
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                            color: CodeLockColor.white,
                          ),
                        ),
                      ),
                    Icon(
                      Icons.arrow_forward_ios_rounded,
                      size: 13,
                      color: CodeLockColor.gray,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class VaultCheckupSheet {
  static Future<void> show(
    BuildContext context, {
    required VaultInsightsSummary summary,
    required ValueChanged<VaultChecklistAction> onActionTap,
  }) {
    final score = summary.healthScore;
    final Color scoreColor = score >= 80
        ? CodeLockColor.accentVibrant
        : (score >= 50 ? CodeLockColor.accentAmber : CodeLockColor.accentRose);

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
                    children: [
                      Container(
                        padding: const EdgeInsets.all(10),
                        decoration: BoxDecoration(
                          color: scoreColor.withValues(alpha: 0.14),
                          shape: BoxShape.circle,
                        ),
                        child: Icon(
                          Icons.shield_rounded,
                          color: scoreColor,
                          size: 24,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'Vault Health Checkup',
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                color: CodeLockColor.white,
                              ),
                            ),
                            Text(
                              '$score% Protection Score',
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: scoreColor,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 14),
                Divider(color: CodeLockColor.glassBorder, height: 1),
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    padding: const EdgeInsets.all(20),
                    itemCount: summary.checklist.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (_, idx) {
                      final item = summary.checklist[idx];
                      return InkWell(
                        onTap: () {
                          Navigator.pop(sheetCtx);
                          onActionTap(item.action);
                        },
                        borderRadius: BorderRadius.circular(16),
                        child: Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: CodeLockColor.glassBg,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: item.completed
                                  ? CodeLockColor.accentVibrant
                                      .withValues(alpha: 0.35)
                                  : CodeLockColor.glassBorder,
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                item.completed
                                    ? Icons.check_circle_rounded
                                    : Icons.radio_button_unchecked_rounded,
                                color: item.completed
                                    ? CodeLockColor.accentVibrant
                                    : CodeLockColor.accentAmber,
                                size: 22,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item.title,
                                      style: TextStyle(
                                        fontSize: 15,
                                        fontWeight: FontWeight.w700,
                                        color: CodeLockColor.white,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      item.subtitle,
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        color: CodeLockColor.infoText,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: (item.completed
                                          ? CodeLockColor.accentVibrant
                                          : CodeLockColor.accentAmber)
                                      .withValues(alpha: 0.14),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  item.completed
                                      ? '+${item.points}'
                                      : 'Fix',
                                  style: TextStyle(
                                    fontSize: 11.5,
                                    fontWeight: FontWeight.w700,
                                    color: item.completed
                                        ? CodeLockColor.accentVibrant
                                        : CodeLockColor.accentAmber,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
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

class ExpiringRecordsSheet {
  static Future<void> show(
    BuildContext context, {
    required List<ExpiringRecordItem> items,
    required ValueChanged<ExpiringRecordItem> onSelectItem,
  }) {
    return showModalBottomSheet(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        return Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(sheetCtx).size.height * 0.65,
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
                const SizedBox(height: 14),
                Text(
                  'Upcoming & Recent Expiries',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: CodeLockColor.white,
                  ),
                ),
                const SizedBox(height: 12),
                Divider(color: CodeLockColor.glassBorder, height: 1),
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    padding: const EdgeInsets.all(20),
                    itemCount: items.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (_, idx) {
                      final item = items[idx];
                      final color = item.isExpired
                          ? CodeLockColor.accentRose
                          : CodeLockColor.accentAmber;
                      return InkWell(
                        onTap: () {
                          Navigator.pop(sheetCtx);
                          onSelectItem(item);
                        },
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            color: CodeLockColor.glassBg,
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                                color: color.withValues(alpha: 0.35)),
                          ),
                          child: Row(
                            children: [
                              Icon(Icons.event_note_rounded, color: color),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      item.titleName,
                                      style: TextStyle(
                                        fontWeight: FontWeight.w700,
                                        color: CodeLockColor.white,
                                      ),
                                    ),
                                    Text(
                                      '${item.fieldName}: ${item.rawValue}',
                                      style: TextStyle(
                                        fontSize: 12.5,
                                        color: CodeLockColor.infoText,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Text(
                                item.statusLabel,
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: FontWeight.w700,
                                  color: color,
                                ),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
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

class QuickDocumentsSheet {
  static Future<void> show(
    BuildContext context, {
    required List<TitleModel> documents,
    required String Function(String? catId) categoryNameFor,
    required ValueChanged<TitleModel> onSelectDocument,
    List<ShareFieldEntry> Function(TitleModel doc)? fieldsForDocument,
  }) {
    return showModalBottomSheet(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (sheetCtx) {
        return Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.of(sheetCtx).size.height * 0.65,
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
                const SizedBox(height: 14),
                Text(
                  'Quick IDs & Photo Documents',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: CodeLockColor.white,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  'Instant offline access to saved document photos',
                  style: TextStyle(fontSize: 12.5, color: CodeLockColor.gray),
                ),
                const SizedBox(height: 12),
                Divider(color: CodeLockColor.glassBorder, height: 1),
                Flexible(
                  child: ListView.separated(
                    shrinkWrap: true,
                    padding: const EdgeInsets.all(20),
                    itemCount: documents.length,
                    separatorBuilder: (_, __) => const SizedBox(height: 10),
                    itemBuilder: (_, idx) {
                      final doc = documents[idx];
                      final catLabel = categoryNameFor(doc.catId);
                      final docSpec = CategoryVisualSpec.resolve(catLabel);
                      final docPalette = docSpec.palette(CodeLockColor.isDark);
                      return InkWell(
                        onTap: () {
                          Navigator.pop(sheetCtx);
                          onSelectDocument(doc);
                        },
                        borderRadius: BorderRadius.circular(14),
                        child: Container(
                          padding: const EdgeInsets.all(14),
                          decoration: BoxDecoration(
                            gradient: LinearGradient(
                              begin: Alignment.topLeft,
                              end: Alignment.bottomRight,
                              colors: docPalette.surfaceGradient,
                            ),
                            borderRadius: BorderRadius.circular(14),
                            border: Border.all(
                              color: docPalette.borderColor,
                            ),
                          ),
                          child: Row(
                            children: [
                              CategoryBadgeIcon(
                                spec: docSpec,
                                palette: docPalette,
                                fallbackIcon: Icons.badge_outlined,
                                iconSize: 18,
                                padding: 8,
                                radius: 10,
                              ),
                              const SizedBox(width: 12),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      doc.titleName ?? 'Document',
                                      style: TextStyle(
                                        fontWeight: FontWeight.w700,
                                        color: docPalette.titleColor,
                                      ),
                                    ),
                                    Text(
                                      catLabel,
                                      style: TextStyle(
                                        fontSize: 12,
                                        color: docPalette.subtitleColor,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              IconButton(
                                key: Key('quick_doc_copy_${doc.titleId}'),
                                tooltip: 'Copy details',
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(
                                  minWidth: 32,
                                  minHeight: 32,
                                ),
                                icon: Icon(
                                  Icons.copy_all_rounded,
                                  size: 18,
                                  color: docPalette.chevronColor,
                                ),
                                onPressed: () {
                                  final entries = fieldsForDocument != null
                                      ? fieldsForDocument(doc)
                                      : const <ShareFieldEntry>[];
                                  Navigator.pop(sheetCtx);
                                  VaultShareHelper.copySummary(
                                    context,
                                    title: doc.titleName ?? 'Document',
                                    categoryName: catLabel,
                                    entries: entries,
                                  );
                                },
                              ),
                              IconButton(
                                key: Key('quick_doc_share_${doc.titleId}'),
                                tooltip: 'Share summary',
                                padding: EdgeInsets.zero,
                                constraints: const BoxConstraints(
                                  minWidth: 32,
                                  minHeight: 32,
                                ),
                                icon: Icon(
                                  Icons.ios_share_rounded,
                                  size: 18,
                                  color: docPalette.chevronColor,
                                ),
                                onPressed: () {
                                  final entries = fieldsForDocument != null
                                      ? fieldsForDocument(doc)
                                      : const <ShareFieldEntry>[];
                                  VaultShareHelper.shareSummary(
                                    context,
                                    title: doc.titleName ?? 'Document',
                                    categoryName: catLabel,
                                    entries: entries,
                                  );
                                },
                              ),
                              Icon(
                                Icons.arrow_forward_ios_rounded,
                                size: 14,
                                color: docPalette.chevronColor,
                              ),
                            ],
                          ),
                        ),
                      );
                    },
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
