import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/utils/app_logger.dart';
import '../../../core/widgets/shimmer_skeleton.dart';
import '../../../core/widgets/user_avatar.dart';
import '../../../providers/current_user_provider.dart';
import '../../../providers/profile_action_provider.dart';
import '../widgets/account_deletion_sheet.dart';
import 'avatar_picker_screen.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen> {
  late final TextEditingController nameController;
  String? _selectedPhotoUrl;
  bool _avatarInitialized = false;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    nameController = TextEditingController();
  }

  @override
  void dispose() {
    nameController.dispose();
    super.dispose();
  }

  Future<void> _openAvatarPicker(String fallbackName) async {
    final currentName = nameController.text.trim().isNotEmpty
        ? nameController.text.trim()
        : fallbackName;

    final result = await Navigator.of(context).push<AvatarPickerSelection>(
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => AvatarPickerScreen(
          displayName: currentName,
          initialPhotoUrl: _selectedPhotoUrl,
        ),
      ),
    );

    if (!mounted || result == null) return;
    setState(() {
      _selectedPhotoUrl = result.photoUrl;
    });
  }

  Future<void> _saveChanges() async {
    if (_saving) return;
    final trimmed = nameController.text.trim();
    if (trimmed.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Display name cannot be empty.")),
      );
      return;
    }

    setState(() => _saving = true);
    try {
      await ref.read(profileActionProvider).updateName(
            trimmed,
            photoUrl: _selectedPhotoUrl,
            updatePhotoUrl: true,
          );
      if (!mounted) return;
      context.pop();
    } catch (e, stack) {
      AppLogger.error("Profile update failed in UI", e, stack);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Unable to save changes. Please try again."),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _saving = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = ref.watch(currentUserProvider);
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final borderColor = isDark ? const Color(0x1AFFFFFF) : scheme.outline;
    final fieldBg = isDark
        ? const Color(0xFF1F2833)
        : scheme.surfaceContainerHighest.withValues(alpha: 0.72);

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        scrolledUnderElevation: 0,
        title: const Text(
          "Profile",
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      body: user.when(
        loading: () => const SafeArea(
          child: Padding(
            padding: EdgeInsets.all(20),
            child: Column(
              children: [
                SizedBox(height: 16),
                ShimmerSkeleton.circle(size: 110),
                SizedBox(height: 28),
                ShimmerSkeleton(width: double.infinity, height: 64),
                SizedBox(height: 14),
                ShimmerSkeleton(width: double.infinity, height: 64),
                SizedBox(height: 22),
                ShimmerSkeleton(
                  width: double.infinity,
                  height: 52,
                  borderRadius: BorderRadius.all(Radius.circular(999)),
                ),
              ],
            ),
          ),
        ),
        error: (error, _) {
          AppLogger.error("Profile load failed", error, null);
          return const Center(
            child: Text("Unable to load profile right now."),
          );
        },
        data: (profile) {
          if (profile == null) {
            return const Center(child: Text("Profile not found"));
          }

          if (nameController.text.isEmpty) {
            nameController.text = profile.name;
          }
          if (!_avatarInitialized) {
            _selectedPhotoUrl = profile.photoUrl;
            _avatarInitialized = true;
          }

          final hasUnsavedAvatar = _selectedPhotoUrl != profile.photoUrl;
          final hasUnsavedName = nameController.text.trim() != profile.name;
          final hasUnsavedChanges = hasUnsavedAvatar || hasUnsavedName;
          final previewName = nameController.text.trim().isNotEmpty
              ? nameController.text.trim()
              : profile.name;

          return SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 6, 20, 28),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Centered 110px Avatar with edit badge & Change avatar button
                  Center(
                    child: Column(
                      children: [
                        Semantics(
                          button: true,
                          label: "Change avatar",
                          child: InkWell(
                            customBorder: const CircleBorder(),
                            onTap: () => _openAvatarPicker(profile.name),
                            child: AvatarAuraDecor(
                              size: 110,
                              child: Stack(
                                clipBehavior: Clip.none,
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(3),
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: scheme.primary
                                            .withValues(alpha: 0.75),
                                        width: 2,
                                      ),
                                    ),
                                    child: UserAvatar(
                                      name: previewName,
                                      photoUrl: _selectedPhotoUrl,
                                      radius: 52,
                                    ),
                                  ),
                                  Positioned(
                                    right: 0,
                                    bottom: 0,
                                    child: Container(
                                      width: 34,
                                      height: 34,
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: scheme.primary,
                                        border: Border.all(
                                          color: Theme.of(context)
                                              .scaffoldBackgroundColor,
                                          width: 2.5,
                                        ),
                                      ),
                                      child: Icon(
                                        Icons.edit_rounded,
                                        size: 17,
                                        color: scheme.onPrimary,
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                        TextButton(
                          style: TextButton.styleFrom(
                            minimumSize: const Size(140, 48),
                          ),
                          onPressed: () => _openAvatarPicker(profile.name),
                          child: Text(
                            "Change avatar",
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: scheme.primary,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 12),

                  const Text(
                    "Personal information",
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 14),

                  // Display name field matching Profile-1 / Account-1
                  TextField(
                    controller: nameController,
                    textInputAction: TextInputAction.done,
                    onChanged: (_) => setState(() {}),
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                    decoration: InputDecoration(
                      labelText: "Display name",
                      floatingLabelBehavior: FloatingLabelBehavior.always,
                      filled: true,
                      fillColor: fieldBg,
                      suffixIcon: Icon(
                        Icons.edit_outlined,
                        size: 20,
                        color: scheme.onSurfaceVariant,
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 16,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide(color: borderColor),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide(color: borderColor),
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(16),
                        borderSide: BorderSide(
                          color: scheme.primary,
                          width: 1.8,
                        ),
                      ),
                    ),
                  ),

                  const SizedBox(height: 14),

                  // Read-only Email card matching Profile-1 / Account-1
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    decoration: BoxDecoration(
                      color: fieldBg,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: borderColor),
                    ),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                "Email address",
                                style: TextStyle(
                                  fontSize: 12,
                                  color: scheme.onSurfaceVariant,
                                ),
                              ),
                              const SizedBox(height: 4),
                              Text(
                                profile.email,
                                style: const TextStyle(
                                  fontSize: 15.5,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                        ),
                        Icon(
                          Icons.lock_outline_rounded,
                          size: 20,
                          color: scheme.onSurfaceVariant,
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 8),

                  Text(
                    "You can't change your email here.",
                    style: TextStyle(
                      fontSize: 12.5,
                      color: scheme.onSurfaceVariant,
                    ),
                  ),

                  if (hasUnsavedChanges) ...[
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Icon(
                          Icons.circle,
                          size: 8,
                          color: scheme.primary,
                        ),
                        const SizedBox(width: 8),
                        Text(
                          hasUnsavedAvatar
                              ? "Unsaved avatar change — tap Save changes to apply"
                              : "Unsaved name change",
                          style: TextStyle(
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                            color: scheme.primary,
                          ),
                        ),
                      ],
                    ),
                  ],

                  const SizedBox(height: 22),

                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        minimumSize: const Size.fromHeight(52),
                        shape: const StadiumBorder(),
                        backgroundColor: scheme.primary,
                        foregroundColor: scheme.onPrimary,
                      ),
                      onPressed: _saving ? null : _saveChanges,
                      child: _saving
                          ? SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.2,
                                color: scheme.onPrimary,
                              ),
                            )
                          : const Text(
                              "Save changes",
                              style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                    ),
                  ),

                  const SizedBox(height: 30),

                  const Text(
                    "Account",
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 12),

                  Card(
                    clipBehavior: Clip.antiAlias,
                    child: ListTile(
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 8,
                      ),
                      leading: CircleAvatar(
                        radius: 22,
                        backgroundColor: scheme.error.withValues(
                          alpha: isDark ? 0.16 : 0.12,
                        ),
                        child: Icon(
                          Icons.delete_outline_rounded,
                          color: isDark ? scheme.error : Colors.red.shade700,
                        ),
                      ),
                      title: Text(
                        "Delete account",
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: isDark ? scheme.error : Colors.red.shade700,
                        ),
                      ),
                      subtitle: Text(
                        "Review requirements before deleting",
                        style: TextStyle(
                          fontSize: 13,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                      trailing: Icon(
                        Icons.chevron_right_rounded,
                        color: scheme.onSurfaceVariant,
                      ),
                      onTap: () => showAccountDeletionSheet(context),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
