import 'package:code_lock/app/routes/app_routes.dart';
import 'package:code_lock/app/core/values/code_lock_image.dart';
import 'package:code_lock/app/core/values/code_lock_color.dart';
import 'package:code_lock/app/core/widgets/code_lock_toast.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:code_lock/app/modules/add_field/field_screen.dart';

class FieldScreenController extends GetxController {
  TextEditingController groupName = TextEditingController();

  int totalTextField = 0;

  int selected_keyboard = 0;

  RxBool canInsert = RxBool(true);

  List<CustomFieldController> multipleField = [];

  final RxInt Index = 0.obs;

  RxList<String> images = [
    CodeLockImages.bank,
    CodeLockImages.car,
    CodeLockImages.insurance,
    CodeLockImages.computer,
    CodeLockImages.credit_cards,
    CodeLockImages.logins,
    CodeLockImages.Email_acc,
    CodeLockImages.license,
  ].obs;

  List<String> samples = [
    "🔢  Number",
    "📝  Text",
    "🔒  Password",
    "☑️  Yes / No",
    "📞  Phone Number",
    "🖼️  Image",
    "📅  Date",
    "🕒  Time",
    "📧  Email",
    "🌐  URL / Website",
    "📄  Notes (Multi-line)",
    "🔐  2FA / Authenticator",
  ];

  String getReturnValue(index) {
    String imagePath = images[index];
    switch (imagePath) {
      case CodeLockImages.bank:
        return "i1";
      case CodeLockImages.car:
        return "i2";
      case CodeLockImages.insurance:
        return "i3";
      case CodeLockImages.computer:
        return "i4";
      case CodeLockImages.credit_cards:
        return "i5";
      case CodeLockImages.logins:
        return "i6";
      case CodeLockImages.Email_acc:
        return "i7";
      case CodeLockImages.license:
        return "i8";
      default:
        return "i1";
    }
  }

  index(BuildContext context) {
    if (Index == 0) {
      Index.value = 6;
    } else {
      Index.value -= 1;
    }
  }

  index1(BuildContext context) {
    if (Index == 6) {
      Index.value = 0;
    } else {
      Index.value += 1;
    }
  }

  fieldoast(BuildContext context) {
    if (groupName.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        snackBar(
          context: context,
          msg: "Please Enter Group Name",
          textStyle: TextStyle(
            color: CodeLockColor.homelist,
            fontWeight: FontWeight.bold,
          ),
        ),
      );
    } else {
      Get.toNamed(AppRoutes.HomeScreen);
    }
  }
}
