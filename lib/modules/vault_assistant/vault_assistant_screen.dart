import 'package:code_lock/premium/module_access.dart';
import 'package:code_lock/premium/module_gate.dart';
import 'dart:async';

import 'package:code_lock/app_routes.dart';
import 'package:code_lock/custom/colors/code_lock_color.dart';
import 'package:code_lock/custom/detectTimer.dart';
import 'package:code_lock/models/get_database/get_titles.dart';
import 'package:code_lock/app_database/app_database.dart';
import 'package:code_lock/app_database/database_helper/database_helper.dart';
import 'package:code_lock/models/get_database/get_catmain.dart';
import 'package:code_lock/models/get_database/get_subcat.dart';
import 'package:code_lock/modules/home_screen/home_screen_controller.dart';
import 'package:code_lock/modules/master_password/master_password_screen.dart';
import 'package:code_lock/modules/safety/safety_widgets.dart';
import 'package:code_lock/modules/safety/scam_guard.dart';
import 'package:code_lock/modules/safety/simple_mode.dart';
import 'package:code_lock/modules/vault_assistant/assistant_agreement.dart';
import 'package:code_lock/services/assistant_command.dart';
import 'package:code_lock/services/assistant_language.dart';
import 'package:code_lock/services/assistant_settings.dart';
import 'package:code_lock/services/assistant_talk.dart';
import 'package:code_lock/services/record_drafter.dart';
import 'package:code_lock/services/record_reader.dart';
import 'package:code_lock/services/secret_words.dart';
import 'package:code_lock/services/theme_controller.dart';
import 'package:code_lock/services/vault_assistant_service.dart';
import 'package:code_lock/services/vault_insights_service.dart';
import 'package:code_lock/widget/password_generator_dialog.dart';
import 'package:code_lock/widget/setting_focus.dart';
import 'package:code_lock/widget/field_look.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Chat with the on-device assistant. It never shows ads, and the conversation
/// lives only in this widget's memory.
class VaultAssistantScreen extends StatefulWidget {
  const VaultAssistantScreen({Key? key, this.appDataBase}) : super(key: key);

  final AppDataBase? appDataBase;

  @override
  State<VaultAssistantScreen> createState() => _VaultAssistantScreenState();
}

class _ChatEntry {
  _ChatEntry(this.question, this.reply, this.language,
      {this.draft, this.change, this.edit, this.delete});

  final String question;
  AssistantReply reply;

  /// The language of the reply, also for its buttons.
  final AssistantLanguage language;

  /// A record the user has not checked and saved yet.
  _Draft? draft;

  /// A setting the user has not changed yet.
  _SettingChange? change;

  /// New values for a saved record, not checked and saved yet.
  _RecordEdit? edit;

  /// A record the user has not deleted yet.
  _RecordDelete? delete;

  /// What became of the draft or the change.
  String? outcome;

  /// A button of this entry is at work.
  bool isBusy = false;

  /// Takes the change back.
  Future<void> Function()? undo;

  bool get holdsSecret => draft != null && !draft!.isBlank || edit != null;
}

class _SettingChange {
  _SettingChange(this.setting, this.to);

  final AppSetting setting;

  /// Null until the user has chosen.
  String? to;
}

class _RecordEdit {
  _RecordEdit(this.request, {this.record, this.choices = const []});

  final RecordRequest request;

  /// Null until the user has said which record.
  final TitleModel? record;
  final List<TitleModel> choices;

  /// Old and new values for the chat, by field name. Secrets are dots.
  final Map<String, List<String>> changes = {};
}

/// Works only a second after it appears, so a double tap on the button that
/// was there before it cannot delete anything.
class _DeleteButton extends StatefulWidget {
  const _DeleteButton(this.label, {Key? key, required this.onPressed})
      : super(key: key);

  final String label;
  final VoidCallback onPressed;

  @override
  State<_DeleteButton> createState() => _DeleteButtonState();
}

class _DeleteButtonState extends State<_DeleteButton> {
  bool _isReady = false;
  Timer? _wait;

  @override
  void initState() {
    super.initState();
    _wait = Timer(const Duration(seconds: 1), () {
      setState(() => _isReady = true);
    });
  }

  @override
  void dispose() {
    _wait?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SafetyButton(
        widget.label,
        color: CodeLockColor.accentRose,
        onPressed: _isReady ? widget.onPressed : null,
      );
}

class _RecordDelete {
  _RecordDelete({this.record, this.choices = const []});

  /// Null until the user has said which record.
  final TitleModel? record;
  final List<TitleModel> choices;
}

class _Draft {
  _Draft(this.prefill, this.place);

  /// An empty form, after a question about how to add a record.
  _Draft.blank(this.place) : prefill = const RecordPrefill('', []);

  final RecordPrefill prefill;
  final RecordPlace? place;

  bool get isBlank =>
      prefill.title.isEmpty &&
      prefill.lines.isEmpty &&
      prefill.secrets.isEmpty;

  String buttonIn(AssistantLanguage language) => place == null
      ? language.text(AssistantText.chooseTheType)
      : isBlank
          ? language.text(AssistantText.openScreen, {'screen': place!.name})
          : language.text(AssistantText.checkAndSave);
}

class _VaultAssistantScreenState extends State<VaultAssistantScreen>
    with WidgetsBindingObserver {
  final HomeScreenController _vault = Get.isRegistered<HomeScreenController>()
      ? Get.find<HomeScreenController>()
      : Get.put(HomeScreenController());
  final TextEditingController _input = TextEditingController();
  final ScrollController _scroll = ScrollController();
  final FocusNode _inputFocus = FocusNode();
  final List<_ChatEntry> _chat = [];

  static const _maxLength = 1000;

  /// Values the user chose to show, as "entry/record/field" positions.
  final Set<String> _revealed = {};

  /// The language of the last question. English until one tells.
  AssistantLanguage _language = AssistantLanguage.english;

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

  VaultAssistantService get _assistant => VaultAssistantService(
        language: _language,
        titles: _vault.titles,
        descriptions: _vault.descriptions,
        insights: _vault.insights.value ??
            VaultInsightsService.buildSummary(
              titles: _vault.titles,
              descriptions: _vault.descriptions,
            ),
        categoryNameFor: _vault.categoryNameFor,
      );

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    MasterPassword.timesShown.addListener(_forgetSecrets);
  }

  bool _isAllowed = AssistantAgreement.isAllowed;

  Future<void> _allow() async {
    detectOnTap();
    await AssistantAgreement.set(true);
    if (!mounted) return;
    setState(() => _isAllowed = true);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    MasterPassword.timesShown.removeListener(_forgetSecrets);
    _inputFocus.dispose();
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed && _revealed.isNotEmpty) {
      setState(_revealed.clear);
    }
  }

  /// The lock is on screen: nothing secret may wait under it.
  void _forgetSecrets() {
    if (!mounted) return;
    setState(() {
      _revealed.clear();
      _input.clear();
      for (final entry in _chat) {
        if (!entry.holdsSecret) continue;
        entry.draft = null;
        entry.edit = null;
        entry.outcome = entry.language.text(AssistantText.cleared);
      }
    });
  }

  void _add(String question, AssistantReply reply,
      {_Draft? draft,
      _SettingChange? change,
      _RecordEdit? edit,
      _RecordDelete? delete}) {
    setState(() {
      _revealed.clear();
      _chat.add(_ChatEntry(question, reply, _language,
          draft: draft, change: change, edit: edit, delete: delete));
    });
    _scrollDown();
  }

  void _scrollDown() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!_scroll.hasClients) return;
      _scroll.animateTo(
        _scroll.position.maxScrollExtent,
        duration: const Duration(milliseconds: 250),
        curve: Curves.easeOut,
      );
    });
  }

  void _send() {
    detectOnTap();
    final question = _input.text.trim();
    if (question.isEmpty) return;
    // Never cut: half a password would look like a whole one.
    if (question.length > _maxLength) {
      showSafetyMessage(context,
          'This text is too long. Send up to $_maxLength characters at a time.');
      return;
    }
    _input.clear();
    _ask(question);
  }

  Future<void> _ask(String text) async {
    // Pasted text can have several lines.
    final question = text.replaceAll(RegExp(r'\s*[\r\n]+\s*'), ' ').trim();
    _language = AssistantTalk.languageOf(question,
        current: _language, names: _assistant.nameWords, phone: _phoneLanguage);
    final language = _language;
    final talk = AssistantTalk(question, language);
    // Someone who may be in danger gets an answer to that, whatever else the
    // words could mean.
    final isCrisis = _assistant.feelingIn(question, talk) == TalkTopic.crisis;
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
      if (!isCrisis && _askCommand(question, _assistant, talk)) return;
      _language = talk.language;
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
    if (!mounted) return;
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
      draft: _Draft(
          RecordPrefill(name, request.lines, secrets: request.secrets), place),
    );
  }

  Future<void> _answer(String question) async {
    final assistant = _assistant, language = _language;
    final shown = assistant.shown(question);
    var reply = assistant.answer(question);
    if (!reply.offersNew) {
      _add(shown, reply);
      return;
    }
    final draft =
        _Draft.blank((await _drafter()).placeFor(reply.newKind, const []));
    if (!mounted) return;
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
    final language = _language;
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
                title: title, note: _vault.categoryNameFor(title.catId)),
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
        edit: _RecordEdit(request, choices: choices),
      );
    }
    return true;
  }

  /// Shows what would be deleted. Only a tap on the button there deletes it, and
  /// only one record.
  void _askDelete(String question, List<TitleModel> named,
      VaultAssistantService assistant) {
    final language = _language;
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
                title: title, note: _vault.categoryNameFor(title.catId)),
        ]),
      );
      return;
    }
    final choices = named.isNotEmpty
        ? named
        : assistant.recordsCalled(request.name).value;
    if (choices.isEmpty) {
      _add(
        assistant.shown(question),
        AssistantReply(language.text(AssistantText.notFound,
            {'name': SecretWords.hideLoose(request.name)})),
      );
    } else if (named.length == 1 && request.isClear) {
      _add(assistant.shown(question), _deleteReply(named.single, language),
          delete: _RecordDelete(record: named.single));
    } else {
      _add(
        assistant.shown(question),
        AssistantReply(language.text(AssistantText.delWhich)),
        delete: _RecordDelete(choices: choices),
      );
    }
  }

  AssistantReply _deleteReply(TitleModel record, AssistantLanguage language) =>
      AssistantReply(
        language.text(
            AssistantText.delAsk, {'name': record.titleName?.trim() ?? ''}),
        records: [
          AssistantRecord(
              title: record, note: _vault.categoryNameFor(record.catId)),
        ],
      );

  void _chooseDelete(_ChatEntry entry, TitleModel record) {
    detectOnTap();
    if (entry.delete == null) return;
    setState(() {
      entry.delete = _RecordDelete(record: record);
      entry.reply = _deleteReply(record, entry.language);
    });
  }

  Future<void> _confirmDelete(_ChatEntry entry) async {
    detectOnTap();
    final record = entry.delete?.record;
    if (record == null || entry.isBusy) return;
    _inputFocus.unfocus();
    entry.isBusy = true;
    final database = widget.appDataBase ?? AppDataBase();
    final language = entry.language;
    final name = record.titleName?.trim() ?? '';
    try {
      final now = await _rowsOf(database, Tables.titles, record.titleId);
      // Renamed since the question: the user agreed to something else.
      final isSame =
          now.isNotEmpty && '${now.first['TITLE_NAME']}'.trim() == name;
      final deleted =
          isSame ? await database.deleteRecord(record.titleId!) : null;
      await _vault.getCatMainData();
      await _vault.getTitleData();
      if (!mounted) return;
      setState(() {
        entry.delete = null;
        if (deleted == null) {
          entry.reply = AssistantReply(
              language.text(now.isEmpty
                  ? AssistantText.notFound
                  : AssistantText.noDelete, {'name': name}));
          return;
        }
        _forgetRecord(record.titleId!, name, language);
        entry.reply = AssistantReply(
            language.text(AssistantText.delDone, {'name': name}));
        entry.undo = () async {
          final isBack = await database.putBackRecord(deleted);
          await _vault.getCatMainData();
          await _vault.getTitleData();
          _endUndo(entry, isBack);
        };
      });
      if (entry == _chat.last) _scrollDown();
    } catch (_) {
      if (mounted) {
        showSafetyMessage(context, 'This could not be deleted. Try again.');
      }
    } finally {
      entry.isBusy = false;
    }
  }

  /// Takes a deleted record out of earlier answers, where its values could still
  /// be shown and copied.
  void _forgetRecord(String titleId, String name, AssistantLanguage language) {
    _revealed.clear();
    for (final entry in _chat) {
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
    final setting = request.setting, language = _language;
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
    _add(question, AssistantReply(text), change: _SettingChange(setting, to));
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
    if (problem != null && mounted) showSafetyMessage(context, problem);
    return problem == null;
  }

  Future<void> _confirmSetting(_ChatEntry entry) async {
    final change = entry.change;
    final to = change?.to;
    if (change == null || to == null || entry.isBusy) return;
    _inputFocus.unfocus();
    entry.isBusy = true;
    final setting = change.setting;
    final from = AssistantSettings.current(setting);
    final isDone = await _applySetting(setting, to);
    entry.isBusy = false;
    if (!mounted || !isDone) return;
    String show(String value) =>
        AssistantSettings.show(setting, value, entry.language);
    setState(() {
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

  void _endUndo(_ChatEntry entry, bool isUndone) {
    if (!mounted) return;
    setState(() {
      entry.undo = null;
      entry.outcome = entry.language
          .text(isUndone ? AssistantText.undone : AssistantText.undoLost);
    });
  }

  Future<void> _undo(_ChatEntry entry) async {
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

  _RecordEdit _editOf(TitleModel record, RecordRequest request) {
    final edit = _RecordEdit(request, record: record);
    final items = _vault.descriptions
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

  AssistantReply _editReply(_RecordEdit edit, AssistantLanguage language) {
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

  void _chooseRecord(_ChatEntry entry, TitleModel record) {
    detectOnTap();
    final edit = entry.edit;
    if (edit == null) return;
    setState(() {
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
  Future<void> _checkEdit(_ChatEntry entry) async {
    detectOnTap();
    final edit = entry.edit;
    final record = edit?.record;
    if (edit == null || record == null || entry.isBusy) return;
    _inputFocus.unfocus();
    entry.isBusy = true;
    try {
      final database = widget.appDataBase ?? AppDataBase();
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
      if (!mounted) return;
      setState(() {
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
            await _vault.getCatMainData();
            await _vault.getTitleData();
          }
          _endUndo(entry, isSame);
        };
      });
      if (entry == _chat.last) _scrollDown();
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
      final rows =
          await (widget.appDataBase ?? AppDataBase()).query(Tables.subCat);
      fields = rows.map((row) => SubCat.fromMap(row)).toList();
    } catch (_) {}
    return RecordDrafter(types: _vault.catMainTable, fields: fields);
  }

  /// Opens the filled form. Only the user's Save there makes a record.
  Future<void> _checkDraft(_ChatEntry entry, {bool isOtherType = false}) async {
    detectOnTap();
    _inputFocus.unfocus();
    final draft = entry.draft;
    if (draft == null) return;
    CatMainModel? type = draft.place?.type;
    final newType = draft.place?.newType;
    String? typeId = type?.catId;
    if (isOtherType || (type == null && newType == null)) {
      type = await _chooseType();
      if (type == null) return;
      typeId = type.catId;
    } else if (newType != null) {
      typeId = await _vault.ensureCategoryForTemplate(newType);
    }
    if (typeId == null || !mounted) return;
    final typeName = type?.catName ?? newType?.categoryName;
    await openModule(context, AppModule.lockedCategory,
        scope: typeId,
        name: typeName ?? '',
        onAllowed: () => _fillForm(entry, draft, typeId!, typeName,
            type?.imgId ?? newType?.imgId));
  }

  Future<void> _fillForm(_ChatEntry entry, _Draft draft, String typeId,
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
    await _vault.getCatMainData();
    await _vault.getTitleData();
    if (!mounted) return;
    setState(() {
      if (isSaved != true) return;
      entry.draft = null;
      entry.outcome = entry.language.text(AssistantText.saved);
    });
    if (entry == _chat.last) _scrollDown();
  }

  Future<CatMainModel?> _chooseType() => showModalBottomSheet<CatMainModel>(
        context: context,
        backgroundColor: CodeLockColor.cardGradientStart,
        showDragHandle: true,
        isScrollControlled: true,
        constraints: BoxConstraints(
            maxHeight: MediaQuery.of(context).size.height * 0.75),
        builder: (context) => SafeArea(
          child: ListView(
            shrinkWrap: true,
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
            children: [
              const SafetyHeading('Choose the type of record'),
              for (final type in _vault.catMainTable)
                ListTile(
                  contentPadding: const EdgeInsets.symmetric(horizontal: 4),
                  title: Text(
                    type.catName ?? '',
                    style:
                        TextStyle(fontSize: 15.5, color: CodeLockColor.white),
                  ),
                  trailing: Icon(Icons.chevron_right_rounded,
                      color: CodeLockColor.infoText),
                  onTap: () => Navigator.pop(context, type),
                ),
            ],
          ),
        ),
      );

  void _askSuggestion(AssistantSuggestion suggestion) {
    detectOnTap();
    _inputFocus.unfocus();
    if (suggestion.topic == AssistantTopic.command) {
      _ask(suggestion.label);
      return;
    }
    _add(suggestion.label, _assistant.answerSuggestion(suggestion));
  }

  Future<void> _openRecord(TitleModel title) async {
    detectOnTap();
    setState(_revealed.clear);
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
        'catName': _vault.categoryNameFor(title.catId),
        'imgId': _vault.categoryImgIdFor(title.catId),
        'isEditMode': prefill != null,
        if (prefill != null) 'prefill': prefill,
      },
    );
    await _vault.getCatMainData();
    await _vault.getTitleData();
    if (mounted) setState(() {});
    return result;
  }

  void _runAction(AssistantReply reply) {
    detectOnTap();
    switch (reply.action!) {
      case AssistantAction.openBackup:
        Get.toNamed(AppRoutes.BackupSettingsScreen);
        break;
      case AssistantAction.openGenerator:
        PasswordGeneratorSheet.show(context);
        break;
      case AssistantAction.openSettings:
        final row = reply.settingRow;
        Get.toNamed(AppRoutes.SettingScreen,
            arguments: row == null ? null : SettingFocus.on(row));
        break;
    }
  }

  static const _actionLabels = {
    AssistantAction.openBackup: AssistantText.openBackup,
    AssistantAction.openGenerator: AssistantText.openGenerator,
    AssistantAction.openSettings: AssistantText.openSettings,
  };

  /// Right to left where needed, and with the letter shapes of the language.
  Widget _inLanguage(
          AssistantLanguage language, String text, TextStyle style) =>
      Text(
        text,
        textDirection:
            language.isRightToLeft ? TextDirection.rtl : TextDirection.ltr,
        style: style.copyWith(
          locale: language.code == 'zh-Hant'
              ? const Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant')
              : Locale(language.code.split('-').first),
        ),
      );

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      ThemeController.instance.themeVersion.value;
      return Scaffold(
        backgroundColor: CodeLockColor.bgGradientStart,
        appBar: AppBar(
          elevation: 0,
          scrolledUnderElevation: 0,
          backgroundColor: CodeLockColor.bgGradientStart,
          centerTitle: true,
          leading: IconButton(
            tooltip: 'Back',
            onPressed: () {
              detectOnTap();
              Get.back();
            },
            icon: Icon(Icons.arrow_back_ios_new_rounded,
                size: 18, color: CodeLockColor.white),
          ),
          title: Column(
            children: [
              Text(
                'Vault Assistant',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: CodeLockColor.white,
                ),
              ),
              Text(
                'Answers on this phone, without internet',
                style: TextStyle(
                  fontSize: 12,
                  color: CodeLockColor.accentVibrant,
                ),
              ),
            ],
          ),
        ),
        body: SafeArea(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 760),
              child: !_isAllowed
                  ? AssistantAgreement(onAllow: _allow, onNotNow: Get.back)
                  : Column(
                      children: [
                        Expanded(
                          child: ListView(
                            controller: _scroll,
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                            children: [
                              _buildWelcome(),
                              for (int i = 0; i < _chat.length; i++)
                                _buildEntry(i, _chat[i]),
                            ],
                          ),
                        ),
                        if (_chat.isNotEmpty) _buildSuggestionStrip(),
                        _buildInput(),
                      ],
                    ),
            ),
          ),
        ),
      );
    });
  }

  Widget _buildWelcome() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _bubble(
          child: Text(
            'Type the name of a record to find it, or ask about your security. '
            'You can also type "Add My Email, username asha", "Change My Email '
            'password", "Delete My Email" or "Dark mode". Write in your own language. CodeLock does '
            'not save or send what you ask.',
            style: _replyStyle,
          ),
        ),
        if (_chat.isEmpty) ...[
          const SizedBox(height: 14),
          for (final suggestion in _assistant.suggestions())
            Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Material(
                color: CodeLockColor.cardGradientStart,
                clipBehavior: Clip.antiAlias,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                  side: BorderSide(color: CodeLockColor.glassBorder),
                ),
                child: InkWell(
                  onTap: () => _askSuggestion(suggestion),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 12),
                    child: Row(
                      children: [
                        Expanded(
                          child: _inLanguage(
                            _language,
                            suggestion.label,
                            TextStyle(
                              fontSize: 14.5,
                              fontWeight: FontWeight.w600,
                              color: CodeLockColor.white,
                            ),
                          ),
                        ),
                        Icon(Icons.north_east_rounded,
                            size: 16, color: CodeLockColor.accentVibrant),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ],
    );
  }

  Widget _buildSuggestionStrip() {
    final suggestions = _assistant.suggestions();
    return SizedBox(
      height: 48,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: suggestions.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, index) => ActionChip(
          label: _inLanguage(
            _language,
            suggestions[index].label,
            TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: CodeLockColor.white,
            ),
          ),
          backgroundColor: CodeLockColor.cardGradientStart,
          side: BorderSide(color: CodeLockColor.glassBorder),
          shape: const StadiumBorder(),
          onPressed: () => _askSuggestion(suggestions[index]),
        ),
      ),
    );
  }

  Widget _buildInput() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
      child: Row(
        children: [
          Expanded(
            child: TextField(
              key: const Key('assistant_input'),
              controller: _input,
              focusNode: _inputFocus,
              textInputAction: TextInputAction.send,
              onChanged: (_) => detectOnTap(),
              onSubmitted: (_) => _send(),
              minLines: 1,
              maxLines: 4,
              keyboardType: TextInputType.text,
              // Asks the keyboard not to learn what is typed here.
              autocorrect: false,
              autofillHints: null,
              enableSuggestions: false,
              enableIMEPersonalizedLearning: false,
              style: TextStyle(color: CodeLockColor.white, fontSize: 15),
              decoration: InputDecoration(
                hintText: 'Ask, add or change something',
                hintStyle:
                    TextStyle(color: CodeLockColor.hinttext, fontSize: 14.5),
                filled: true,
                fillColor: CodeLockColor.cardGradientStart,
                isDense: true,
                constraints: const BoxConstraints(minHeight: FieldLook.height),
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(color: CodeLockColor.glassBorder),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(16),
                  borderSide: BorderSide(color: CodeLockColor.accentVibrant),
                ),
              ),
            ),
          ),
          const SizedBox(width: 8),
          IconButton.filled(
            key: const Key('assistant_send'),
            tooltip: 'Send',
            onPressed: _send,
            style: IconButton.styleFrom(
              backgroundColor: CodeLockColor.accentGradientEnd,
              foregroundColor: Colors.white,
              minimumSize: const Size(48, 48),
            ),
            icon: const Icon(Icons.arrow_upward_rounded),
          ),
        ],
      ),
    );
  }

  TextStyle get _replyStyle => TextStyle(
        fontSize: 14.5,
        height: 1.4,
        color: CodeLockColor.white,
      );

  Widget _bubble({required Widget child}) => Container(
        width: double.infinity,
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: CodeLockColor.accentVibrant.withValues(alpha: 0.1),
          borderRadius: BorderRadius.circular(16),
        ),
        child: child,
      );

  Widget _buildEntry(int entryIndex, _ChatEntry entry) {
    final reply = entry.reply;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 16),
        Align(
          alignment: Alignment.centerRight,
          child: Container(
            margin: const EdgeInsets.only(left: 48),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: CodeLockColor.accentGradientEnd,
              borderRadius: BorderRadius.circular(16),
            ),
            child: _inLanguage(
              entry.language,
              entry.question,
              const TextStyle(fontSize: 14.5, color: Colors.white),
            ),
          ),
        ),
        const SizedBox(height: 10),
        _bubble(child: _inLanguage(entry.language, reply.text, _replyStyle)),
        for (int r = 0; r < reply.records.length; r++) ...[
          const SizedBox(height: 8),
          _buildRecord('$entryIndex/$r', reply.records[r]),
        ],
        if (entry.change != null) ..._buildChange(entry, entry.change!),
        if (entry.edit != null) ..._buildEdit(entryIndex, entry, entry.edit!),
        if (entry.delete != null)
          ..._buildDelete(entryIndex, entry, entry.delete!),
        if (entry.outcome != null) SafetyNote(entry.outcome!),
        if (entry.undo != null)
          SafetyButton(
            entry.language.text(AssistantText.undo),
            key: Key('undo_$entryIndex'),
            isPrimary: false,
            onPressed: () => _undo(entry),
          ),
        if (entry.draft != null) ...[
          SafetyButton(
            entry.draft!.buttonIn(entry.language),
            key: Key('check_draft_$entryIndex'),
            onPressed: () => _checkDraft(entry),
          ),
          if (entry.draft!.place != null)
            SafetyButton(
              entry.language.text(AssistantText.chooseAnother),
              isPrimary: false,
              onPressed: () => _checkDraft(entry, isOtherType: true),
            ),
        ],
        if (reply.examples.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Wrap(
              spacing: 8,
              children: [
                for (final example in reply.examples)
                  ActionChip(
                    label: _inLanguage(
                      entry.language,
                      example.label,
                      TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: CodeLockColor.white,
                      ),
                    ),
                    backgroundColor: CodeLockColor.cardGradientStart,
                    side: BorderSide(color: CodeLockColor.glassBorder),
                    shape: const StadiumBorder(),
                    onPressed: () => _askSuggestion(example),
                  ),
              ],
            ),
          ),
        if (reply.action != null)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: () => _runAction(reply),
              child: _inLanguage(
                entry.language,
                entry.language.text(_actionLabels[reply.action!]!),
                TextStyle(
                  fontWeight: FontWeight.w700,
                  color: CodeLockColor.accentVibrant,
                ),
              ),
            ),
          ),
      ],
    );
  }

  /// What changes, with the old and the new value.
  Widget _buildValues(String name, String from, String? to) => Container(
        width: double.infinity,
        margin: const EdgeInsets.only(top: 8),
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: CodeLockColor.cardGradientStart,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: CodeLockColor.glassBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(name,
                style:
                    TextStyle(fontSize: 12.5, color: CodeLockColor.infoText)),
            const SizedBox(height: 4),
            Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 8,
              children: [
                Text(
                  from,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: to == null ? FontWeight.w700 : FontWeight.w500,
                    color: to == null
                        ? CodeLockColor.white
                        : CodeLockColor.infoText,
                  ),
                ),
                if (to != null) ...[
                  Icon(Icons.arrow_forward_rounded,
                      size: 18, color: CodeLockColor.accentVibrant),
                  Text(
                    to,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                      color: CodeLockColor.white,
                    ),
                  ),
                ],
              ],
            ),
          ],
        ),
      );

  List<Widget> _buildChange(_ChatEntry entry, _SettingChange change) {
    final setting = change.setting, language = entry.language, to = change.to;
    final options = AssistantSettings.optionsOf(setting);
    final from = AssistantSettings.current(setting);
    String show(String value) =>
        AssistantSettings.show(setting, value, language);
    return [
      if (options.isNotEmpty)
        _buildValues(AssistantSettings.nameOf(setting), show(from),
            to == null ? null : show(to)),
      if (options.isNotEmpty)
        Padding(
          padding: const EdgeInsets.only(top: 8),
          child: Wrap(
            spacing: 8,
            children: [
              for (final option in options)
                if (option != from)
                  ChoiceChip(
                    label: _inLanguage(
                      language,
                      show(option),
                      TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: CodeLockColor.white,
                      ),
                    ),
                    selected: option == to,
                    showCheckmark: false,
                    selectedColor:
                        CodeLockColor.accentVibrant.withValues(alpha: 0.25),
                    backgroundColor: CodeLockColor.cardGradientStart,
                    side: BorderSide(color: CodeLockColor.glassBorder),
                    shape: const StadiumBorder(),
                    onSelected: (_) {
                      detectOnTap();
                      setState(() => change.to = option);
                    },
                  ),
            ],
          ),
        ),
      if (to != null) ...[
        if (AssistantSettings.isWeaker(setting, from, to))
          SafetyNote(
            language.text(AssistantText.needPasscode),
            icon: Icons.lock_outline_rounded,
            color: CodeLockColor.accentAmber,
          ),
        SafetyButton(
          language.text(AssistantText.change),
          key: const Key('change_setting'),
          onPressed: () => _confirmSetting(entry),
        ),
      ] else
        SafetyButton(
          language.text(AssistantText.openScreen,
              {'screen': AssistantSettings.screenNameOf(setting)}),
          isPrimary: false,
          onPressed: () async {
            detectOnTap();
            final row = AssistantSettings.rowOf(setting);
            await Get.toNamed(AssistantSettings.screenOf(setting),
                arguments: row == null ? null : SettingFocus.on(row));
            if (mounted) setState(() {});
          },
        ),
    ];
  }

  List<Widget> _buildEdit(int index, _ChatEntry entry, _RecordEdit edit) => [
        for (final change in edit.changes.entries)
          _buildValues(change.key, change.value[0], change.value[1]),
        if (edit.record != null)
          SafetyButton(
            entry.language.text(AssistantText.checkAndSave),
            key: Key('check_edit_$index'),
            onPressed: () => _checkEdit(entry),
          )
        else
          for (final record in edit.choices)
            SafetyButton(
              [
                record.titleName?.trim() ?? '',
                _vault.categoryNameFor(record.catId),
              ].where((text) => text.isNotEmpty).join(' · '),
              isPrimary: false,
              onPressed: () => _chooseRecord(entry, record),
            ),
      ];

  List<Widget> _buildDelete(
          int index, _ChatEntry entry, _RecordDelete delete) =>
      [
        if (delete.record != null)
          _DeleteButton(
            entry.language.text(AssistantText.delButton),
            key: Key('delete_record_$index'),
            onPressed: () => _confirmDelete(entry),
          )
        else
          for (final record in delete.choices)
            SafetyButton(
              [
                record.titleName?.trim() ?? '',
                _vault.categoryNameFor(record.catId),
              ].where((text) => text.isNotEmpty).join(' · '),
              isPrimary: false,
              onPressed: () => _chooseDelete(entry, record),
            ),
      ];

  Widget _buildRecord(String position, AssistantRecord record) {
    return Material(
      color: CodeLockColor.cardGradientStart,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: CodeLockColor.glassBorder),
      ),
      child: Column(
        children: [
          InkWell(
            onTap: () => _openRecord(record.title),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          record.title.titleName ?? 'Untitled record',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                            color: CodeLockColor.white,
                          ),
                        ),
                        if (record.note != null)
                          Text(
                            record.note!,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                fontSize: 12.5, color: CodeLockColor.infoText),
                          ),
                      ],
                    ),
                  ),
                  Text(
                    'Open',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: CodeLockColor.accentVibrant,
                    ),
                  ),
                  Icon(Icons.chevron_right_rounded,
                      size: 20, color: CodeLockColor.accentVibrant),
                ],
              ),
            ),
          ),
          for (int f = 0; f < record.fields.length; f++) ...[
            Divider(height: 1, color: CodeLockColor.glassBorder),
            _buildField('$position/$f', record.fields[f]),
          ],
        ],
      ),
    );
  }

  Widget _buildField(String position, AssistantField field) {
    final hidden = field.isSensitive && !_revealed.contains(position);
    return Padding(
      padding: const EdgeInsets.only(left: 14, right: 4),
      child: Row(
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    field.name,
                    style:
                        TextStyle(fontSize: 12, color: CodeLockColor.infoText),
                  ),
                  Text(
                    hidden ? '••••••••' : field.value,
                    semanticsLabel: hidden ? 'Hidden' : null,
                    style: TextStyle(
                      fontSize: 14.5,
                      fontWeight: FontWeight.w600,
                      color: CodeLockColor.white,
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (field.isSensitive)
            IconButton(
              tooltip: hidden ? 'Show ${field.name}' : 'Hide ${field.name}',
              onPressed: () {
                detectOnTap();
                setState(() => hidden
                    ? _revealed.add(position)
                    : _revealed.remove(position));
              },
              icon: Icon(
                hidden
                    ? Icons.visibility_outlined
                    : Icons.visibility_off_outlined,
                size: 20,
                color: CodeLockColor.infoText,
              ),
            ),
          IconButton(
            tooltip: 'Copy ${field.name}',
            onPressed: () {
              detectOnTap();
              ScamGuard.copy(
                context,
                text: field.value,
                label: field.name,
              );
            },
            icon: Icon(Icons.copy_rounded,
                size: 19, color: CodeLockColor.infoText),
          ),
        ],
      ),
    );
  }
}
