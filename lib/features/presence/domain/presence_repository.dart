import '../../../core/result/result.dart';
import 'presence_models.dart';

/// Repository contract for viewing and recording member presence ranges.
abstract interface class PresenceRepository {
  Future<Result<List<MemberPresenceRecord>>> getFlatPresence(String flatId);

  Future<Result<MemberPresenceRecord>> setPresence({
    required String flatMemberId,
    required PresenceRange range,
  });
}
