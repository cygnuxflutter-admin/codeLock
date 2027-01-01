import 'package:code_lock/app/modules/passcode/master_password_screen_controller.dart';
import 'package:code_lock/app/data/services/storage/shared_pref.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get/get.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() async {
    Get.reset();
    SharedPreferences.setMockInitialValues({
      SharedKey.password: '1234',
    });
    await LocalData.init();
  });

  test('3 failed attempts locks out for 2 minutes and persists in LocalData', () async {
    final controller = Get.put(MasterPasswordScreenController());

    expect(controller.failedAttempts.value, 0);
    expect(controller.isLocked.value, false);

    // Simulate 1st failed attempt
    await LocalData.setFailedAttempts(1);
    expect(LocalData.getFailedAttempts, 1);
    expect(LocalData.getRemainingLockoutSeconds(), 0);

    // Simulate 2nd failed attempt
    await LocalData.setFailedAttempts(2);
    expect(LocalData.getFailedAttempts, 2);
    expect(LocalData.getRemainingLockoutSeconds(), 0);

    // Simulate 3rd failed attempt with 2-minute lockout
    await LocalData.setFailedAttempts(3);
    int lockoutUntil = DateTime.now().add(const Duration(minutes: 2)).millisecondsSinceEpoch;
    await LocalData.setLockoutUntil(lockoutUntil);

    expect(LocalData.getFailedAttempts, 3);
    int remaining = LocalData.getRemainingLockoutSeconds();
    expect(remaining, greaterThan(110));
    expect(remaining, lessThanOrEqualTo(120));

    // Verify persistence across app restarts (re-init controller)
    Get.reset();
    final newController = Get.put(MasterPasswordScreenController());
    expect(newController.isLocked.value, true);
    expect(newController.remainingLockoutSeconds.value, greaterThan(110));
    expect(newController.formattedLockoutTime, anyOf(startsWith('01:'), startsWith('02:')));

    // Verify clearLockout resets state
    await LocalData.clearLockout();
    expect(LocalData.getFailedAttempts, 0);
    expect(LocalData.getRemainingLockoutSeconds(), 0);
  });
}
