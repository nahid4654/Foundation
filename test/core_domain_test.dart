import 'package:flutter_test/flutter_test.dart';
import 'package:foundation_manager/core.dart';

void main() {
  group('Foundation ID validation', () {
    test('accepts three English letters, hyphen, and six digits', () {
      expect(isValidFoundationId('FND-204851'), isTrue);
      expect(isValidFoundationId('abc-123456'), isTrue);
    });

    test('normalizes spaces and letter case before validating', () {
      expect(isValidFoundationId(' fnd-204851 '), isTrue);
    });

    test('rejects malformed or non-English IDs', () {
      expect(isValidFoundationId('FN-204851'), isFalse);
      expect(isValidFoundationId('FND-20485'), isFalse);
      expect(isValidFoundationId('FND-2048517'), isFalse);
      expect(isValidFoundationId('এফএনডি-২০৪৮৫১'), isFalse);
      expect(isValidFoundationId('FND_204851'), isFalse);
    });
  });

  group('Foundation-specific member roles', () {
    test('combines primary and additional roles without duplicates', () {
      final member = <String, dynamic>{
        'role': 'member',
        'additionalRoles': ['cashier', 'secretary', 'cashier'],
      };
      expect(memberRoles(member), ['member', 'cashier', 'secretary']);
      expect(memberHasRole(member, 'cashier'), isTrue);
      expect(memberHasRole(member, 'president'), isFalse);
    });

    test('ignores empty and non-string role values', () {
      final member = <String, dynamic>{
        'role': 'member',
        'additionalRoles': ['', null, 10, 'admin'],
      };
      expect(memberRoles(member), ['member', 'admin']);
    });

    test('recognizes primary or additional role consistently', () {
      expect(isPresidentMember({'role': 'president'}), isTrue);
      expect(isCashierMember({'role': 'member', 'additionalRoles': ['cashier']}), isTrue);
      expect(isAdminMember({'role': 'member', 'additionalRoles': ['admin']}), isTrue);
    });
  });
}
