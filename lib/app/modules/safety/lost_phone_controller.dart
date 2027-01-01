import 'package:code_lock/app/modules/home/home_screen_controller.dart';
import 'package:code_lock/app/data/services/vault/lost_phone_plan.dart';
import 'package:get/get.dart';

/// The accounts of the lost phone plan, and which of them are ticked.
class LostPhoneController extends GetxController {
  final LostPhonePlan plan = LostPhonePlan.load();
  late final List<LostPlanItem> items;
  bool showsOnline = false;

  @override
  void onInit() {
    super.onInit();
    final vault = Get.find<HomeScreenController>();
    items = LostPhonePlan.itemsFrom(
      titles: vault.titles,
      descriptions: vault.descriptions,
      categoryNameFor: vault.categoryNameFor,
    );
  }

  bool _isHidden(LostPlanItem item) =>
      item.kind == AccountKind.login && !plan.includes(item);

  Iterable<LostPlanItem> get shownItems =>
      items.where((i) => showsOnline || !_isHidden(i));

  int get hiddenCount => items.where(_isHidden).length;

  /// Ticked banks and cards that still need their phone number.
  int get withoutHelpline => items
      .where((i) =>
          plan.includes(i) && i.wantsHelpline && plan.helplineFor(i).isEmpty)
      .length;

  void showOnline() {
    showsOnline = true;
    update();
  }

  void toggle(LostPlanItem item) {
    plan.toggle(item);
    update();
    plan.save();
  }

  Future<void> setHelpline(LostPlanItem item, String number) async {
    plan.helplines[item.titleId] = number;
    update();
    await plan.save();
  }
}
