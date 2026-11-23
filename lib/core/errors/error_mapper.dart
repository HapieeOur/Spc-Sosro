import 'dart:async';

import 'package:supabase_flutter/supabase_flutter.dart' as supabase;

import 'app_exception.dart';

class ErrorMapper {
  ErrorMapper._();

  static AppException mapSupabaseError(dynamic error) {
    if (error is supabase.PostgrestException) {
      return _mapPostgrestCode(error);
    }

    if (error is supabase.AuthException) {
      final msg = error.message.toLowerCase();
      if (msg.contains('email rate limit exceeded') || msg.contains('rate limit')) {
        return const AuthException(
          'Batas kirim email Supabase terlampaui. Harap matikan "Confirm email" di Dashboard Supabase (Authentication -> Providers -> Email -> nonaktifkan Confirm Email).',
          code: 'RATE_LIMIT',
        );
      }
      if (msg.contains('invalid login credentials')) {
        return const AuthException('Email atau kata sandi salah.', code: 'INVALID_CREDENTIALS');
      }
      if (msg.contains('user already registered')) {
        return const AuthException('Email ini sudah terdaftar sebelumnya.', code: 'ALREADY_REGISTERED');
      }
      return AuthException(error.message, code: 'AUTH');
    }

    final errStr = error.toString().toLowerCase();
    if (errStr.contains('socketexception') ||
        errStr.contains('failed host lookup') ||
        errStr.contains('networkerror') ||
        errStr.contains('clientexception')) {
      return const NetworkException('Tidak dapat terhubung ke server',
          code: 'SOCKET');
    }

    if (error is TimeoutException || errStr.contains('timeoutexception')) {
      return const NetworkException('Koneksi ke server timeout',
          code: 'TIMEOUT');
    }

    final message =
        error is Exception ? error.toString() : 'Terjadi kesalahan';
    return UnknownException(message, code: 'UNKNOWN');
  }

  static AppException _mapPostgrestCode(supabase.PostgrestException error) {
    final code = error.code;

    return switch (code) {
      'SPC01' => AuthException(error.message, code: code),
      'SPC02' => PermissionException(error.message, code: code),
      'SPC03' => AuthException(error.message, code: code),
      'SPC04' => ValidationException(error.message, code: code),
      'SPC05' => StockException(error.message, code: code),
      'SPC06' => ValidationException(error.message, code: code),
      'SPC07' => ValidationException(error.message, code: code),
      'SPC08' => ConflictException(error.message, code: code),
      _ => UnknownException(error.message, code: code),
    };
  }
}
