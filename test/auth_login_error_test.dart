import 'package:flutter_test/flutter_test.dart';
import 'package:spc_sosro/core/constants/app_constants.dart';
import 'package:spc_sosro/core/errors/app_exception.dart';
import 'package:spc_sosro/models/profile.dart';
import 'package:spc_sosro/providers/auth_provider.dart';

void main() {
  group('Profile.fromJson resilience', () {
    test('handles null updated_at, null email, and uppercase role gracefully', () {
      final profile = Profile.fromJson({
        'id': 'u-1',
        'email': null,
        'full_name': 'Budi Operator',
        'role': 'OPERATOR',
        'is_active': true,
        'created_at': '2026-11-10T08:00:00Z',
        'updated_at': null,
      });

      expect(profile.id, 'u-1');
      expect(profile.email, '');
      expect(profile.fullName, 'Budi Operator');
      expect(profile.role, AppRole.operator);
      expect(profile.isActive, isTrue);
    });
  });

  group('AuthController.classifyLoginError', () {
    test('does NOT misclassify "Access denied" as pending Admin ACC', () {
      final result = AuthController.classifyLoginError(
        const PermissionException('Access denied for table profiles', code: '42501'),
      );
      expect(result.isDenied, isFalse);
      expect(result.message, contains('Access denied'));
    });

    test('gives clear message for Supabase "Email not confirmed" instead of fake ACC pending', () {
      final result = AuthController.classifyLoginError(
        const AuthException('Email not confirmed', code: 'AUTH'),
      );
      expect(result.isDenied, isFalse);
      expect(result.message.toLowerCase(), contains('konfirmasi'));
    });

    test('keeps USER_DELETED as denied with deleted message', () {
      final result = AuthController.classifyLoginError(
        const AuthException('Akun Anda telah dihapus oleh Administrator.', code: 'USER_DELETED'),
      );
      expect(result.isDenied, isTrue);
      expect(result.message, contains('telah dihapus'));
    });

    test('marks explicit inactive/pending ACC errors as denied', () {
      final result = AuthController.classifyLoginError(
        const AuthException('Akun Anda belum aktif / menunggu ACC admin'),
      );
      expect(result.isDenied, isTrue);
      expect(result.message, contains('belum diaktivasi'));
    });

    test('keeps NetworkException as error, not denied', () {
      final result = AuthController.classifyLoginError(
        const NetworkException('Tidak dapat terhubung ke server'),
      );
      expect(result.isDenied, isFalse);
      expect(result.message, 'Tidak dapat terhubung ke server');
    });
  });
}
