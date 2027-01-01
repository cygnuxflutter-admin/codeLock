import 'package:get/get.dart';
import 'package:code_lock/app/modules/edit_field/edit_field_screen_controller.dart';

class EditFieldScreenBiding implements Bindings {
  @override
  void dependencies() {
    Get.lazyPut(() => EditFieldScreenController());
  }
}
