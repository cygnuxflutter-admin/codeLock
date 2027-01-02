import 'dart:async';
import 'package:code_lock/app/core/values/code_lock_color.dart';
import 'package:code_lock/app/core/utils/detect_timer.dart';
import 'package:code_lock/app/data/models/get_titles.dart';
import 'package:code_lock/app/data/services/security/clipboard_service.dart';
import 'package:code_lock/app/data/services/security/totp_helper.dart';
import 'package:code_lock/app/data/services/vault/vault_insights_service.dart';
import 'package:code_lock/app/core/widgets/code_lock_container.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Compact horizontal strip on HomeScreen surfacing live ticking 2FA codes
/// with 1-tap copy so users open CodeLock daily.
class LiveTotpHomeStrip extends StatefulWidget {
  const LiveTotpHomeStrip({
    Key? key,
    required this.items,
    required this.categoryNameFor,
    required this.onViewAll,
  }) : super(key: key);

  final List<LiveTotpItem> items;
  final String Function(String? catId) categoryNameFor;
  final VoidCallback onViewAll;

  @override
  State<LiveTotpHomeStrip> createState() => _LiveTotpHomeStripState();
}

class _LiveTotpHomeStripState extends State<LiveTotpHomeStrip> {
  Timer? _ticker;
  int _remaining = 30;

  @override
  void initState() {
    super.initState();
    _remaining = TotpHelper.remainingSeconds();
    _syncTicker();
  }

  @override
  void didUpdateWidget(covariant LiveTotpHomeStrip oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncTicker();
  }

  void _syncTicker() {
    if (widget.items.isEmpty) {
      _ticker?.cancel();
      _ticker = null;
      return;
    }
    _ticker ??= Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      setState(() {
        _remaining = TotpHelper.remainingSeconds();
      });
    });
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.items.isEmpty) return const SizedBox.shrink();
    final isUrgent = _remaining <= 5;
    final badgeColor =
        isUrgent ? CodeLockColor.accentRose : CodeLockColor.accentVibrant;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Row(
              children: [
                Icon(
                  Icons.phonelink_lock_rounded,
                  size: 16,
                  color: CodeLockColor.accentVibrant,
                ),
                const SizedBox(width: 6),
                Text(
                  'LIVE 2FA CODES',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 1.0,
                    color: CodeLockColor.accentVibrant,
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
                  decoration: BoxDecoration(
                    color: badgeColor.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(
                      color: badgeColor.withValues(alpha: 0.35),
                    ),
                  ),
                  child: Text(
                    '${_remaining}s',
                    style: TextStyle(
                      fontSize: 10.5,
                      fontWeight: FontWeight.w800,
                      color: badgeColor,
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                ),
              ],
            ),
            InkWell(
              key: const Key('home_live_2fa_view_all_btn'),
              onTap: widget.onViewAll,
              borderRadius: BorderRadius.circular(10),
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
                decoration: BoxDecoration(
                  color: CodeLockColor.accentVibrant.withValues(alpha: 0.14),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                    color: CodeLockColor.accentVibrant.withValues(alpha: 0.35),
                  ),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      'All (${widget.items.length})',
                      style: TextStyle(
                        fontSize: 11.5,
                        fontWeight: FontWeight.w700,
                        color: CodeLockColor.accentVibrant,
                      ),
                    ),
                    const SizedBox(width: 2),
                    Icon(
                      Icons.chevron_right_rounded,
                      size: 15,
                      color: CodeLockColor.accentVibrant,
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        SizedBox(
          height: 68,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            physics: const BouncingScrollPhysics(),
            itemCount: widget.items.length,
            separatorBuilder: (_, __) => const SizedBox(width: 10),
            itemBuilder: (context, idx) {
              final item = widget.items[idx];
              final rawCode = TotpHelper.generateTotp(item.secret) ?? '------';
              final formatted = TotpHelper.formatCode(rawCode);
              final spec = CategoryVisualSpec.resolve(
                widget.categoryNameFor(item.catId),
              );

              return InkWell(
                key: Key('home_live_2fa_card_${item.titleId}_$idx'),
                onTap: () {
                  detectOnTap();
                  HapticFeedback.lightImpact();
                  ClipboardService.instance.copyWithAutoClear(
                    context,
                    text: rawCode,
                    label: '${item.titleName} 2FA Code',
                  );
                },
                borderRadius: BorderRadius.circular(14),
                child: Container(
                  width: 168,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
                  decoration: BoxDecoration(
                    color: CodeLockColor.glassBg,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color:
                          (isUrgent ? CodeLockColor.accentRose : spec.primary)
                              .withValues(alpha: 0.36),
                      width: 1.2,
                    ),
                  ),
                  child: Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              item.titleName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: CodeLockColor.infoText,
                              ),
                            ),
                            const SizedBox(height: 3),
                            Text(
                              formatted,
                              maxLines: 1,
                              style: TextStyle(
                                fontSize: 18,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.2,
                                color: isUrgent
                                    ? CodeLockColor.accentRose
                                    : CodeLockColor.white,
                                fontFeatures: const [
                                  FontFeature.tabularFigures()
                                ],
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 6),
                      Icon(
                        Icons.copy_rounded,
                        size: 16,
                        color: CodeLockColor.accentVibrant,
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

/// Modal bottom sheet showing all saved 2FA authenticator codes with live
/// countdown timers, 1-tap copy, and quick navigation to the underlying record.
class LiveTotpSheet extends StatefulWidget {
  const LiveTotpSheet({
    Key? key,
    required this.items,
    required this.categoryNameFor,
    required this.onSelectItem,
    this.onAddNew,
  }) : super(key: key);

  final List<LiveTotpItem> items;
  final String Function(String? catId) categoryNameFor;
  final ValueChanged<TitleModel> onSelectItem;
  final VoidCallback? onAddNew;

  static Future<void> show(
    BuildContext context, {
    required List<LiveTotpItem> items,
    required String Function(String? catId) categoryNameFor,
    required ValueChanged<TitleModel> onSelectItem,
    VoidCallback? onAddNew,
  }) {
    return showModalBottomSheet(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => LiveTotpSheet(
        items: items,
        categoryNameFor: categoryNameFor,
        onSelectItem: onSelectItem,
        onAddNew: onAddNew,
      ),
    );
  }

  @override
  State<LiveTotpSheet> createState() => _LiveTotpSheetState();
}

class _LiveTotpSheetState extends State<LiveTotpSheet> {
  Timer? _ticker;
  int _remaining = 30;

  @override
  void initState() {
    super.initState();
    _remaining = TotpHelper.remainingSeconds();
    if (widget.items.isNotEmpty) {
      _ticker = Timer.periodic(const Duration(seconds: 1), (_) {
        if (!mounted) return;
        setState(() {
          _remaining = TotpHelper.remainingSeconds();
        });
      });
    }
  }

  @override
  void dispose() {
    _ticker?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isUrgent = _remaining <= 5;
    final accent =
        isUrgent ? CodeLockColor.accentRose : CodeLockColor.accentVibrant;
    final progress = (_remaining / 30.0).clamp(0.0, 1.0);

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.72,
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
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              child: Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: accent.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(
                      Icons.phonelink_lock_rounded,
                      color: accent,
                      size: 22,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Live 2FA Codes',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w800,
                            color: CodeLockColor.white,
                          ),
                        ),
                        Text(
                          widget.items.isEmpty
                              ? 'Add a 2FA / Authenticator field to any login'
                              : 'Refreshes every 30s • Tap any code to copy',
                          style: TextStyle(
                            fontSize: 12,
                            color: CodeLockColor.gray,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (widget.items.isNotEmpty)
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 10, vertical: 5),
                      decoration: BoxDecoration(
                        color: accent.withValues(alpha: 0.14),
                        borderRadius: BorderRadius.circular(10),
                        border:
                            Border.all(color: accent.withValues(alpha: 0.35)),
                      ),
                      child: Text(
                        '${_remaining}s',
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w800,
                          color: accent,
                          fontFeatures: const [FontFeature.tabularFigures()],
                        ),
                      ),
                    ),
                ],
              ),
            ),
            if (widget.items.isNotEmpty) ...[
              const SizedBox(height: 12),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 4,
                    backgroundColor: CodeLockColor.glassBorder,
                    valueColor: AlwaysStoppedAnimation<Color>(accent),
                  ),
                ),
              ),
            ],
            const SizedBox(height: 12),
            Divider(color: CodeLockColor.glassBorder, height: 1),
            if (widget.items.isEmpty)
              Flexible(
                  child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  children: [
                    Icon(
                      Icons.verified_user_outlined,
                      size: 44,
                      color: CodeLockColor.gray.withValues(alpha: 0.7),
                    ),
                    const SizedBox(height: 10),
                    Text(
                      'No 2FA Secrets Saved Yet',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 15.5,
                        fontWeight: FontWeight.w700,
                        color: CodeLockColor.white,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Save a 2FA / Authenticator key inside Web Logins or Logins for instant daily OTP access.',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: CodeLockColor.gray,
                      ),
                    ),
                    if (widget.onAddNew != null) ...[
                      const SizedBox(height: 16),
                      ElevatedButton.icon(
                        onPressed: () {
                          Navigator.pop(context);
                          widget.onAddNew!();
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: CodeLockColor.accentGradientEnd,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                        ),
                        icon: const Icon(Icons.add_rounded, size: 18),
                        label: const Text('Quick Add Record'),
                      ),
                    ],
                  ],
                ),
              ))
            else
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  padding: const EdgeInsets.all(20),
                  itemCount: widget.items.length,
                  separatorBuilder: (_, __) => const SizedBox(height: 10),
                  itemBuilder: (sheetCtx, idx) {
                    final item = widget.items[idx];
                    final params = TotpHelper.parse(item.secret);
                    final period = params?.periodSeconds ?? 30;
                    final rem =
                        TotpHelper.remainingSeconds(periodSeconds: period);
                    final rawCode =
                        TotpHelper.generateTotp(item.secret) ?? '------';
                    final formatted = TotpHelper.formatCode(rawCode);
                    final itemUrgent = rem <= 5;
                    final catName = widget.categoryNameFor(item.catId);

                    return InkWell(
                      key: Key('live_2fa_sheet_item_${item.titleId}_$idx'),
                      onTap: () {
                        detectOnTap();
                        HapticFeedback.lightImpact();
                        Navigator.pop(sheetCtx);
                        ClipboardService.instance.copyWithAutoClear(
                          context,
                          text: rawCode,
                          label: '${item.titleName} 2FA Code',
                        );
                      },
                      borderRadius: BorderRadius.circular(14),
                      child: Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: CodeLockColor.glassBg,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(
                            color: (itemUrgent
                                    ? CodeLockColor.accentRose
                                    : CodeLockColor.glassBorder)
                                .withValues(alpha: 0.45),
                          ),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    item.titleName,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w700,
                                      color: CodeLockColor.white,
                                    ),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '$catName • ${item.fieldName} • ${rem}s',
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontSize: 11.5,
                                      color: CodeLockColor.gray,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 10),
                            Text(
                              formatted,
                              style: TextStyle(
                                fontSize: 20,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 1.4,
                                color: itemUrgent
                                    ? CodeLockColor.accentRose
                                    : CodeLockColor.accentVibrant,
                                fontFeatures: const [
                                  FontFeature.tabularFigures()
                                ],
                              ),
                            ),
                            const SizedBox(width: 6),
                            IconButton(
                              tooltip: 'Open record',
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(
                                minWidth: 32,
                                minHeight: 32,
                              ),
                              icon: Icon(
                                Icons.open_in_new_rounded,
                                size: 17,
                                color: CodeLockColor.gray,
                              ),
                              onPressed: () {
                                Navigator.pop(sheetCtx);
                                widget.onSelectItem(
                                  TitleModel(
                                    catId: item.catId,
                                    titleId: item.titleId,
                                    titleName: item.titleName,
                                  ),
                                );
                              },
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
  }
}
