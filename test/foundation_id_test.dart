import 'package:flutter_test/flutter_test.dart';
import 'package:foundation_manager/core.dart';

void main() {
  group('Foundation ID format', () {
    test('accepts three letters, a hyphen, and six digits', () {
      expect(isValidFoundationId('FND-204851'), isTrue);
      expect(isValidFoundationId('abc-123456'), isTrue);
      expect(isValidFoundationId('  fnd-204851  '), isTrue);
    });

    test('rejects incorrect formats', () {
      expect(isValidFoundationId('FN-204851'), isFalse);
      expect(isValidFoundationId('FND204851'), isFalse);
      expect(isValidFoundationId('FND-12345'), isFalse);
      expect(isValidFoundationId('FND-1234567'), isFalse);
      expect(isValidFoundationId('FND-12AB56'), isFalse);
      expect(isValidFoundationId('বাংলা-123456'), isFalse);
      expect(isValidFoundationId('FND-১২৩৪৫৬'), isFalse);
    });
  });

  group('Foundation role resolution', () {
    test('includes primary and additional roles once', () {
      final roles = memberRoles({
        'role': 'member',
        'additionalRoles': ['cashier', 'admin', 'cashier', '', 12],
      });
      expect(roles.toSet(), {'member', 'cashier', 'admin'});
      expect(roles.length, 3);
    });

    test('handles missing or malformed additional roles safely', () {
      expect(memberRoles({'role': 'president'}), ['president']);
      expect(memberRoles({'role': null, 'additionalRoles': 'cashier'}), isEmpty);
      expect(memberHasRole({'role': 'cashier'}, 'cashier'), isTrue);
      expect(memberHasRole({'role': 'member'}, 'president'), isFalse);
    });

    test('detects a secondary cashier role without elevating other roles', () {
      final member = {'role': 'member', 'additionalRoles': ['cashier']};
      expect(isCashierMember(member), isTrue);
      expect(isPresidentMember(member), isFalse);
      expect(isAdminMember(member), isFalse);
    });
  });
}
