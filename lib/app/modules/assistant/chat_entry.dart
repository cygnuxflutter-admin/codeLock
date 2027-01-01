import 'dart:async';

import 'package:code_lock/app/data/models/get_titles.dart';
import 'package:code_lock/app/data/services/assistant/assistant_command.dart';
import 'package:code_lock/app/data/services/assistant/assistant_language.dart';
import 'package:code_lock/app/data/services/assistant/record_drafter.dart';
import 'package:code_lock/app/data/services/assistant/record_reader.dart';
import 'package:code_lock/app/data/services/assistant/vault_assistant_service.dart';

/// One question with its answer, and what the user can still do with it.
class ChatEntry {
  ChatEntry(this.question, this.reply, this.language,
      {this.draft, this.change, this.edit, this.delete});

  final String question;
  AssistantReply reply;

  /// The language of the reply, also for its buttons.
  final AssistantLanguage language;

  /// A record the user has not checked and saved yet.
  RecordDraft? draft;

  /// A setting the user has not changed yet.
  SettingChange? change;

  /// New values for a saved record, not checked and saved yet.
  RecordEdit? edit;

  /// A record the user has not deleted yet.
  RecordDelete? delete;

  /// What became of the draft or the change.
  String? outcome;

  /// A button of this entry is at work.
  bool isBusy = false;

  /// Takes the change back.
  Future<void> Function()? undo;

  bool get holdsSecret => draft != null && !draft!.isBlank || edit != null;
}

class SettingChange {
  SettingChange(this.setting, this.to);

  final AppSetting setting;

  /// Null until the user has chosen.
  String? to;
}

class RecordEdit {
  RecordEdit(this.request, {this.record, this.choices = const []});

  final RecordRequest request;

  /// Null until the user has said which record.
  final TitleModel? record;
  final List<TitleModel> choices;

  /// Old and new values for the chat, by field name. Secrets are dots.
  final Map<String, List<String>> changes = {};
}

class RecordDelete {
  RecordDelete({this.record, this.choices = const []});

  /// Null until the user has said which record.
  final TitleModel? record;
  final List<TitleModel> choices;
}

class RecordDraft {
  RecordDraft(this.prefill, this.place);

  /// An empty form, after a question about how to add a record.
  RecordDraft.blank(this.place) : prefill = const RecordPrefill('', []);

  final RecordPrefill prefill;
  final RecordPlace? place;

  bool get isBlank =>
      prefill.title.isEmpty && prefill.lines.isEmpty && prefill.secrets.isEmpty;

  String buttonIn(AssistantLanguage language) => place == null
      ? language.text(AssistantText.chooseTheType)
      : isBlank
          ? language.text(AssistantText.openScreen, {'screen': place!.name})
          : language.text(AssistantText.checkAndSave);
}
