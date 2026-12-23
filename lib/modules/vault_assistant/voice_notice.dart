import 'package:code_lock/custom/colors/code_lock_color.dart';
import 'package:code_lock/preferences/shared_pref.dart';
import 'package:flutter/material.dart';

/// Says who hears the user, once, before the first use of voice.
Future<bool> acceptsVoice(BuildContext context) async {
  if (LocalData.getFlag(SharedKey.voiceNoticeAccepted)) return true;
  final accepts = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      backgroundColor: CodeLockColor.cardGradientStart,
      scrollable: true,
      title: Text('Ask by voice',
          style: TextStyle(fontSize: 19, color: CodeLockColor.white)),
      content: Text(
        'Your phone\'s own speech service turns your voice into text. On '
        'many phones that is Google, and it may send your voice over the '
        'internet. CodeLock asks it to work offline, but cannot make sure.\n\n'
        'CodeLock does not save your voice. Never say a password or PIN.',
        style: TextStyle(
            fontSize: 14.5, height: 1.4, color: CodeLockColor.infoText),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child:
              Text('Cancel', style: TextStyle(color: CodeLockColor.infoText)),
        ),
        TextButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text('Continue',
              style: TextStyle(
                  fontWeight: FontWeight.w700,
                  color: CodeLockColor.accentVibrant)),
        ),
      ],
    ),
  );
  if (accepts != true) return false;
  await LocalData.setFlag(SharedKey.voiceNoticeAccepted, true);
  return true;
}
