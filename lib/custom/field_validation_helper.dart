import 'package:flutter/services.dart';

/// Input formatter that automatically capitalizes the first letter of each
/// word (Title Case) while leaving remaining letters and active IME composition
/// untouched.
class TitleCaseTextInputFormatter extends TextInputFormatter {
  TitleCaseTextInputFormatter();

  static final RegExp _wordStartRegex = RegExp(r'(^|\s)([a-z])');

  static String capitalizeWords(String input) {
    return input.replaceAllMapped(_wordStartRegex, (match) {
      final prefix = match.group(1) ?? '';
      final ch = match.group(2) ?? '';
      return '$prefix${ch.toUpperCase()}';
    });
  }

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (newValue.composing.isValid && !newValue.composing.isCollapsed) {
      return newValue;
    }
    final formatted = capitalizeWords(newValue.text);
    if (formatted == newValue.text) {
      return newValue;
    }
    return newValue.copyWith(text: formatted);
  }
}

/// Input formatter that automatically uppercases typed letters while preserving
/// active IME composition.
class UpperCaseTextInputFormatter extends TextInputFormatter {
  UpperCaseTextInputFormatter();

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (newValue.composing.isValid && !newValue.composing.isCollapsed) {
      return newValue;
    }
    final formatted = newValue.text.toUpperCase();
    if (formatted == newValue.text) {
      return newValue;
    }
    return newValue.copyWith(text: formatted);
  }
}

/// Helper to automatically detect field types, apply input formatters,
/// and provide robust validations for fields like Card Number, Bank Account No, etc.
class FieldValidationHelper {
  /// Check if the field is a Credit/Debit Card Number field
  static bool isCardNumberField(String? name) {
    if (name == null) return false;
    final n = name.trim().toLowerCase();
    return n.contains('card number') ||
        n.contains('card no') ||
        n == 'card' ||
        n.contains('credit card') ||
        n.contains('debit card') ||
        n.contains('card_number');
  }

  /// Check if the field is a Bank Account Number field
  static bool isBankAccountField(String? name) {
    if (name == null) return false;
    final n = name.trim().toLowerCase();
    return n.contains('account number') ||
        n.contains('account no') ||
        n.contains('a/c no') ||
        n.contains('a/c number') ||
        n.contains('acc no') ||
        n.contains('acc number') ||
        n.contains('bank account') ||
        n.contains('account #') ||
        n == 'account';
  }

  /// Check if the field is a CVV/CVC/Security Code field
  static bool isCvvField(String? name) {
    if (name == null) return false;
    final n = name.trim().toLowerCase();
    return n.contains('cvv') ||
        n.contains('cvc') ||
        n.contains('security code') ||
        n.contains('cid');
  }

  /// Check if the field is a PIN / ATM PIN field
  static bool isPinField(String? name) {
    if (name == null) return false;
    final n = name.trim().toLowerCase();
    return n == 'pin' || _knownPin.hasMatch(n);
  }

  // Whole words, so "Camping" is not an MPIN.
  static final RegExp _knownPin =
      RegExp('(?<![a-z])(mpin|(atm|card|security) pin)(s|code)?(?![a-z])');

  static final RegExp _pinWord = RegExp(
      '(?<![a-z])(atm|upi|card|sim|login|security|[mt])?pin(s|code)?(?![a-z])');

  static final RegExp _postalPin =
      RegExp(r'^((area|postal|home|office|address|city) )?pin[ -]?code$');

  /// Whether a name speaks of any secret PIN. "Shipping" does not, and an
  /// Indian postal PIN code is no secret.
  static bool namesPin(String? name) {
    final n = (name ?? '').trim().toLowerCase();
    return _pinWord.hasMatch(n) && !_postalPin.hasMatch(n);
  }

  /// Check if the field is a Branch Number / Routing Number / Sort Code
  static bool isBranchNumberField(String? name) {
    if (name == null) return false;
    final n = name.trim().toLowerCase();
    return n.contains('branch number') ||
        n.contains('branch no') ||
        n.contains('branch code') ||
        n.contains('routing number') ||
        n.contains('routing no') ||
        n.contains('sort code');
  }

  /// A password may hold any character, whatever its field is called: "Email
  /// Password" is not an email address. Only a PIN keeps its rules.
  static bool isFreeSecret(String? name, String? fieldType) {
    if (isPinField(name)) return false;
    final n = (name ?? '').toLowerCase();
    return fieldType == '2' ||
        n.contains('password') ||
        n.contains('passcode') ||
        n.contains('passphrase');
  }

  /// SWIFT (BIC) codes have 8 or 11 characters, IFSC codes always 11.
  static bool isSwiftField(String? name) =>
      RegExp(r'\b(swift|bic)\b').hasMatch((name ?? '').toLowerCase());

  /// Check if the field is an IFSC / SWIFT Code
  static bool isIfscField(String? name) {
    if (name == null) return false;
    final n = name.trim().toLowerCase();
    return n.contains('ifsc') || isSwiftField(n);
  }

  /// Check if the field is an Engine Number, Chassis Number, or VIN field
  static bool isEngineNumberField(String? name) {
    if (name == null) return false;
    final n = name.trim().toLowerCase();
    return n.contains('engine number') ||
        n.contains('engine no') ||
        n.contains('engine_number') ||
        n.contains('chassis number') ||
        n.contains('chassis no') ||
        n.contains('chassis_number') ||
        RegExp(r'\bvin\b').hasMatch(n);
  }

  /// Check if the field is a Vehicle License Plate / Registration Number field
  static bool isLicensePlateField(String? name) {
    if (name == null) return false;
    final n = name.trim().toLowerCase();
    return n.contains('license plate') ||
        n.contains('licence plate') ||
        n.contains('number plate') ||
        n.contains('plate number') ||
        n.contains('plate no') ||
        n.contains('vehicle number') ||
        n.contains('vehicle no') ||
        n.contains('registration number') ||
        n.contains('registration no') ||
        n.contains('reg number') ||
        n.contains('rto number');
  }

  /// Check if the field is a Tax / PAN / GSTIN / SSN / TIN Number field
  static bool isTaxNumberField(String? name) {
    if (name == null) return false;
    final n = name.trim().toLowerCase();
    return n.contains('tax number') ||
        n.contains('tax no') ||
        n.contains('tax id') ||
        n == 'pan' ||
        n.contains('pan number') ||
        n.contains('pan no') ||
        n.contains('pan card') ||
        n.contains('gstin') ||
        RegExp(r'\bgst\b').hasMatch(n) ||
        RegExp(r'\btin\b').hasMatch(n) ||
        RegExp(r'\bssn\b').hasMatch(n);
  }

  /// Check if the field is a Document, Passport, Policy, License, or ID Number field
  static bool isDocumentNumberField(String? name) {
    if (name == null) return false;
    final n = name.trim().toLowerCase();
    if (isLicensePlateField(n)) return false;
    return n == 'number' ||
        n.contains('document number') ||
        n.contains('document no') ||
        n.contains('passport number') ||
        n.contains('passport no') ||
        n.contains('policy number') ||
        n.contains('policy no') ||
        n.contains('license number') ||
        n.contains('licence number') ||
        n.contains('driving license') ||
        n.contains('driving licence') ||
        n.contains('id number') ||
        n.contains('id no') ||
        n.contains('aadhaar') ||
        n.contains('aadhar');
  }

  /// Check if the field is a Phone / Mobile Number
  static bool isPhoneField(String? name, String? fieldType) {
    if (name != null) {
      // A text field called "Contact Name" or "Mobile Plan" is not a number.
      final canBePhone = fieldType == null ||
          fieldType.isEmpty ||
          fieldType == '0' ||
          fieldType == '4';
      final n = name.trim().toLowerCase();
      if (canBePhone &&
          RegExp(r'phone|mobile|contact|\bcell\b').hasMatch(n)) {
        return true;
      }
      if (isEngineNumberField(name) ||
          isLicensePlateField(name) ||
          isTaxNumberField(name) ||
          isDocumentNumberField(name)) {
        return false;
      }
    }
    return fieldType == '4';
  }

  /// Check if the field is an Email Address
  static bool isEmailField(String? name, String? fieldType) {
    if (fieldType == '8') return true;
    if (name == null) return false;
    final n = name.trim().toLowerCase();
    return n.contains('email') ||
        n.contains('e-mail') ||
        n.contains('mail id');
  }

  /// Check if the field is a Website / URL
  static bool isUrlField(String? name, String? fieldType) {
    if (fieldType == '9') return true;
    if (name == null) return false;
    final n = name.trim().toLowerCase();
    return n.contains('url') ||
        n.contains('website') ||
        n.contains('web address') ||
        n.contains('web link') ||
        n == 'link';
  }

  /// Check if the field is an Amount / Balance field
  static bool isAmountField(String? name) {
    if (name == null) return false;
    final n = name.trim().toLowerCase();
    return n.contains('amount') ||
        n.contains('balance') ||
        n.contains('price') ||
        n.contains('fee') ||
        n.contains('salary');
  }

  /// Check if the field represents a title or person/entity name (excluding
  /// usernames, emails, passwords, URLs, and numeric codes).
  static bool isTitleOrNameField(String? name, {String? fieldType}) {
    if (fieldType != null &&
        fieldType.isNotEmpty &&
        fieldType != '1' &&
        fieldType != '10') {
      return false;
    }
    if (name == null) return false;
    final n = name.trim().toLowerCase();
    if (n.isEmpty) return false;

    if (isCardNumberField(n) ||
        isBankAccountField(n) ||
        isCvvField(n) ||
        isPinField(n) ||
        isBranchNumberField(n) ||
        isIfscField(n) ||
        isEngineNumberField(n) ||
        isLicensePlateField(n) ||
        isTaxNumberField(n) ||
        isDocumentNumberField(n) ||
        isPhoneField(n, fieldType) ||
        isEmailField(n, fieldType) ||
        isUrlField(n, fieldType) ||
        isAmountField(n)) {
      return false;
    }

    if (n.contains('username') ||
        n.contains('user name') ||
        n.contains('user_name') ||
        n.contains('userid') ||
        n.contains('user id') ||
        n.contains('login id') ||
        n.contains('password') ||
        n.contains('passcode') ||
        n.contains('passphrase') ||
        n.contains('server') ||
        n.contains('host') ||
        n.contains('domain')) {
      return false;
    }

    return n == 'title' ||
        n.contains('title') ||
        n == 'name' ||
        RegExp(r'\bname\b').hasMatch(n) ||
        n == 'company' ||
        n.contains('holder') ||
        n == 'bank';
  }

  /// Get appropriate [TextCapitalization] based on field type and field name.
  static TextCapitalization getTextCapitalization(
    String? fieldType, {
    String? fieldName,
  }) {
    if (isFreeSecret(fieldName, fieldType)) return TextCapitalization.none;
    if (isIfscField(fieldName) ||
        isEngineNumberField(fieldName) ||
        isLicensePlateField(fieldName) ||
        isTaxNumberField(fieldName) ||
        isDocumentNumberField(fieldName)) {
      return TextCapitalization.characters;
    }
    return isTitleOrNameField(fieldName, fieldType: fieldType)
        ? TextCapitalization.words
        : TextCapitalization.none;
  }

  /// Get the appropriate keyboard type based on field type and field name
  static TextInputType getKeyboardType(String? fieldType, {String? fieldName}) {
    if (isFreeSecret(fieldName, fieldType)) return TextInputType.text;
    if (isCardNumberField(fieldName)) {
      return TextInputType.number;
    }
    if (isBankAccountField(fieldName)) {
      return TextInputType.number;
    }
    if (isCvvField(fieldName)) {
      return TextInputType.number;
    }
    if (isPinField(fieldName)) {
      return TextInputType.number;
    }
    if (isBranchNumberField(fieldName)) {
      return TextInputType.number;
    }
    if (isEngineNumberField(fieldName) ||
        isLicensePlateField(fieldName) ||
        isTaxNumberField(fieldName) ||
        isDocumentNumberField(fieldName)) {
      return TextInputType.text;
    }
    if (isPhoneField(fieldName, fieldType)) {
      return TextInputType.phone;
    }
    if (isEmailField(fieldName, fieldType)) {
      return TextInputType.emailAddress;
    }
    if (isUrlField(fieldName, fieldType)) {
      return TextInputType.url;
    }
    if (isAmountField(fieldName)) {
      return const TextInputType.numberWithOptions(decimal: true);
    }

    switch (fieldType) {
      case '0':
        return TextInputType.number;
      case '1':
        return TextInputType.text;
      case '2':
        return isPinField(fieldName) ? TextInputType.number : TextInputType.text;
      case '4':
        return TextInputType.phone;
      case '8':
        return TextInputType.emailAddress;
      case '9':
        return TextInputType.url;
      case '10':
        return TextInputType.multiline;
      default:
        return TextInputType.text;
    }
  }

  /// Get appropriate InputFormatters to strictly enforce valid characters
  static List<TextInputFormatter>? getInputFormatters(String? fieldType, {String? fieldName}) {
    if (isFreeSecret(fieldName, fieldType)) return null;
    if (isCardNumberField(fieldName)) {
      return [
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(19),
      ];
    }
    if (isBankAccountField(fieldName)) {
      return [
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(18),
      ];
    }
    if (isCvvField(fieldName)) {
      return [
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(4),
      ];
    }
    if (isPinField(fieldName)) {
      return [
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(6),
      ];
    }
    if (isBranchNumberField(fieldName)) {
      return [
        FilteringTextInputFormatter.digitsOnly,
        LengthLimitingTextInputFormatter(12),
      ];
    }
    if (isIfscField(fieldName)) {
      return [
        FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9]')),
        UpperCaseTextInputFormatter(),
        LengthLimitingTextInputFormatter(11),
      ];
    }
    if (isEngineNumberField(fieldName)) {
      return [
        FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9-]')),
        UpperCaseTextInputFormatter(),
        LengthLimitingTextInputFormatter(20),
      ];
    }
    if (isLicensePlateField(fieldName)) {
      return [
        FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9 -]')),
        UpperCaseTextInputFormatter(),
        LengthLimitingTextInputFormatter(15),
      ];
    }
    if (isTaxNumberField(fieldName)) {
      return [
        FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9-]')),
        UpperCaseTextInputFormatter(),
        LengthLimitingTextInputFormatter(20),
      ];
    }
    if (isDocumentNumberField(fieldName)) {
      return [
        FilteringTextInputFormatter.allow(RegExp(r'[a-zA-Z0-9 -]')),
        UpperCaseTextInputFormatter(),
        LengthLimitingTextInputFormatter(24),
      ];
    }
    if (isPhoneField(fieldName, fieldType)) {
      return [
        FilteringTextInputFormatter.allow(RegExp(r'[\d+]')),
        LengthLimitingTextInputFormatter(16),
      ];
    }
    if (isAmountField(fieldName)) {
      return [
        FilteringTextInputFormatter.allow(RegExp(r'^\d+\.?\d{0,2}')),
      ];
    }
    if (fieldType == '0') {
      return [
        FilteringTextInputFormatter.digitsOnly,
      ];
    }
    if (isTitleOrNameField(fieldName, fieldType: fieldType)) {
      return [
        TitleCaseTextInputFormatter(),
      ];
    }

    return null;
  }

  /// Get maximum allowed length for field
  static int? getMaxLength(String? fieldType, {String? fieldName}) {
    if (isFreeSecret(fieldName, fieldType)) return null;
    if (isCardNumberField(fieldName)) return 19;
    if (isBankAccountField(fieldName)) return 18;
    if (isCvvField(fieldName)) return 4;
    if (isPinField(fieldName)) return 6;
    if (isBranchNumberField(fieldName)) return 12;
    if (isIfscField(fieldName)) return 11;
    if (isEngineNumberField(fieldName)) return 20;
    if (isLicensePlateField(fieldName)) return 15;
    if (isTaxNumberField(fieldName)) return 20;
    if (isDocumentNumberField(fieldName)) return 24;
    if (isPhoneField(fieldName, fieldType)) return 16;
    return null;
  }

  /// Build a robust validator function tailored to the specific field
  static String? Function(String?) getValidator(
    String? fieldType, {
    String? fieldName,
    bool isMandatory = true,
  }) {
    return (value) {
      final text = value?.trim() ?? '';
      final name = fieldName?.trim() ?? 'Value';

      // 1. Mandatory / Empty check
      if (text.isEmpty) {
        if (isMandatory) {
          return "Enter $name";
        }
        return null;
      }

      if (isFreeSecret(name, fieldType)) return null;

      // 2. Field-specific validations
      if (isCardNumberField(name)) {
        final digits = text.replaceAll(RegExp(r'\s+'), '');
        if (!RegExp(r'^\d+$').hasMatch(digits)) {
          return "Card number must contain only numbers";
        }
        if (digits.length < 13 || digits.length > 19) {
          return "Card number must be 13-19 digits";
        }
      } else if (isBankAccountField(name)) {
        if (!RegExp(r'^\d+$').hasMatch(text)) {
          return "Account number must contain only numbers";
        }
        if (text.length < 6 || text.length > 18) {
          return "Account number must be 6-18 digits";
        }
      } else if (isCvvField(name)) {
        if (!RegExp(r'^\d+$').hasMatch(text)) {
          return "CVV must contain only numbers";
        }
        if (text.length < 3 || text.length > 4) {
          return "CVV must be 3 or 4 digits";
        }
      } else if (isPinField(name)) {
        if (!RegExp(r'^\d+$').hasMatch(text)) {
          return "PIN must contain only numbers";
        }
        if (text.length < 4 || text.length > 6) {
          return "PIN must be 4 to 6 digits";
        }
      } else if (isBranchNumberField(name)) {
        if (!RegExp(r'^\d+$').hasMatch(text)) {
          return "Branch number must contain only numbers";
        }
      } else if (isIfscField(name)) {
        if (isSwiftField(name)) {
          if (text.length != 8 && text.length != 11) {
            return "SWIFT/BIC must be 8 or 11 characters (e.g. SBININBB)";
          }
        } else if (text.length != 11) {
          return "IFSC must be 11 characters (e.g. SBIN0001234)";
        }
      } else if (isEngineNumberField(name)) {
        final cleaned = text.replaceAll(RegExp(r'[\s-]+'), '').toUpperCase();
        final hasLetter = RegExp(r'[A-Z]').hasMatch(cleaned);
        final hasDigit = RegExp(r'[0-9]').hasMatch(cleaned);
        if (!RegExp(r'^[A-Z0-9]+$').hasMatch(cleaned) ||
            cleaned.length < 6 ||
            cleaned.length > 20 ||
            !hasLetter ||
            !hasDigit) {
          final isVinOrChassis = name.toLowerCase().contains('chassis') ||
              name.toLowerCase().contains('vin');
          return isVinOrChassis
              ? "Enter a valid chassis/VIN number (6-20 letters & digits)"
              : "Enter a valid engine number (6-20 letters & digits, e.g. K12MN4567890)";
        }
      } else if (isLicensePlateField(name)) {
        final cleaned = text.replaceAll(RegExp(r'[\s-]+'), '').toUpperCase();
        final hasLetter = RegExp(r'[A-Z]').hasMatch(cleaned);
        final hasDigit = RegExp(r'[0-9]').hasMatch(cleaned);
        if (!RegExp(r'^[A-Z0-9]+$').hasMatch(cleaned) ||
            cleaned.length < 4 ||
            cleaned.length > 12 ||
            !hasLetter ||
            !hasDigit) {
          return "Enter a valid license plate (e.g. GJ 01 AB 1234)";
        }
      } else if (isTaxNumberField(name)) {
        final cleaned = text.replaceAll(RegExp(r'[\s-]+'), '').toUpperCase();
        if (!RegExp(r'^[A-Z0-9]{6,20}$').hasMatch(cleaned)) {
          return "Enter a valid tax number (6-20 letters or digits)";
        }
      } else if (isDocumentNumberField(name)) {
        final cleaned = text.replaceAll(RegExp(r'[\s-]+'), '').toUpperCase();
        if (!RegExp(r'^[A-Z0-9]{5,24}$').hasMatch(cleaned)) {
          return "Enter a valid number (5-24 letters or digits)";
        }
      } else if (isPhoneField(name, fieldType)) {
        final digitsOnly = text.replaceAll(RegExp(r'[^\d]'), '');
        if (digitsOnly.length < 7 || digitsOnly.length > 15) {
          return "Enter a valid phone number (7-15 digits)";
        }
      } else if (isEmailField(name, fieldType)) {
        final emailRegex = RegExp(
            r"^[\w.!#$%&'*+/=?^`{|}~-]+@[\w\-]+(\.[\w\-]+)+$");
        if (!emailRegex.hasMatch(text)) {
          return "Enter a valid email address";
        }
      } else if (isUrlField(name, fieldType)) {
        final urlRegex = RegExp(
            r'^(https?:\/\/)?(www\.)?[-a-zA-Z0-9@:%._\+~#=]{1,256}\.[a-zA-Z0-9()]{1,6}\b([-a-zA-Z0-9()@:%_\+.~#?&//=]*)$');
        if (!urlRegex.hasMatch(text)) {
          return "Enter a valid URL (e.g. https://...)";
        }
      } else if (isAmountField(name)) {
        final amountRegex = RegExp(r'^\d+(\.\d{1,2})?$');
        if (!amountRegex.hasMatch(text)) {
          return "Enter a valid amount (e.g. 100 or 100.50)";
        }
      } else if (fieldType == '0') {
        if (!RegExp(r'^\d+$').hasMatch(text)) {
          return "Enter a valid number";
        }
      }

      return null;
    };
  }
}
