import 'package:get/get.dart';
import 'package:code_lock/app/modules/record_list/information_screen_controller.dart';

class InformationScreenBinding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<InformationScreenController>(
        () => InformationScreenController());
  }
}
