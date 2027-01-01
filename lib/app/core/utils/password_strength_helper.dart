import 'dart:math';
import 'package:flutter/material.dart';

class PasswordStrengthResult {
  final int score; // 0 to 4
  final double percent; // 0.0 to 1.0
  final String label;
  final Color color;
  final List<String> tips;

  PasswordStrengthResult({
    required this.score,
    required this.percent,
    required this.label,
    required this.color,
    required this.tips,
  });
}

class PasswordAuditResult {
  final int total;
  final int weakCount;
  final int fairCount;
  final int strongCount;
  final int duplicateCount;

  PasswordAuditResult({
    required this.total,
    required this.weakCount,
    required this.fairCount,
    required this.strongCount,
    required this.duplicateCount,
  });
}

class PasswordStrengthHelper {
  static const String _lowercase = 'abcdefghijklmnopqrstuvwxyz';
  static const String _uppercase = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ';
  static const String _numbers = '0123456789';
  static const String _symbols = '!@#\$%^&*()-_=+[]{}|;:,.<>?';

  static PasswordStrengthResult checkStrength(String password) {
    if (password.isEmpty) {
      return PasswordStrengthResult(
        score: 0,
        percent: 0.0,
        label: "Empty",
        color: Colors.grey,
        tips: ["Enter a password"],
      );
    }

    int score = 0;
    List<String> tips = [];

    // Length check
    if (password.length >= 8) score++;
    if (password.length >= 12) score++;
    if (password.length < 8) {
      tips.add("Use at least 8 characters");
    }

    // Complexity checks
    bool hasLower = password.contains(RegExp(r'[a-z]'));
    bool hasUpper = password.contains(RegExp(r'[A-Z]'));
    bool hasDigits = password.contains(RegExp(r'[0-9]'));
    bool hasSpecial = password.contains(RegExp(r'[!@#\$%^&*(),.?":{}|<>_\-=+\[\]\\;/~`]'));

    int complexityCount = 0;
    if (hasLower) complexityCount++;
    if (hasUpper) complexityCount++;
    if (hasDigits) complexityCount++;
    if (hasSpecial) complexityCount++;

    if (complexityCount >= 3) score++;
    if (complexityCount == 4 && password.length >= 10) score++;

    if (!hasUpper) tips.add("Add uppercase letters");
    if (!hasDigits) tips.add("Add numbers");
    if (!hasSpecial) tips.add("Add symbols (@, #, \$, etc.)");

    // Clamp score between 0 and 4
    score = score.clamp(0, 4);

    String label;
    Color color;
    double percent;

    switch (score) {
      case 0:
        label = "Very Weak";
        color = const Color(0xFFEF4444); // Red
        percent = 0.2;
        break;
      case 1:
        label = "Weak";
        color = const Color(0xFFF97316); // Orange
        percent = 0.4;
        break;
      case 2:
        label = "Fair";
        color = const Color(0xFFEAB308); // Yellow
        percent = 0.6;
        break;
      case 3:
        label = "Strong";
        color = const Color(0xFF10B981); // Emerald
        percent = 0.8;
        break;
      case 4:
      default:
        label = "Very Strong";
        color = const Color(0xFF06B6D4); // Cyan
        percent = 1.0;
        break;
    }

    return PasswordStrengthResult(
      score: score,
      percent: percent,
      label: label,
      color: color,
      tips: tips,
    );
  }

  static String generatePassword({
    int length = 16,
    bool uppercase = true,
    bool lowercase = true,
    bool numbers = true,
    bool symbols = true,
  }) {
    String pool = '';
    List<String> guaranteedChars = [];
    final random = Random.secure();

    if (lowercase) {
      pool += _lowercase;
      guaranteedChars.add(_lowercase[random.nextInt(_lowercase.length)]);
    }
    if (uppercase) {
      pool += _uppercase;
      guaranteedChars.add(_uppercase[random.nextInt(_uppercase.length)]);
    }
    if (numbers) {
      pool += _numbers;
      guaranteedChars.add(_numbers[random.nextInt(_numbers.length)]);
    }
    if (symbols) {
      pool += _symbols;
      guaranteedChars.add(_symbols[random.nextInt(_symbols.length)]);
    }

    if (pool.isEmpty) {
      pool = _lowercase + _numbers;
      guaranteedChars.add(_lowercase[random.nextInt(_lowercase.length)]);
      guaranteedChars.add(_numbers[random.nextInt(_numbers.length)]);
    }

    List<String> passwordChars = List.from(guaranteedChars);
    for (int i = passwordChars.length; i < length; i++) {
      passwordChars.add(pool[random.nextInt(pool.length)]);
    }

    passwordChars.shuffle(random);
    return passwordChars.join('');
  }

  static PasswordAuditResult auditPasswords(List<String> passwords) {
    if (passwords.isEmpty) {
      return PasswordAuditResult(
        total: 0,
        weakCount: 0,
        fairCount: 0,
        strongCount: 0,
        duplicateCount: 0,
      );
    }

    int weak = 0;
    int fair = 0;
    int strong = 0;
    Map<String, int> freq = {};

    for (var pwd in passwords) {
      if (pwd.trim().isEmpty) continue;
      freq[pwd] = (freq[pwd] ?? 0) + 1;

      var res = checkStrength(pwd);
      if (res.score <= 1) {
        weak++;
      } else if (res.score == 2) {
        fair++;
      } else {
        strong++;
      }
    }

    int duplicateCount = 0;
    freq.forEach((pwd, count) {
      if (count > 1) {
        duplicateCount += (count - 1);
      }
    });

    return PasswordAuditResult(
      total: passwords.length,
      weakCount: weak,
      fairCount: fair,
      strongCount: strong,
      duplicateCount: duplicateCount,
    );
  }
}
