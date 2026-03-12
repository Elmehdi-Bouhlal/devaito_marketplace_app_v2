import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../domain/providers/restaurant_provider.dart';
import '../../data/models/product_model.dart';
import '../widgets/product_card.dart';
import '../widgets/product_card_shimmer.dart';
import '../../../cart/domain/providers/cart_provider.dart';

class RestaurantScreen extends ConsumerStatefulWidget {
  final String slug;

  const RestaurantScreen({super.key, required this.slug});

  @override
  ConsumerState<RestaurantScreen> createState() => _RestaurantScreenState();
}

class _RestaurantScreenState extends ConsumerState<RestaurantScreen> {
  final _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    // Infinite scroll : charge la page suivante 250px avant la fin
    _scrollController.addListener(_onScroll);
  }

  /// Enregistre le logo et le slug dans le CartNotifier quand ils sont dispo.
  void _syncStoreInfo(RestaurantState? prev, RestaurantState next) {
    final logo = next.storeLogo;
    if (logo != null && logo.isNotEmpty && prev?.storeLogo != logo) {
      ref.read(cartProvider(widget.slug).notifier).setStoreInfo(
            logoUrl: logo,
            name: widget.slug,
          );
    }
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    super.dispose();
  }

  void _onScroll() {
    final pos = _scrollController.position;
    if (pos.pixels >= pos.maxScrollExtent - 250) {
      ref.read(restaurantProvider(widget.slug).notifier).loadMore();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final state = ref.watch(restaurantProvider(widget.slug));

    // Synchronise storeInfo dans le cartProvider dès que le logo est disponible
    ref.listen<RestaurantState>(
      restaurantProvider(widget.slug),
      _syncStoreInfo,
    );

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      body: RefreshIndicator(
        onRefresh: () =>
            ref.read(restaurantProvider(widget.slug).notifier).refresh(),
        color: theme.colorScheme.primary,
        child: CustomScrollView(
          controller: _scrollController,
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            // ── AppBar avec image de cover ──────────────────────────────
            _buildSliverAppBar(context, theme, state),

            // ── Barre de recherche ──────────────────────────────────────
            SliverToBoxAdapter(child: _buildSearchBar(theme)),

            // ── Catégories ──────────────────────────────────────────────
            SliverToBoxAdapter(
              child: _buildCategoriesRow(state, theme),
            ),

            // ── En-tête de section ──────────────────────────────────────
            if (!state.isLoadingInitial && !state.hasError)
              SliverToBoxAdapter(
                child: _buildSectionHeader(state, theme),
              ),

            // ── Grille de produits ──────────────────────────────────────
            if (state.isLoadingInitial)
              _buildShimmerGrid()
            else if (state.hasError)
              SliverToBoxAdapter(
                child: _buildError(state.error!, theme),
              )
            else if (state.isEmpty)
              SliverToBoxAdapter(child: _buildEmpty(theme))
            else
              _buildProductGrid(state.products, theme),

            // ── Indicateur "chargement de la page suivante" ─────────────
            SliverToBoxAdapter(
              child: _buildLoadMoreIndicator(state, theme),
            ),

            const SliverToBoxAdapter(child: SizedBox(height: 40)),
          ],
        ),
      ),
    );
  }

  // ── Sliver AppBar collapsible ─────────────────────────────────────────────

  Widget _buildSliverAppBar(
      BuildContext context, ThemeData theme, RestaurantState state) {
    final appBarBg =
        theme.appBarTheme.backgroundColor ?? theme.colorScheme.surfaceContainerLow;

    return SliverAppBar(
      expandedHeight: 200,
      pinned: true,
      backgroundColor: appBarBg,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 1,
      shadowColor: Colors.black12,
      leading: IconButton(
        icon: Container(
          width: 36,
          height: 36,
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.35),
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.arrow_back_ios_new_rounded,
              color: Colors.white, size: 16),
        ),
        onPressed: () => context.pop(),
      ),
      actions: [
        // ── Badge panier ───────────────────────────────────────────────
        Consumer(
          builder: (ctx, ref, _) {
            final qty =
                ref.watch(cartProvider(widget.slug)).totalQuantity;
            final cs = Theme.of(ctx).colorScheme;
            return Padding(
              padding: const EdgeInsets.only(right: 4),
              child: IconButton(
                tooltip: 'Mon panier',
                icon: Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.35),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.shopping_cart_outlined,
                          color: Colors.white, size: 18),
                    ),
                    if (qty > 0)
                      Positioned(
                        top: -2,
                        right: -2,
                        child: Container(
                          constraints: const BoxConstraints(
                              minWidth: 16, minHeight: 16),
                          padding: const EdgeInsets.all(2),
                          decoration: BoxDecoration(
                            color: cs.primary,
                            shape: BoxShape.circle,
                            border:
                                Border.all(color: Colors.white, width: 1.5),
                          ),
                          child: Text(
                            qty > 99 ? '99+' : '$qty',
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
                onPressed: () => context.push('/cart/${widget.slug}'),
              ),
            );
          },
        ),

        // ── Favoris ────────────────────────────────────────────────────
        Container(
          margin: const EdgeInsets.only(right: 12),
          child: IconButton(
            icon: Container(
              width: 36,
              height: 36,
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.35),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.favorite_border_rounded,
                  color: Colors.white, size: 18),
            ),
            onPressed: () {},
          ),
        ),
      ],
      flexibleSpace: FlexibleSpaceBar(
        collapseMode: CollapseMode.parallax,
        titlePadding: const EdgeInsets.fromLTRB(60, 0, 60, 14),
        title: Text(
          widget.slug,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 14,
            fontWeight: FontWeight.w700,
            shadows: [Shadow(color: Colors.black45, blurRadius: 6)],
          ),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
        ),
        background: _buildCoverBackground(state, theme),
      ),
    );
  }

  Widget _buildCoverBackground(RestaurantState state, ThemeData theme) {
    final logoUrl = state.storeLogo;
    return Stack(
      fit: StackFit.expand,
      children: [
        // Image de cover (logo du store en grand)
        if (logoUrl != null && logoUrl.isNotEmpty)
          CachedNetworkImage(
            imageUrl: logoUrl,
            fit: BoxFit.cover,
            placeholder: (_, __) => Container(
              color: theme.colorScheme.primary.withValues(alpha: 0.15),
            ),
            errorWidget: (_, __, ___) => _coverFallback(theme),
          )
        else
          _coverFallback(theme),

        // Gradient sombre en bas pour lisibilité du titre
        Positioned.fill(
          child: DecoratedBox(
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [
                  Colors.transparent,
                  Colors.black.withValues(alpha: 0.55),
                ],
                stops: const [0.5, 1.0],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _coverFallback(ThemeData theme) {
    return Container(
      color: theme.colorScheme.primary.withValues(alpha: 0.12),
      child: Center(
        child: Icon(
          Icons.storefront_rounded,
          size: 64,
          color: theme.colorScheme.primary.withValues(alpha: 0.3),
        ),
      ),
    );
  }

  // ── Barre adresse + info store ────────────────────────────────────────────

  Widget _buildSearchBar(ThemeData theme) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Adresse du store (si disponible)
          Consumer(
            builder: (context, ref, _) {
              final addr = ref
                  .watch(restaurantProvider(widget.slug))
                  .storeAddress;
              if (addr == null) return const SizedBox.shrink();
              return Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Row(
                  children: [
                    Icon(Icons.location_on_outlined,
                        size: 14,
                        color: theme.colorScheme.primary),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        addr,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              );
            },
          ),

          // Search bar → ouvre la recherche in-store
          GestureDetector(
            onTap: () => context.push('/search/${widget.slug}'),
            child: Container(
              height: 48,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Row(
                children: [
                  Icon(Icons.search_rounded,
                      color: theme.colorScheme.onSurfaceVariant, size: 21),
                  const SizedBox(width: 10),
                  Text(
                    'Rechercher un produit…',
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── Catégories ────────────────────────────────────────────────────────────

  Widget _buildCategoriesRow(RestaurantState state, ThemeData theme) {
    if (state.isLoadingCategories) {
      return const Padding(
        padding: EdgeInsets.only(top: 16),
        child: _CategoryShimmerRow(),
      );
    }
    if (state.categories.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: SizedBox(
        height: 40,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: const EdgeInsets.symmetric(horizontal: 16),
          children: [
            // Chip "Tous"
            _CategoryChip(
              label: 'Tous',
              isSelected: state.selectedCategorySlug == null,
              onTap: () => ref
                  .read(restaurantProvider(widget.slug).notifier)
                  .selectCategory(null),
            ),
            ...state.categories.map((cat) => Padding(
                  padding: const EdgeInsets.only(left: 10),
                  child: _CategoryChip(
                    label: cat.name,
                    imageUrl: cat.image,
                    isSelected:
                        state.selectedCategorySlug == cat.slug,
                    onTap: () => ref
                        .read(restaurantProvider(widget.slug).notifier)
                        .selectCategory(cat.slug),
                  ),
                )),
          ],
        ),
      ),
    );
  }

  // ── En-tête de section ────────────────────────────────────────────────────

  Widget _buildSectionHeader(RestaurantState state, ThemeData theme) {
    final count = state.products.length;
    final catName = state.selectedCategorySlug != null
        ? state.categories
            .where((c) => c.slug == state.selectedCategorySlug)
            .firstOrNull
            ?.name
        : null;

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 20, 16, 12),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            catName ?? 'Nos produits',
            style: theme.textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          if (count > 0)
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color:
                    theme.colorScheme.primary.withValues(alpha: 0.10),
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

  // ── Grille produits ───────────────────────────────────────────────────────

  Widget _buildProductGrid(List<ProductModel> products, ThemeData theme) {
    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      sliver: SliverGrid(
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: 14,
          crossAxisSpacing: 14,
          childAspectRatio: 0.78,
        ),
        delegate: SliverChildBuilderDelegate(
          (context, index) => ProductCard(
            product: products[index],
            onTap: () => context.push(
              '/product/${widget.slug}/${products[index].id}',
            ),
            onAddToCart: () {
              // TODO Step 6: Cart
            },
          ),
          childCount: products.length,
        ),
      ),
    );
  }

  Widget _buildShimmerGrid() {
    return SliverPadding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      sliver: SliverGrid(
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          mainAxisSpacing: 14,
          crossAxisSpacing: 14,
          childAspectRatio: 0.78,
        ),
        delegate: SliverChildBuilderDelegate(
          (_, __) => const ProductCardShimmer(),
          childCount: 8,
        ),
      ),
    );
  }

  // ── Load more indicator ───────────────────────────────────────────────────

  Widget _buildLoadMoreIndicator(RestaurantState state, ThemeData theme) {
    if (!state.isLoadingMore) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 20),
      child: Center(
        child: SizedBox(
          width: 28,
          height: 28,
          child: CircularProgressIndicator(
            strokeWidth: 2.5,
            color: theme.colorScheme.primary,
          ),
        ),
      ),
    );
  }

  // ── Erreur ────────────────────────────────────────────────────────────────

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
            onPressed: () => ref
                .read(restaurantProvider(widget.slug).notifier)
                .refresh(),
            icon: const Icon(Icons.refresh_rounded),
            label: const Text('Réessayer'),
            style: OutlinedButton.styleFrom(
                minimumSize: const Size(160, 44)),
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
          Icon(Icons.fastfood_rounded,
              size: 56, color: theme.colorScheme.onSurfaceVariant),
          const SizedBox(height: 16),
          Text(
            'Aucun produit dans cette catégorie',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium
                ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

// ── Category Chip local ────────────────────────────────────────────────────

class _CategoryChip extends StatelessWidget {
  final String label;
  final String? imageUrl;
  final bool isSelected;
  final VoidCallback onTap;

  const _CategoryChip({
    required this.label,
    this.imageUrl,
    required this.isSelected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    final theme = Theme.of(context);

    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? cs.primary : cs.surfaceContainerLow,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: isSelected ? cs.primary : cs.outlineVariant,
            width: 1.5,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: cs.primary.withValues(alpha: 0.25),
                    blurRadius: 8,
                    offset: const Offset(0, 3),
                  )
                ]
              : [],
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (imageUrl != null && imageUrl!.isNotEmpty)
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: CachedNetworkImage(
                    imageUrl: imageUrl!,
                    width: 18,
                    height: 18,
                    fit: BoxFit.cover,
                    errorWidget: (_, __, ___) => Icon(
                      Icons.category_outlined,
                      size: 14,
                      color: isSelected ? cs.onPrimary : cs.primary,
                    ),
                  ),
                ),
              )
            else if (label == 'Tous')
              Padding(
                padding: const EdgeInsets.only(right: 6),
                child: Icon(
                  Icons.grid_view_rounded,
                  size: 15,
                  color: isSelected ? cs.onPrimary : cs.primary,
                ),
              ),
            Text(
              label,
              style: theme.textTheme.labelLarge?.copyWith(
                color: isSelected ? cs.onPrimary : cs.onSurface,
                fontSize: 13,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Shimmer horizontal catégories ─────────────────────────────────────────

class _CategoryShimmerRow extends StatelessWidget {
  const _CategoryShimmerRow();

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return SizedBox(
      height: 40,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        physics: const NeverScrollableScrollPhysics(),
        itemCount: 5,
        separatorBuilder: (_, __) => const SizedBox(width: 10),
        itemBuilder: (_, i) => Container(
          width: 70.0 + (i % 3) * 20,
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF2C2C2C) : const Color(0xFFE0E0E0),
            borderRadius: BorderRadius.circular(24),
          ),
        ),
      ),
    );
  }
}
