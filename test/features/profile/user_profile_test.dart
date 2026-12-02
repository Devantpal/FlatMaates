import 'dart:typed_data';

import 'package:flatmaates/core/result/result.dart';
import 'package:flatmaates/features/profile/data/user_profile_repository.dart';
import 'package:flatmaates/features/profile/domain/user_profile.dart';
import 'package:flatmaates/features/profile/presentation/profile_providers.dart';
import 'package:flatmaates/features/profile/presentation/profile_screen.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeUserProfileRepository implements UserProfileRepository {
  _FakeUserProfileRepository(this.profile);

  UserProfile profile;

  @override
  Future<Result<UserProfile>> fetchMyProfile() async => Success(profile);

  @override
  Future<Result<UserProfile>> updateMyProfile({
    required String fullName,
    String? phone,
    String? upiId,
  }) async {
    profile = profile.copyWith(fullName: fullName, phone: phone, upiId: upiId);
    return Success(profile);
  }

  @override
  Future<Result<UserProfile>> uploadAvatar({
    required Uint8List bytes,
    required String fileExtension,
  }) async {
    profile = profile.copyWith(
      avatarUrl: 'https://example.supabase.co/storage/v1/object/public/avatars/u1/a.jpg',
    );
    return Success(profile);
  }

  @override
  Future<Result<UserProfile>> removeAvatar() async {
    profile = profile.copyWith(clearAvatarUrl: true);
    return Success(profile);
  }

  @override
  Future<Result<void>> changePassword({required String newPassword}) async {
    return const Success<void>(null);
  }
}

void main() {
  group('UserProfile validation', () {
    test('validates full name, phone, and UPI ID', () {
      expect(UserProfile.validateFullName('Rahul Verma').isSuccess, isTrue);
      expect(UserProfile.validateFullName('').isFailure, isTrue);

      expect(
        UserProfile.normalizeOptionalPhone('+91 9876543210').isSuccess,
        isTrue,
      );
      expect(UserProfile.normalizeOptionalPhone('123').isFailure, isTrue);

      expect(UserProfile.normalizeOptionalUpiId('rahul@okaxis').isSuccess, isTrue);
      expect(UserProfile.normalizeOptionalUpiId('invalid-upi').isFailure, isTrue);
    });

    test('validates avatar MIME extension and 2MB size limit', () {
      expect(
        UserProfile.validateAvatarUpload(
          byteLength: 1024,
          fileExtension: 'jpg',
        ).isSuccess,
        isTrue,
      );
      expect(
        UserProfile.validateAvatarUpload(
          byteLength: 1024,
          fileExtension: 'svg',
        ).isFailure,
        isTrue,
      );
      expect(
        UserProfile.validateAvatarUpload(
          byteLength: UserProfile.maxAvatarBytes + 1,
          fileExtension: 'png',
        ).isFailure,
        isTrue,
      );
      expect(
        UserProfile.validateAvatarUpload(
          byteLength: 0,
          fileExtension: 'webp',
        ).isFailure,
        isTrue,
      );
    });
  });

  group('ProfileScreen widget', () {
    testWidgets('renders profile details and action buttons', (tester) async {
      final profile = UserProfile(
        id: 'user-123',
        fullName: 'QA Flatmate',
        email: 'qa.flatmaates@gmail.com',
        phone: '+91 9876543210',
        upiId: 'qa@upi',
        createdAt: DateTime.utc(2026, 1, 15),
        updatedAt: DateTime.utc(2026, 1, 15),
      );
      final repo = _FakeUserProfileRepository(profile);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            userProfileRepositoryProvider.overrideWithValue(repo),
            userProfileProvider.overrideWith((ref) async => profile),
          ],
          child: const MaterialApp(
            home: ProfileScreen(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('QA Flatmate'), findsNWidgets(2));
      expect(find.text('qa.flatmaates@gmail.com'), findsNWidgets(2));
      expect(find.text('+91 9876543210'), findsOneWidget);
      expect(find.text('Change photo'), findsOneWidget);

      await tester.scrollUntilVisible(find.text('Sign Out'), 200);
      await tester.pumpAndSettle();

      expect(find.text('Edit Profile'), findsOneWidget);
      expect(find.text('Change Password'), findsOneWidget);
      expect(find.text('Security'), findsOneWidget);
      expect(find.text('Sign Out'), findsOneWidget);
    });
  });
}
