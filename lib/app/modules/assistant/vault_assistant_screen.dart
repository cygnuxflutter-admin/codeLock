import 'package:code_lock/app/core/utils/owns_controller.dart';
import 'package:code_lock/app/modules/assistant/chat_entry.dart';
import 'package:code_lock/app/modules/assistant/vault_assistant_controller.dart';
import 'package:code_lock/app/data/services/premium/module_access.dart';
import 'package:code_lock/app/modules/premium/module_gate.dart';
import 'dart:async';

import 'package:code_lock/app/routes/app_routes.dart';
import 'package:code_lock/app/core/values/code_lock_color.dart';
import 'package:code_lock/app/core/utils/detect_timer.dart';
import 'package:code_lock/app/data/database/app_database.dart';
import 'package:code_lock/app/data/models/get_catmain.dart';
import 'package:code_lock/app/modules/safety/safety_widgets.dart';
import 'package:code_lock/app/modules/safety/scam_guard.dart';
import 'package:code_lock/app/modules/assistant/assistant_agreement.dart';
import 'package:code_lock/app/data/services/assistant/assistant_language.dart';
import 'package:code_lock/app/data/services/assistant/assistant_settings.dart';
import 'package:code_lock/app/core/theme/theme_controller.dart';
import 'package:code_lock/app/data/services/assistant/vault_assistant_service.dart';
import 'package:code_lock/app/core/widgets/password_generator_dialog.dart';
import 'package:code_lock/app/core/widgets/setting_focus.dart';
import 'package:code_lock/app/core/widgets/field_look.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Chat with the on-device assistant. It never shows ads, and the conversation
/// lives only in the controller's memory.
class VaultAssistantScreen extends StatefulWidget {
  const VaultAssistantScreen({Key? key, this.appDataBase}) : super(key: key);

  final AppDataBase? appDataBase;

  @override
  State<VaultAssistantScreen> createState() => _VaultAssistantScreenState();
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

class _VaultAssistantScreenState extends State<VaultAssistantScreen>
    with OwnsController<VaultAssistantScreen, VaultAssistantController> {
  @override
  VaultAssistantController createController() => VaultAssistantController(
        appDataBase: widget.appDataBase,
        showMessage: (message) {
          if (mounted) showSafetyMessage(context, message);
        },
      );

  Future<void> _checkDraft(ChatEntry entry, {bool isOtherType = false}) async {
    detectOnTap();
    controller.inputFocus.unfocus();
    final draft = entry.draft;
    if (draft == null) return;
    final place = draft.place;
    CatMainModel? type = place?.type;
    String? typeId;
    if (isOtherType || (type == null && place?.newType == null)) {
      type = await _chooseType();
      typeId = type?.catId;
    } else {
      typeId = await controller.typeIdOf(draft);
    }
    if (typeId == null || !mounted) return;
    final typeName = type?.catName ?? place?.newType?.categoryName;
    await openModule(context, AppModule.lockedCategory,
        scope: typeId,
        name: typeName ?? '',
        onAllowed: () => controller.fillForm(entry, draft, typeId!, typeName,
            type?.imgId ?? place?.newType?.imgId));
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
              for (final type in controller.vault.catMainTable)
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
              child: !controller.isAllowed
                  ? AssistantAgreement(
                      onAllow: controller.allow, onNotNow: Get.back)
                  : Column(
                      children: [
                        Expanded(
                          child: ListView(
                            controller: controller.scroll,
                            padding: const EdgeInsets.fromLTRB(16, 8, 16, 16),
                            children: [
                              _buildWelcome(),
                              for (int i = 0; i < controller.chat.length; i++)
                                _buildEntry(i, controller.chat[i]),
                            ],
                          ),
                        ),
                        if (controller.chat.isNotEmpty) _buildSuggestionStrip(),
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
        if (controller.chat.isEmpty) ...[
          const SizedBox(height: 14),
          for (final suggestion in controller.assistant.suggestions())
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
                  onTap: () => controller.askSuggestion(suggestion),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 14, vertical: 12),
                    child: Row(
                      children: [
                        Expanded(
                          child: _inLanguage(
                            controller.chatLanguage,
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
    final suggestions = controller.assistant.suggestions();
    return SizedBox(
      height: 48,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        itemCount: suggestions.length,
        separatorBuilder: (_, __) => const SizedBox(width: 8),
        itemBuilder: (_, index) => ActionChip(
          label: _inLanguage(
            controller.chatLanguage,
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
          onPressed: () => controller.askSuggestion(suggestions[index]),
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
              controller: controller.input,
              focusNode: controller.inputFocus,
              textInputAction: TextInputAction.send,
              onChanged: (_) => detectOnTap(),
              onSubmitted: (_) => controller.send(),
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
            onPressed: controller.send,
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

  Widget _buildEntry(int entryIndex, ChatEntry entry) {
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
            onPressed: () => controller.undo(entry),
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
                    onPressed: () => controller.askSuggestion(example),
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

  List<Widget> _buildChange(ChatEntry entry, SettingChange change) {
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
                      controller.chooseOption(change, option);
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
          onPressed: () => controller.confirmSetting(entry),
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

  List<Widget> _buildEdit(int index, ChatEntry entry, RecordEdit edit) => [
        for (final change in edit.changes.entries)
          _buildValues(change.key, change.value[0], change.value[1]),
        if (edit.record != null)
          SafetyButton(
            entry.language.text(AssistantText.checkAndSave),
            key: Key('check_edit_$index'),
            onPressed: () => controller.checkEdit(entry),
          )
        else
          for (final record in edit.choices)
            SafetyButton(
              [
                record.titleName?.trim() ?? '',
                controller.vault.categoryNameFor(record.catId),
              ].where((text) => text.isNotEmpty).join(' · '),
              isPrimary: false,
              onPressed: () => controller.chooseRecord(entry, record),
            ),
      ];

  List<Widget> _buildDelete(int index, ChatEntry entry, RecordDelete delete) =>
      [
        if (delete.record != null)
          _DeleteButton(
            entry.language.text(AssistantText.delButton),
            key: Key('delete_record_$index'),
            onPressed: () => controller.confirmDelete(entry),
          )
        else
          for (final record in delete.choices)
            SafetyButton(
              [
                record.titleName?.trim() ?? '',
                controller.vault.categoryNameFor(record.catId),
              ].where((text) => text.isNotEmpty).join(' · '),
              isPrimary: false,
              onPressed: () => controller.chooseDelete(entry, record),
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
            onTap: () => controller.openRecord(record.title),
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
    final hidden = field.isSensitive && !controller.revealed.contains(position);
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
              onPressed: () => controller.toggleRevealed(position),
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
