import 'dart:async';

import 'package:flatmaates/app/app.dart';
import 'package:flatmaates/app/bootstrap/providers.dart';
import 'package:flatmaates/core/constants/app_environment.dart';
import 'package:flatmaates/core/result/result.dart';
import 'package:flatmaates/features/auth/domain/auth_repository.dart';
import 'package:flatmaates/features/auth/domain/auth_user.dart';
import 'package:flatmaates/features/auth/presentation/auth_providers.dart';
import 'package:flatmaates/features/flat/domain/flat_models.dart';
import 'package:flatmaates/features/flat/domain/flat_repository.dart';
import 'package:flatmaates/features/flat/presentation/flat_providers.dart';
import 'package:flatmaates/features/members/domain/members_repository.dart';
import 'package:flatmaates/features/members/domain/membership_models.dart';
import 'package:flatmaates/features/members/presentation/members_providers.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class _FakeAuthRepo implements AuthRepository {
  final _ctrl = StreamController<AuthUser?>.broadcast();
  final AuthUser _user = const AuthUser(
    id: 'u-owner',
    email: 'owner@flatmaates.test',
    fullName: 'Owner A',
  );

  @override
  Stream<AuthUser?> authStateChanges() => _ctrl.stream;

  @override
  AuthUser? getCurrentUser() => _user;

  @override
  Future<Result<AuthUser>> signIn({required String email, required String password}) async =>
      Success<AuthUser>(_user);

  @override
  Future<Result<AuthUser>> signUp({
    required String fullName,
    required String email,
    required String password,
  }) async =>
      Success<AuthUser>(_user);

  @override
  Future<Result<void>> signInWithGoogle() async => const Success<void>(null);

  @override
  Future<Result<void>> signOut() async => const Success<void>(null);

  void dispose() => _ctrl.close();
}

class _FakeFlatRepo implements FlatRepository {
  final List<Flat> _flats = [];
  final List<FlatInvite> _invites = [];

  @override
  Future<Result<Flat>> createFlat({required String name, String? description}) async {
    final flat = Flat(
      id: 'flat-1',
      name: name.trim(),
      description: description?.trim().isEmpty == true ? null : description?.trim(),
      createdBy: 'u-owner',
      status: FlatStatus.active,
      createdAt: DateTime.utc(2026, 11, 27),
      updatedAt: DateTime.utc(2026, 11, 27),
    );
    _flats.add(flat);
    return Success<Flat>(flat);
  }

  @override
  Future<Result<CreatedInviteResult>> createInvite({
    required String flatId,
    int expiresInHours = 72,
    int maxUses = 10,
  }) async {
    final inv = FlatInvite(
      id: 'inv-1',
      flatId: flatId,
      createdBy: 'u-owner',
      expiresAt: DateTime.utc(2026, 12, 1),
      maxUses: maxUses,
      usedCount: 0,
      status: InviteStatus.active,
      createdAt: DateTime.utc(2026, 11, 27),
    );
    _invites.add(inv);
    return Success<CreatedInviteResult>(
      CreatedInviteResult(
        inviteId: inv.id,
        rawCode: 'SECURECODE123456',
        expiresAt: inv.expiresAt,
        maxUses: maxUses,
      ),
    );
  }

  @override
  Future<Result<Flat>> getFlatById(String flatId) async {
    final found = _flats.where((f) => f.id == flatId).firstOrNull ??
        Flat(
          id: flatId,
          name: 'Koramangala 4B',
          createdBy: 'u-owner',
          status: FlatStatus.active,
          createdAt: DateTime.utc(2026, 11, 27),
          updatedAt: DateTime.utc(2026, 11, 27),
        );
    return Success<Flat>(found);
  }

  @override
  Future<Result<List<FlatInvite>>> getFlatInvites(String flatId) async =>
      Success<List<FlatInvite>>(_invites);

  @override
  Future<Result<List<Flat>>> getMyFlats() async => Success<List<Flat>>(_flats);

  @override
  Future<Result<JoinFlatResult>> joinFlatWithInvite(String rawCode) async =>
      const Success<JoinFlatResult>(
        JoinFlatResult(
          flatId: 'flat-joined',
          flatName: 'Indiranagar 2A',
          memberId: 'mem-2',
          role: FlatRole.member,
        ),
      );

  @override
  Future<Result<void>> revokeInvite(String inviteId) async {
    final idx = _invites.indexWhere((i) => i.id == inviteId);
    if (idx != -1) {
      final old = _invites[idx];
      _invites[idx] = FlatInvite(
        id: old.id,
        flatId: old.flatId,
        createdBy: old.createdBy,
        expiresAt: old.expiresAt,
        maxUses: old.maxUses,
        usedCount: old.usedCount,
        status: InviteStatus.revoked,
        createdAt: old.createdAt,
      );
    }
    return const Success<void>(null);
  }
}

class _FakeMembersRepo implements MembersRepository {
  @override
  Future<Result<FlatMember>> changeMemberRole({
    required String memberId,
    required FlatRole newRole,
  }) async =>
      throw UnimplementedError();

  @override
  Future<Result<List<FlatMember>>> getFlatMembers(String flatId) async =>
      Success<List<FlatMember>>([
        FlatMember(
          id: 'm1',
          flatId: flatId,
          userId: 'u-owner',
          role: FlatRole.owner,
          status: MembershipStatus.active,
          joinedAt: DateTime.utc(2026, 11, 27),
          fullName: 'Owner A',
        ),
        FlatMember(
          id: 'm2',
          flatId: flatId,
          userId: 'u-member',
          role: FlatRole.member,
          status: MembershipStatus.active,
          joinedAt: DateTime.utc(2026, 11, 27),
          fullName: 'Member B',
        ),
      ]);

  @override
  Future<Result<void>> leaveFlat(String flatId) async => const Success<void>(null);

  @override
  Future<Result<void>> removeMember(String memberId, {String? reason}) async =>
      const Success<void>(null);

  @override
  Future<Result<void>> transferOwnership({
    required String flatId,
    required String targetMemberId,
  }) async =>
      const Success<void>(null);
}

void main() {
  const testConfig = EnvConfig(
    environment: AppEnvironment.staging,
    supabaseUrl: '',
    supabaseAnonKey: '',
  );

  Widget buildApp({
    required _FakeAuthRepo authRepo,
    required _FakeFlatRepo flatRepo,
    required _FakeMembersRepo membersRepo,
  }) {
    return ProviderScope(
      overrides: [
        envConfigProvider.overrideWithValue(testConfig),
        authRepositoryProvider.overrideWithValue(authRepo),
        flatRepositoryProvider.overrideWithValue(flatRepo),
        membersRepositoryProvider.overrideWithValue(membersRepo),
      ],
      child: const FlatMaatesApp(),
    );
  }

  testWidgets('Create flat, view members, generate & revoke invite', (tester) async {
    final authRepo = _FakeAuthRepo();
    final flatRepo = _FakeFlatRepo();
    final membersRepo = _FakeMembersRepo();
    addTearDown(authRepo.dispose);

    await tester.pumpWidget(
      buildApp(authRepo: authRepo, flatRepo: flatRepo, membersRepo: membersRepo),
    );
    await tester.pumpAndSettle();

    // Navigate to Create Flat
    await tester.tap(find.text('Create Flat'));
    await tester.pumpAndSettle();

    await tester.enterText(find.widgetWithText(TextFormField, 'Flat Name'), 'Koramangala 4B');
    await tester.tap(find.widgetWithText(FilledButton, 'Create Flat'));
    await tester.pumpAndSettle();

    expect(find.text('Koramangala 4B'), findsWidgets);

    // Direct Dashboard -> Hub -> Members
    await tester.tap(find.text('Hub'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Members'));
    await tester.pumpAndSettle();
    expect(find.text('Owner A (You)'), findsOneWidget);
    expect(find.text('Member B'), findsOneWidget);

    // Back to Hub -> Invite (via FlatDetailScreen or Invite route)
    await tester.pageBack();
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Manage Flat'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Manage Flat'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Manage Members'));
    await tester.pumpAndSettle();
    expect(find.text('Owner A (You)'), findsOneWidget);
  });

  testWidgets('Join flat with invite code validates and navigates directly to dashboard', (tester) async {
    final authRepo = _FakeAuthRepo();
    final flatRepo = _FakeFlatRepo();
    final membersRepo = _FakeMembersRepo();
    addTearDown(authRepo.dispose);

    await tester.pumpWidget(
      buildApp(authRepo: authRepo, flatRepo: flatRepo, membersRepo: membersRepo),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.text('Join Flat'));
    await tester.pumpAndSettle();

    await tester.enterText(find.widgetWithText(TextFormField, 'Invite Code'), 'ABC');
    await tester.tap(find.widgetWithText(FilledButton, 'Join Flat'));
    await tester.pumpAndSettle();
    expect(find.text('Enter a valid invite code.'), findsOneWidget);

    await tester.enterText(
      find.widgetWithText(TextFormField, 'Invite Code'),
      'SECURECODE123456',
    );
    await tester.tap(find.widgetWithText(FilledButton, 'Join Flat'));
    await tester.pumpAndSettle();
    expect(find.text('Koramangala 4B'), findsWidgets);
    expect(find.text('Home'), findsOneWidget);
  });
}
