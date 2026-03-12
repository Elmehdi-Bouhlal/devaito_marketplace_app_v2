import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../../auth/domain/providers/auth_provider.dart';
import '../../domain/providers/home_provider.dart';
import '../../data/models/store_model.dart';
import '../widgets/store_card.dart';
import '../widgets/store_card_shimmer.dart';
import '../widgets/category_chip_widget.dart';
import '../../../../core/providers/app_config_provider.dart';
import '../../../cart/domain/providers/cart_provider.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final _scrollController = ScrollController();
  bool _showElevation = false;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(() {
      final elevated = _scrollController.offset > 4;
      if (elevated != _showElevation) {
        setState(() => _showElevation = elevated);
      }
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final homeState = ref.watch(homeProvider);
    final user = ref.watch(currentUserProvider);

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      body: RefreshIndicator(
        onRefresh: () => ref.read(homeProvider.notifier).refresh(),
        color: theme.colorScheme.primary,
        child: CustomScrollView(
          controller: _scrollController,
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            // ── App Bar ──────────────────────────────────────────────────
            _buildSliverAppBar(context, theme, user?.name),

            // ── Search bar ───────────────────────────────────────────────
            SliverToBoxAdapter(child: _buildSearchBar(theme)),

            // ── Categories ───────────────────────────────────────────────
            SliverToBoxAdapter(
              child: _buildCategoriesSection(homeState, theme),
            ),

            // ── Section header ───────────────────────────────────────────
            SliverToBoxAdapter(
              child: _buildSectionHeader(homeState, theme),
            ),

            // ── Store grid ───────────────────────────────────────────────
            if (homeState.isLoadingStores)
              _buildShimmerGrid()
            else if (homeState.hasStoresError)
              SliverToBoxAdapter(
                child: _buildError(homeState.storesError!, theme),
              )
            else if (homeState.isEmpty)
              SliverToBoxAdapter(child: _buildEmpty(theme))
            else
              _buildStoreGrid(homeState.filteredStores),

            const SliverToBoxAdapter(child: SizedBox(height: 32)),
          ],
        ),
      ),
    );
  }

  // ── Sliver AppBar ──────────────────────────────────────────────────────────

  SliverAppBar _buildSliverAppBar(
      BuildContext context, ThemeData theme, String? userName) {
    final storeInfo = ref.watch(currentStoreInfoProvider);
    final isDark = ref.watch(isDarkModeProvider);
    final logoUrl = storeInfo.logoFor(isDark);
    final appBarBg = theme.appBarTheme.backgroundColor ?? Colors.white;

    return SliverAppBar(
      floating: true,
      snap: true,
      backgroundColor: appBarBg,
      elevation: _showElevation ? 2 : 0,
      shadowColor: Colors.black12,
      surfaceTintColor: Colors.transparent,
      titleSpacing: 16,
      title: Row(
        children: [
          // Store logo
          if (logoUrl != null && logoUrl.isNotEmpty)
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: CachedNetworkImage(
                imageUrl: logoUrl,
                width: 36,
                height: 36,
                fit: BoxFit.cover,
                errorWidget: (_, __, ___) => _logoFallback(theme),
              ),
            )
          else
            _logoFallback(theme),
          const SizedBox(width: 10),
          // Greeting
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  children: [
                    Icon(Icons.location_on_rounded,
                        size: 13, color: theme.colorScheme.primary),
                    const SizedBox(width: 2),
                    Text(
                      'Casablanca',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: theme.colorScheme.primary,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
                Text(
                  userName != null
                      ? 'Bonjour, ${userName.split(' ').first} 👋'
                      : storeInfo.displayName,
                  style: theme.textTheme.titleSmall
                      ?.copyWith(fontWeight: FontWeight.w700),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
            ),
          ),
        ],
      ),
      actions: [
        // ── Dark / Light toggle ─────────────────────────────────────
        _ThemeToggleButton(isDark: isDark),

        // ── Panier global ─────────────────────────────────────────────
        Consumer(
          builder: (ctx, ref, _) {
            final registry = ref.watch(cartRegistryProvider);
            // Compter tous les articles de tous les stores actifs
            final totalQty = registry.fold<int>(
              0,
              (sum, slug) =>
                  sum + ref.watch(cartProvider(slug)).totalQuantity,
            );
            final cs = Theme.of(ctx).colorScheme;
            return Padding(
              padding: const EdgeInsets.symmetric(horizontal: 2),
              child: IconButton(
                tooltip: 'Mon panier',
                onPressed: () => context.push('/global-cart'),
                icon: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Icon(Icons.shopping_bag_outlined,
                        size: 24, color: cs.onSurface),
                    if (totalQty > 0)
                      Positioned(
                        top: -4,
                        right: -4,
                        child: Container(
                          constraints:
                              const BoxConstraints(minWidth: 16, minHeight: 16),
                          padding: const EdgeInsets.all(2),
                          decoration: BoxDecoration(
                            color: cs.primary,
                            shape: BoxShape.circle,
                            border: Border.all(
                                color: appBarBg, width: 1.5),
                          ),
                          child: Text(
                            totalQty > 99 ? '99+' : '$totalQty',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 8,
                              fontWeight: FontWeight.w800,
                              height: 1.0,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        ),

        // ── Notifications ────────────────────────────────────────────
        IconButton(
          onPressed: () {},
          icon: Stack(
            children: [
              const Icon(Icons.notifications_outlined, size: 24),
              Positioned(
                right: 0,
                top: 0,
                child: Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: theme.colorScheme.error,
                    shape: BoxShape.circle,
                    border: Border.all(
                        color: appBarBg, width: 1.5),
                  ),
                ),
              ),
            ],
          ),
        ),

        // ── Profile ──────────────────────────────────────────────────
        Padding(
          padding: const EdgeInsets.only(right: 12),
          child: GestureDetector(
            onTap: () => context.push('/profile'),
            child: Consumer(
              builder: (ctx, cRef, _) {
                final u = cRef.watch(currentUserProvider);
                final cs = Theme.of(ctx).colorScheme;
                if (u?.avatar != null && u!.avatar!.isNotEmpty) {
                  return CircleAvatar(
                    radius: 17,
                    backgroundImage: CachedNetworkImageProvider(u.avatar!),
                  );
                }
                return CircleAvatar(
                  radius: 17,
                  backgroundColor: cs.primary.withValues(alpha: 0.12),
                  child: Text(
                    u?.initials ?? '?',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: cs.primary,
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }

  Widget _logoFallback(ThemeData theme) {
    return Container(
      width: 36,
      height: 36,
      decoration: BoxDecoration(
        color: theme.colorScheme.primary,
        borderRadius: BorderRadius.circular(8),
      ),
      child: const Icon(Icons.storefront_rounded,
          color: Colors.white, size: 20),
    );
  }

  // ── Search bar ─────────────────────────────────────────────────────────────

  Widget _buildSearchBar(ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 4),
      child: GestureDetector(
        onTap: () => context.push('/search'),
        child: Container(
          height: 50,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          decoration: BoxDecoration(
            color: theme.colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              Icon(Icons.search_rounded,
                  color: theme.colorScheme.onSurfaceVariant, size: 22),
              const SizedBox(width: 10),
              Text(
                'Rechercher un restaurant…',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ── Categories ─────────────────────────────────────────────────────────────

  Widget _buildCategoriesSection(HomeState homeState, ThemeData theme) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const SizedBox(height: 20),
        // Header row: title + breadcrumb back button
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: Row(
            children: [
              if (homeState.isInsideSubcategory)
                GestureDetector(
                  onTap: () =>
                      ref.read(homeProvider.notifier).goUpCategory(),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(Icons.arrow_back_ios_new_rounded,
                          size: 14, color: theme.colorScheme.primary),
                      const SizedBox(width: 4),
                    ],
                  ),
                ),
              Expanded(
                child: homeState.isInsideSubcategory
                    ? Text(
                        homeState.breadcrumbPath,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w700,
                          color: theme.colorScheme.primary,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      )
                    : Text(
                        'Catégories',
                        style: theme.textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        if (homeState.isLoadingCategories)
          const CategoryShimmer()
        else
          SizedBox(
            height: 40,
            child: ListView(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 20),
              children: [
                CategoryChipWidget(
                  category: null,
                  isSelected: homeState.selectedCategoryId == null,
                  onTap: () =>
                      ref.read(homeProvider.notifier).selectCategory(null),
                ),
                ...homeState.displayCategories.map(
                  (cat) => Padding(
                    padding: const EdgeInsets.only(left: 10),
                    child: CategoryChipWidget(
                      category: cat,
                      isSelected: homeState.selectedCategoryId == cat.id,
                      onTap: () => ref
                          .read(homeProvider.notifier)
                          .selectCategory(cat.id),
                    ),
                  ),
                ),
              ],
            ),
          ),
        const SizedBox(height: 4),
      ],
    );
  }

  // ── Section header ─────────────────────────────────────────────────────────

  Widget _buildSectionHeader(HomeState homeState, ThemeData theme) {
    final count = homeState.filteredStores.length;
    final selectedName = homeState.selectedCategoryId != null
        ? homeState.displayCategories
            .where((c) => c.id == homeState.selectedCategoryId)
            .firstOrNull
            ?.name
        : homeState.isInsideSubcategory
            ? homeState.categoryStack.last.parent.name
            : null;

    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            selectedName ?? 'Tous les restaurants',
            style: theme.textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          if (!homeState.isLoadingStores && count > 0)
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: theme.colorScheme.primary.withValues(alpha: 0.10),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                '$count',
                style: theme.textTheme.labelLarge?.copyWith(
                  color: theme.colorScheme.primary,
                  fontSize: 12,
                ),
              ),
            ),
        ],
      ),
    );
  }

  // ── Store grid ─────────────────────────────────────────────────────────────

  SliverPadding _buildStoreGrid(List<StoreModel> stores) {
    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      sliver: SliverGrid(
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: 16,
          crossAxisSpacing: 16,
          childAspectRatio: 0.78,
        ),
        delegate: SliverChildBuilderDelegate(
          (context, index) => StoreCard(
            store: stores[index],
            onTap: () => context.push('/restaurant/${stores[index].slug}'),
          ),
          childCount: stores.length,
        ),
      ),
    );
  }

  SliverPadding _buildShimmerGrid() {
    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      sliver: SliverGrid(
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: 16,
          crossAxisSpacing: 16,
          childAspectRatio: 0.78,
        ),
        delegate: SliverChildBuilderDelegate(
          (_, __) => const StoreCardShimmer(),
          childCount: 6,
        ),
      ),
    );
  }

  // ── Error / Empty ──────────────────────────────────────────────────────────

  Widget _buildError(String message, ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.all(40),
      child: Column(
        children: [
          Icon(Icons.wifi_off_rounded,
              size: 56, color: theme.colorScheme.onSurfaceVariant),
          const SizedBox(height: 16),
          Text(
            message,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium
                ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
          const SizedBox(height: 20),
          OutlinedButton.icon(
            onPressed: () => ref.read(homeProvider.notifier).loadStores(),
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Réessayer'),
            style: OutlinedButton.styleFrom(minimumSize: const Size(160, 44)),
          ),
        ],
      ),
    );
  }

  Widget _buildEmpty(ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.all(40),
      child: Column(
        children: [
          Icon(Icons.store_mall_directory_outlined,
              size: 56, color: theme.colorScheme.onSurfaceVariant),
          const SizedBox(height: 16),
          Text(
            'Aucun restaurant dans cette catégorie',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium
                ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }

}

// ── Theme toggle button ────────────────────────────────────────────────────

class _ThemeToggleButton extends ConsumerWidget {
  final bool isDark;
  const _ThemeToggleButton({required this.isDark});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 300),
        transitionBuilder: (child, animation) => RotationTransition(
          turns: animation,
          child: FadeTransition(opacity: animation, child: child),
        ),
        child: IconButton(
          key: ValueKey(isDark),
          tooltip: isDark ? 'Mode clair' : 'Mode sombre',
          onPressed: () =>
              ref.read(themeModeProvider.notifier).toggle(),
          icon: Icon(
            isDark
                ? Icons.wb_sunny_rounded
                : Icons.nightlight_round,
            size: 22,
            color: theme.colorScheme.onSurface,
          ),
        ),
      ),
    );
  }
}
