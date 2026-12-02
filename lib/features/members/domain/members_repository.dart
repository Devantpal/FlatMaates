import '../../../core/result/result.dart';
import 'membership_models.dart';

/// Repository contract for flat member listing, role updates, ownership transfer, and leaving/removal.
abstract interface class MembersRepository {
  Future<Result<List<FlatMember>>> getFlatMembers(String flatId);

  Future<Result<FlatMember>> changeMemberRole({
    required String memberId,
    required FlatRole newRole,
  });

  Future<Result<void>> transferOwnership({
    required String flatId,
    required String targetMemberId,
  });

  Future<Result<void>> leaveFlat(String flatId);

  Future<Result<void>> removeMember(String memberId, {String? reason});
}
