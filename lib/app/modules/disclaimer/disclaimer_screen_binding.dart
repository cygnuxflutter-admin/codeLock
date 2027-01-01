import 'package:get/get.dart';
import 'package:code_lock/app/modules/disclaimer/disclaimer_screen_controller.dart';

class DisclaimerScreenBinding extends Bindings{
  @override
  void dependencies(){
    Get.lazyPut<DisclaimerScreenController>(() => DisclaimerScreenController());
  }
}