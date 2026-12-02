import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/result/result.dart';
import '../domain/user_profile.dart';

abstract interface class UserProfileRepository {
  Future<Result<UserProfile>> fetchMyProfile();

  Future<Result<UserProfile>> updateMyProfile({
    required String fullName,
    String? phone,
    String? upiId,
  });

  Future<Result<UserProfile>> uploadAvatar({
    required Uint8List bytes,
    required String fileExtension,
  });

  Future<Result<UserProfile>> removeAvatar();

  Future<Result<void>> changePassword({required String newPassword});
}

final class SupabaseUserProfileRepository implements UserProfileRepository {
  const SupabaseUserProfileRepository(this._client);

  final SupabaseClient? _client;
  static const String _avatarBucket = 'avatars';

  @override
  Future<Result<UserProfile>> fetchMyProfile() async {
    final client = _client;
    final authUser = client?.auth.currentUser;
    if (client == null || authUser == null) {
      return const Failure<UserProfile>(
        AuthenticationError(
          userMessage: 'Please sign in to view your profile.',
          developerMessage: 'No authenticated user for fetchMyProfile',
        ),
      );
    }
    try {
      final row = await client
          .from('users')
          .select('id, full_name, email, phone, avatar_url, upi_id, created_at, updated_at')
          .eq('id', authUser.id)
          .maybeSingle();

      if (row != null) {
        return Success<UserProfile>(UserProfile.fromJson(row));
      }

      final now = DateTime.now().toUtc();
      return Success<UserProfile>(
        UserProfile(
          id: authUser.id,
          fullName:
              (authUser.userMetadata?['full_name'] as String?)?.trim() ??
                  authUser.email?.split('@').first ??
                  'FlatMaates User',
          email: authUser.email ?? '',
          phone: authUser.phone,
          avatarUrl: authUser.userMetadata?['avatar_url'] as String?,
          createdAt: DateTime.tryParse(authUser.createdAt) ?? now,
          updatedAt: now,
        ),
      );
    } on PostgrestException catch (e, st) {
      return Failure<UserProfile>(
        DatabaseError(
          userMessage: 'Unable to load your profile.',
          developerMessage: e.message,
          cause: e,
          stackTrace: st,
        ),
      );
    } catch (e, st) {
      return Failure<UserProfile>(
        UnknownError(
          userMessage: 'Unable to load your profile.',
          developerMessage: e.toString(),
          cause: e,
          stackTrace: st,
        ),
      );
    }
  }

  @override
  Future<Result<UserProfile>> updateMyProfile({
    required String fullName,
    String? phone,
    String? upiId,
  }) async {
    final client = _client;
    final authUser = client?.auth.currentUser;
    if (client == null || authUser == null) {
      return const Failure<UserProfile>(
        AuthenticationError(
          userMessage: 'Please sign in to update your profile.',
          developerMessage: 'No authenticated user for updateMyProfile',
        ),
      );
    }

    final nameCheck = UserProfile.validateFullName(fullName);
    if (nameCheck.isFailure) {
      return Failure<UserProfile>(nameCheck.failureOrNull!);
    }

    final phoneRes = UserProfile.normalizeOptionalPhone(phone);
    if (phoneRes.isFailure) {
      return Failure<UserProfile>(phoneRes.failureOrNull!);
    }

    final upiRes = UserProfile.normalizeOptionalUpiId(upiId);
    if (upiRes.isFailure) {
      return Failure<UserProfile>(upiRes.failureOrNull!);
    }

    final trimmedName = fullName.trim();
    try {
      final updated = await client
          .from('users')
          .update({
            'full_name': trimmedName,
            'phone': phoneRes.valueOrNull,
            'upi_id': upiRes.valueOrNull,
          })
          .eq('id', authUser.id)
          .select('id, full_name, email, phone, avatar_url, upi_id, created_at, updated_at')
          .single();

      await client.auth.updateUser(
        UserAttributes(data: {'full_name': trimmedName}),
      );

      return Success<UserProfile>(UserProfile.fromJson(updated));
    } on PostgrestException catch (e, st) {
      return Failure<UserProfile>(
        DatabaseError(
          userMessage: 'Could not update profile.',
          developerMessage: e.message,
          cause: e,
          stackTrace: st,
        ),
      );
    } catch (e, st) {
      return Failure<UserProfile>(
        UnknownError(
          userMessage: 'Could not update profile.',
          developerMessage: e.toString(),
          cause: e,
          stackTrace: st,
        ),
      );
    }
  }

  @override
  Future<Result<UserProfile>> uploadAvatar({
    required Uint8List bytes,
    required String fileExtension,
  }) async {
    final client = _client;
    final authUser = client?.auth.currentUser;
    if (client == null || authUser == null) {
      return const Failure<UserProfile>(
        AuthenticationError(
          userMessage: 'Please sign in to upload a profile photo.',
          developerMessage: 'No authenticated user for uploadAvatar',
        ),
      );
    }

    final extRes = UserProfile.validateAvatarUpload(
      byteLength: bytes.length,
      fileExtension: fileExtension,
    );
    if (extRes.isFailure) {
      return Failure<UserProfile>(extRes.failureOrNull!);
    }

    final ext = extRes.valueOrNull!;
    final objectPath =
        '${authUser.id}/avatar_${DateTime.now().toUtc().millisecondsSinceEpoch}.$ext';

    try {
      await client.storage.from(_avatarBucket).uploadBinary(
            objectPath,
            bytes,
            fileOptions: FileOptions(
              contentType: UserProfile.mimeTypeForExtension(ext),
              upsert: true,
            ),
          );

      final publicUrl =
          client.storage.from(_avatarBucket).getPublicUrl(objectPath);

      final updated = await client
          .from('users')
          .update({'avatar_url': publicUrl})
          .eq('id', authUser.id)
          .select('id, full_name, email, phone, avatar_url, upi_id, created_at, updated_at')
          .single();

      await client.auth.updateUser(
        UserAttributes(data: {'avatar_url': publicUrl}),
      );

      return Success<UserProfile>(UserProfile.fromJson(updated));
    } on StorageException catch (e, st) {
      return Failure<UserProfile>(
        NetworkError(
          userMessage: 'Unable to upload profile photo. Check storage permissions.',
          developerMessage: e.message,
          cause: e,
          stackTrace: st,
        ),
      );
    } on PostgrestException catch (e, st) {
      return Failure<UserProfile>(
        DatabaseError(
          userMessage: 'Photo uploaded, but failed to save profile link.',
          developerMessage: e.message,
          cause: e,
          stackTrace: st,
        ),
      );
    } catch (e, st) {
      return Failure<UserProfile>(
        UnknownError(
          userMessage: 'Unable to upload profile photo.',
          developerMessage: e.toString(),
          cause: e,
          stackTrace: st,
        ),
      );
    }
  }

  @override
  Future<Result<UserProfile>> removeAvatar() async {
    final client = _client;
    final authUser = client?.auth.currentUser;
    if (client == null || authUser == null) {
      return const Failure<UserProfile>(
        AuthenticationError(
          userMessage: 'Please sign in to remove your profile photo.',
          developerMessage: 'No authenticated user for removeAvatar',
        ),
      );
    }

    try {
      final existing = await client.storage
          .from(_avatarBucket)
          .list(path: authUser.id);
      if (existing.isNotEmpty) {
        final paths = existing.map((e) => '${authUser.id}/${e.name}').toList();
        await client.storage.from(_avatarBucket).remove(paths);
      }

      final updated = await client
          .from('users')
          .update({'avatar_url': null})
          .eq('id', authUser.id)
          .select('id, full_name, email, phone, avatar_url, upi_id, created_at, updated_at')
          .single();

      await client.auth.updateUser(
        UserAttributes(data: {'avatar_url': null}),
      );

      return Success<UserProfile>(UserProfile.fromJson(updated));
    } catch (e, st) {
      return Failure<UserProfile>(
        UnknownError(
          userMessage: 'Unable to remove profile photo.',
          developerMessage: e.toString(),
          cause: e,
          stackTrace: st,
        ),
      );
    }
  }

  @override
  Future<Result<void>> changePassword({required String newPassword}) async {
    final client = _client;
    if (client == null) {
      return const Failure<void>(
        AuthenticationError(
          userMessage: 'Authentication service is not configured.',
          developerMessage: 'SupabaseClient is null in changePassword',
        ),
      );
    }
    final trimmed = newPassword.trim();
    if (trimmed.length < 8) {
      return const Failure<void>(
        ValidationError(
          userMessage: 'New password must be at least 8 characters.',
          developerMessage: 'Password shorter than 8 characters',
        ),
      );
    }
    try {
      await client.auth.updateUser(UserAttributes(password: trimmed));
      return const Success<void>(null);
    } on AuthException catch (e, st) {
      return Failure<void>(
        AuthenticationError(
          userMessage: e.message,
          developerMessage: e.message,
          cause: e,
          stackTrace: st,
        ),
      );
    } catch (e, st) {
      return Failure<void>(
        UnknownError(
          userMessage: 'Unable to change password.',
          developerMessage: e.toString(),
          cause: e,
          stackTrace: st,
        ),
      );
    }
  }
}
