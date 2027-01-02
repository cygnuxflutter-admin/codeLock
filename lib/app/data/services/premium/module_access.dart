import 'dart:convert';
import 'dart:math';

import 'package:code_lock/app/data/database/app_database.dart';
import 'package:code_lock/app/data/database/database_helper.dart';
import 'package:code_lock/app/data/services/storage/shared_pref.dart';
import 'package:code_lock/app/data/services/premium/premium_service.dart';
import 'package:code_lock/app/data/services/config/remote_config_service.dart';
import 'package:flutter/foundation.dart';

/// What the admin panel can limit. [key] is the name used there.
enum AppModule {
  newRecord('new_record', 'New records', 'record'),
  newCategory('new_category', 'New categories', 'category', 'categories'),
  newField('new_field', 'Fields in a category', 'field'),
  business('business_vault', 'Business records', 'record'),
  backup('backup_export', 'Backup and export', 'backup'),
  restore('restore', 'Restoring a backup', 'restore'),
  numberChange('change_number_all', 'Change a number everywhere', 'change'),
  lockedCategory(
      'locked_category', 'Locked categories', 'category', 'categories');

  const AppModule(this.key, this.label, this.one, [this._many]);

  final String key;
  final String label;
  final String one;
  final String? _many;

  String get many => _many ?? '${one}s';

  String count(int number, {bool more = false}) =>
      '$number ${more ? 'more ' : ''}${number == 1 ? one : many}';
}

/// What gives a free user more.
enum UnlockWith { both, ad, premium }

/// What a free user gets of one module.
class ModuleRule {
  const ModuleRule.free() : this.limited(null);
  const ModuleRule.premium() : this.limited(0, unlockWith: UnlockWith.premium);
  const ModuleRule.limited(this.free,
      {this.unlockWith = UnlockWith.both,
      this.adsNeeded = 1,
      this.perAd = 1,
      this.maxAds,
      this.resetDays,
      this.isEveryTime = false});

  /// Null for no limit.
  final int? free;

  final UnlockWith unlockWith;

  /// Videos to watch for one unlock, and how much that adds.
  final int adsNeeded;
  final int perAd;

  /// Most videos. Null for no limit.
  final int? maxAds;

  /// Counting starts again after this many days. Null for never.
  final int? resetDays;

  /// A locked category asks for its videos at each opening, not only once.
  final bool isEveryTime;

  static const Map<AppModule, ModuleRule> _defaults = {
    AppModule.newRecord: ModuleRule.free(),
    AppModule.newCategory: ModuleRule.limited(1, maxAds: 3),
    AppModule.newField: ModuleRule.limited(3, maxAds: 3),
    AppModule.business: ModuleRule.limited(1, maxAds: 3),
    AppModule.backup: ModuleRule.free(),
    AppModule.restore: ModuleRule.limited(0, adsNeeded: 2),
    AppModule.numberChange: ModuleRule.premium(),
    AppModule.lockedCategory: ModuleRule.limited(0),
  };

  /// The rule published in the panel, or the one the app came with. While
  /// Premium is hidden, a video opens everything.
  static ModuleRule of(AppModule module) {
    final rule = _published(module);
    if (rule.free == null || RemoteConfigService.instance.isPremiumVisible) {
      return rule;
    }
    return ModuleRule.limited(rule.free,
        unlockWith: UnlockWith.ad,
        adsNeeded: rule.adsNeeded,
        perAd: rule.perAd,
        resetDays: rule.resetDays,
        isEveryTime: rule.isEveryTime);
  }

  static ModuleRule _published(AppModule module) {
    try {
      final all = jsonDecode(RemoteConfigService.instance.moduleAccessRaw);
      final rule = all[module.key];
      int? number(String key) => (rule[key] as num?)?.toInt();
      switch (rule['access']) {
        case 'free':
          return const ModuleRule.free();
        case 'premium':
          return const ModuleRule.premium();
        case 'limited':
          final unlockWith = UnlockWith.values.firstWhere(
              (way) => way.name == rule['unlock'],
              orElse: () => UnlockWith.both);
          // Without videos there is nothing to ask for again.
          final isEveryTime = module == AppModule.lockedCategory &&
              rule['every_time'] == true &&
              unlockWith != UnlockWith.premium;
          return ModuleRule.limited(number('free')!,
              isEveryTime: isEveryTime,
              unlockWith: unlockWith,
              adsNeeded: max(1, number('ads_needed') ?? 1),
              perAd: number('per_ad')!,
              maxAds: number('max_ads'),
              resetDays: isEveryTime ? null : number('reset_days'));
      }
    } catch (_) {
      // Not published yet, or not readable.
    }
    return _defaults[module]!;
  }
}

class ModuleCheck {
  const ModuleCheck(
      {required this.isAllowed,
      this.adsLeft = 0,
      this.freeAgainInDays,
      this.hasRecords = false});

  final bool isAllowed;

  /// Videos until the next unlock. 0 when no video gives one.
  final int adsLeft;
  final int? freeAgainInDays;

  /// The locked category has records of the user in it.
  final bool hasRecords;
}

/// Counts what a free user added since limits came. What was in the vault
/// before is not counted, and no saved record is ever locked: a limit only
/// stops adding more, and a category with records in it stays open. Only when
/// the panel asks for a video every time, a category that was opened with one
/// asks again, also with records in it.
class ModuleAccess {
  ModuleAccess._();

  @visibleForTesting
  static DateTime Function() now = DateTime.now;

  static Map<String, dynamic> _all() {
    try {
      return Map<String, dynamic>.from(
          jsonDecode(LocalData.getText(SharedKey.moduleUse)) as Map);
    } catch (_) {
      return {};
    }
  }

  static String _name(AppModule module, String scope) =>
      scope.isEmpty ? module.key : '${module.key}:$scope';

  /// {used, ids, ads, since}, already empty again if its days are over.
  static Map<String, dynamic> _entry(AppModule module, String scope) {
    final entry = _all()[_name(module, scope)];
    if (entry is! Map) return {};
    final days = ModuleRule.of(module).resetDays;
    final since =
        DateTime.fromMillisecondsSinceEpoch(entry['since'] as int? ?? 0);
    final age = now().difference(since);
    // A clock that was wrong must not keep the user out for years.
    if (days != null && (age.isNegative || age >= Duration(days: days))) {
      return {};
    }
    return Map<String, dynamic>.from(entry);
  }

  static Future<void> _save(
      AppModule module, String scope, Map<String, dynamic> entry) {
    entry['since'] ??= now().millisecondsSinceEpoch;
    return LocalData.setText(SharedKey.moduleUse,
        jsonEncode(_all()..[_name(module, scope)] = entry));
  }

  static const Map<AppModule, List<String>> _tables = {
    AppModule.newCategory: [Tables.catMain, 'CAT_ID'],
    AppModule.newField: [Tables.subCat, 'SUB_ID'],
    AppModule.business: [Tables.titles, 'TITLE_ID'],
  };

  /// The added things that are still in the vault. Deleting one gives its
  /// place back.
  static Future<int> _stillThere(AppModule module, Set<String> ids) async {
    final table = _tables[module];
    if (ids.isEmpty || table == null) return ids.length;
    try {
      final rows = await AppDataBase().query(table[0]);
      return rows.where((row) => ids.contains('${row[table[1]]}')).length;
    } catch (_) {
      return ids.length;
    }
  }

  /// The six at the end of the list every vault starts with.
  static const List<String> _lockedAtFirst = [
    'F_1504089183552533', // Insurance
    'F_1504089248526616', // Logins
    'F_1504089450645155', // Prescriptions
    'F_1504089494579229', // Tax
    'F_1504089660460107', // Web Logins
    'F_1504089740577283', // Passport
  ];

  static bool _hasLimits(ModuleRule rule) =>
      PremiumService.isSold &&
      !PremiumService.instance.isActive.value &&
      rule.free != null;

  static int _unlocked(ModuleRule rule, Map<String, dynamic> entry) =>
      rule.free! + (entry['ads'] as int? ?? 0) ~/ rule.adsNeeded * rule.perAd;

  /// Whether a category shows a lock.
  static bool isCategoryLocked(String? catId, {required bool hasRecords}) {
    final rule = ModuleRule.of(AppModule.lockedCategory);
    if (catId == null || !_hasLimits(rule)) return false;
    if (hasRecords && !rule.isEveryTime) return false;
    List locked = _lockedAtFirst;
    try {
      locked = jsonDecode(RemoteConfigService.instance.lockedCategoriesRaw);
    } catch (_) {
      // Not published yet, or not readable.
    }
    if (!locked.contains(catId)) return false;
    final entry = _entry(AppModule.lockedCategory, catId);
    final unlocked = _unlocked(rule, entry);
    // Its records were there before the lock.
    if (hasRecords && unlocked == 0) return false;
    return (rule.isEveryTime ? entry['used'] as int? ?? 0 : 0) >= unlocked;
  }

  /// Whether one more is allowed. [pending] are added on screen but not saved
  /// yet, [removed] are to be deleted with the same save.
  static Future<ModuleCheck> check(AppModule module,
      {String scope = '',
      int pending = 0,
      Iterable<String> removed = const []}) async {
    final rule = ModuleRule.of(module);
    final isLock = module == AppModule.lockedCategory;
    final hasRecords = isLock &&
        isCategoryLocked(scope, hasRecords: false) &&
        await vaultHasRecords(catId: scope);
    if (!_hasLimits(rule) ||
        module == AppModule.restore && !await vaultHasRecords() ||
        isLock && !isCategoryLocked(scope, hasRecords: hasRecords)) {
      return const ModuleCheck(isAllowed: true);
    }
    final entry = _entry(module, scope);
    final ids = {...?(entry['ids'] as List?)?.cast<String>()}
      ..removeAll(removed);
    final used =
        (entry['used'] as int? ?? 0) + await _stillThere(module, ids) + pending;
    final ads = entry['ads'] as int? ?? 0;
    final adsLeft = rule.adsNeeded - ads % rule.adsNeeded;
    final mayWatch = rule.unlockWith != UnlockWith.premium &&
        (rule.maxAds == null || ads + adsLeft <= rule.maxAds!);
    final days = rule.resetDays;
    return ModuleCheck(
      isAllowed: used < _unlocked(rule, entry),
      adsLeft: mayWatch ? adsLeft : 0,
      hasRecords: hasRecords,
      freeAgainInDays: days == null || entry['since'] == null
          ? null
          : ((Duration(days: days) -
                          now().difference(DateTime.fromMillisecondsSinceEpoch(
                              entry['since'] as int)))
                      .inMinutes /
                  Duration.minutesPerDay)
              .ceil(),
    );
  }

  /// Counts what was really added or done. [ids] are the new rows; without
  /// them it counts one time.
  static Future<void> use(AppModule module,
      {String scope = '', List<String>? ids}) async {
    if (!PremiumService.isSold || PremiumService.instance.isActive.value) {
      return;
    }
    final entry = _entry(module, scope);
    if (ids == null) {
      entry['used'] = (entry['used'] as int? ?? 0) + 1;
    } else {
      entry['ids'] = [...?(entry['ids'] as List?), ...ids];
    }
    await _save(module, scope, entry);
  }

  /// Uses up the videos watched for a category that asks every time.
  static Future<void> categoryOpened(String catId) async {
    if (!ModuleRule.of(AppModule.lockedCategory).isEveryTime ||
        _entry(AppModule.lockedCategory, catId)['ads'] == null) {
      return;
    }
    await use(AppModule.lockedCategory, scope: catId);
  }

  static Future<void> adWatched(AppModule module, {String scope = ''}) {
    final entry = _entry(module, scope);
    entry['ads'] = (entry['ads'] as int? ?? 0) + 1;
    return _save(module, scope, entry);
  }

  /// Fields of a category that has no ID until it is saved.
  static const String unsaved = 'new';

  /// Saves a new category under its ID, with the videos watched for it.
  static Future<void> categorySaved(String catId, List<String> fieldIds) async {
    await use(AppModule.newCategory, ids: [catId]);
    final all = _all();
    final entry = all.remove(_name(AppModule.newField, unsaved));
    if (entry != null) all[_name(AppModule.newField, catId)] = entry;
    await LocalData.setText(SharedKey.moduleUse, jsonEncode(all));
    await use(AppModule.newField, scope: catId, ids: fieldIds);
  }

  /// A vault that cannot be read counts as empty: restoring repairs it.
  static Future<bool> vaultHasRecords({String? catId}) async {
    try {
      return (await AppDataBase().query(Tables.titles))
          .any((row) => catId == null || row['CAT_ID'] == catId);
    } catch (_) {
      return false;
    }
  }
}
