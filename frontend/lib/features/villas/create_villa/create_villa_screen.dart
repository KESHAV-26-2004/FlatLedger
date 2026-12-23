// Screen for creating a new villa.
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import '../../../core/utils/app_logger.dart';
import '../../../core/widgets/glassy_wave_sheet.dart';
import '../../../core/widgets/villa_artwork.dart';
import '../../../providers/membership_provider.dart';
import '../../../providers/user_villas_provider.dart';
import '../../../providers/villa_action_provider.dart';
import '../widgets/villa_entry_hero.dart';

class CreateVillaScreen extends ConsumerStatefulWidget {
  const CreateVillaScreen({
    super.key,
  });

  @override
  ConsumerState<CreateVillaScreen> createState() => _CreateVillaScreenState();
}

class _CreateVillaScreenState extends ConsumerState<CreateVillaScreen> {
  final _nameController = TextEditingController();
  final _addressController = TextEditingController();
  final _nameFocusNode = FocusNode();
  final _addressFocusNode = FocusNode();

  int _selectedIconIndex = 0; // Mint Courtyard default
  bool _loading = false;
  bool _nameTouched = false;
  bool _addressTouched = false;
  bool _submitted = false;
  String? _serverError;

  @override
  void initState() {
    super.initState();
    _nameFocusNode.addListener(_onNameFocusChange);
    _addressFocusNode.addListener(_onAddressFocusChange);
  }

  void _onNameFocusChange() {
    if (!_nameFocusNode.hasFocus && !_nameTouched) {
      setState(() => _nameTouched = true);
    } else {
      setState(() {});
    }
  }

  void _onAddressFocusChange() {
    if (!_addressFocusNode.hasFocus && !_addressTouched) {
      setState(() => _addressTouched = true);
    } else {
      setState(() {});
    }
  }

  String? get _nameError {
    if ((_submitted || _nameTouched) && _nameController.text.trim().isEmpty) {
      return 'Enter a villa name.';
    }
    return null;
  }

  String? get _addressError {
    if ((_submitted || _addressTouched) &&
        _addressController.text.trim().isEmpty) {
      return 'Enter the villa address.';
    }
    return null;
  }

  bool get _hasBothFields =>
      _nameController.text.trim().isNotEmpty &&
      _addressController.text.trim().isNotEmpty;

  Future<void> _createVilla() async {
    if (_loading) return;

    setState(() {
      _submitted = true;
      _serverError = null;
    });

    final name = _nameController.text.trim();
    final address = _addressController.text.trim();

    if (name.isEmpty) {
      _nameFocusNode.requestFocus();
      return;
    }
    if (address.isEmpty) {
      _addressFocusNode.requestFocus();
      return;
    }

    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      setState(() {
        _serverError = 'Please log in again.';
      });
      return;
    }

    setState(() => _loading = true);

    try {
      final chosenIcon = kVillaIcons[_selectedIconIndex];
      await ref.read(villaActionProvider).createVilla(
            name: name,
            address: address,
            userId: user.uid,
            imageUrl: chosenIcon.imageUrlValue,
          );

      ref.invalidate(userMembershipProvider);
      ref.invalidate(userVillasProvider);

      if (!mounted) return;
      context.pop();
    } catch (e, stack) {
      AppLogger.error('Create villa failed in UI', e, stack);
      if (!mounted) return;
      final raw = e.toString().replaceFirst('Exception: ', '').trim();
      setState(() {
        _serverError = raw.isEmpty
            ? 'Unable to create villa. Please try again.'
            : raw;
      });
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _switchToJoin() async {
    if (_loading) return;
    final draftName = _nameController.text.trim();
    final hasDraft =
        draftName.isNotEmpty || _addressController.text.trim().isNotEmpty;
    if (hasDraft) {
      final selectedIcon = kVillaIcons[_selectedIconIndex];
      final palette = GlassySheetPalette.of(context, GlassySheetTone.mint);
      final ok = await confirmDiscardVillaDraft(
        context,
        hero: VillaArtwork(
          villaId: selectedIcon.id,
          imageUrl: selectedIcon.imageUrlValue,
          size: 94,
        ),
        badgeIcon: Icons.edit_outlined,
        title: 'Discard villa draft?',
        message: draftName.isEmpty
            ? 'Your unsaved villa details will be lost.'
            : null,
        messageSpan: draftName.isNotEmpty
            ? TextSpan(
                children: [
                  const TextSpan(
                    text: 'You\u2019ll lose the name and address\nyou entered for ',
                  ),
                  TextSpan(
                    text: draftName,
                    style: TextStyle(
                      fontWeight: FontWeight.w700,
                      color: palette.title,
                    ),
                  ),
                  const TextSpan(text: '.'),
                ],
              )
            : null,
        discardLabel: 'Discard draft',
      );
      if (!ok || !mounted) return;
    }
    context.pushReplacement('/join-villa');
  }

  @override
  void dispose() {
    _nameFocusNode.removeListener(_onNameFocusChange);
    _addressFocusNode.removeListener(_onAddressFocusChange);
    _nameFocusNode.dispose();
    _addressFocusNode.dispose();
    _nameController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final disableAnim = MediaQuery.disableAnimationsOf(context);
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    final selectedIcon = kVillaIcons[_selectedIconIndex];
    final accent = isDark ? const Color(0xFF4FD1C5) : const Color(0xFF0E8E84);
    final coral = isDark ? const Color(0xFFF28B8B) : const Color(0xFFD9383A);

    return VillaEntryScaffold(
      title: 'Create Villa',
      subtitle: 'Choose an icon and name your shared space.',
      disableBack: _loading,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const SizedBox(height: 6),
          VillaEntryHero(
            expandedHeight: 214,
            compactHeight: 112,
            compact: keyboardOpen,
            child: AnimatedSwitcher(
              duration:
                  disableAnim ? Duration.zero : const Duration(milliseconds: 180),
              switchInCurve: Curves.easeOutCubic,
              switchOutCurve: Curves.easeInCubic,
              child: VillaArtwork(
                key: ValueKey(selectedIcon.id),
                villaId: selectedIcon.id,
                imageUrl: selectedIcon.imageUrlValue,
                size: 184,
              ),
            ),
          ),

          const SizedBox(height: 6),

          // Villa icon label header
          Row(
            children: [
              const Expanded(
                child: Text(
                  'Villa icon',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
              Semantics(
                liveRegion: true,
                child: Text(
                  selectedIcon.label,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w600,
                    color: accent,
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 11),

          // Accessible 4-icon thumbnail selector row
          Semantics(
            container: true,
            label: 'Villa icon selection',
            child: Row(
              children: [
                for (var i = 0; i < kVillaIcons.length; i++) ...[
                  if (i > 0) const SizedBox(width: 10),
                  Expanded(
                    child: _VillaIconThumbTile(
                      spec: kVillaIcons[i],
                      selected: i == _selectedIconIndex,
                      onTap: _loading
                          ? null
                          : () {
                              if (i == _selectedIconIndex) return;
                              HapticFeedback.selectionClick();
                              setState(() => _selectedIconIndex = i);
                            },
                    ),
                  ),
                ],
              ],
            ),
          ),

          const SizedBox(height: 20),

          _EntryInputCard(
            controller: _nameController,
            focusNode: _nameFocusNode,
            enabled: !_loading,
            icon: Icons.home_outlined,
            label: 'Villa name',
            hint: 'e.g. Maple House',
            errorText: _nameError,
            maxLength: 120,
            textInputAction: TextInputAction.next,
            textCapitalization: TextCapitalization.words,
            onChanged: (_) => setState(() => _serverError = null),
            onSubmitted: (_) => _addressFocusNode.requestFocus(),
          ),

          const SizedBox(height: 13),

          _EntryInputCard(
            controller: _addressController,
            focusNode: _addressFocusNode,
            enabled: !_loading,
            icon: Icons.location_on_outlined,
            label: 'Address',
            hint: 'Enter the villa address',
            errorText: _addressError,
            maxLength: 300,
            textInputAction: TextInputAction.done,
            textCapitalization: TextCapitalization.sentences,
            onChanged: (_) => setState(() => _serverError = null),
            onSubmitted: (_) => _createVilla(),
          ),

          if (_serverError != null) ...[
            const SizedBox(height: 12),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 1),
                  child: Icon(
                    Icons.error_outline_rounded,
                    size: 17,
                    color: coral,
                  ),
                ),
                const SizedBox(width: 7),
                Expanded(
                  child: Text(
                    _serverError!,
                    style: TextStyle(
                      fontSize: 13.5,
                      color: coral,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ],

          const SizedBox(height: 22),

          VillaEntryPrimaryButton(
            icon: Icons.add_home_outlined,
            label: 'Create Villa',
            ready: _hasBothFields,
            loading: _loading,
            onPressed: _createVilla,
          ),

          const SizedBox(height: 6),

          VillaEntryCrossLink(
            promptText: 'Already have a code?',
            actionText: 'Join a villa',
            onTap: _loading ? null : _switchToJoin,
          ),
        ],
      ),
    );
  }
}

class _VillaIconThumbTile extends StatelessWidget {
  final VillaIconSpec spec;
  final bool selected;
  final VoidCallback? onTap;

  const _VillaIconThumbTile({
    required this.spec,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final accent = isDark ? const Color(0xFF4FD1C5) : const Color(0xFF2AA79B);
    final tileBg = selected
        ? (isDark
            ? const Color(0xFF1A3337)
            : const Color(0xFFEAF8F6))
        : (isDark ? const Color(0xFF1A232E) : Colors.white);
    final borderColor = selected
        ? accent
        : (isDark
            ? Colors.white.withValues(alpha: 0.12)
            : const Color(0xFFD6E3E8));

    return Semantics(
      button: true,
      inMutuallyExclusiveGroup: true,
      selected: selected,
      label: spec.label,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Material(
            color: tileBg,
            borderRadius: BorderRadius.circular(16),
            child: InkWell(
              borderRadius: BorderRadius.circular(16),
              onTap: onTap,
              child: Container(
                height: 68,
                width: double.infinity,
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: borderColor,
                    width: selected ? 2 : 1,
                  ),
                ),
                child: Center(
                  child: Image.asset(
                    spec.assetPath,
                    height: 54,
                    fit: BoxFit.contain,
                  ),
                ),
              ),
            ),
          ),
          if (selected)
            Positioned(
              right: -4,
              top: -5,
              child: ExcludeSemantics(
                child: Container(
                  width: 22,
                  height: 22,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: accent,
                    border: Border.all(
                      color: Theme.of(context).scaffoldBackgroundColor,
                      width: 2,
                    ),
                  ),
                  child: Icon(
                    Icons.check_rounded,
                    size: 13,
                    color: isDark ? const Color(0xFF0A1E20) : Colors.white,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _EntryInputCard extends StatelessWidget {
  final TextEditingController controller;
  final FocusNode focusNode;
  final bool enabled;
  final IconData icon;
  final String label;
  final String hint;
  final String? errorText;
  final int maxLength;
  final TextInputAction textInputAction;
  final TextCapitalization textCapitalization;
  final ValueChanged<String> onChanged;
  final ValueChanged<String> onSubmitted;

  const _EntryInputCard({
    required this.controller,
    required this.focusNode,
    required this.enabled,
    required this.icon,
    required this.label,
    required this.hint,
    required this.errorText,
    required this.maxLength,
    required this.textInputAction,
    required this.textCapitalization,
    required this.onChanged,
    required this.onSubmitted,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final hasError = errorText != null && errorText!.isNotEmpty;
    final focused = focusNode.hasFocus;

    final coral = isDark ? const Color(0xFFF28B8B) : const Color(0xFFD9383A);
    final accent = isDark ? const Color(0xFF4FD1C5) : const Color(0xFF2AA79B);
    final fillColor = isDark ? const Color(0xFF17212B) : Colors.white;
    final borderColor = hasError
        ? coral
        : focused
            ? accent
            : (isDark
                ? Colors.white.withValues(alpha: 0.12)
                : const Color(0xFFD7E2E7));
    final labelColor = hasError
        ? coral
        : (isDark ? const Color(0xFF9FB0BD) : const Color(0xFF5D707D));
    final iconColor = hasError
        ? coral
        : focused
            ? accent
            : (isDark ? const Color(0xFF9FB0BD) : const Color(0xFF5D707D));

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: enabled ? () => focusNode.requestFocus() : null,
          child: Container(
            constraints: const BoxConstraints(minHeight: 66),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration: BoxDecoration(
              color: fillColor,
              borderRadius: BorderRadius.circular(15),
              border: Border.all(
                color: borderColor,
                width: (hasError || focused) ? 1.5 : 1,
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Icon(icon, size: 22, color: iconColor),
                const SizedBox(width: 13),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        label,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                          color: labelColor,
                        ),
                      ),
                      const SizedBox(height: 2),
                      TextField(
                        controller: controller,
                        focusNode: focusNode,
                        enabled: enabled,
                        maxLength: maxLength,
                        textInputAction: textInputAction,
                        textCapitalization: textCapitalization,
                        onChanged: onChanged,
                        onSubmitted: onSubmitted,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                          color:
                              isDark ? Colors.white : const Color(0xFF111A21),
                        ),
                        decoration: InputDecoration(
                          isDense: true,
                          filled: false,
                          fillColor: Colors.transparent,
                          counterText: '',
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          disabledBorder: InputBorder.none,
                          errorBorder: InputBorder.none,
                          focusedErrorBorder: InputBorder.none,
                          contentPadding: EdgeInsets.zero,
                          hintText: hint,
                          hintStyle: TextStyle(
                            fontSize: 15.5,
                            fontWeight: FontWeight.w400,
                            color: isDark
                                ? const Color(0xFF7B8C99)
                                : const Color(0xFF8B9AA5),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
        if (hasError) ...[
          const SizedBox(height: 7),
          Padding(
            padding: const EdgeInsets.only(left: 4),
            child: Row(
              children: [
                Icon(Icons.error_outline_rounded, size: 16, color: coral),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    errorText!,
                    style: TextStyle(
                      fontSize: 13.5,
                      color: coral,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ],
    );
  }
}
