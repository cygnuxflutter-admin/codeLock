import 'package:code_lock/app_routes.dart';
import 'package:code_lock/custom/colors/code_lock_color.dart';
import 'package:code_lock/custom/detectTimer.dart';
import 'package:code_lock/models/get_database/get_titles.dart';
import 'package:code_lock/modules/home_screen/home_screen_controller.dart';
import 'package:code_lock/modules/safety/scam_guard.dart';
import 'package:code_lock/services/theme_controller.dart';
import 'package:code_lock/services/vault_assistant_service.dart';
import 'package:code_lock/services/vault_insights_service.dart';
import 'package:code_lock/widget/password_generator_dialog.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';

/// Chat with the on-device assistant. It never shows ads, and the conversation
/// lives only in this widget's memory.
class VaultAssistantScreen extends StatefulWidget {
  const VaultAssistantScreen({Key? key}) : super(key: key);

  @override
  State<VaultAssistantScreen> createState() => _VaultAssistantScreenState();
}

class _ChatEntry {
  _ChatEntry(this.question, this.reply);

  final String question;
  final AssistantReply reply;
}

class _VaultAssistantScreenState extends State<VaultAssistantScreen>
    with WidgetsBindingObserver {
  final HomeScreenController _vault = Get.isRegistered<HomeScreenController>()
      ? Get.find<HomeScreenController>()
      : Get.put(HomeScreenController());
  final TextEditingController _input = TextEditingController();
  final ScrollController _scroll = ScrollController();
  final List<_ChatEntry> _chat = [];

  /// Values the user chose to show, as "entry/record/field" positions.
  final Set<String> _revealed = {};

  VaultAssistantService get _assistant => VaultAssistantService(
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
    final question = Get.arguments;
    if (question is AssistantSuggestion) {
      _chat.add(
          _ChatEntry(question.label, _assistant.answerSuggestion(question)));
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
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

  void _add(String question, AssistantReply reply) {
    setState(() {
      _revealed.clear();
      _chat.add(_ChatEntry(question, reply));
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
    _input.clear();
    _add(question, _assistant.answer(question));
  }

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

  static String _actionLabel(AssistantAction action) {
    switch (action) {
      case AssistantAction.openBackup:
        return 'Open Backup & Data';
      case AssistantAction.openGenerator:
        return 'Open password generator';
      case AssistantAction.openSettings:
        return 'Open Settings';
    }
  }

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
                'Works offline, on this phone',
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
            'Type the name of a record to find its password, or ask about your '
            'security. Your questions are not saved or sent anywhere.',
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
                          child: Text(
                            suggestion.label,
                            style: TextStyle(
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
          label: Text(
            suggestions[index].label,
            style: TextStyle(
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
              textInputAction: TextInputAction.send,
              onChanged: (_) => detectOnTap(),
              onSubmitted: (_) => _send(),
              maxLength: 200,
              // Asks the keyboard not to learn what is typed here.
              autocorrect: false,
              autofillHints: null,
              enableSuggestions: false,
              enableIMEPersonalizedLearning: false,
              style: TextStyle(color: CodeLockColor.white, fontSize: 15),
              decoration: InputDecoration(
                counterText: '',
                hintText: 'Type a record name or a question',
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
            child: Text(
              entry.question,
              style: const TextStyle(fontSize: 14.5, color: Colors.white),
            ),
          ),
        ),
        const SizedBox(height: 10),
        _bubble(child: Text(reply.text, style: _replyStyle)),
        for (int r = 0; r < reply.records.length; r++) ...[
          const SizedBox(height: 8),
          _buildRecord('$entryIndex/$r', reply.records[r]),
        ],
        if (reply.action != null)
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: () => _runAction(reply.action!),
              child: Text(
                _actionLabel(reply.action!),
                style: TextStyle(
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
