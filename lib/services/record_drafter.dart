import 'package:code_lock/models/get_database/get_catmain.dart';
import 'package:code_lock/models/get_database/get_subcat.dart';
import 'package:code_lock/services/record_reader.dart';
import 'package:code_lock/services/secret_words.dart';
import 'package:code_lock/services/vault_insights_service.dart';
import 'package:flutter/material.dart' show Icons;

/// What the add screen opens with. Nothing is saved until the user taps Save.
class RecordPrefill {
  final String title;
  final List<TextLine> lines;
  final bool isPhoto;

  /// Secrets the user typed, exactly as typed.
  final Map<SecretKind, String> secrets;

  const RecordPrefill(this.title, this.lines,
      {this.isPhoto = false, this.secrets = const {}});
}

/// Where a new record goes: a type the user has, or one the app can add.
class RecordPlace {
  final CatMainModel? type;
  final QuickTemplatePreset? newType;
  final List<String> filledFields;

  /// Typed secrets that this type has a field for.
  final Set<SecretKind> heldSecrets;

  const RecordPlace(
      {this.type,
      this.newType,
      this.filledFields = const [],
      this.heldSecrets = const {}});

  String get name => type?.catName?.trim() ?? newType?.categoryName ?? '';
}

/// Picks the record type for text from a photo or a typed request.
class RecordDrafter {
  const RecordDrafter({required this.types, required this.fields});

  final List<CatMainModel> types;
  final List<SubCat> fields;

  static const _documents = QuickTemplatePreset(
    id: 'assistant_document',
    title: 'ID / Document',
    subtitle: 'Number and expiry',
    categoryName: 'ID & Documents',
    imgId: 'i8',
    matchKeywords: ['id & documents'],
    icon: Icons.badge_rounded,
    fields: [
      QuickTemplateField(name: 'Document Number', fieldType: 1),
      QuickTemplateField(name: 'Expiry Date', fieldType: 6),
      QuickTemplateField(name: 'Document Photo', fieldType: 5),
      QuickTemplateField(name: 'Notes', fieldType: 10),
    ],
  );

  static QuickTemplatePreset? _newTypeFor(DocumentKind kind) {
    QuickTemplatePreset? preset(String id) {
      for (final item in VaultInsightsService.quickTemplates) {
        if (item.id == id) return item;
      }
      return null;
    }

    switch (kind.name) {
      case 'Bank card':
        return preset('payment_card');
      case 'Bank account':
        return preset('bank_upi');
      case 'Wi-Fi network':
        return preset('wifi_network');
      case 'Login':
        return preset('login_2fa');
      case 'Vehicle document':
        return null;
      default:
        return _documents;
    }
  }

  List<String> _filled(List<SubCat> places, RecordReader reader) => [
        for (final index in reader.valuesFor(places).keys.toList()..sort())
          places[index].subName?.trim() ?? '',
      ];

  RecordPlace _inType(CatMainModel type, RecordReader reader) {
    final places = fields.where((field) => field.catId == type.catId).toList();
    return RecordPlace(
      type: type,
      filledFields: _filled(places, reader),
      heldSecrets: reader.secretPlaces(places).keys.toSet(),
    );
  }

  RecordPlace _inNewType(QuickTemplatePreset preset, RecordReader reader) {
    final places = [
      for (final field in preset.fields)
        SubCat(subName: field.name, subFieldType: '${field.fieldType}'),
    ];
    return RecordPlace(
      newType: preset,
      filledFields: _filled(places, reader),
      heldSecrets: reader.secretPlaces(places).keys.toSet(),
    );
  }

  /// The place where most of the text fits, or null when the user must choose.
  RecordPlace? placeFor(DocumentKind? kind, List<TextLine> lines,
      {Map<SecretKind, String> secrets = const {}}) {
    if (kind == null) return null;
    final reader = RecordReader(lines, secrets: secrets);
    RecordPlace? best;
    for (final word in kind.typeWords) {
      final pattern = RegExp('\\b${RegExp.escape(word)}s?\\b');
      for (final type in types) {
        if (!pattern.hasMatch((type.catName ?? '').toLowerCase())) continue;
        final place = _inType(type, reader);
        if (best == null ||
            place.filledFields.length > best.filledFields.length) {
          best = place;
        }
      }
    }
    final preset = _newTypeFor(kind);
    if (preset == null) return best;
    final existing = VaultInsightsService.findMatchingCategory(preset, types);
    final place = existing != null
        ? _inType(existing, reader)
        : _inNewType(preset, reader);
    // A type the user already has is better, unless it holds less.
    return best == null || place.filledFields.length > best.filledFields.length
        ? place
        : best;
  }
}
