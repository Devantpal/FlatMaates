import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_spacing.dart';
import '../../../shared/widgets/app_bottom_nav.dart';
import '../../../shared/widgets/app_button.dart';
import '../../../shared/widgets/app_card.dart';
import '../../../shared/widgets/app_scaffold.dart';
import '../../../shared/widgets/app_states.dart';
import '../domain/user_profile.dart';
import 'profile_providers.dart';

class EditProfileScreen extends ConsumerStatefulWidget {
  const EditProfileScreen({
    this.flatId,
    super.key,
  });

  final String? flatId;

  @override
  ConsumerState<EditProfileScreen> createState() => _EditProfileScreenState();
}

class _EditProfileScreenState extends ConsumerState<EditProfileScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _upiCtrl = TextEditingController();
  bool _initialized = false;
  String? _errorText;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _upiCtrl.dispose();
    super.dispose();
  }

  void _initFromProfile(UserProfile profile) {
    if (_initialized) return;
    _initialized = true;
    _nameCtrl.text = profile.fullName;
    _phoneCtrl.text = profile.phone ?? '';
    _upiCtrl.text = profile.upiId ?? '';
  }

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() => _errorText = null);

    final ok = await ref.read(profileControllerProvider.notifier).updateProfile(
          fullName: _nameCtrl.text.trim(),
          phone: _phoneCtrl.text.trim(),
          upiId: _upiCtrl.text.trim(),
        );
    if (!mounted) return;
    if (ok) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Profile updated.')),
      );
      context.pop();
    } else {
      final failure = ref.read(profileControllerProvider).failure;
      setState(() {
        _errorText = failure?.userMessage ?? 'Unable to update profile.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final profileAsync = ref.watch(userProfileProvider);
    final actionState = ref.watch(profileControllerProvider);

    return AppScaffold(
      flatId: widget.flatId,
      title: 'Edit Profile',
      showBack: true,
      showBottomNav: widget.flatId != null,
      currentTab: AppNavTab.hub,
      body: profileAsync.when(
        loading: () => const Padding(
          padding: EdgeInsets.all(16),
          child: AppLoadingState(itemCount: 2),
        ),
        error: (_, _) => Padding(
          padding: const EdgeInsets.all(16),
          child: AppErrorState(
            message: 'Unable to load profile for editing.',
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
                subtitle: 'Please sign in first.',
              ),
            );
          }
          _initFromProfile(profile);

          return Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.pageHorizontal,
                16,
                AppSpacing.pageHorizontal,
                24,
              ),
              children: [
                AppCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      TextFormField(
                        controller: _nameCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Full Name',
                          hintText: 'Enter your full name',
                        ),
                        textInputAction: TextInputAction.next,
                        validator: (v) {
                          final res = UserProfile.validateFullName(v ?? '');
                          return res.failureOrNull?.userMessage;
                        },
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _phoneCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Phone Number',
                          hintText: '+91 9876543210',
                        ),
                        keyboardType: TextInputType.phone,
                        textInputAction: TextInputAction.next,
                        validator: (v) {
                          final res = UserProfile.normalizeOptionalPhone(v);
                          return res.failureOrNull?.userMessage;
                        },
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _upiCtrl,
                        decoration: const InputDecoration(
                          labelText: 'UPI ID (Optional)',
                          hintText: 'name@okaxis',
                        ),
                        keyboardType: TextInputType.emailAddress,
                        textInputAction: TextInputAction.done,
                        validator: (v) {
                          final res = UserProfile.normalizeOptionalUpiId(v);
                          return res.failureOrNull?.userMessage;
                        },
                      ),
                      if (_errorText != null) ...[
                        const SizedBox(height: 12),
                        Text(
                          _errorText!,
                          style: const TextStyle(
                            fontSize: 12.5,
                            color: AppColors.error,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                AppButton(
                  label: actionState.isSubmitting ? 'Saving...' : 'Save Changes',
                  onPressed: actionState.isSubmitting ? null : _save,
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}
