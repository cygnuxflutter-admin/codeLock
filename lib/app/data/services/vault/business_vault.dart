import 'package:code_lock/app/data/models/get_catmain.dart';
import 'package:code_lock/app/data/models/get_description.dart';
import 'package:code_lock/app/data/models/get_titles.dart';
import 'package:code_lock/app/data/services/vault/vault_insights_service.dart';
import 'package:flutter/material.dart';

class BusinessType {
  final String name;
  final String subtitle;
  final IconData icon;
  final List<QuickTemplateField> fields;

  const BusinessType(this.name, this.subtitle, this.icon, this.fields);
}

/// Business papers, kept as ordinary records in one "Business" category, so
/// they are encrypted, searched and backed up like everything else.
class BusinessVault {
  /// Fields a record gets when it is added from the category itself.
  static const QuickTemplatePreset category = QuickTemplatePreset(
    id: 'business',
    title: 'Business',
    subtitle: 'GST, licences and digital signature',
    categoryName: 'Business',
    imgId: 'i8',
    matchKeywords: ['business'],
    icon: Icons.storefront_rounded,
    fields: [
      QuickTemplateField(name: 'Registration Number', fieldType: 1),
      QuickTemplateField(name: 'Valid To', fieldType: 6),
      QuickTemplateField(name: 'Portal User Name', fieldType: 1),
      QuickTemplateField(name: 'Portal Password', fieldType: 2),
      QuickTemplateField(name: 'Notes', fieldType: 10),
    ],
  );

  static const List<BusinessType> types = [
    BusinessType('Digital signature', 'Certificate dates and token password',
        Icons.draw_outlined, [
      QuickTemplateField(name: 'Name On Certificate', fieldType: 1),
      QuickTemplateField(name: 'Issued By', fieldType: 1),
      // Not "Valid From": the expiry check would read it as an end date.
      QuickTemplateField(name: 'Start Date', fieldType: 6),
      QuickTemplateField(name: 'Valid To', fieldType: 6),
      QuickTemplateField(name: 'USB Token Password', fieldType: 2),
    ]),
    BusinessType('GST registration', 'Number and portal login',
        Icons.receipt_long_outlined, [
      QuickTemplateField(name: 'GSTIN', fieldType: 1),
      QuickTemplateField(name: 'Business Name', fieldType: 1),
      QuickTemplateField(name: 'Portal User Name', fieldType: 1),
      QuickTemplateField(name: 'Portal Password', fieldType: 2),
    ]),
    BusinessType('Licence', 'Shop, trade, food or other licence',
        Icons.workspace_premium_outlined, [
      QuickTemplateField(name: 'Licence Number', fieldType: 1),
      QuickTemplateField(name: 'Issued By', fieldType: 1),
      QuickTemplateField(name: 'Valid To', fieldType: 6),
    ]),
    BusinessType('Business bank account', 'Current account details',
        Icons.account_balance_outlined, [
      QuickTemplateField(name: 'Account Number', fieldType: 0),
      QuickTemplateField(name: 'IFSC Code', fieldType: 1),
      QuickTemplateField(name: 'Bank Helpline', fieldType: 4),
    ]),
    BusinessType('Monthly date', 'A date you set, such as a GST return',
        Icons.event_repeat_rounded, [
      QuickTemplateField(
          name: VaultInsightsService.monthlyDueDayField, fieldType: 0),
      QuickTemplateField(name: 'Notes', fieldType: 10),
    ]),
  ];

  static List<TitleModel> records(
      List<TitleModel> titles, List<CatMainModel> categories) {
    final match =
        VaultInsightsService.findMatchingCategory(category, categories);
    if (match == null) return const [];
    return titles.where((t) => t.catId == match.catId).toList();
  }

  /// The end date, or next monthly date, of a record.
  static DateTime? dateOf(
      String? titleId, List<DescriptionModel> descriptions, DateTime now) {
    for (final field in descriptions) {
      if (field.titleId != titleId) continue;
      final name = (field.subName ?? '').toLowerCase();
      final value = (field.value?.text ?? '').trim();
      if (name == VaultInsightsService.monthlyDueDayField.toLowerCase()) {
        final next = VaultInsightsService.nextMonthlyDate(value, now);
        if (next != null) return next;
      } else if (name.contains('valid') || name.contains('expir')) {
        final date = VaultInsightsService.parseFlexibleDate(value);
        if (date != null) return date;
      }
    }
    return null;
  }

  static int daysUntil(DateTime date, DateTime now) =>
      DateTime.utc(date.year, date.month, date.day)
          .difference(DateTime.utc(now.year, now.month, now.day))
          .inDays;

  static String daysLabel(int days) {
    if (days < 0) return 'Expired';
    if (days == 0) return 'Today';
    return days == 1 ? '1 day' : '$days days';
  }
}
