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
import 'package:code_lock/services/assistant_language.dart';
import 'package:code_lock/services/record_drafter.dart';
import 'package:code_lock/services/record_reader.dart';
import 'package:code_lock/services/secret_words.dart';
import 'package:code_lock/services/theme_controller.dart';
import 'package:code_lock/services/vault_assistant_service.dart';
import 'package:code_lock/services/vault_insights_service.dart';
import 'package:code_lock/widget/password_generator_dialog.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Chat with the on-device assistant. It never shows ads, and the conversation
/// lives only in this widget's memory.
class VaultAssistantScreen extends StatefulWidget {
  const VaultAssistantScreen({Key? key, this.appDataBase}) : super(key: key);

  /// Route argument that opens the keyboard at once.
  static const startTyping = 'startTyping';

  final AppDataBase? appDataBase;

  @override
  State<VaultAssistantScreen> createState() => _VaultAssistantScreenState();
}

class _ChatEntry {
  _ChatEntry(this.question, this.reply, this.language, {this.draft});

  final String question;
  final AssistantReply reply;

  /// The language of the reply, also for its buttons.
  final AssistantLanguage language;

  /// A record the user has not checked and saved yet.
  _Draft? draft;

  /// What became of the draft.
  String? outcome;
}

class _Draft {
  _Draft(this.prefill, this.place);

  final RecordPrefill prefill;
  final RecordPlace? place;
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
    final start = Get.arguments;
    if (start is AssistantSuggestion) {
      _chat.add(_ChatEntry(
          start.label, _assistant.answerSuggestion(start), _language));
    } else if (start == VaultAssistantScreen.startTyping) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _inputFocus.requestFocus();
      });
    }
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
        if (entry.draft == null) continue;
        entry.draft = null;
        entry.outcome = entry.language.text(AssistantText.cleared);
      }
    });
  }

  void _add(String question, AssistantReply reply, {_Draft? draft}) {
    setState(() {
      _revealed.clear();
      _chat.add(_ChatEntry(question, reply, _language, draft: draft));
    });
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
    _language = AssistantLanguage.of(question,
        current: _language, names: _assistant.nameWords, phone: _phoneLanguage);
    final language = _language;
    final request = RecordRequest.parse(question, language);
    if (request == null) {
      final assistant = _assistant;
      _add(assistant.shown(question), assistant.answer(question));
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
    final isSaved = await Get.toNamed(
      AppRoutes.Infoaddvalue,
      arguments: {
        'catId': typeId,
        'catName': type?.catName ?? newType?.categoryName,
        'imgId': type?.imgId ?? newType?.imgId,
        'prefill': draft.prefill,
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
    FocusScope.of(context).unfocus();
    _add(suggestion.label, _assistant.answerSuggestion(suggestion));
  }

  Future<void> _openRecord(TitleModel title) async {
    detectOnTap();
    setState(_revealed.clear);
    await Get.toNamed(
      AppRoutes.DescriptionScreen,
      arguments: {
        'titleId': title.titleId,
        'titleName': title.titleName,
        'catId': title.catId,
        'catName': _vault.categoryNameFor(title.catId),
        'imgId': _vault.categoryImgIdFor(title.catId),
        'isEditMode': false,
      },
    );
    await _vault.getCatMainData();
    await _vault.getTitleData();
    if (mounted) setState(() {});
  }

  void _runAction(AssistantAction action) {
    detectOnTap();
    switch (action) {
      case AssistantAction.openBackup:
        Get.toNamed(AppRoutes.BackupSettingsScreen);
        break;
      case AssistantAction.openGenerator:
        PasswordGeneratorSheet.show(context);
        break;
      case AssistantAction.openSettings:
        Get.toNamed(AppRoutes.SettingScreen);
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
              child: Column(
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
            'To add one, type "Add Netflix, username asha". You can write in '
            'your own language. CodeLock does not save or send what you ask.',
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
                        horizontal: 14, vertical: 13),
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
                hintText: 'Ask, or add a record',
                hintStyle:
                    TextStyle(color: CodeLockColor.hinttext, fontSize: 14.5),
                filled: true,
                fillColor: CodeLockColor.cardGradientStart,
                contentPadding:
                    const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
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
        if (entry.outcome != null) SafetyNote(entry.outcome!),
        if (entry.draft != null) ...[
          SafetyButton(
            entry.language.text(entry.draft!.place == null
                ? AssistantText.chooseTheType
                : AssistantText.checkAndSave),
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
        if (reply.action != null)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: () => _runAction(reply.action!),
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
