import 'dart:math' as math;

import 'package:code_lock/app/data/services/vault/vault_insights_service.dart';
import 'package:flutter/material.dart';

/// Home dashboard header. Every number comes from the vault itself through
/// [VaultInsightsSummary]; nothing is shown when there is no data behind it.
class SecurityOverviewCard extends StatelessWidget {
  const SecurityOverviewCard({
    Key? key,
    required this.summary,
    required this.totalRecords,
    required this.onTapScore,
    required this.onTapBackup,
    required this.onTapHelp,
  }) : super(key: key);

  final VaultInsightsSummary? summary;
  final int totalRecords;
  final VoidCallback onTapScore;
  final VoidCallback onTapBackup;
  final VoidCallback onTapHelp;

  static const Color _ink = Color(0xFF0B1626);
  static const Color _inkTop = Color(0xFF12243A);
  static const Color _good = Color(0xFF00D285);
  static const Color _warn = Color(0xFFFFB020);
  static const Color _bad = Color(0xFFFF7A7C);
  static const Color _muted = Color(0xFFA9B8CC);

  static Color scoreColor(int score) =>
      score >= 80 ? _good : (score >= 50 ? _warn : _bad);

  static String scoreHeadline(int score) => score >= 80
      ? 'Well protected'
      : (score >= 50 ? 'Good, with gaps' : 'Needs attention');

  @override
  Widget build(BuildContext context) {
    final data = totalRecords > 0 ? summary : null;
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(24),
        gradient: const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [_inkTop, _ink],
        ),
        border: Border.all(color: Colors.white.withValues(alpha: 0.08)),
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(24),
        clipBehavior: Clip.antiAlias,
        child: data == null ? _buildEmpty() : _buildOverview(data),
      ),
    );
  }

  Widget _buildEmpty() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 20, 8, 20),
      child: Row(
        children: [
          Image.asset('assets/AppIcon/logo_transparent.png',
              width: 48, height: 48, excludeFromSemantics: true),
          const SizedBox(width: 14),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Your vault is ready',
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                    color: Colors.white,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Save your first record to see your security score.',
                  style: TextStyle(fontSize: 13.5, height: 1.35, color: _muted),
                ),
              ],
            ),
          ),
          _helpButton(),
        ],
      ),
    );
  }

  Widget _helpButton() => IconButton(
        onPressed: onTapHelp,
        tooltip: 'How it works',
        icon: const Icon(Icons.help_outline_rounded, size: 22, color: _muted),
      );

  Widget _buildOverview(VaultInsightsSummary data) {
    final score = data.healthScore;
    final color = scoreColor(score);
    final open = data.checklist.where((c) => !c.completed).length;
    final audit = data.auditReport;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        InkWell(
          key: const Key('home_vault_health_chip'),
          onTap: onTapScore,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 20, 8, 18),
            child: Row(
              children: [
                Semantics(
                  label: 'Security score $score out of 100',
                  excludeSemantics: true,
                  child: SizedBox(
                    width: 76,
                    height: 76,
                    child: CustomPaint(
                      painter: _ScoreRingPainter(score / 100, color),
                      child: Center(
                        child: Text(
                          '$score',
                          textScaler: TextScaler.noScaling,
                          style: const TextStyle(
                            fontSize: 24,
                            fontWeight: FontWeight.w800,
                            color: Colors.white,
                            fontFeatures: [FontFeature.tabularFigures()],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Security score',
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w500,
                          color: _muted,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        scoreHeadline(score),
                        style: const TextStyle(
                          fontSize: 19,
                          fontWeight: FontWeight.w700,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        open == 0
                            ? 'Every check passed'
                            : 'Review $open item${open == 1 ? '' : 's'}',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                          color: color,
                        ),
                      ),
                    ],
                  ),
                ),
                _helpButton(),
              ],
            ),
          ),
        ),
        _line(),
        IntrinsicHeight(
          child: Row(
            children: [
              _stat('Passwords', audit.total, Colors.white),
              _divider(),
              _stat('Weak', audit.weakCount,
                  audit.weakCount > 0 ? _bad : Colors.white),
              _divider(),
              _stat('Reused', audit.duplicateCount,
                  audit.duplicateCount > 0 ? _warn : Colors.white),
            ],
          ),
        ),
        _line(),
        _backupRow(data),
      ],
    );
  }

  Widget _backupRow(VaultInsightsSummary data) {
    final days = data.daysSinceBackup;
    final due = data.hasBackupReminder;
    final String label = days == null
        ? 'No backup yet'
        : (days == 0
            ? 'Backed up today'
            : 'Backed up $days day${days == 1 ? '' : 's'} ago');
    return InkWell(
      key: Key(due ? 'home_backup_nudge_chip' : 'home_backup_status'),
      onTap: onTapBackup,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 52),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
          child: Row(
            children: [
              Icon(
                due ? Icons.cloud_off_outlined : Icons.cloud_done_outlined,
                size: 20,
                color: due ? _warn : _good,
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  style: const TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w500,
                    color: Colors.white,
                  ),
                ),
              ),
              if (due)
                const Text(
                  'Back up',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.w700,
                    color: _warn,
                  ),
                ),
              const Icon(Icons.chevron_right_rounded, size: 20, color: _muted),
            ],
          ),
        ),
      ),
    );
  }

  Widget _stat(String label, int value, Color color) => Expanded(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 6),
          child: MergeSemantics(
            child: Column(
              children: [
                Text(
                  '$value',
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    color: color,
                    fontFeatures: const [FontFeature.tabularFigures()],
                  ),
                ),
                const SizedBox(height: 2),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(
                    label,
                    style: const TextStyle(fontSize: 12.5, color: _muted),
                  ),
                ),
              ],
            ),
          ),
        ),
      );

  Widget _line() =>
      Container(height: 1, color: Colors.white.withValues(alpha: 0.08));

  Widget _divider() =>
      Container(width: 1, color: Colors.white.withValues(alpha: 0.08));
}

class _ScoreRingPainter extends CustomPainter {
  const _ScoreRingPainter(this.value, this.color);

  final double value;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    const stroke = 7.0;
    final rect = Offset.zero & size;
    final arc = rect.deflate(stroke / 2);
    final paint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = stroke
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(arc, 0, math.pi * 2, false,
        paint..color = Colors.white.withValues(alpha: 0.10));
    if (value > 0) {
      canvas.drawArc(arc, -math.pi / 2, math.pi * 2 * value.clamp(0.0, 1.0),
          false, paint..color = color);
    }
  }

  @override
  bool shouldRepaint(_ScoreRingPainter old) =>
      old.value != value || old.color != color;
}
