import 'dart:io';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shimmer/shimmer.dart';
import '../../../auth/data/models/user_model.dart';
import '../../../auth/domain/providers/auth_provider.dart';
import '../../domain/providers/profile_provider.dart';

class ProfileScreen extends ConsumerStatefulWidget {
  const ProfileScreen({super.key});

  @override
  ConsumerState<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends ConsumerState<ProfileScreen>
    with SingleTickerProviderStateMixin {
  // ── Local state ────────────────────────────────────────────────────────────
  bool _isEditMode = false;
  XFile? _selectedImage;

  final _formKey = GlobalKey<FormState>();
  final _nameCtrl = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();

  late AnimationController _editAnimCtrl;
  late Animation<double> _editAnim;

  @override
  void initState() {
    super.initState();
    _editAnimCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 250),
    );
    _editAnim = CurvedAnimation(parent: _editAnimCtrl, curve: Curves.easeOut);
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _phoneCtrl.dispose();
    _editAnimCtrl.dispose();
    super.dispose();
  }

  // ── Sync controllers with user data ───────────────────────────────────────

  void _syncControllers(UserModel user) {
    _nameCtrl.text = user.name;
    _emailCtrl.text = user.email;
    _phoneCtrl.text = user.phone ?? '';
  }

  void _enterEditMode(UserModel user) {
    _syncControllers(user);
    setState(() => _isEditMode = true);
    _editAnimCtrl.forward();
  }

  void _cancelEditMode() {
    setState(() {
      _isEditMode = false;
      _selectedImage = null;
    });
    _editAnimCtrl.reverse();
  }

  // ── Image picker ──────────────────────────────────────────────────────────

  Future<void> _pickImage() async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 85,
      maxWidth: 800,
    );
    if (picked != null) {
      setState(() => _selectedImage = picked);
    }
  }

  // ── Save profile ──────────────────────────────────────────────────────────

  Future<void> _save() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;

    final success = await ref.read(profileProvider.notifier).updateProfile(
          name: _nameCtrl.text,
          email: _emailCtrl.text,
          phone: _phoneCtrl.text,
          imagePath: _selectedImage?.path,
          imageFileName: _selectedImage?.name,
        );

    if (!mounted) return;

    if (success) {
      _cancelEditMode();
      _showSnackbar('Profil mis à jour avec succès', isError: false);
    } else {
      final error = ref.read(profileProvider).error;
      _showSnackbar(error ?? 'Une erreur est survenue', isError: true);
    }
  }

  // ── Logout ────────────────────────────────────────────────────────────────

  Future<void> _logout() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('Se déconnecter'),
        content: const Text('Voulez-vous vraiment vous déconnecter ?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('Annuler'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.error,
            ),
            child: const Text('Se déconnecter'),
          ),
        ],
      ),
    );
    if (confirmed == true && mounted) {
      await ref.read(authProvider.notifier).logout();
      if (mounted) context.go('/login');
    }
  }

  void _showSnackbar(String message, {required bool isError}) {
    final cs = Theme.of(context).colorScheme;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            Icon(
              isError ? Icons.error_outline : Icons.check_circle_outline,
              color: Colors.white,
              size: 18,
            ),
            const SizedBox(width: 8),
            Expanded(child: Text(message)),
          ],
        ),
        backgroundColor: isError ? cs.error : const Color(0xFF2E7D32),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      ),
    );
  }

  // ── Build ─────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final profileState = ref.watch(profileProvider);
    final user = profileState.user;

    return Scaffold(
      backgroundColor: theme.colorScheme.surfaceContainerLowest,
      body: CustomScrollView(
        slivers: [
          // ── AppBar avec header hero ────────────────────────────────────
          _buildSliverAppBar(context, theme, user, profileState.isLoading),

          // ── Body ──────────────────────────────────────────────────────
          SliverToBoxAdapter(
            child: profileState.isLoading && user == null
                ? _buildShimmerBody(theme)
                : _buildBody(context, theme, user, profileState),
          ),
        ],
      ),
    );
  }

  // ── Sliver AppBar (hero section) ──────────────────────────────────────────

  SliverAppBar _buildSliverAppBar(
    BuildContext context,
    ThemeData theme,
    UserModel? user,
    bool isLoading,
  ) {
    final cs = theme.colorScheme;
    return SliverAppBar(
      expandedHeight: 260,
      pinned: true,
      stretch: true,
      backgroundColor: cs.primary,
      surfaceTintColor: Colors.transparent,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_ios_new_rounded, color: Colors.white),
        onPressed: () {
          if (context.canPop()) {
            context.pop();
          } else {
            context.go('/home');
          }
        },
      ),
      actions: [
        if (!isLoading && user != null)
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 200),
            child: _isEditMode
                ? TextButton.icon(
                    key: const ValueKey('cancel'),
                    onPressed: _cancelEditMode,
                    icon: const Icon(Icons.close_rounded,
                        color: Colors.white, size: 18),
                    label: const Text('Annuler',
                        style: TextStyle(color: Colors.white)),
                  )
                : IconButton(
                    key: const ValueKey('edit'),
                    tooltip: 'Modifier',
                    icon: const Icon(Icons.edit_rounded, color: Colors.white),
                    onPressed: () => _enterEditMode(user),
                  ),
          ),
        const SizedBox(width: 4),
      ],
      flexibleSpace: FlexibleSpaceBar(
        stretchModes: const [StretchMode.zoomBackground],
        background: _buildHeroBackground(theme, user, isLoading),
      ),
    );
  }

  Widget _buildHeroBackground(ThemeData theme, UserModel? user, bool isLoading) {
    final cs = theme.colorScheme;
    return Stack(
      fit: StackFit.expand,
      children: [
        // Gradient background
        Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                cs.primary,
                Color.lerp(cs.primary, cs.secondary, 0.4)!,
              ],
            ),
          ),
        ),

        // Cercles décoratifs en arrière-plan
        Positioned(
          top: -40,
          right: -40,
          child: Container(
            width: 160,
            height: 160,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withValues(alpha: 0.06),
            ),
          ),
        ),
        Positioned(
          bottom: 20,
          left: -30,
          child: Container(
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white.withValues(alpha: 0.06),
            ),
          ),
        ),

        // Contenu centré : avatar + nom + email
        SafeArea(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const SizedBox(height: 32),
              // Avatar
              _buildAvatar(theme, user, isLoading),
              const SizedBox(height: 16),
              // Nom
              if (isLoading)
                _shimmerLine(width: 120, height: 20)
              else
                Text(
                  user?.name ?? '',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w700,
                    letterSpacing: 0.2,
                  ),
                ),
              const SizedBox(height: 4),
              // Email
              if (isLoading)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: _shimmerLine(width: 180, height: 14),
                )
              else
                Text(
                  user?.email ?? '',
                  style: TextStyle(
                    color: Colors.white.withValues(alpha: 0.8),
                    fontSize: 13,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildAvatar(ThemeData theme, UserModel? user, bool isLoading) {
    final size = 80.0;
    return Stack(
      clipBehavior: Clip.none,
      children: [
        // Avatar principal
        Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: Colors.white, width: 3),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.2),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: ClipOval(
            child: _buildAvatarContent(user, size, isLoading),
          ),
        ),

        // Bouton caméra (visible uniquement en mode édition)
        if (_isEditMode)
          Positioned(
            bottom: -2,
            right: -2,
            child: GestureDetector(
              onTap: _pickImage,
              child: Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  color: Colors.white,
                  shape: BoxShape.circle,
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.15),
                      blurRadius: 6,
                    ),
                  ],
                ),
                child: Icon(
                  Icons.camera_alt_rounded,
                  size: 16,
                  color: theme.colorScheme.primary,
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _buildAvatarContent(UserModel? user, double size, bool isLoading) {
    if (isLoading) {
      return Shimmer.fromColors(
        baseColor: Colors.white.withValues(alpha: 0.4),
        highlightColor: Colors.white.withValues(alpha: 0.8),
        child: Container(color: Colors.white),
      );
    }

    // Image sélectionnée localement (en mode édition)
    if (_selectedImage != null) {
      return Image.file(File(_selectedImage!.path), fit: BoxFit.cover);
    }

    // Image distante
    if (user?.avatar != null && user!.avatar!.isNotEmpty) {
      return CachedNetworkImage(
        imageUrl: user.avatar!,
        fit: BoxFit.cover,
        placeholder: (_, __) => _initialsAvatar(user, size),
        errorWidget: (_, __, ___) => _initialsAvatar(user, size),
      );
    }

    // Initiales
    return _initialsAvatar(user, size);
  }

  Widget _initialsAvatar(UserModel? user, double size) {
    return Container(
      color: Colors.white.withValues(alpha: 0.25),
      child: Center(
        child: Text(
          user?.initials ?? '?',
          style: TextStyle(
            color: Colors.white,
            fontSize: size * 0.35,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    );
  }

  // ── Body ──────────────────────────────────────────────────────────────────

  Widget _buildBody(
    BuildContext context,
    ThemeData theme,
    UserModel? user,
    ProfileState state,
  ) {
    if (user == null) return const SizedBox.shrink();

    return Form(
      key: _formKey,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Infos personnelles ─────────────────────────────────────
            _sectionTitle('Informations personnelles', theme),
            const SizedBox(height: 12),
            _buildInfoCard(theme, user),

            const SizedBox(height: 28),

            // ── Bouton Enregistrer (mode édition) ─────────────────────
            FadeTransition(
              opacity: _editAnim,
              child: SizeTransition(
                sizeFactor: _editAnim,
                child: Padding(
                  padding: const EdgeInsets.only(bottom: 28),
                  child: SizedBox(
                    width: double.infinity,
                    height: 52,
                    child: FilledButton.icon(
                      onPressed: state.isSaving ? null : _save,
                      icon: state.isSaving
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : const Icon(Icons.save_rounded),
                      label: Text(
                        state.isSaving ? 'Enregistrement…' : 'Enregistrer',
                        style: const TextStyle(
                            fontSize: 15, fontWeight: FontWeight.w600),
                      ),
                    ),
                  ),
                ),
              ),
            ),

            // ── Activité ───────────────────────────────────────────────
            _sectionTitle('Activité', theme),
            const SizedBox(height: 12),
            _buildOrdersNavCard(context, theme),

            const SizedBox(height: 28),

            // ── Compte ────────────────────────────────────────────────
            _sectionTitle('Compte', theme),
            const SizedBox(height: 12),
            _buildAccountCard(context, theme, user),

            const SizedBox(height: 40),

            // ── Version ───────────────────────────────────────────────
            Center(
              child: Text(
                'Version 1.0.0',
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ),
            const SizedBox(height: 24),
          ],
        ),
      ),
    );
  }

  Widget _sectionTitle(String title, ThemeData theme) {
    return Text(
      title,
      style: theme.textTheme.titleSmall?.copyWith(
        fontWeight: FontWeight.w700,
        color: theme.colorScheme.primary,
        letterSpacing: 0.5,
      ),
    );
  }

  // ── Info card (view / edit mode) ──────────────────────────────────────────

  Widget _buildInfoCard(ThemeData theme, UserModel user) {
    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          _buildField(
            theme: theme,
            icon: Icons.person_outline_rounded,
            label: 'Nom complet',
            value: user.name,
            controller: _nameCtrl,
            isFirst: true,
            validator: (v) =>
                (v == null || v.trim().isEmpty) ? 'Nom requis' : null,
          ),
          _buildDivider(theme),
          _buildField(
            theme: theme,
            icon: Icons.email_outlined,
            label: 'Adresse email',
            value: user.email,
            controller: _emailCtrl,
            keyboardType: TextInputType.emailAddress,
            validator: (v) {
              if (v == null || v.trim().isEmpty) return 'Email requis';
              if (!v.contains('@')) return 'Email invalide';
              return null;
            },
          ),
          _buildDivider(theme),
          _buildField(
            theme: theme,
            icon: Icons.phone_outlined,
            label: 'Téléphone',
            value: user.phone ?? '—',
            controller: _phoneCtrl,
            keyboardType: TextInputType.phone,
            isLast: true,
          ),
        ],
      ),
    );
  }

  Widget _buildField({
    required ThemeData theme,
    required IconData icon,
    required String label,
    required String value,
    required TextEditingController controller,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
    bool isFirst = false,
    bool isLast = false,
  }) {
    final cs = theme.colorScheme;
    final borderRadius = BorderRadius.only(
      topLeft: isFirst ? const Radius.circular(16) : Radius.zero,
      topRight: isFirst ? const Radius.circular(16) : Radius.zero,
      bottomLeft: isLast ? const Radius.circular(16) : Radius.zero,
      bottomRight: isLast ? const Radius.circular(16) : Radius.zero,
    );

    return AnimatedSwitcher(
      duration: const Duration(milliseconds: 200),
      child: _isEditMode
          // ── Mode édition : TextFormField ───────────────────────────
          ? Container(
              key: ValueKey('edit_$label'),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Icon(icon, size: 20, color: cs.primary),
                  const SizedBox(width: 12),
                  Expanded(
                    child: TextFormField(
                      controller: controller,
                      keyboardType: keyboardType,
                      validator: validator,
                      style: theme.textTheme.bodyMedium
                          ?.copyWith(fontWeight: FontWeight.w500),
                      decoration: InputDecoration(
                        labelText: label,
                        labelStyle: theme.textTheme.labelMedium
                            ?.copyWith(color: cs.onSurfaceVariant),
                        border: InputBorder.none,
                        enabledBorder: InputBorder.none,
                        focusedBorder: UnderlineInputBorder(
                          borderSide: BorderSide(color: cs.primary, width: 1.5),
                        ),
                        errorBorder: UnderlineInputBorder(
                          borderSide: BorderSide(color: cs.error, width: 1.5),
                        ),
                        contentPadding:
                            const EdgeInsets.symmetric(vertical: 12),
                      ),
                    ),
                  ),
                ],
              ),
            )
          // ── Mode affichage ─────────────────────────────────────────
          : Container(
              key: ValueKey('view_$label'),
              decoration: BoxDecoration(borderRadius: borderRadius),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: cs.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(icon, size: 18, color: cs.primary),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          label,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: cs.onSurfaceVariant,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          value,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            fontWeight: FontWeight.w600,
                            color: cs.onSurface,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
    );
  }

  Widget _buildDivider(ThemeData theme) {
    return Divider(
      height: 1,
      indent: 64,
      endIndent: 0,
      color: theme.colorScheme.outlineVariant.withValues(alpha: 0.5),
    );
  }

  // ── Orders navigation card ────────────────────────────────────────────────

  Widget _buildOrdersNavCard(BuildContext context, ThemeData theme) {
    final cs = theme.colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: InkWell(
        onTap: () => context.push('/orders'),
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: cs.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(Icons.receipt_long_rounded,
                    size: 18, color: cs.primary),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Mes commandes',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        color: cs.onSurface,
                      ),
                    ),
                    Text(
                      'Suivre et consulter vos commandes',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded,
                  color: cs.onSurfaceVariant, size: 20),
            ],
          ),
        ),
      ),
    );
  }

  // ── Account card ──────────────────────────────────────────────────────────

  Widget _buildAccountCard(
      BuildContext context, ThemeData theme, UserModel user) {
    final cs = theme.colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          // Membre depuis
          if (user.createdAt != null)
            _accountTile(
              theme: theme,
              icon: Icons.calendar_today_outlined,
              label: 'Membre depuis',
              value: _formatDate(user.createdAt!),
              iconColor: cs.secondary,
              isFirst: true,
            ),

          if (user.createdAt != null) _buildDivider(theme),

          // Déconnexion
          InkWell(
            onTap: _logout,
            borderRadius: BorderRadius.vertical(
              bottom: const Radius.circular(16),
              top: user.createdAt == null
                  ? const Radius.circular(16)
                  : Radius.zero,
            ),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
              child: Row(
                children: [
                  Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(
                      color: cs.error.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(Icons.logout_rounded,
                        size: 18, color: cs.error),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    'Se déconnecter',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      color: cs.error,
                    ),
                  ),
                  const Spacer(),
                  Icon(Icons.chevron_right_rounded,
                      color: cs.error.withValues(alpha: 0.6), size: 20),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _accountTile({
    required ThemeData theme,
    required IconData icon,
    required String label,
    required String value,
    required Color iconColor,
    bool isFirst = false,
  }) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      child: Row(
        children: [
          Container(
            width: 36,
            height: 36,
            decoration: BoxDecoration(
              color: iconColor.withValues(alpha: 0.1),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Icon(icon, size: 18, color: iconColor),
          ),
          const SizedBox(width: 12),
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                label,
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                  fontWeight: FontWeight.w500,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                value,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ── Shimmer body (loading) ────────────────────────────────────────────────

  Widget _buildShimmerBody(ThemeData theme) {
    return Shimmer.fromColors(
      baseColor: theme.colorScheme.surfaceContainerHighest,
      highlightColor: theme.colorScheme.surface,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _shimmerLine(width: 160, height: 14),
            const SizedBox(height: 12),
            Container(
              height: 170,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
              ),
            ),
            const SizedBox(height: 28),
            _shimmerLine(width: 80, height: 14),
            const SizedBox(height: 12),
            Container(
              height: 110,
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _shimmerLine({required double width, required double height}) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(height / 2),
      ),
    );
  }

  // ── Helpers ───────────────────────────────────────────────────────────────

  String _formatDate(String isoDate) {
    try {
      final dt = DateTime.parse(isoDate);
      const months = [
        'jan', 'fév', 'mar', 'avr', 'mai', 'juin',
        'juil', 'août', 'sep', 'oct', 'nov', 'déc'
      ];
      return '${dt.day} ${months[dt.month - 1]}. ${dt.year}';
    } catch (_) {
      return isoDate;
    }
  }
}
