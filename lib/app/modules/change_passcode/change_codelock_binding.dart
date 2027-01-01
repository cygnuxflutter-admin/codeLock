import 'package:get/get.dart';
import 'package:code_lock/app/modules/change_passcode/change_codelock_controller.dart';

class ChangeCodeLockScreenBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<ChangeCodeLockScreenController>(
        () => ChangeCodeLockScreenController());
  }
}
