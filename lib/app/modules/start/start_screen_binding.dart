import 'package:code_lock/app/modules/start/start_screen_controller.dart';
import 'package:get/get.dart';

class StartScreenBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut(() => StartScreenController());
  }
}
