import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// Shown instead of the app when the phone does not hand back the vault key.
/// Opening the vault anyway could overwrite records that are still fine.
class VaultKeyErrorApp extends StatelessWidget {
  const VaultKeyErrorApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Code Lock',
      home: Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Icon(Icons.key_off_rounded, size: 48),
                  const SizedBox(height: 16),
                  const Text(
                    'Your vault could not be opened',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 21, fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 10),
                  const Text(
                    'This phone did not give CodeLock the key to your vault. '
                    'Your records have not been changed. Restart the phone and '
                    'open CodeLock again.\n\n'
                    'If this keeps happening, write to support@cygnux.in '
                    'before you clear the app\'s data or remove it.',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 15, height: 1.4),
                  ),
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: SystemNavigator.pop,
                    child: const Text('Close CodeLock'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
