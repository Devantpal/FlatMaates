import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import '../../../core/errors/app_failure.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/utils/app_formatters.dart';
import '../../../shared/widgets/app_avatar.dart';
import '../../../shared/widgets/app_bottom_nav.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/app_scaffold.dart';
import '../../../shared/widgets/app_states.dart';
import '../../auth/presentation/auth_providers.dart';
import '../domain/user_profile.dart';
import 'profile_providers.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({
    this.flatId,
    super.key,
  });

  final String? flatId;

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  final ImagePicker _picker = ImagePicker();

  Future<void> _pickAndUpload(ImageSource source) async {
    final file = await _picker.pickImage(
      source: source,
      maxWidth: 512,
      maxHeight: 512,
      imageQuality: 82,
    );
    if (file == null || !mounted) return;
    final bytes = await file.readAsBytes();
    final nameParts = file.name.split('.');
    final ext = nameParts.length > 1 ? nameParts.last : 'jpg';
    final ok = await ref.read(profileControllerProvider.notifier).uploadAvatar(
          bytes: bytes,
          fileExtension: ext,
        );
    if (!mounted) return;
    final actionState = ref.read(profileControllerProvider);
    final message = ok
        ? (actionState.notice ?? 'Profile photo updated.')
        : (actionState.failure?.userMessage ?? 'Unable to upload photo.');
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  void _showPhotoOptions(UserProfile profile) {
    showModalBottomSheet<void>(
      context: context,
      builder: (sheetCtx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.photo_library_outlined),
                title: const Text('Choose from Gallery'),
                onTap: () {
                  Navigator.pop(sheetCtx);
                  _pickAndUpload(ImageSource.gallery);
                },
              ),
              ListTile(
                leading: const Icon(Icons.camera_alt_outlined),
                title: const Text('Take Photo'),
                onTap: () {
                  Navigator.pop(sheetCtx);
                  _pickAndUpload(ImageSource.camera);
                },
              ),
              if (profile.avatarUrl != null && profile.avatarUrl!.isNotEmpty)
                ListTile(
                  leading: const Icon(Icons.delete_outline, color: AppColors.error),
                  title: const Text(
                    'Remove Photo',
                    style: TextStyle(color: AppColors.error),
                  ),
                  onTap: () async {
                    Navigator.pop(sheetCtx);
                    final ok = await ref
                        .read(profileControllerProvider.notifier)
                        .removeAvatar();
                    if (!mounted) return;
                    final st = ref.read(profileControllerProvider);
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(
                          ok
                              ? 'Profile photo removed.'
                              : (st.failure?.userMessage ??
                                  'Unable to remove photo.'),
                        ),
                      ),
                    );
                  },
                ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showChangePasswordDialog() async {
    final formKey = GlobalKey<FormState>();
    final pwdCtrl = TextEditingController();
    final confirmCtrl = TextEditingController();

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogCtx) => AlertDialog(
        title: const Text('Change Password'),
        content: Form(
          key: formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextFormField(
                controller: pwdCtrl,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'New Password',
                  hintText: 'Minimum 8 characters',
                ),
                validator: (v) {
                  if (v == null || v.trim().length < 8) {
                    return 'Must be at least 8 characters.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 12),
              TextFormField(
                controller: confirmCtrl,
                obscureText: true,
                decoration: const InputDecoration(
                  labelText: 'Confirm Password',
                ),
                validator: (v) {
                  if (v != pwdCtrl.text) {
                    return 'Passwords do not match.';
                  }
                  return null;
                },
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogCtx, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () {
              if (formKey.currentState?.validate() ?? false) {
                Navigator.pop(dialogCtx, true);
              }
            },
            child: const Text('Update'),
          ),
        ],
      ),
    );

    final newPassword = pwdCtrl.text.trim();
    pwdCtrl.dispose();
    confirmCtrl.dispose();

    if (confirmed != true || !mounted) return;
    final ok = await ref
        .read(profileControllerProvider.notifier)
        .changePassword(newPassword: newPassword);
    if (!mounted) return;
    final st = ref.read(profileControllerProvider);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          ok
              ? 'Password updated successfully.'
              : (st.failure?.userMessage ?? 'Unable to update password.'),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final profileAsync = ref.watch(userProfileProvider);
    final actionState = ref.watch(profileControllerProvider);

    return AppScaffold(
      flatId: widget.flatId,
      title: 'Profile',
      showBack: true,
      showBottomNav: widget.flatId != null,
      currentTab: AppNavTab.hub,
      body: profileAsync.when(
        loading: () => const Padding(
          padding: EdgeInsets.all(16),
          child: AppLoadingState(itemCount: 3),
        ),
        error: (err, _) => Padding(
          padding: const EdgeInsets.all(16),
          child: AppErrorState(
            message: err is AppFailure
                ? err.userMessage
                : 'Unable to load profile.',
            onRetry: () => ref.invalidate(userProfileProvider),
          ),
        ),
        data: (profile) {
          if (profile == null) {
            return const Padding(
              padding: EdgeInsets.all(16),
              child: AppEmptyState(
                icon: Icons.person_outline,
                title: 'Not signed in',
                subtitle: 'Sign in to view and manage your profile.',
              ),
            );
          }

          return ListView(
            padding: const EdgeInsets.fromLTRB(
              AppSpacing.pageHorizontal,
              16,
              AppSpacing.pageHorizontal,
              24,
            ),
            children: [
              AppCard(
                child: Column(
                  children: [
                    AppAvatar(
                      name: profile.fullName,
                      avatarUrl: profile.avatarUrl,
                      size: 84,
                    ),
                    const SizedBox(height: 12),
                    Text(
                      profile.fullName.isNotEmpty
                          ? profile.fullName
                          : 'FlatMaates User',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        color: AppColors.textPrimaryOf(context),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      profile.email,
                      style: TextStyle(
                        fontSize: 12.5,
                        color: AppColors.textMutedOf(context),
                      ),
                    ),
                    const SizedBox(height: 10),
                    TextButton.icon(
                      onPressed: actionState.isSubmitting
                          ? null
                          : () => _showPhotoOptions(profile),
                      icon: const Icon(Icons.photo_camera_outlined, size: 18),
                      label: Text(
                        actionState.isSubmitting
                            ? 'Updating...'
                            : 'Change photo',
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              AppCard(
                child: Column(
                  children: [
                    _ProfileRow(
                      label: 'Full Name',
                      value: profile.fullName,
                    ),
                    const Divider(height: 20),
                    _ProfileRow(
                      label: 'Email',
                      value: profile.email,
                    ),
                    const Divider(height: 20),
                    _ProfileRow(
                      label: 'Phone',
                      value: profile.phone?.isNotEmpty == true
                          ? profile.phone!
                          : 'Not set',
                    ),
                    if (profile.upiId?.isNotEmpty == true) ...[
                      const Divider(height: 20),
                      _ProfileRow(
                        label: 'UPI ID',
                        value: profile.upiId!,
                      ),
                    ],
                    const Divider(height: 20),
                    Row(
                      children: [
                        Expanded(
                          child: _ProfileRow(
                            label: 'User ID',
                            value: profile.id,
                          ),
                        ),
                        IconButton(
                          tooltip: 'Copy User ID',
                          icon: const Icon(Icons.copy_outlined, size: 18),
                          onPressed: () {
                            Clipboard.setData(ClipboardData(text: profile.id));
                            ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(
                                content: Text('User ID copied to clipboard.'),
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                    const Divider(height: 20),
                    _ProfileRow(
                      label: 'Member Since',
                      value: AppFormatters.isoDate(profile.createdAt),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 14),
              AppButton(
                label: 'Edit Profile',
                icon: Icons.edit_outlined,
                onPressed: () => context.push(
                  widget.flatId != null
                      ? '/profile/edit?flatId=${widget.flatId}'
                      : '/profile/edit',
                ),
              ),
              const SizedBox(height: 10),
              AppButton(
                label: 'Change Password',
                icon: Icons.password_outlined,
                variant: AppButtonVariant.secondary,
                onPressed:
                    actionState.isSubmitting ? null : _showChangePasswordDialog,
              ),
              const SizedBox(height: 10),
              AppButton(
                label: 'Security',
                icon: Icons.lock_outline,
                variant: AppButtonVariant.secondary,
                onPressed: () => context.push(
                  widget.flatId != null
                      ? '/security?flatId=${widget.flatId}'
                      : '/security',
                ),
              ),
              const SizedBox(height: 10),
              AppButton(
                label: 'Sign Out',
                icon: Icons.logout,
                variant: AppButtonVariant.destructive,
                onPressed: () async {
                  await ref.read(authControllerProvider.notifier).signOut();
                  if (context.mounted) {
                    context.go('/login');
                  }
                },
              ),
            ],
          );
        },
      ),
    );
  }
}

class _ProfileRow extends StatelessWidget {
  const _ProfileRow({
    required this.label,
    required this.value,
  });

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 108,
          child: Text(
            label,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: AppColors.textMutedOf(context),
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            style: TextStyle(
              fontSize: 13,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimaryOf(context),
            ),
          ),
        ),
      ],
    );
  }
}
