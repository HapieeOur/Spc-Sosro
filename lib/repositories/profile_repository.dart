import 'package:spc_sosro/core/errors/app_exception.dart';
import 'package:spc_sosro/core/errors/error_mapper.dart';
import 'package:spc_sosro/models/profile.dart';
import 'package:spc_sosro/services/deleted_records_registry.dart';
import 'package:spc_sosro/services/edge_function_service.dart';
import 'package:spc_sosro/services/supabase_service.dart';

class ProfileRepository {
  Future<Profile> fetchCurrentProfile({String? userId}) async {
    try {
      final resolvedUserId = userId ?? SupabaseService.auth.currentUser?.id;
      if (resolvedUserId == null || resolvedUserId.isEmpty) {
        throw const AuthException('Pengguna belum masuk', code: 'SPC01');
      }

      final deletedIds =
          await DeletedRecordsRegistry.instance.getDeletedUserIds();
      if (deletedIds.contains(resolvedUserId)) {
        throw const AuthException(
          'Akun Anda telah dihapus oleh Administrator.',
          code: 'USER_DELETED',
        );
      }

      final response = await SupabaseService.client
          .from('profiles')
          .select()
          .eq('id', resolvedUserId)
          .maybeSingle();

      if (response == null) {
        throw const AuthException(
          'Data profil akun tidak ditemukan di server atau belum tersinkron. Hubungi Administrator.',
          code: 'PROFILE_NOT_FOUND',
        );
      }

      return Profile.fromJson(response);
    } catch (e) {
      if (e is AppException) rethrow;
      throw ErrorMapper.mapSupabaseError(e);
    }
  }

  Future<List<Profile>> fetchAllProfiles() async {
    try {
      final response = await SupabaseService.client
          .from('profiles')
          .select()
          .order('full_name');

      final deletedIds =
          await DeletedRecordsRegistry.instance.getDeletedUserIds();

      final profiles = (response as List)
          .map((json) => Profile.fromJson(json as Map<String, dynamic>))
          .toList();

      return DeletedRecordsRegistry.filterOutDeleted(
        profiles,
        deletedIds,
        (p) => p.id,
      );
    } catch (e) {
      throw ErrorMapper.mapSupabaseError(e);
    }
  }

  Future<void> setUserStatus({
    required String userId,
    required bool isActive,
  }) async {
    try {
      await SupabaseService.client.rpc(
        'admin_set_user_status',
        params: {'p_user_id': userId, 'p_is_active': isActive},
      );
      if (isActive) {
        await DeletedRecordsRegistry.instance.unmarkUserDeleted(userId);
      }
    } catch (e) {
      throw ErrorMapper.mapSupabaseError(e);
    }
  }

  /// Menghapus akun pengguna.
  ///
  /// Urutan percobaan:
  /// 1. Edge Function `admin-users` (menghapus auth user + profil).
  /// 2. RPC `admin_delete_user` bila tersedia di database.
  /// 3. Fallback aman: nonaktifkan akun via RPC `admin_set_user_status`
  ///    agar tidak bisa login lagi, lalu simpan ke `DeletedRecordsRegistry`.
  Future<void> deleteUser({required String userId}) async {
    try {
      if (SupabaseService.auth.currentUser?.id == userId) {
        throw const ValidationException(
          'Anda tidak dapat menghapus akun yang sedang digunakan.',
          code: 'SPC04',
        );
      }

      try {
        await EdgeFunctionService().deleteUser(userId: userId);
        return;
      } catch (edgeErr) {
        final msg = edgeErr.toString().toLowerCase();
        if (msg.contains('spc02') || msg.contains('spc04')) {
          rethrow;
        }
      }

      try {
        await SupabaseService.client.rpc(
          'admin_delete_user',
          params: {'p_user_id': userId},
        );
        return;
      } catch (rpcErr) {
        if (!DeletedRecordsRegistry.shouldUseSoftDeleteFallback(rpcErr)) {
          rethrow;
        }
      }

      await setUserStatus(userId: userId, isActive: false);
      await DeletedRecordsRegistry.instance.markUserDeleted(userId);
    } catch (e) {
      if (e is AppException) rethrow;
      throw ErrorMapper.mapSupabaseError(e);
    }
  }

  Future<void> adminUpdateProfile({
    required String userId,
    required String fullName,
    required String role,
    required bool isActive,
  }) async {
    try {
      try {
        await SupabaseService.client.rpc(
          'admin_update_profile',
          params: {
            'p_user_id': userId,
            'p_full_name': fullName,
            'p_role': role,
            'p_is_active': isActive,
          },
        );
      } catch (_) {
        // Fallback update langsung ke tabel profiles
        await SupabaseService.client
            .from('profiles')
            .update({
              'full_name': fullName,
              'role': role,
              'is_active': isActive,
              'updated_at': DateTime.now().toIso8601String(),
            })
            .eq('id', userId);
      }
      if (isActive) {
        await DeletedRecordsRegistry.instance.unmarkUserDeleted(userId);
      }
    } catch (e) {
      throw ErrorMapper.mapSupabaseError(e);
    }
  }
}
