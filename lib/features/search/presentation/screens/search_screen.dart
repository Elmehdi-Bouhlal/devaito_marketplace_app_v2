import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:shimmer/shimmer.dart';

import '../../domain/providers/search_provider.dart';
import '../../data/models/search_result_model.dart';
import '../../../../features/restaurant/data/models/product_model.dart';

class SearchScreen extends ConsumerStatefulWidget {
  /// null = recherche globale, non-null = recherche dans un store spécifique
  final String? slug;

  const SearchScreen({super.key, this.slug});

  @override
  ConsumerState<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends ConsumerState<SearchScreen> {
  final _controller = TextEditingController();
  Timer? _debounce;
  bool _hasText = false;
  bool _isGridView = false;

  @override
  void initState() {
    super.initState();
    _controller.addListener(() {
      final has = _controller.text.isNotEmpty;
      if (has != _hasText) setState(() => _hasText = has);
    });
  }

  @override
  void dispose() {
    _debounce?.cancel();
    _controller.dispose();
    super.dispose();
  }

  void _onChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(const Duration(milliseconds: 400), () {
      if (mounted) {
        ref.read(searchProvider(widget.slug).notifier).search(value);
      }
    });
  }

  void _clear() {
    _controller.clear();
    ref.read(searchProvider(widget.slug).notifier).clear();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final state = ref.watch(searchProvider(widget.slug));

    return Scaffold(
      backgroundColor: cs.surface,
      appBar: _buildAppBar(theme, cs),
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 250),
        child: _buildBody(context, theme, cs, state),
      ),
    );
  }

  // ── AppBar avec champ de recherche intégré ────────────────────────────────

  AppBar _buildAppBar(ThemeData theme, ColorScheme cs) {
    return AppBar(
      backgroundColor: cs.surface,
      elevation: 0,
      surfaceTintColor: Colors.transparent,
      titleSpacing: 0,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
        onPressed: () {
          if (context.canPop()) {
            context.pop();
          } else {
            context.go('/home');
          }
        },
      ),
      title: Container(
        height: 44,
        decoration: BoxDecoration(
          color: cs.surfaceContainerHighest,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Row(
          children: [
            const SizedBox(width: 12),
            Icon(Icons.search_rounded,
                color: cs.onSurfaceVariant, size: 20),
            const SizedBox(width: 8),
            Expanded(
              child: TextField(
                controller: _controller,
                autofocus: true,
                onChanged: _onChanged,
                textInputAction: TextInputAction.search,
                style: theme.textTheme.bodyMedium
                    ?.copyWith(fontWeight: FontWeight.w500),
                decoration: InputDecoration(
                  hintText: widget.slug != null
                      ? 'Burger, pizza, sushi…'
                      : 'Rechercher un produit…',
                  hintStyle: theme.textTheme.bodyMedium?.copyWith(
                    color: cs.onSurfaceVariant,
                  ),
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.zero,
                  isDense: true,
                ),
              ),
            ),
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 180),
              child: _hasText
                  ? GestureDetector(
                      key: const ValueKey('clear'),
                      onTap: _clear,
                      child: Padding(
                        padding: const EdgeInsets.all(10),
                        child: Container(
                          width: 18,
                          height: 18,
                          decoration: BoxDecoration(
                            color: cs.onSurfaceVariant.withValues(alpha: 0.25),
                            shape: BoxShape.circle,
                          ),
                          child: Icon(Icons.close_rounded,
                              size: 11, color: cs.onSurface),
                        ),
                      ),
                    )
                  : const SizedBox(key: ValueKey('empty'), width: 12),
            ),
          ],
        ),
      ),
      actions: [
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 180),
          child: IconButton(
            key: ValueKey(_isGridView),
            icon: Icon(
              _isGridView
                  ? Icons.view_list_rounded
                  : Icons.grid_view_rounded,
              size: 22,
            ),
            tooltip: _isGridView ? 'Vue liste' : 'Vue grille',
            onPressed: () => setState(() => _isGridView = !_isGridView),
          ),
        ),
        const SizedBox(width: 4),
      ],
    );
  }

  // ── Corps principal ───────────────────────────────────────────────────────

  Widget _buildBody(
    BuildContext context,
    ThemeData theme,
    ColorScheme cs,
    SearchState state,
  ) {
    if (state.hasNoQuery) {
      return _buildPrompt(theme, cs, key: const ValueKey('prompt'));
    }
    if (state.isLoading) {
      return _buildShimmer(cs, key: ValueKey('loading$_isGridView'));
    }
    if (state.error != null) {
      return _buildError(theme, cs, state.error!,
          key: const ValueKey('error'));
    }
    if (state.noResults) {
      return _buildEmpty(theme, cs, state.query,
          key: const ValueKey('empty'));
    }
    return _buildResults(context, theme, cs, state,
        key: ValueKey('results$_isGridView'));
  }

  // ── État initial : invite à chercher ──────────────────────────────────────

  Widget _buildPrompt(ThemeData theme, ColorScheme cs, {Key? key}) {
    return Center(
      key: key,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 96,
            height: 96,
            decoration: BoxDecoration(
              color: cs.primary.withValues(alpha: 0.08),
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.search_rounded,
                size: 44, color: cs.primary.withValues(alpha: 0.5)),
          ),
          const SizedBox(height: 20),
          Text(
            widget.slug != null
                ? 'Recherchez dans ce restaurant'
                : 'Trouvez ce que vous voulez manger',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            widget.slug != null
                ? 'Entrez le nom d\'un plat ou d\'une boisson'
                : 'Recherchez par plat, catégorie ou restaurant',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: cs.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  // ── Shimmer pendant le chargement ─────────────────────────────────────────

  Widget _buildShimmer(ColorScheme cs, {Key? key}) {
    final isDark = cs.brightness == Brightness.dark;
    final base =
        isDark ? const Color(0xFF2C2C2C) : const Color(0xFFE8E8E8);
    final highlight =
        isDark ? const Color(0xFF3A3A3A) : const Color(0xFFF5F5F5);

    if (_isGridView) {
      return Shimmer.fromColors(
        key: key,
        baseColor: base,
        highlightColor: highlight,
        child: GridView.builder(
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 12,
            mainAxisSpacing: 12,
            childAspectRatio: 0.72,
          ),
          itemCount: 6,
          itemBuilder: (_, __) => Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
          ),
        ),
      );
    }

    return Shimmer.fromColors(
      key: key,
      baseColor: base,
      highlightColor: highlight,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        itemCount: 5,
        itemBuilder: (_, i) => Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: Container(
            height: 90,
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
            ),
          ),
        ),
      ),
    );
  }

  // ── Aucun résultat ────────────────────────────────────────────────────────

  Widget _buildEmpty(ThemeData theme, ColorScheme cs, String query,
      {Key? key}) {
    return Center(
      key: key,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 96,
            height: 96,
            decoration: BoxDecoration(
              color: cs.surfaceContainerHighest,
              shape: BoxShape.circle,
            ),
            child: Icon(Icons.search_off_rounded,
                size: 44, color: cs.onSurfaceVariant.withValues(alpha: 0.4)),
          ),
          const SizedBox(height: 20),
          Text(
            'Aucun résultat',
            style: theme.textTheme.titleMedium
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Text(
            'Pas de résultat pour "$query"',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodySmall?.copyWith(
              color: cs.onSurfaceVariant,
            ),
          ),
        ],
      ),
    );
  }

  // ── Erreur réseau ─────────────────────────────────────────────────────────

  Widget _buildError(ThemeData theme, ColorScheme cs, String error,
      {Key? key}) {
    return Center(
      key: key,
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.wifi_off_rounded,
                size: 64,
                color: cs.onSurfaceVariant.withValues(alpha: 0.3)),
            const SizedBox(height: 16),
            Text(
              error,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: cs.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }

  // ── Résultats ─────────────────────────────────────────────────────────────

  Widget _buildResults(
    BuildContext context,
    ThemeData theme,
    ColorScheme cs,
    SearchState state, {
    Key? key,
  }) {
    if (_isGridView) {
      // Flatten all products from all stores for the grid view
      final allProducts = <({ProductModel product, String slug})>[];
      for (final storeResult in state.results) {
        for (final p in storeResult.products) {
          allProducts.add((product: p, slug: storeResult.slug));
        }
      }

      return GridView.builder(
        key: key,
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 48),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 2,
          crossAxisSpacing: 12,
          mainAxisSpacing: 12,
          childAspectRatio: 0.72,
        ),
        itemCount: allProducts.length,
        itemBuilder: (_, i) {
          final item = allProducts[i];
          return _ProductGridCard(
            product: item.product,
            theme: theme,
            cs: cs,
            onTap: item.product.isAvailable
                ? () => context.push('/product/${item.slug}/${item.product.id}')
                : null,
          );
        },
      );
    }

    return ListView.builder(
      key: key,
      padding: const EdgeInsets.only(bottom: 48),
      itemCount: state.results.length,
      itemBuilder: (_, i) {
        final storeResult = state.results[i];
        if (storeResult.isEmpty) return const SizedBox.shrink();
        return _StoreSection(
          result: storeResult,
          onProductTap: (p) =>
              context.push('/product/${storeResult.slug}/${p.id}'),
        );
      },
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Section d'un store
// ─────────────────────────────────────────────────────────────────────────────

class _StoreSection extends StatelessWidget {
  final StoreSearchResult result;
  final void Function(ProductModel) onProductTap;

  const _StoreSection({required this.result, required this.onProductTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // ── En-tête store ────────────────────────────────────────────────
        _StoreHeader(
          slug: result.slug,
          logoUrl: result.logoUrl,
          count: result.products.length,
        ),
        // ── Produits ─────────────────────────────────────────────────────
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            children: [
              for (int i = 0; i < result.products.length; i++) ...[
                _ProductCard(
                  product: result.products[i],
                  cs: cs,
                  theme: theme,
                  onTap: () => onProductTap(result.products[i]),
                ),
                if (i < result.products.length - 1)
                  Divider(
                    height: 1,
                    color: cs.outlineVariant.withValues(alpha: 0.5),
                    indent: 86,
                  ),
              ],
            ],
          ),
        ),
        const SizedBox(height: 8),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// En-tête du store
// ─────────────────────────────────────────────────────────────────────────────

class _StoreHeader extends StatelessWidget {
  final String slug;
  final String? logoUrl;
  final int count;

  const _StoreHeader({
    required this.slug,
    this.logoUrl,
    required this.count,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 20, 16, 12),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      decoration: BoxDecoration(
        color: cs.primaryContainer.withValues(alpha: 0.35),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: cs.primary.withValues(alpha: 0.15),
        ),
      ),
      child: Row(
        children: [
          // Logo store arrondi
          ClipRRect(
            borderRadius: BorderRadius.circular(10),
            child: SizedBox(
              width: 40,
              height: 40,
              child: (logoUrl != null && logoUrl!.isNotEmpty)
                  ? CachedNetworkImage(
                      imageUrl: logoUrl!,
                      fit: BoxFit.cover,
                      errorWidget: (_, __, ___) => _logoFallback(cs),
                    )
                  : _logoFallback(cs),
            ),
          ),
          const SizedBox(width: 12),
          // Nom du store
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  slug,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    letterSpacing: 0.1,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 2),
                Text(
                  '$count produit${count > 1 ? 's' : ''} trouvé${count > 1 ? 's' : ''}',
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: cs.onSurfaceVariant,
                    fontSize: 11,
                  ),
                ),
              ],
            ),
          ),
          // Chip résultats
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: cs.primary,
              borderRadius: BorderRadius.circular(20),
            ),
            child: Text(
              '$count',
              style: theme.textTheme.labelSmall?.copyWith(
                color: cs.onPrimary,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _logoFallback(ColorScheme cs) {
    return Container(
      color: cs.primary.withValues(alpha: 0.1),
      child: Icon(Icons.storefront_rounded,
          color: cs.primary.withValues(alpha: 0.6), size: 20),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Carte produit dans les résultats de recherche
// ─────────────────────────────────────────────────────────────────────────────

class _ProductCard extends StatelessWidget {
  final ProductModel product;
  final ThemeData theme;
  final ColorScheme cs;
  final VoidCallback onTap;

  const _ProductCard({
    required this.product,
    required this.theme,
    required this.cs,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isUnavailable = !product.isAvailable;

    return InkWell(
      onTap: isUnavailable ? null : onTap,
      borderRadius: BorderRadius.circular(4),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // ── Image avec badge discount ───────────────────────────────
            _ProductImage(
              imageUrl: product.image,
              discountLabel: product.discountLabel,
              isUnavailable: isUnavailable,
              cs: cs,
            ),
            const SizedBox(width: 14),

            // ── Infos ───────────────────────────────────────────────────
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Nom
                  Text(
                    product.name,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: isUnavailable
                          ? cs.onSurface.withValues(alpha: 0.4)
                          : cs.onSurface,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),

                  // Catégories
                  if (product.categories.isNotEmpty) ...[
                    const SizedBox(height: 5),
                    _CategoryChips(
                        categories: product.categories, cs: cs),
                  ],

                  const SizedBox(height: 8),

                  // Prix
                  if (isUnavailable)
                    _UnavailableBadge(cs: cs)
                  else
                    _PriceRow(product: product, theme: theme, cs: cs),
                ],
              ),
            ),

            // ── Flèche ──────────────────────────────────────────────────
            if (!isUnavailable)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Icon(Icons.chevron_right_rounded,
                    color: cs.onSurfaceVariant.withValues(alpha: 0.5),
                    size: 20),
              ),
          ],
        ),
      ),
    );
  }
}

// ── Image du produit avec badge discount ──────────────────────────────────────

class _ProductImage extends StatelessWidget {
  final String? imageUrl;
  final String discountLabel;
  final bool isUnavailable;
  final ColorScheme cs;

  const _ProductImage({
    required this.imageUrl,
    required this.discountLabel,
    required this.isUnavailable,
    required this.cs,
  });

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        // Image principale
        ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: SizedBox(
            width: 76,
            height: 76,
            child: ColorFiltered(
              colorFilter: isUnavailable
                  ? const ColorFilter.matrix(<double>[
                      0.2126, 0.7152, 0.0722, 0, 0,
                      0.2126, 0.7152, 0.0722, 0, 0,
                      0.2126, 0.7152, 0.0722, 0, 0,
                      0, 0, 0, 0.5, 0,
                    ])
                  : const ColorFilter.mode(
                      Colors.transparent, BlendMode.dst),
              child: (imageUrl != null && imageUrl!.isNotEmpty)
                  ? CachedNetworkImage(
                      imageUrl: imageUrl!,
                      fit: BoxFit.cover,
                      placeholder: (_, __) => Container(
                        color: cs.surfaceContainerHighest,
                      ),
                      errorWidget: (_, __, ___) => _imageFallback(),
                    )
                  : _imageFallback(),
            ),
          ),
        ),

        // Badge discount (coin haut-gauche)
        if (discountLabel.isNotEmpty && !isUnavailable)
          Positioned(
            top: 4,
            left: 4,
            child: Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
              decoration: BoxDecoration(
                color: Colors.deepOrange,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                discountLabel,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 9,
                  fontWeight: FontWeight.w900,
                  height: 1.2,
                ),
              ),
            ),
          ),
      ],
    );
  }

  Widget _imageFallback() {
    return Container(
      color: cs.surfaceContainerHighest,
      child: Icon(Icons.fastfood_rounded,
          color: cs.onSurfaceVariant.withValues(alpha: 0.3), size: 30),
    );
  }
}

// ── Chips de catégories ───────────────────────────────────────────────────────

class _CategoryChips extends StatelessWidget {
  final List<String> categories;
  final ColorScheme cs;

  const _CategoryChips({required this.categories, required this.cs});

  @override
  Widget build(BuildContext context) {
    final visible = categories.take(2).toList();
    return Wrap(
      spacing: 4,
      runSpacing: 4,
      children: visible
          .map(
            (cat) => Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
              decoration: BoxDecoration(
                color: cs.surfaceContainerHighest,
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text(
                cat,
                style: TextStyle(
                  color: cs.onSurfaceVariant,
                  fontSize: 10,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          )
          .toList(),
    );
  }
}

// ── Ligne de prix ─────────────────────────────────────────────────────────────

class _PriceRow extends StatelessWidget {
  final ProductModel product;
  final ThemeData theme;
  final ColorScheme cs;

  const _PriceRow(
      {required this.product, required this.theme, required this.cs});

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        // Prix final (couleur primary)
        Text(
          product.formattedFinalPrice,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: cs.primary,
            fontWeight: FontWeight.w800,
            fontSize: 14,
          ),
        ),

        // Prix barré si promo
        if (product.hasDiscount) ...[
          const SizedBox(width: 6),
          Text(
            product.formattedOriginalPrice,
            style: theme.textTheme.bodySmall?.copyWith(
              color: cs.onSurfaceVariant.withValues(alpha: 0.6),
              decoration: TextDecoration.lineThrough,
              decorationColor:
                  cs.onSurfaceVariant.withValues(alpha: 0.6),
              fontSize: 11,
            ),
          ),
        ],
      ],
    );
  }
}

// ── Badge "Épuisé" ────────────────────────────────────────────────────────────

class _UnavailableBadge extends StatelessWidget {
  final ColorScheme cs;

  const _UnavailableBadge({required this.cs});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
        color: cs.errorContainer,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        'Épuisé',
        style: TextStyle(
          color: cs.onErrorContainer,
          fontSize: 11,
          fontWeight: FontWeight.w700,
        ),
      ),
    );
  }
}

// ── Carte produit en mode grille ──────────────────────────────────────────────

class _ProductGridCard extends StatelessWidget {
  final ProductModel product;
  final ThemeData theme;
  final ColorScheme cs;
  final VoidCallback? onTap;

  const _ProductGridCard({
    required this.product,
    required this.theme,
    required this.cs,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isUnavailable = onTap == null;

    return GestureDetector(
      onTap: onTap,
      child: AnimatedOpacity(
        opacity: isUnavailable ? 0.55 : 1.0,
        duration: const Duration(milliseconds: 200),
        child: Container(
          decoration: BoxDecoration(
            color: cs.surfaceContainerLow,
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(
                    alpha: theme.brightness == Brightness.dark ? 0.25 : 0.06),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // ── Image ────────────────────────────────────────────────────
              Expanded(
                flex: 5,
                child: Stack(
                  children: [
                    ClipRRect(
                      borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(18)),
                      child: SizedBox.expand(
                        child: ColorFiltered(
                          colorFilter: isUnavailable
                              ? const ColorFilter.matrix(<double>[
                                  0.2126, 0.7152, 0.0722, 0, 0,
                                  0.2126, 0.7152, 0.0722, 0, 0,
                                  0.2126, 0.7152, 0.0722, 0, 0,
                                  0, 0, 0, 0.5, 0,
                                ])
                              : const ColorFilter.mode(
                                  Colors.transparent, BlendMode.dst),
                          child: (product.image != null &&
                                  product.image!.isNotEmpty)
                              ? CachedNetworkImage(
                                  imageUrl: product.image!,
                                  fit: BoxFit.cover,
                                  placeholder: (_, __) => Container(
                                    color: cs.surfaceContainerHighest,
                                  ),
                                  errorWidget: (_, __, ___) =>
                                      _imageFallback(),
                                )
                              : _imageFallback(),
                        ),
                      ),
                    ),
                    // Discount badge
                    if (product.discountLabel.isNotEmpty && !isUnavailable)
                      Positioned(
                        top: 8,
                        left: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 6, vertical: 3),
                          decoration: BoxDecoration(
                            color: Colors.deepOrange,
                            borderRadius: BorderRadius.circular(7),
                          ),
                          child: Text(
                            product.discountLabel,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 9,
                              fontWeight: FontWeight.w900,
                              height: 1.2,
                            ),
                          ),
                        ),
                      ),
                    // Unavailable overlay
                    if (isUnavailable)
                      Positioned(
                        bottom: 8,
                        left: 8,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                              horizontal: 7, vertical: 3),
                          decoration: BoxDecoration(
                            color: cs.errorContainer,
                            borderRadius: BorderRadius.circular(7),
                          ),
                          child: Text(
                            'Épuisé',
                            style: TextStyle(
                              color: cs.onErrorContainer,
                              fontSize: 9,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),

              // ── Infos ────────────────────────────────────────────────────
              Expanded(
                flex: 3,
                child: Padding(
                  padding:
                      const EdgeInsets.fromLTRB(10, 8, 10, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      // Nom
                      Text(
                        product.name,
                        style: theme.textTheme.labelLarge?.copyWith(
                          fontWeight: FontWeight.w700,
                          height: 1.25,
                          color: cs.onSurface,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),

                      // Prix
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Text(
                            product.formattedFinalPrice,
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: cs.primary,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                          if (product.hasDiscount) ...[
                            const SizedBox(width: 5),
                            Text(
                              product.formattedOriginalPrice,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: cs.onSurfaceVariant
                                    .withValues(alpha: 0.55),
                                decoration: TextDecoration.lineThrough,
                                decorationColor: cs.onSurfaceVariant
                                    .withValues(alpha: 0.55),
                                fontSize: 10,
                              ),
                            ),
                          ],
                        ],
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _imageFallback() {
    return Container(
      color: cs.surfaceContainerHighest,
      child: Icon(Icons.fastfood_rounded,
          color: cs.onSurfaceVariant.withValues(alpha: 0.3), size: 36),
    );
  }
}
