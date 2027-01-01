import 'dart:async';

import 'package:code_lock/app/routes/app_routes.dart';
import 'package:code_lock/app/core/utils/detect_timer.dart';
import 'package:code_lock/app/data/models/get_titles.dart';
import 'package:code_lock/app/data/database/app_database.dart';
import 'package:code_lock/app/data/database/database_helper.dart';
import 'package:code_lock/app/data/models/get_subcat.dart';
import 'package:code_lock/app/modules/home/home_screen_controller.dart';
import 'package:code_lock/app/modules/passcode/master_password_screen.dart';
import 'package:code_lock/app/modules/safety/simple_mode.dart';
import 'package:code_lock/app/modules/assistant/assistant_agreement.dart';
import 'package:code_lock/app/data/services/assistant/assistant_command.dart';
import 'package:code_lock/app/data/services/assistant/assistant_language.dart';
import 'package:code_lock/app/data/services/assistant/assistant_settings.dart';
import 'package:code_lock/app/data/services/assistant/assistant_talk.dart';
import 'package:code_lock/app/data/services/assistant/record_drafter.dart';
import 'package:code_lock/app/data/services/assistant/record_reader.dart';
import 'package:code_lock/app/data/services/assistant/secret_words.dart';
import 'package:code_lock/app/data/services/assistant/vault_assistant_service.dart';
import 'package:code_lock/app/data/services/vault/vault_insights_service.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'package:code_lock/app/modules/assistant/chat_entry.dart';

/// What the assistant knows, answers and changes. The conversation lives only in
/// this controller's memory, and ends with the screen.
class VaultAssistantController extends GetxController
    with WidgetsBindingObserver {
  VaultAssistantController(
      {AppDataBase? appDataBase, required this.showMessage})
      : _database = appDataBase ?? AppDataBase();

  final AppDataBase _database;

  /// Shows a short message at the bottom of the screen.
  final void Function(String message) showMessage;

  final HomeScreenController vault = Get.isRegistered<HomeScreenController>()
      ? Get.find<HomeScreenController>()
      : Get.put(HomeScreenController());
  final TextEditingController input = TextEditingController();
  final ScrollController scroll = ScrollController();
  final FocusNode inputFocus = FocusNode();
  final List<ChatEntry> chat = [];

  static const _maxLength = 1000;

  /// Values the user chose to show, as "entry/record/field" positions.
  final Set<String> revealed = {};

  /// The language of the last question. English until one tells.
  AssistantLanguage chatLanguage = AssistantLanguage.english;

  /// The phone's language, for questions that fit several languages.
  static String get _phoneLanguage {
    final locale = WidgetsBinding.instance.platformDispatcher.locale;
    final isTraditional = locale.scriptCode == 'Hant' ||
        const {'TW', 'HK', 'MO'}.contains(locale.countryCode);
    if (locale.languageCode == 'zh') return isTraditional ? 'zh-Hant' : 'zh';
    return const {
          'nb': 'no',
          'nn': 'no',
          'iw': 'he',
          'in': 'id',
          'tl': 'fil'
        }[locale.languageCode] ??
        locale.languageCode;
  }

  VaultAssistantService get assistant => VaultAssistantService(
        language: chatLanguage,
        titles: vault.titles,
        descriptions: vault.descriptions,
        insights: vault.insights.value ??
            VaultInsightsService.buildSummary(
              titles: vault.titles,
              descriptions: vault.descriptions,
            ),
        categoryNameFor: vault.categoryNameFor,
      );

  @override
  void onInit() {
    super.onInit();
    WidgetsBinding.instance.addObserver(this);
    MasterPassword.timesShown.addListener(_forgetSecrets);
  }

  bool isAllowed = AssistantAgreement.isAllowed;

  Future<void> allow() async {
    detectOnTap();
    await AssistantAgreement.set(true);
    _change(() => isAllowed = true);
  }

  @override
  void onClose() {
    WidgetsBinding.instance.removeObserver(this);
    MasterPassword.timesShown.removeListener(_forgetSecrets);
    inputFocus.dispose();
    input.dispose();
    scroll.dispose();
    super.onClose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed && revealed.isNotEmpty) {
      _change(revealed.clear);
    }
  }

  void _change(VoidCallback work) {
    if (isClosed) return;
    work();
    update();
  }

  void chooseOption(SettingChange change, String option) {
    detectOnTap();
    _change(() => change.to = option);
  }

  /// Shows or hides the value at [position].
  void toggleRevealed(String position) {
    detectOnTap();
    _change(() {
      if (!revealed.remove(position)) revealed.add(position);
    });
  }

  /// The lock is on screen: nothing secret may wait under it.
  void _forgetSecrets() {
    if (isClosed) return;
    _change(() {
      revealed.clear();
      input.clear();
      for (final entry in chat) {
        if (!entry.holdsSecret) continue;
        entry.draft = null;
        entry.edit = null;
        entry.outcome = entry.language.text(AssistantText.cleared);
      }
    });
  }

  void _add(String question, AssistantReply reply,
      {RecordDraft? draft,
      SettingChange? change,
      RecordEdit? edit,
      RecordDelete? delete}) {
    _change(() {
      revealed.clear();
      chat.add(ChatEntry(question, reply, chatLanguage,
          draft: draft, change: change, edit: edit, delete: delete));
    });
    _scrollDown();
  }

  void _scrollDown() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!scroll.hasClients) return;
      scroll.animateTo(
        scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  void send() {
    detectOnTap();
    final question = input.text.trim();
    if (question.isEmpty) return;
    // Never cut: half a password would look like a whole one.
    if (question.length > _maxLength) {
      showMessage(
          'This text is too long. Send up to $_maxLength characters at a time.');
      return;
    }
    input.clear();
    ask(question);
  }

  Future<void> ask(String text) async {
    // Pasted text can have several lines.
    final question = text.replaceAll(RegExp(r'\s*[\r\n]+\s*'), ' ').trim();
    chatLanguage = AssistantTalk.languageOf(question,
        current: chatLanguage,
        names: assistant.nameWords,
        phone: _phoneLanguage);
    final language = chatLanguage;
    final talk = AssistantTalk(question, language);
    // Someone who may be in danger gets an answer to that, whatever else the
    // words could mean.
    final isCrisis = assistant.feelingIn(question, talk) == TalkTopic.crisis;
    var request = isCrisis ? null : RecordRequest.parse(question, language);
    if (request == null && talk.appQuestion == TalkTopic.howToAdd) {
      request = RecordRequest.parseHowTo(question, language);
    }
    // "How do I save a password" asks how, as long as no value was typed.
    if (request != null &&
        (talk.isOnlyAsking ||
            talk.isHowTo &&
                talk.appQuestion == TalkTopic.howToAdd &&
                request.lines.isEmpty &&
                request.secrets.isEmpty)) {
      request = null;
    }
    if (request == null) {
      if (!isCrisis && _askCommand(question, assistant, talk)) return;
      chatLanguage = talk.language;
      await _answer(question);
      return;
    }
    final name = request.title;
    // The title can tell the type too, as in "add home wifi".
    final kind = RecordReader([name, ...request.lines]).kind ??
        (request.secrets.containsKey(SecretKind.cardCode)
            ? DocumentKind.card
            : DocumentKind.login);
    final place = (await _drafter())
        .placeFor(kind, request.lines, secrets: request.secrets);
    final hasNoField = place != null &&
        request.secrets.keys.any((kind) => !place.heldSecrets.contains(kind));
    if (isClosed) return;
    // The typed text may hold a password, so the chat shows only the name.
    final shownName = SecretWords.hideLoose(name);
    _add(
      language
          .text(AssistantText.add, {'name': name.isEmpty ? '…' : shownName}),
      AssistantReply([
        ..._placeTexts(place, language),
        if (request.isSecretUnclear) language.text(AssistantText.unclearSecret),
        if (shownName != name) language.text(AssistantText.nameWarning),
        if (hasNoField) language.text(AssistantText.noField),
        language.text(AssistantText.checkFirst),
      ].join(' ')),
      draft: RecordDraft(
          RecordPrefill(name, request.lines, secrets: request.secrets), place),
    );
  }

  Future<void> _answer(String question) async {
    final assistant = this.assistant, language = chatLanguage;
    final shown = assistant.shown(question);
    var reply = assistant.answer(question);
    if (!reply.offersNew) {
      _add(shown, reply);
      return;
    }
    final draft =
        RecordDraft.blank((await _drafter()).placeFor(reply.newKind, const []));
    if (isClosed) return;
    final newType = draft.place?.newType;
    if (newType != null) {
      final text = language.text(AssistantText.newType, {
        'type': newType.categoryName,
        'button': draft.buttonIn(language),
      });
      reply = AssistantReply('${reply.text}\n\n$text');
    }
    _add(shown, reply, draft: draft);
  }

  // --------------------------------------------------------------- commands

  /// Whether [question] asks to delete or change something.
  bool _askCommand(
      String question, VaultAssistantService assistant, AssistantTalk talk) {
    final language = chatLanguage;
    final named = assistant.recordsNamedIn(question);
    final words = SettingRequest.wordsIn(
        language.tokensOf(question, isCommand: true), language);
    bool has(AssistantWord word) => words.any((about) => about.contains(word));
    // "How do I delete a record" wants to know how, and names none.
    final isHowTo = named.isEmpty &&
        const {TalkTopic.howToDelete, TalkTopic.howToChange}
            .contains(talk.appQuestion);

    if (isHowTo) return false;
    if (has(AssistantWord.delete) && !has(AssistantWord.password) ||
        has(AssistantWord.delete) && named.isNotEmpty) {
      _askDelete(question, named, assistant);
      return true;
    }
    if (named.isEmpty) {
      final request =
          SettingRequest.parse(question, language, names: assistant.nameWords);
      if (request != null) {
        _addSetting(assistant.shown(question), request);
        return true;
      }
    }
    // Simple mode can hide editing, and then the assistant does not edit either.
    if (!has(AssistantWord.edit) || SimpleMode.blocksEdit) {
      return false;
    }
    final isNegated = has(AssistantWord.negation);
    var request =
        isNegated ? null : RecordRequest.parseChange(question, language);
    // The value is not clear, but one record is meant: its form opens as saved.
    if (request == null && !isNegated && named.length == 1) {
      request = const RecordRequest('', []);
    }
    if (request == null) {
      if (named.isEmpty) return false;
      _add(
        assistant.shown(question),
        AssistantReply(language.text(AssistantText.setUnclear), records: [
          for (final title in named)
            AssistantRecord(
                title: title, note: vault.categoryNameFor(title.catId)),
        ]),
      );
      return true;
    }
    final called = assistant.recordsCalled(request.title);
    final choices = called.value.isNotEmpty ? called.value : named;
    if (choices.isEmpty) {
      final name = SecretWords.hideLoose(request.title);
      _add(
        assistant.shown(question),
        AssistantReply(name.isEmpty
            ? '${language.text(AssistantText.setUnclear)} '
                '${language.text(AssistantText.findHelp)}'
            : language.text(AssistantText.notFound, {'name': name})),
      );
      return true;
    }
    if (called.key || request.title.isEmpty && choices.length == 1) {
      final edit = _editOf(choices.first, request);
      _add(assistant.shown(question), _editReply(edit, language), edit: edit);
    } else {
      _add(
        assistant.shown(question),
        AssistantReply(language.text(AssistantText.editWhich)),
        edit: RecordEdit(request, choices: choices),
      );
    }
    return true;
  }

  /// Shows what would be deleted. Only a tap on the button there deletes it, and
  /// only one record.
  void _askDelete(String question, List<TitleModel> named,
      VaultAssistantService assistant) {
    final language = chatLanguage;
    // Simple mode can hide Delete, and then the assistant does not delete either.
    final isHidden = SimpleMode.blocksEdit;
    final request = isHidden
        ? null
        : DeleteRequest.parse(question, language, recordName: {
            for (final title in named) ...assistant.wordsOf(title),
          });
    if (request == null) {
      _add(
        assistant.shown(question),
        AssistantReply(language.text(AssistantText.noDelete), records: [
          for (final title in named)
            AssistantRecord(
                title: title, note: vault.categoryNameFor(title.catId)),
        ]),
      );
      return;
    }
    final choices =
        named.isNotEmpty ? named : assistant.recordsCalled(request.name).value;
    if (choices.isEmpty) {
      _add(
        assistant.shown(question),
        AssistantReply(language.text(AssistantText.notFound,
            {'name': SecretWords.hideLoose(request.name)})),
      );
    } else if (named.length == 1 && request.isClear) {
      _add(assistant.shown(question), _deleteReply(named.single, language),
          delete: RecordDelete(record: named.single));
    } else {
      _add(
        assistant.shown(question),
        AssistantReply(language.text(AssistantText.delWhich)),
        delete: RecordDelete(choices: choices),
      );
    }
  }

  AssistantReply _deleteReply(TitleModel record, AssistantLanguage language) =>
      AssistantReply(
        language.text(
            AssistantText.delAsk, {'name': record.titleName?.trim() ?? ''}),
        records: [
          AssistantRecord(
              title: record, note: vault.categoryNameFor(record.catId)),
        ],
      );

  void chooseDelete(ChatEntry entry, TitleModel record) {
    detectOnTap();
    if (entry.delete == null) return;
    _change(() {
      entry.delete = RecordDelete(record: record);
      entry.reply = _deleteReply(record, entry.language);
    });
  }

  Future<void> confirmDelete(ChatEntry entry) async {
    detectOnTap();
    final record = entry.delete?.record;
    if (record == null || entry.isBusy) return;
    inputFocus.unfocus();
    entry.isBusy = true;
    final database = _database;
    final language = entry.language;
    final name = record.titleName?.trim() ?? '';
    try {
      final now = await _rowsOf(database, Tables.titles, record.titleId);
      // Renamed since the question: the user agreed to something else.
      final isSame =
          now.isNotEmpty && '${now.first['TITLE_NAME']}'.trim() == name;
      final deleted =
          isSame ? await database.deleteRecord(record.titleId!) : null;
      await vault.getCatMainData();
      await vault.getTitleData();
      if (isClosed) return;
      _change(() {
        entry.delete = null;
        if (deleted == null) {
          entry.reply = AssistantReply(language.text(
              now.isEmpty ? AssistantText.notFound : AssistantText.noDelete,
              {'name': name}));
          return;
        }
        _forgetRecord(record.titleId!, name, language);
        entry.reply = AssistantReply(
            language.text(AssistantText.delDone, {'name': name}));
        entry.undo = () async {
          final isBack = await database.putBackRecord(deleted);
          await vault.getCatMainData();
          await vault.getTitleData();
          _endUndo(entry, isBack);
        };
      });
      if (entry == chat.last) _scrollDown();
    } catch (_) {
      if (!isClosed) {
        showMessage('This could not be deleted. Try again.');
      }
    } finally {
      entry.isBusy = false;
    }
  }

  /// Takes a deleted record out of earlier answers, where its values could still
  /// be shown and copied.
  void _forgetRecord(String titleId, String name, AssistantLanguage language) {
    revealed.clear();
    for (final entry in chat) {
      final records = entry.reply.records;
      if (records.any((record) => record.title.titleId == titleId)) {
        entry.reply = AssistantReply(entry.reply.text,
            records: [
              for (final record in records)
                if (record.title.titleId != titleId) record,
            ],
            action: entry.reply.action);
      }
      if (entry.edit?.record?.titleId == titleId) entry.edit = null;
      if (entry.delete?.record?.titleId == titleId) entry.delete = null;
    }
  }

  void _addSetting(String question, SettingRequest request) {
    final setting = request.setting, language = chatLanguage;
    final explanation = AssistantSettings.explanationOf(setting);
    String? to;
    String text;
    if (AssistantSettings.optionsOf(setting).isEmpty) {
      text = [
        if (explanation != null) language.text(explanation),
        language.text(AssistantText.ownScreen),
      ].join(' ');
    } else if (request.value == null) {
      text = [
        if (request.isUnclear) language.text(AssistantText.setUnclear),
        if (explanation != null) language.text(explanation),
      ].join(' ');
    } else {
      to = AssistantSettings.resolve(setting, request.value!);
      if (AssistantSettings.isLocked(setting, to)) {
        to = null;
        text = language.text(AssistantText.ownScreen);
      } else if (to == AssistantSettings.current(setting)) {
        to = null;
        text = language.text(AssistantText.setSame);
      } else {
        text = language.text(AssistantText.setAsk);
      }
    }
    _add(question, AssistantReply(text), change: SettingChange(setting, to));
  }

  /// Sets [to] after the passcode, when it protects less. Returns whether the
  /// setting was changed.
  Future<bool> _applySetting(AppSetting setting, String to) async {
    detectOnTap();
    final from = AssistantSettings.current(setting);
    if (AssistantSettings.isWeaker(setting, from, to) &&
        !await MasterPassword.ask()) {
      return false;
    }
    final problem = await AssistantSettings.apply(setting, to);
    if (problem != null && !isClosed) showMessage(problem);
    return problem == null;
  }

  Future<void> confirmSetting(ChatEntry entry) async {
    final change = entry.change;
    final to = change?.to;
    if (change == null || to == null || entry.isBusy) return;
    inputFocus.unfocus();
    entry.isBusy = true;
    final setting = change.setting;
    final from = AssistantSettings.current(setting);
    final isDone = await _applySetting(setting, to);
    entry.isBusy = false;
    if (isClosed || !isDone) return;
    String show(String value) =>
        AssistantSettings.show(setting, value, entry.language);
    _change(() {
      entry.change = null;
      entry.outcome = '${entry.language.text(AssistantText.setDone)} '
          '${AssistantSettings.nameOf(setting)}: ${show(to)}';
      // A color of the user's own is not in the list, so it cannot come back.
      if (from.startsWith('-')) return;
      entry.undo = () async {
        final isSame = AssistantSettings.current(setting) == to;
        if (isSame && !await _applySetting(setting, from)) return;
        _endUndo(entry, isSame);
      };
    });
  }

  void _endUndo(ChatEntry entry, bool isUndone) {
    if (isClosed) return;
    _change(() {
      entry.undo = null;
      entry.outcome = entry.language
          .text(isUndone ? AssistantText.undone : AssistantText.undoLost);
    });
  }

  Future<void> undo(ChatEntry entry) async {
    detectOnTap();
    final undo = entry.undo;
    if (undo == null || entry.isBusy) return;
    entry.isBusy = true;
    try {
      await undo();
    } finally {
      entry.isBusy = false;
    }
  }

  RecordEdit _editOf(TitleModel record, RecordRequest request) {
    final edit = RecordEdit(request, record: record);
    final items = vault.descriptions
        .where((item) => item.titleId == record.titleId)
        .toList();
    final fields = [
      for (final item in items)
        SubCat(subName: item.subName, subFieldType: item.subFieldType),
    ];
    final reader = RecordReader(request.lines,
        secrets: request.secrets, isChange: true, typedName: request.title);
    final secretPlaces = reader.secretPlaces(fields);
    final saved = VaultAssistantService.fieldsOf(record.titleId, items);
    reader.valuesFor(fields).forEach((index, value) {
      final name = (items[index].subName ?? '').trim();
      final isSecret = secretPlaces.containsValue(index) ||
          saved.any((field) => field.name == name && field.isSensitive);
      final old = (items[index].value?.text ?? '').trim();
      edit.changes[name] = [
        for (final shown in [old == 'null' ? '' : old, value])
          shown.isEmpty
              ? '–'
              : isSecret
                  ? SecretWords.hidden
                  : shown,
      ];
    });
    return edit;
  }

  AssistantReply _editReply(RecordEdit edit, AssistantLanguage language) {
    final request = edit.request;
    final hasNoField = request.secrets.isNotEmpty &&
        edit.changes.values.where((c) => c[1] == SecretWords.hidden).isEmpty;
    return AssistantReply([
      language.text(AssistantText.editAsk,
          {'name': edit.record!.titleName?.trim() ?? ''}),
      if (request.isSecretUnclear)
        language.text(AssistantText.unclearSecret)
      else if (hasNoField)
        language.text(AssistantText.noField)
      else if (edit.changes.isEmpty)
        language.text(AssistantText.editOpen),
      language.text(AssistantText.checkFirst),
    ].join(' '));
  }

  void chooseRecord(ChatEntry entry, TitleModel record) {
    detectOnTap();
    final edit = entry.edit;
    if (edit == null) return;
    _change(() {
      entry.edit = _editOf(record, edit.request);
      entry.reply = _editReply(entry.edit!, entry.language);
    });
  }

  Future<List<Map<String, dynamic>>> _rowsOf(
          AppDataBase database, String table, String? titleId) async =>
      [
        for (final row in await database.query(table))
          if (row['TITLE_ID']?.toString() == titleId)
            Map<String, dynamic>.from(row),
      ];

  /// Opens the record with the new values filled in. Only the user's Save there
  /// changes it.
  Future<void> checkEdit(ChatEntry entry) async {
    detectOnTap();
    final edit = entry.edit;
    final record = edit?.record;
    if (edit == null || record == null || entry.isBusy) return;
    inputFocus.unfocus();
    entry.isBusy = true;
    try {
      final database = _database;
      // As stored, so encrypted values stay encrypted here.
      Future<List<List<Map<String, dynamic>>>> rows() async => [
            await _rowsOf(database, Tables.titles, record.titleId),
            await _rowsOf(database, Tables.descriptions, record.titleId),
          ];
      final before = await rows();
      final isSaved = await _showRecord(record,
          prefill: RecordPrefill(edit.request.title, edit.request.lines,
              secrets: edit.request.secrets));
      if (isSaved != true) return;
      final after = await rows();
      if (isClosed) return;
      _change(() {
        entry.edit = null;
        entry.outcome = entry.language.text(AssistantText.saved);
        entry.undo = () async {
          final isSame = _isSameRecord(await rows(), after);
          if (isSame) {
            // An old photo is gone after a save, so photos stay as they are.
            await database.updateRecord(
              record.titleId ?? '',
              {'TITLE_NAME': before[0].first['TITLE_NAME']},
              [
                for (final row in before[1])
                  if (row['SUB_FIELD_TYPE']?.toString() != '5') row,
              ],
            );
            await vault.getCatMainData();
            await vault.getTitleData();
          }
          _endUndo(entry, isSame);
        };
      });
      if (entry == chat.last) _scrollDown();
    } finally {
      entry.isBusy = false;
    }
  }

  static bool _isSameRecord(List<List<Map<String, dynamic>>> now,
      List<List<Map<String, dynamic>>> then) {
    String text(List<List<Map<String, dynamic>>> rows) => [
          for (final row in rows[0]) '${row['TITLE_NAME']}',
          for (final row in rows[1]) '${row['VALUE_ID']}=${row['VALUE']}',
        ].join('\n');
    return now[0].isNotEmpty && text(now) == text(then);
  }

  static List<String> _placeTexts(
          RecordPlace? place, AssistantLanguage language) =>
      [
        if (place == null)
          language.text(AssistantText.chooseType)
        else ...[
          language.text(AssistantText.canAdd, {'type': place.name}),
          // "Check and save" has to make a new type before it can open its form.
          if (place.newType != null)
            language.text(AssistantText.newType, {
              'type': place.name,
              'button': language.text(AssistantText.checkAndSave),
            }),
          if (place.filledFields.isNotEmpty)
            language.text(AssistantText.filled,
                {'fields': place.filledFields.join(', ')}),
        ],
      ];

  Future<RecordDrafter> _drafter() async {
    var fields = <SubCat>[];
    try {
      final rows = await _database.query(Tables.subCat);
      fields = rows.map((row) => SubCat.fromMap(row)).toList();
    } catch (_) {}
    return RecordDrafter(types: vault.catMainTable, fields: fields);
  }

  /// The saved type that [draft] goes into. Makes a new type when it needs one.
  Future<String?> typeIdOf(RecordDraft draft) async {
    final newType = draft.place?.newType;
    return draft.place?.type?.catId ??
        (newType == null
            ? null
            : await vault.ensureCategoryForTemplate(newType));
  }

  /// Opens the filled form. Only the user's Save there makes a record.
  Future<void> fillForm(ChatEntry entry, RecordDraft draft, String typeId,
      String? typeName, String? imgId) async {
    final isSaved = await Get.toNamed(
      AppRoutes.Infoaddvalue,
      arguments: {
        'catId': typeId,
        'catName': typeName,
        'imgId': imgId,
        if (!draft.isBlank) 'prefill': draft.prefill,
      },
    );
    await vault.getCatMainData();
    await vault.getTitleData();
    if (isClosed) return;
    _change(() {
      if (isSaved != true) return;
      entry.draft = null;
      entry.outcome = entry.language.text(AssistantText.saved);
    });
    if (entry == chat.last) _scrollDown();
  }

  void askSuggestion(AssistantSuggestion suggestion) {
    detectOnTap();
    inputFocus.unfocus();
    if (suggestion.topic == AssistantTopic.command) {
      ask(suggestion.label);
      return;
    }
    _add(suggestion.label, assistant.answerSuggestion(suggestion));
  }

  Future<void> openRecord(TitleModel title) async {
    detectOnTap();
    _change(revealed.clear);
    await _showRecord(title);
  }

  /// With [prefill] the record opens for editing. Returns true once saved there.
  Future<Object?> _showRecord(TitleModel title,
      {RecordPrefill? prefill}) async {
    final result = await Get.toNamed(
      AppRoutes.DescriptionScreen,
      arguments: {
        'titleId': title.titleId,
        'titleName': title.titleName,
        'catId': title.catId,
        'catName': vault.categoryNameFor(title.catId),
        'imgId': vault.categoryImgIdFor(title.catId),
        'isEditMode': prefill != null,
        if (prefill != null) 'prefill': prefill,
      },
    );
    await vault.getCatMainData();
    await vault.getTitleData();
    if (!isClosed) _change(() {});
    return result;
  }
}
