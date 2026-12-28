import 'package:code_lock/modules/info_add_value_screen/Info_add_value_screen_controller.dart';
import 'package:get/get.dart';

class InfoAddValueScreenBinding {
  static int _count = 0;

  /// A form opened from the assistant can lie over another open form. It then
  /// gets a controller of its own, under the tag this returns.
  static String? put() {
    final tag = Get.isRegistered<InfoAddValueScreenController>()
        ? 'over_${_count++}'
        : null;
    Get.lazyPut(() => InfoAddValueScreenController(), tag: tag);
    return tag;
  }
}
