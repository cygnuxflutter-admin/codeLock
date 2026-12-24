import 'package:get/get.dart';
import 'Description_screen_controller.dart';

class DescriptionScreenBinding {
  static int _count = 0;

  /// A record opened from the assistant can lie over another open record. It
  /// then gets a controller of its own, under the tag this returns.
  static String? put() {
    final tag = Get.isRegistered<DescriptionScreenController>()
        ? 'over_${_count++}'
        : null;
    Get.lazyPut(() => DescriptionScreenController(), tag: tag);
    return tag;
  }
}
