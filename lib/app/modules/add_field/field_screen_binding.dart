import 'package:get/get.dart';
import 'package:code_lock/app/modules/add_field/field_screen_controller.dart';

class FieldScreenBiding extends Bindings {
  @override
  void dependencies() {
    Get.lazyPut<FieldScreenController>(() => FieldScreenController());
  }
}
