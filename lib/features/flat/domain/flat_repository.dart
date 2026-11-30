import '../../../core/result/result.dart';
import 'flat_models.dart';

/// Repository contract for flat creation, listing, and secure invite operations.
abstract interface class FlatRepository {
  Future<Result<List<Flat>>> getMyFlats();

  Future<Result<Flat>> getFlatById(String flatId);

  Future<Result<Flat>> createFlat({
    required String name,
    String? description,
  });

  Future<Result<CreatedInviteResult>> createInvite({
    required String flatId,
    int expiresInHours = 72,
    int maxUses = 10,
  });

  Future<Result<List<FlatInvite>>> getFlatInvites(String flatId);

  Future<Result<void>> revokeInvite(String inviteId);

  Future<Result<JoinFlatResult>> joinFlatWithInvite(String rawCode);
}
