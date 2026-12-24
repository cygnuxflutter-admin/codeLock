import 'package:code_lock/models/get_database/get_catmain.dart';
import 'package:code_lock/models/get_database/get_subcat.dart';
import 'package:code_lock/services/record_drafter.dart';
import 'package:code_lock/services/record_reader.dart';
import 'package:code_lock/services/secret_words.dart';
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
      expect(_read(request.lines, {'UserName': '1'}),
          {'UserName': 'asha@example.com'});
      expect(request.secrets, {SecretKind.password: 'Tiger#42,x'});
    });

    test('are understood in other forms', () {
      String? title(String text) => RecordRequest.parse(text)?.title;
      expect(title('please add a password for Home Wifi'), 'Home Wifi');
      expect(title('create a new login for Gmail'), 'Gmail');
      expect(title('Netflix no password add karo'), 'Netflix');
      expect(title('save my SBI account number 123456789'), 'SBI');
    });

    test('no secret reaches the name or a field that is not for it', () {
      const requests = {
        'Add Netflix, passcode 4821': 'Netflix',
        'Add SBI mpin 4821': 'SBI',
        'Add SBI mpin4821': 'SBI',
        'Add SBI ATM, cvv 4821': 'SBI ATM',
        'Add SBI cvc: 4821': 'SBI',
        'Add SBI card security code 4821': 'SBI card',
        'Add Netflix username asha pw Tiger4821': 'Netflix',
        'Add Netflix, username asha, pasword Tiger4821': 'Netflix',
        'Add Netflix passward Tiger4821': 'Netflix',
        'Add Netflix password-Tiger4821': 'Netflix',
        'Add Netflix password4821': 'Netflix',
        'Add Netflix (password Tiger4821)': 'Netflix',
        'Add Netflix otp 4821': 'Netflix',
        'Add Netflix tiger4821 password': 'Netflix',
        'Add 4821 SBI mpin': 'SBI mpin',
        'Add SBI 4821 pin': 'SBI pin',
        'Tiger4821 Netflix password add karo': 'Netflix',
        'Add Netflix paswad Tiger4821': 'Netflix',
        'Add Netflix psswd Tiger4821': 'Netflix',
        'Add SBI pinn 4821': 'SBI',
        'Add SBI cv 4821': 'SBI',
        'Add Netflix पास्वर्ड Tiger4821': 'Netflix',
        'Add SBI पीन 4821': 'SBI',
        'Add SBI પીન 4821': 'SBI',
        'Add SBI गुप्त कोड 4821': 'SBI',
        'Add SBI ગુપ્ત કોડ 4821': 'SBI',
        'Add SBI कोड 4821': 'SBI',
        'Add SBI કોડ 4821': 'SBI',
        'Add Netflix P@ssword Tiger4821': 'Netflix',
        'Add Netflix p/w Tiger4821': 'Netflix',
        'Add SBI ccv 4821': 'SBI',
        'Add SBI m pin 4821': 'SBI',
        'Add Home Wifi key Tiger4821': 'Home Wifi',
        'Add Home Wifi psk Tiger4821': 'Home Wifi',
        'Add Netflix user asha pass Tiger4821': 'Netflix',
        'Add locker combination 4821': 'locker',
        'Add Google recovery code 4821': 'Google',
        'Add locker key 4821': 'locker',
        'Add Netflix पासवर्ड Tiger4821': 'Netflix',
        'Add SBI पिन 4821': 'SBI',
        'Add Netflix પાસવર્ડ Tiger4821': 'Netflix',
        'Add SBI પિન 4821': 'SBI',
        'Netflix password Tiger4821 add karo': 'Netflix',
        'Can you add Netflix password Tiger4821': 'Netflix',
        'Could you please save Netflix password Tiger4821?': 'Netflix',
        'I want to add Netflix password Tiger4821': 'Netflix',
        'Add password Tiger4821 for Netflix': '',
        'Add password for Netflix: Tiger4821': 'Netflix',
        'Add password for Netflix is Tiger4821': 'Netflix',
        'Add password for Netflix Tiger4821': 'Netflix',
        'Add Netflix Tiger4821 password': 'Netflix',
        'Add Netflix, Tiger4821 is the password': 'Netflix',
        'Add Netflix username password Tiger4821': 'Netflix',
        'Add Netflix password one Tiger4821': 'Netflix',
      };
      for (final isSpoken in [false, true]) {
        requests.forEach((text, title) {
          final request = RecordRequest.parse(text, isSpoken: isSpoken);
          expect(request, isNotNull, reason: text);
          expect(request!.title, title, reason: text);
          expect(request.lines.map((line) => line.text).join('\n'),
              isNot(contains('4821')),
              reason: text);
          expect(
              request.secrets.isNotEmpty ||
                  request.isSecretUnclear ||
                  request.leftOutSecret,
              isTrue,
              reason: text);
          if (isSpoken) expect(request.secrets, isEmpty, reason: text);
        });
      }
    });

    test('a password is kept exactly as typed', () {
      for (final password in [
        'Tiger42', '-Tiger42', 'Tiger42;', 'Tiger42,', 'Tiger42.', 'Tiger42?',
        '/=.Tiger', '--', 'mypass1', 'number7', 'xpasswordx', 'pin', 'a:b=c',
        '"Tiger"', 'and42', "it'sMe!", 'પાસ42', 'password', '1234', //
      ]) {
        for (final text in [
          'Add Netflix password $password',
          'Add Netflix, username asha, password: $password',
          'Add Netflix password $password username asha',
        ]) {
          final request = RecordRequest.parse(text)!;
          final kept = request.secrets[SecretKind.password];
          if (kept == null) {
            // Only allowed where the comma or the next word may belong to it.
            expect(request.isSecretUnclear, isTrue, reason: text);
            expect(text, contains(RegExp(r'(?:[,;]| [a-z]+) username asha$')),
                reason: text);
          } else {
            expect(kept, password, reason: text);
          }
          expect(request.title, 'Netflix', reason: text);
        }
      }
    });

    test('a password is left empty when its end is not clear', () {
      for (final text in [
        'Add Netflix password blue tiger',
        'Add Netflix password blue note book',
        'Add Netflix password my number 7',
        'Add Netflix password Tiger pin 1234',
        'Add Netflix password Tiger42, username asha',
        'Add Netflix password :Tiger42',
        'Can you add Netflix password Tiger42?',
        'Add Netflix password please',
        'Add Netflix password one password two',
        'Add Netflix password blue user asha',
        'Add Netflix password blue email a@b.c',
        'Add Netflix password blue website a.b',
        'Add Netflix password blue7 username horse staple',
        'Add Netflix tiger password',
        'Add Netflix pw tiger',
      ]) {
        final request = RecordRequest.parse(text)!;
        expect(request.secrets, isEmpty, reason: text);
        expect(request.isSecretUnclear, isTrue, reason: text);
        expect(request.title, 'Netflix', reason: text);
      }
    });

    test('codes go only to their own field', () {
      final request = RecordRequest.parse('Add SBI card cvv 123, pin 4821')!;
      expect(request.secrets,
          {SecretKind.cardCode: '123', SecretKind.pin: '4821'});
      final fields = [
        SubCat(subName: 'Number', subFieldType: '0'),
        SubCat(subName: 'PIN', subFieldType: '2'),
        SubCat(subName: 'CVV', subFieldType: '0'),
        SubCat(subName: 'Password', subFieldType: '2'),
      ];
      expect(
          RecordReader(request.lines, secrets: request.secrets)
              .valuesFor(fields),
          {1: '4821', 2: '123'});
      // Too long for the field: left empty, never shortened.
      expect(
          RecordReader(const [], secrets: const {SecretKind.pin: '123456789'})
              .valuesFor(fields),
          isEmpty);
    });

    test('ordinary names stay whole', () {
      String? title(String text) => RecordRequest.parse(text)?.title;
      for (final name in [
        'house key', 'SBI pin', 'Passport', 'Phone Pe', 'Home Wifi 5G',
        'Bank passbook', 'QR code scanner', 'Password', 'Postcode 380015',
        'Bus pass 2025', 'Metro pass card', 'State Bank Savings', //
      ]) {
        expect(title('Add $name'), name == 'Password' ? '' : name,
            reason: name);
      }
    });

    test('a name with an app called PW fills no password', () {
      expect(RecordRequest.parse('Add PW Skills')!.secrets, isEmpty);
    });

    test('names before the word password stay when they are names', () {
      String? title(String text) => RecordRequest.parse(text)?.title;
      expect(title('Add Home Wifi password'), 'Home Wifi');
      expect(title('Add SBI net banking password'), 'SBI net banking');
      expect(title('Add password for Gmail Work'), 'Gmail Work');
    });

    test('a loose password in a name is noticed', () {
      for (final word in ['Tiger42', 'abc123', 'ti#er', 'P@ss1']) {
        expect(SecretWords.hideLoose('Netflix $word'), 'Netflix ••••');
      }
      for (final name in [
        'Home Wifi 5G', 'Tax 2025', 'Car GJ05AB1234', 'AT&T Mobile',
        'Mail asha1@example.com', 'Wi-Fi 6E', 'Windows 11', //
      ]) {
        expect(SecretWords.hideLoose(name), name);
      }
    });

    test('a password on a photo keeps its symbols', () {
      expect(_read(_card(['Password: -Tiger42;']), {'Password': '2'}),
          {'Password': '-Tiger42;'});
      expect(_read(_card(['Password123']), {'Password': '2'}), isEmpty);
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
