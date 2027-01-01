import 'dart:typed_data';

import 'package:code_lock/app/data/services/backup/backup_lock.dart';
import 'package:code_lock/app/core/values/code_lock_color.dart';
import 'package:code_lock/app/core/utils/detect_timer.dart';
import 'package:code_lock/app/modules/passcode/master_password_screen.dart';
import 'package:code_lock/app/data/services/storage/shared_pref.dart';
import 'package:code_lock/app/core/widgets/progress_dialog.dart';
import 'package:flutter/material.dart';

/// Asks for the backup password. The phone keeps it, so it is asked once and
/// then again only on another phone or for a backup with an older password.
class BackupPassword {
  BackupPassword._();

  static const int minLength = 8;

  /// The password for a new backup, or null when the user cancelled.
  static Future<String?> forNewBackup(BuildContext context) async {
    final saved = LocalData.getBackupPassword;
    if (saved.isNotEmpty) return saved;
    return create(context);
  }

  /// Lets the user choose a password for all later backups.
  static Future<String?> create(BuildContext context) async {
    final password = await showDialog<String>(
      context: context,
      barrierDismissible: false,
      builder: (_) => const _PasswordDialog(isNew: true),
    );
    if (password != null) await LocalData.setBackupPassword(password);
    return password;
  }

  /// The zip file inside [bytes], or null when the user cancelled. Backups of
  /// older versions have no password. Trying the saved password takes a moment:
  /// [showProgress] is for screens that show no progress of their own.
  static Future<Uint8List?> open(BuildContext context, Uint8List bytes,
      {bool showProgress = false}) async {
    if (!BackupLock.isLocked(bytes)) return bytes;
    final saved = LocalData.getBackupPassword;
    if (saved.isNotEmpty) {
      final progress = showProgress
          ? ProgressDialog.show(Navigator.of(context), 'Opening the backup...')
          : null;
      final Uint8List? opened;
      try {
        opened = await BackupLock.unlock(bytes, saved);
      } finally {
        progress?.close();
      }
      if (opened != null) return opened;
    }
    // Choosing a file can lock the vault. The question waits for the passcode.
    await Future.delayed(const Duration(milliseconds: 400));
    await MasterPassword.waitUntilUnlocked();
    if (!context.mounted) return null;
    return showDialog<Uint8List>(
      context: context,
      barrierDismissible: false,
      builder: (_) => _PasswordDialog(isNew: false, bytes: bytes),
    );
  }
}

class _PasswordDialog extends StatefulWidget {
  const _PasswordDialog({required this.isNew, this.bytes});

  final bool isNew;
  final Uint8List? bytes;

  @override
  State<_PasswordDialog> createState() => _PasswordDialogState();
}

class _PasswordDialogState extends State<_PasswordDialog> {
  final _password = TextEditingController();
  final _repeat = TextEditingController();
  bool _isHidden = true;
  bool _isBusy = false;
  String? _problem;

  @override
  void dispose() {
    _password.dispose();
    _repeat.dispose();
    super.dispose();
  }

  Future<void> _done() async {
    detectOnTap();
    final password = _password.text;
    if (widget.isNew) {
      if (password.length < BackupPassword.minLength) {
        setState(() => _problem =
            'Use at least ${BackupPassword.minLength} characters.');
      } else if (password != _repeat.text) {
        setState(() => _problem = 'The two passwords are not the same.');
      } else {
        Navigator.of(context).pop(password);
      }
      return;
    }
    if (password.isEmpty) return;
    setState(() {
      _isBusy = true;
      _problem = null;
    });
    final opened = await BackupLock.unlock(widget.bytes!, password);
    if (!mounted) return;
    if (opened != null) {
      // The lock screen can be on top by now, and must stay there.
      await MasterPassword.waitUntilUnlocked();
      if (mounted) Navigator.of(context).pop(opened);
      return;
    }
    setState(() {
      _isBusy = false;
      _problem = 'Wrong password, or the file is damaged.';
    });
  }

  Widget _field(String label, Key key, TextEditingController controller) =>
      Padding(
        padding: const EdgeInsets.only(top: 12),
        child: TextField(
          key: key,
          controller: controller,
          obscureText: _isHidden,
          enableSuggestions: false,
          autocorrect: false,
          enabled: !_isBusy,
          style: TextStyle(color: CodeLockColor.white),
          onChanged: (_) => detectOnTap(),
          decoration: InputDecoration(
            labelText: label,
            labelStyle: TextStyle(color: CodeLockColor.infoText),
          ),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      scrollable: true,
      backgroundColor:
          CodeLockColor.isDark ? const Color(0xFF131B2E) : Colors.white,
      title: Text(
        widget.isNew ? 'Choose a backup password' : 'Enter the backup password',
        style: TextStyle(color: CodeLockColor.white, fontSize: 19),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.isNew
                ? 'Your backups open only with this password. Write it down '
                    'somewhere safe: we cannot recover it, and you need it on '
                    'a new phone.'
                : 'This is the password you chose when you made the backup.',
            style: TextStyle(color: CodeLockColor.infoText, height: 1.4),
          ),
          _field('Backup password', const Key('backup_password'), _password),
          if (widget.isNew)
            _field('Repeat the password', const Key('backup_password_repeat'),
                _repeat),
          TextButton.icon(
            onPressed: () => setState(() => _isHidden = !_isHidden),
            icon: Icon(_isHidden
                ? Icons.visibility_outlined
                : Icons.visibility_off_outlined),
            label: Text(_isHidden ? 'Show' : 'Hide'),
          ),
          if (_problem != null)
            Text(_problem!,
                style: TextStyle(
                    color: CodeLockColor.accentRose,
                    fontWeight: FontWeight.w600)),
          if (_isBusy) const LinearProgressIndicator(),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _isBusy ? null : () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          key: const Key('backup_password_done'),
          onPressed: _isBusy ? null : _done,
          child: Text(widget.isNew ? 'Save password' : 'Open'),
        ),
      ],
    );
  }
}
