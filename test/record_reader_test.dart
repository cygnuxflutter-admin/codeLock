import 'package:code_lock/models/get_database/get_catmain.dart';
import 'package:code_lock/models/get_database/get_subcat.dart';
import 'package:code_lock/services/record_drafter.dart';
import 'package:code_lock/services/record_reader.dart';
import 'package:flutter_test/flutter_test.dart';

// All names and numbers here are invented or are public test numbers.

/// Lines under each other, as on a card.
List<TextLine> _card(List<String> texts) => [
      for (var i = 0; i < texts.length; i++)
        TextLine(texts[i],
            left: 40, top: i * 60.0, right: 600, bottom: i * 60.0 + 40),
    ];

Map<String, String> _read(List<TextLine> lines, Map<String, String> fields) {
  final names = fields.keys.toList();
  return {
    for (final entry in RecordReader(lines).valuesFor([
      for (final name in names)
        SubCat(subName: name, subFieldType: fields[name]),
    ]).entries)
      names[entry.key]: entry.value,
  };
}

CatMainModel _type(String id, String name) =>
    CatMainModel(catId: id, catName: name);

void main() {
  test('reads a bank card but never its PIN or security code', () {
    final lines = _card([
      'SUNRISE BANK',
      '4111 1111 1111 1111',
      'VALID THRU 08/29',
      'CVV 123',
      'PIN 4321',
    ]);
    expect(RecordReader(lines).kind, DocumentKind.card);
    expect(
        _read(lines, {
          'Card Number': '0',
          'Expiry Date': '6',
          'Issue Date': '6',
          'CVV': '0',
          'Security Code': '0',
          'PIN': '2',
        }),
        {'Card Number': '4111111111111111', 'Expiry Date': '31-Aug-2029'});
  });

  test('a long number that is not a card number is left out', () {
    expect(
        _read(_card(['4111 1111 1111 1112']), {'Card Number': '0'}), isEmpty);
  });

  test('reads both dates of a card', () {
    final lines =
        _card(['4111 1111 1111 1111', 'VALID FROM 01/24', 'VALID THRU 08/29']);
    expect(_read(lines, {'Issue Date': '6', 'Expiry Date': '6'}),
        {'Issue Date': '31-Jan-2024', 'Expiry Date': '31-Aug-2029'});
  });

  test('reads a PAN card, an Aadhaar card and a passport', () {
    final pan = _card([
      'INCOME TAX DEPARTMENT',
      'Name',
      'ASHA PATEL',
      'Date of Birth',
      '01/02/1990',
      'ABCDE1234F',
    ]);
    expect(RecordReader(pan).kind, DocumentKind.pan);
    expect(_read(pan, {'Tax Number': '4', 'Name': '1', 'Date Of Birth': '6'}), {
      'Tax Number': 'ABCDE1234F',
      'Name': 'ASHA PATEL',
      'Date Of Birth': '01-Feb-1990',
    });

    final aadhaar = _card(['आधार', 'DOB: 01/02/1990', '2345 6789 0123']);
    expect(RecordReader(aadhaar).kind, DocumentKind.aadhaar);
    expect(_read(aadhaar, {'Document Number': '1', 'Expiry Date': '6'}),
        {'Document Number': '2345 6789 0123'});

    final passport = _card([
      'REPUBLIC OF INDIA PASSPORT',
      'Passport No.',
      'Z1234567',
      'Date of Issue',
      '05/03/2020',
      'Date of Expiry',
      '04/03/2030',
    ]);
    expect(
        _read(passport, {'Number': '4', 'Issue Date': '6', 'Expiry Date': '6'}),
        {
          'Number': 'Z1234567',
          'Issue Date': '05-Mar-2020',
          'Expiry Date': '04-Mar-2030',
        });
  });

  test('takes a value beside its label', () {
    const lines = [
      TextLine('Account No', left: 0, top: 0, right: 200, bottom: 40),
      TextLine('Branch', left: 0, top: 60, right: 200, bottom: 100),
      TextLine('00123456789', left: 260, top: 2, right: 500, bottom: 42),
      TextLine('SBIN0001234', left: 260, top: 62, right: 500, bottom: 102),
    ];
    expect(_read(lines, {'Account Number': '0', 'IFSC Code': '1'}),
        {'Account Number': '00123456789', 'IFSC Code': 'SBIN0001234'});
  });

  test('impossible dates and unrelated text fill nothing', () {
    expect(_read(_card(['Expiry 45/13/2020']), {'Expires': '6'}), isEmpty);
    expect(
        _read(_card(['Happy birthday', 'Cake at 5']),
            {'User Name': '1', 'Password': '2', 'Number': '4'}),
        isEmpty);
  });

  group('typed requests', () {
    test('become a title and values', () {
      final request = RecordRequest.parse(
          'Add Netflix, username asha@example.com, password Tiger#42,x')!;
      expect(request.title, 'Netflix');
      expect(_read(request.lines, {'UserName': '1', 'Password': '2'}),
          {'UserName': 'asha@example.com', 'Password': 'Tiger#42,x'});
    });

    test('are understood in other forms', () {
      String? title(String text) => RecordRequest.parse(text)?.title;
      expect(title('please add a password for Home Wifi'), 'Home Wifi');
      expect(title('create a new login for Gmail'), 'Gmail');
      expect(title('Netflix no password add karo'), 'Netflix');
      expect(title('save my SBI account number 123456789'), 'SBI');
    });

    test('questions are not requests', () {
      for (final text in [
        'netflix password',
        'How do I add a record',
        'how can I save',
        'create a strong password',
        'make a new password',
        'show my address',
      ]) {
        expect(RecordRequest.parse(text), isNull, reason: text);
      }
    });

    test('a spoken password is left out', () {
      final request = RecordRequest.parse(
          'add netflix username asha password tiger pin 1234',
          isSpoken: true)!;
      expect(request.leftOutSecret, isTrue);
      expect(request.lines.map((line) => line.text), ['username: asha']);
    });
  });

  group('the record type', () {
    final types = [
      _type('1', 'License'),
      _type('2', 'Passport'),
      _type('3', 'Web Logins'),
      _type('4', 'Tax'),
    ];
    final drafter = RecordDrafter(types: types, fields: [
      SubCat(catId: '1', subName: 'Expires', subFieldType: '6'),
      SubCat(catId: '2', subName: 'Number', subFieldType: '4'),
      SubCat(catId: '3', subName: 'UserName', subFieldType: '1'),
      SubCat(catId: '4', subName: 'Tax Number', subFieldType: '4'),
    ]);

    RecordPlace? place(List<TextLine> lines) =>
        drafter.placeFor(RecordReader(lines).kind, lines);

    test('is one the user has when it fits', () {
      expect(
          place(_card(['INCOME TAX DEPARTMENT', 'ABCDE1234F']))?.name, 'Tax');
      expect(place(const [TextLine('username: asha')])?.name, 'Web Logins');
    });

    test('is a new one when nothing fits', () {
      final found = place(_card(['AADHAAR', '2345 6789 0123']))!;
      expect(found.type, isNull);
      expect(found.name, 'ID & Documents');
      expect(found.filledFields, ['Document Number']);
    });

    test('is left to the user when the text is unknown', () {
      expect(place(_card(['Happy birthday'])), isNull);
    });
  });
}
