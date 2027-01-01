import 'package:code_lock/app/core/values/code_lock_image.dart';

/// The pictures and field kinds a category can have. Adding and editing a
/// category offer the same ones.
class CategoryChoices {
  CategoryChoices._();

  static const List<String> images = [
    CodeLockImages.bank,
    CodeLockImages.car,
    CodeLockImages.insurance,
    CodeLockImages.computer,
    CodeLockImages.credit_cards,
    CodeLockImages.logins,
    CodeLockImages.Email_acc,
    CodeLockImages.license,
  ];

  /// The position in this list is saved with each field, so new kinds only go
  /// at the end.
  static const List<String> fieldKinds = [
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

  /// The code of a picture in the database: i1, i2 and so on.
  static String imageCode(int index) => 'i${index + 1}';

  /// The position of a saved picture, or the first one if it is not known.
  static int imageIndex(String code) {
    final index = (int.tryParse(code.replaceFirst('i', '')) ?? 1) - 1;
    return index >= 0 && index < images.length ? index : 0;
  }
}
