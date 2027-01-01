import 'package:code_lock/app/modules/settings/setting_screen_controller.dart';
import 'package:get/get.dart';

class SettingScreenBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<SettingScreenController>(
      () => SettingScreenController(),
    );
  }
}
