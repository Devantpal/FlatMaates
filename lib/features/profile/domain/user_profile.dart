import '../../../core/errors/app_failure.dart';
import '../../../core/result/result.dart';

/// Authenticated user profile backed by `public.users`.
final class UserProfile {
  const UserProfile({
    required this.id,
    required this.fullName,
    required this.email,
    required this.createdAt,
    required this.updatedAt,
    this.phone,
    this.avatarUrl,
    this.upiId,
  });

  static const int maxAvatarBytes = 2 * 1024 * 1024; // 2 MB
  static const Set<String> allowedAvatarExtensions = {'jpg', 'jpeg', 'png', 'webp'};

  final String id;
  final String fullName;
  final String email;
  final String? phone;
  final String? avatarUrl;
  final String? upiId;
  final DateTime createdAt;
  final DateTime updatedAt;

  UserProfile copyWith({
    String? fullName,
    String? email,
    String? phone,
    bool clearPhone = false,
    String? avatarUrl,
    bool clearAvatarUrl = false,
    String? upiId,
    bool clearUpiId = false,
    DateTime? updatedAt,
  }) {
    return UserProfile(
      id: id,
      fullName: fullName ?? this.fullName,
      email: email ?? this.email,
      phone: clearPhone ? null : (phone ?? this.phone),
      avatarUrl: clearAvatarUrl ? null : (avatarUrl ?? this.avatarUrl),
      upiId: clearUpiId ? null : (upiId ?? this.upiId),
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  static Result<void> validateFullName(String raw) {
    final trimmed = raw.trim();
    if (trimmed.isEmpty) {
      return const Failure<void>(
        ValidationError(
          userMessage: 'Full name cannot be empty.',
          developerMessage: 'Empty full_name',
        ),
      );
    }
    if (trimmed.length < 2 || trimmed.length > 80) {
      return const Failure<void>(
        ValidationError(
          userMessage: 'Full name must be between 2 and 80 characters.',
          developerMessage: 'full_name length out of bounds',
        ),
      );
    }
    return const Success<void>(null);
  }

  static Result<String?> normalizeOptionalPhone(String? raw) {
    final trimmed = raw?.trim() ?? '';
    if (trimmed.isEmpty) return const Success<String?>(null);
    final normalized = trimmed.replaceAll(RegExp(r'[\s\-()]'), '');
    if (!RegExp(r'^\+?[0-9]{7,15}$').hasMatch(normalized)) {
      return const Failure<String?>(
        ValidationError(
          userMessage: 'Enter a valid phone number (7 to 15 digits).',
          developerMessage: 'Invalid phone number format',
        ),
      );
    }
    return Success<String?>(trimmed);
  }

  static Result<String?> normalizeOptionalUpiId(String? raw) {
    final trimmed = raw?.trim() ?? '';
    if (trimmed.isEmpty) return const Success<String?>(null);
    if (!RegExp(r'^[a-zA-Z0-9._\-]{2,}@[a-zA-Z0-9]{2,}$').hasMatch(trimmed)) {
      return const Failure<String?>(
        ValidationError(
          userMessage: 'Enter a valid UPI ID (e.g., name@upi).',
          developerMessage: 'Invalid UPI ID format',
        ),
      );
    }
    return Success<String?>(trimmed);
  }

  static Result<String> validateAvatarUpload({
    required int byteLength,
    required String fileExtension,
  }) {
    final ext = fileExtension.toLowerCase().replaceFirst('.', '').trim();
    if (!allowedAvatarExtensions.contains(ext)) {
      return const Failure<String>(
        ValidationError(
          userMessage: 'Unsupported image format. Please use JPG, PNG, or WebP.',
          developerMessage: 'Unsupported avatar extension',
        ),
      );
    }
    if (byteLength <= 0) {
      return const Failure<String>(
        ValidationError(
          userMessage: 'Selected image is empty.',
          developerMessage: 'Avatar byteLength <= 0',
        ),
      );
    }
    if (byteLength > maxAvatarBytes) {
      return const Failure<String>(
        ValidationError(
          userMessage: 'Profile photo must be 2 MB or smaller.',
          developerMessage: 'Avatar exceeds 2 MB limit',
        ),
      );
    }
    return Success<String>(ext == 'jpeg' ? 'jpg' : ext);
  }

  static String mimeTypeForExtension(String ext) {
    return switch (ext.toLowerCase()) {
      'png' => 'image/png',
      'webp' => 'image/webp',
      _ => 'image/jpeg',
    };
  }

  factory UserProfile.fromJson(Map<String, dynamic> json) {
    return UserProfile(
      id: json['id'] as String,
      fullName: (json['full_name'] as String?) ?? '',
      email: (json['email'] as String?) ?? '',
      phone: json['phone'] as String?,
      avatarUrl: json['avatar_url'] as String?,
      upiId: json['upi_id'] as String?,
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
    );
  }
}
