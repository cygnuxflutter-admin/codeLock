import 'package:get/get.dart';
import 'package:code_lock/app/modules/passcode/master_password_screen_controller.dart';

class MasterPasswordScreenBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<MasterPasswordScreenController>(
        () => MasterPasswordScreenController());
  }
}
