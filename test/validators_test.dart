import 'package:flutter_test/flutter_test.dart';
import 'package:hotel_reservation_app/validators.dart';

void main() {
  group('validateName', () {
    test('rejects null', () {
      expect(validateName(null), 'Please enter your name');
    });

    test('rejects an empty or blank name', () {
      expect(validateName(''), 'Please enter your name');
      expect(validateName('   '), 'Please enter your name');
    });

    test('rejects a name with fewer than 3 characters', () {
      expect(validateName('Al'), 'Name must have at least 3 characters');
    });

    test('accepts a name with 3 or more characters', () {
      expect(validateName('Ali'), isNull);
      expect(validateName('  Siti Aminah  '), isNull);
    });
  });

  group('validateEmail', () {
    test('rejects an empty or blank email', () {
      expect(validateEmail(null), 'Please enter your email');
      expect(validateEmail('  '), 'Please enter your email');
    });

    test('rejects an invalid email', () {
      expect(validateEmail('ali@'), 'Enter a valid email address');
      expect(validateEmail('ali.mail.com'), 'Enter a valid email address');
    });

    test('accepts a valid email', () {
      expect(validateEmail('ali@mail.com'), isNull);
    });
  });

  group('validatePhone', () {
    test('rejects an empty phone number', () {
      expect(validatePhone(null), 'Please enter your phone number');
      expect(validatePhone(''), 'Please enter your phone number');
    });

    test('rejects fewer than 10 digits', () {
      expect(validatePhone('012345678'), 'Use 10 or 11 digits, numbers only');
    });

    test('rejects letters and more than 11 digits', () {
      expect(validatePhone('012345abcd'), 'Use 10 or 11 digits, numbers only');
      expect(
        validatePhone('012345678901'),
        'Use 10 or 11 digits, numbers only',
      );
    });

    test('accepts 10 or 11 digits', () {
      expect(validatePhone('0123456789'), isNull);
      expect(validatePhone('01234567890'), isNull);
    });
  });

  group('validateCheckIn', () {
    test('rejects no date', () {
      expect(validateCheckIn(null), 'Choose a check-in date');
    });

    test('accepts a chosen date', () {
      expect(validateCheckIn(DateTime(2026, 11, 20)), isNull);
    });
  });

  group('validateAgreement', () {
    test('rejects an unticked policy', () {
      expect(validateAgreement(false), 'Please accept the hotel policy');
    });

    test('accepts a ticked policy', () {
      expect(validateAgreement(true), isNull);
    });
  });
}
