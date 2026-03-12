import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../data/models/product_detail_model.dart';
import '../../domain/providers/product_detail_provider.dart';
import '../widgets/product_gallery.dart';
import '../widgets/option_group_selector.dart';
import '../widgets/variant_selector.dart';
import '../../../cart/data/models/cart_item_model.dart';
import '../../../cart/domain/providers/cart_provider.dart';

class ProductDetailScreen extends ConsumerWidget {
  final String slug;
  final int id;

  const ProductDetailScreen({
    super.key,
    required this.slug,
    required this.id,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final params = ProductDetailParams(slug: slug, id: id);
    final state = ref.watch(productDetailProvider(params));
    final theme = Theme.of(context);

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      body: state.isLoading
          ? _LoadingView(theme: theme)
          : state.error != null
              ? _ErrorView(
                  message: state.error!,
                  onRetry: () =>
                      ref.read(productDetailProvider(params).notifier).retry(),
                  theme: theme,
                )
              : state.product == null
                  ? const SizedBox.shrink()
                  : Stack(
                      children: [
                        // ── Contenu scrollable ───────────────────────────
                        _ScrollableContent(
                          slug: slug,
                          params: params,
                          state: state,
                          theme: theme,
                        ),

                        // ── Back button flottant ─────────────────────────
                        SafeArea(
                          child: Padding(
                            padding: const EdgeInsets.only(left: 8, top: 4),
                            child: _FloatingBackButton(
                              onTap: () => context.pop(),
                            ),
                          ),
                        ),

                        // ── Barre du bas fixe ────────────────────────────
                        Align(
                          alignment: Alignment.bottomCenter,
                          child: _BottomBar(
                            params: params,
                            state: state,
                            theme: theme,
                          ),
                        ),
                      ],
                    ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Contenu scrollable
// ─────────────────────────────────────────────────────────────────────────────

class _ScrollableContent extends ConsumerWidget {
  final String slug;
  final ProductDetailParams params;
  final ProductDetailState state;
  final ThemeData theme;

  const _ScrollableContent({
    required this.slug,
    required this.params,
    required this.state,
    required this.theme,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final product = state.product!;

    // Quand une couleur est sélectionnée sur un produit basic avec photos
    // de couleur, on met l'image de cette couleur en tête de galerie.
    final displayImages = _buildDisplayImages(product, state);

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // ── Galerie (key change = reset page 0 à chaque couleur) ─────
          ProductGallery(
            key: ValueKey(state.selectedColorId),
            images: displayImages,
            height: 300,
          ),

          // ── Infos principales ────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 18, 16, 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Nom du produit
                Text(
                  product.name,
                  style: theme.textTheme.titleLarge?.copyWith(
                    fontWeight: FontWeight.w700,
                    height: 1.3,
                  ),
                ),
                const SizedBox(height: 10),

                // Prix
                _PriceRow(product: product, state: state, theme: theme),

                // Description
                if (product.description != null &&
                    product.description!.isNotEmpty)
                  _DescriptionSection(
                    description: product.description!,
                    summary: product.summary,
                    isHtml: !product.isCustomizable,
                    theme: theme,
                  ),

                const SizedBox(height: 20),
                Divider(color: theme.colorScheme.outlineVariant, height: 1),
                const SizedBox(height: 20),

                // ── Section options / variantes ──────────────────────
                if (product.isCustomizable)
                  _CustomizableSection(
                    params: params,
                    state: state,
                    theme: theme,
                  )
                else
                  _BasicVariantSection(
                    params: params,
                    state: state,
                    theme: theme,
                  ),
              ],
            ),
          ),

          // Espace pour la bottom bar
          const SizedBox(height: 110),
        ],
      ),
    );
  }

  /// Calcule les images à afficher selon la couleur sélectionnée.
  /// Si couleur sélectionnée → image de cette couleur en premier,
  /// puis le reste de la galerie sans doublons.
  List<String> _buildDisplayImages(
    ProductDetailModel product,
    ProductDetailState state,
  ) {
    if (!product.isCustomizable &&
        state.selectedColorId != null &&
        product.hasColorPhoto &&
        product.colorImages.isNotEmpty) {
      final colorImg = product.colorImages
          .where((c) => c.colorId == state.selectedColorId)
          .map((c) => c.imagePath)
          .firstOrNull;
      if (colorImg != null) {
        return [
          colorImg,
          ...product.gallery.where((img) => img != colorImg),
        ];
      }
    }
    return product.gallery;
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Ligne de prix
// ─────────────────────────────────────────────────────────────────────────────

class _PriceRow extends StatelessWidget {
  final ProductDetailModel product;
  final ProductDetailState state;
  final ThemeData theme;

  const _PriceRow({
    required this.product,
    required this.state,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    final cs = theme.colorScheme;
    final displayPrice = state.displayPrice;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        // Prix affiché (courant)
        Text(
          '${product.devise} ${displayPrice.toStringAsFixed(2)}',
          style: theme.textTheme.headlineSmall?.copyWith(
            color: cs.primary,
            fontWeight: FontWeight.w800,
          ),
        ),

        const SizedBox(width: 10),

        // Prix original barré (si remise)
        if (product.hasDiscount && product.oldPrice != null)
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                '${product.devise} ${product.oldPrice!.toStringAsFixed(2)}',
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: cs.onSurfaceVariant,
                  decoration: TextDecoration.lineThrough,
                  decorationColor: cs.onSurfaceVariant,
                ),
              ),
              _DiscountBadge(
                original: product.oldPrice!,
                discounted: product.price,
                theme: theme,
              ),
            ],
          ),

        const Spacer(),

        // Disponibilité
        if (!product.isAvailable)
          Container(
            padding:
                const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: cs.errorContainer,
              borderRadius: BorderRadius.circular(8),
            ),
            child: Text(
              'Indisponible',
              style: theme.textTheme.labelSmall?.copyWith(
                color: cs.onErrorContainer,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
      ],
    );
  }
}

class _DiscountBadge extends StatelessWidget {
  final double original;
  final double discounted;
  final ThemeData theme;

  const _DiscountBadge({
    required this.original,
    required this.discounted,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    final pct = ((original - discounted) / original * 100).round();
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
      decoration: BoxDecoration(
        color: theme.colorScheme.error,
        borderRadius: BorderRadius.circular(5),
      ),
      child: Text(
        '-$pct%',
        style: theme.textTheme.labelSmall?.copyWith(
          color: Colors.white,
          fontWeight: FontWeight.w800,
          fontSize: 10,
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Description
// ─────────────────────────────────────────────────────────────────────────────

class _DescriptionSection extends StatefulWidget {
  final String description;
  final String? summary;
  final bool isHtml;
  final ThemeData theme;

  const _DescriptionSection({
    required this.description,
    this.summary,
    required this.isHtml,
    required this.theme,
  });

  @override
  State<_DescriptionSection> createState() => _DescriptionSectionState();
}

class _DescriptionSectionState extends State<_DescriptionSection> {
  bool _expanded = false;

  String get _plainText =>
      widget.isHtml ? stripHtml(widget.description) : widget.description;

  @override
  Widget build(BuildContext context) {
    final cs = widget.theme.colorScheme;
    final text = _plainText;
    final isLong = text.length > 200;

    if (text.isEmpty) return const SizedBox.shrink();

    return Padding(
      padding: const EdgeInsets.only(top: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Description',
            style: widget.theme.textTheme.titleSmall
                ?.copyWith(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          AnimatedCrossFade(
            duration: const Duration(milliseconds: 250),
            crossFadeState: _expanded || !isLong
                ? CrossFadeState.showSecond
                : CrossFadeState.showFirst,
            firstChild: Text(
              '${text.substring(0, 200)}…',
              style: widget.theme.textTheme.bodyMedium?.copyWith(
                color: cs.onSurfaceVariant,
                height: 1.6,
              ),
            ),
            secondChild: Text(
              text,
              style: widget.theme.textTheme.bodyMedium?.copyWith(
                color: cs.onSurfaceVariant,
                height: 1.6,
              ),
            ),
          ),
          if (isLong)
            GestureDetector(
              onTap: () => setState(() => _expanded = !_expanded),
              child: Padding(
                padding: const EdgeInsets.only(top: 4),
                child: Text(
                  _expanded ? 'Voir moins' : 'Voir plus',
                  style: widget.theme.textTheme.bodySmall?.copyWith(
                    color: cs.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Section options (customizable)
// ─────────────────────────────────────────────────────────────────────────────

class _CustomizableSection extends ConsumerWidget {
  final ProductDetailParams params;
  final ProductDetailState state;
  final ThemeData theme;

  const _CustomizableSection({
    required this.params,
    required this.state,
    required this.theme,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final product = state.product!;
    final notifier = ref.read(productDetailProvider(params).notifier);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Personnalisez votre commande',
          style: theme.textTheme.titleMedium
              ?.copyWith(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 16),
        ...product.optionsGroups.map(
          (group) => Padding(
            padding: const EdgeInsets.only(bottom: 20),
            child: OptionGroupSelector(
              group: group,
              selected: state.selectedOptions[group.id] ?? {},
              onToggle: (optId) => notifier.toggleOption(group.id, optId),
            ),
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Section variantes (basic)
// ─────────────────────────────────────────────────────────────────────────────

class _BasicVariantSection extends ConsumerWidget {
  final ProductDetailParams params;
  final ProductDetailState state;
  final ThemeData theme;

  const _BasicVariantSection({
    required this.params,
    required this.state,
    required this.theme,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final product = state.product!;
    final notifier = ref.read(productDetailProvider(params).notifier);
    final hasContent =
        product.hasColor || product.attributeGroups.isNotEmpty;

    if (!hasContent) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Couleurs
        if (product.hasColor && product.colorImages.isNotEmpty) ...[
          ColorSelector(
            colors: product.colorImages,
            selectedColorId: state.selectedColorId,
            onSelect: notifier.selectColor,
          ),
          const SizedBox(height: 20),
        ],

        // Attributs (taille, etc.)
        ...product.attributeGroups.map(
          (group) => Padding(
            padding: const EdgeInsets.only(bottom: 20),
            child: AttributeGroupSelector(
              group: group,
              selectedChildId: state.selectedAttributes[group.parentId],
              onSelect: notifier.selectAttribute,
            ),
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Barre du bas (quantité + bouton panier)
// ─────────────────────────────────────────────────────────────────────────────

class _BottomBar extends ConsumerWidget {
  final ProductDetailParams params;
  final ProductDetailState state;
  final ThemeData theme;

  const _BottomBar({
    required this.params,
    required this.state,
    required this.theme,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = theme.colorScheme;
    final notifier = ref.read(productDetailProvider(params).notifier);
    final product = state.product!;

    return Container(
      padding: EdgeInsets.fromLTRB(
        16,
        12,
        16,
        MediaQuery.of(context).padding.bottom + 12,
      ),
      decoration: BoxDecoration(
        color: theme.colorScheme.surfaceContainerLow,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(20)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(
                alpha: theme.brightness == Brightness.dark ? 0.25 : 0.08),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Ligne quantité + total
          Row(
            children: [
              // Quantité
              _QtySelector(
                qty: state.quantity,
                onDecrement: notifier.decrementQty,
                onIncrement: notifier.incrementQty,
                theme: theme,
              ),

              const Spacer(),

              // Total
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Total',
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                  Text(
                    '${product.devise} ${state.totalPrice.toStringAsFixed(2)}',
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: cs.primary,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ],
          ),

          const SizedBox(height: 12),

          // Bouton Ajouter au panier
          SizedBox(
            width: double.infinity,
            height: 52,
            child: ElevatedButton(
              onPressed: product.isAvailable && state.canAddToCart
                  ? () => _addToCart(context, state, ref)
                  : null,
              style: ElevatedButton.styleFrom(
                backgroundColor: cs.primary,
                foregroundColor: cs.onPrimary,
                disabledBackgroundColor: cs.surfaceContainerHighest,
                disabledForegroundColor: cs.onSurfaceVariant,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.shopping_cart_outlined,
                    size: 20,
                    color: product.isAvailable && state.canAddToCart
                        ? cs.onPrimary
                        : cs.onSurfaceVariant,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    product.isAvailable
                        ? 'Ajouter au panier'
                        : 'Indisponible',
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: product.isAvailable && state.canAddToCart
                          ? cs.onPrimary
                          : cs.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Message de validation si sélection incomplète
          if (product.isAvailable && !state.canAddToCart)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                state.validationMessage ?? '',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: cs.error,
                ),
                textAlign: TextAlign.center,
              ),
            ),
        ],
      ),
    );
  }

  void _addToCart(
    BuildContext context,
    ProductDetailState state,
    WidgetRef ref,
  ) {
    final product = state.product!;

    // ── Construire itemKey + configSummary + payload ───────────────────────
    String itemKey;
    String? configSummary;
    List<int> selectedOptionIds = [];
    List<Map<String, int>> variantPayload = [];
    List<CartOptionPayload> optionSelections = [];

    if (product.isCustomizable) {
      // Collecter tous les IDs sélectionnés, triés pour clé stable
      final allIds = state.selectedOptions.values
          .expand((ids) => ids)
          .toList()
        ..sort();
      itemKey = '${product.id}_opts_${allIds.join('-')}';
      selectedOptionIds = allIds;

      // Construire optionSelections (groupId + childId) pour le payload payment
      for (final entry in state.selectedOptions.entries) {
        for (final childId in entry.value) {
          optionSelections.add(
            CartOptionPayload(groupId: entry.key, childId: childId),
          );
        }
      }

      // Résumé lisible : noms des options
      final names = <String>[];
      for (final group in product.optionsGroups) {
        final sel = state.selectedOptions[group.id] ?? {};
        for (final opt in group.options) {
          if (sel.contains(opt.id)) names.add(opt.name);
        }
      }
      configSummary = names.isEmpty ? null : names.join(', ');
    } else {
      // Basic : clé à partir des attributs + couleur
      final attrs = state.selectedAttributes;
      final colorId = state.selectedColorId;
      final sortedAttrs = attrs.entries.toList()
        ..sort((a, b) => a.key.compareTo(b.key));

      itemKey =
          '${product.id}_var_${sortedAttrs.map((e) => '${e.key}:${e.value}').join('_')}_c${colorId ?? 0}';
      variantPayload = sortedAttrs
          .map((e) => {'parent_id': e.key, 'child_id': e.value})
          .toList();

      // Résumé lisible : valeurs d'attributs + couleur
      final parts = <String>[];
      for (final group in product.attributeGroups) {
        final childId = attrs[group.parentId];
        if (childId != null) {
          final val = group.values
              .where((v) => v.childId == childId)
              .map((v) => v.value)
              .firstOrNull;
          if (val != null) parts.add(val);
        }
      }
      if (colorId != null) {
        final colorName = product.colorImages
            .where((c) => c.colorId == colorId)
            .map((c) => c.colorName)
            .firstOrNull;
        if (colorName != null) parts.add(colorName);
      }
      configSummary = parts.isEmpty ? null : parts.join(' / ');
    }

    // ── Créer l'article et l'ajouter au panier ─────────────────────────────
    final item = CartItem(
      itemKey: itemKey,
      productId: product.id,
      productName: product.name,
      thumbnail: product.thumbnail,
      storeSlug: params.slug,
      unitPrice: state.displayPrice,
      quantity: state.quantity,
      devise: product.devise,
      productType: product.productType,
      configSummary: configSummary,
      selectedOptionIds: selectedOptionIds,
      variantPayload: variantPayload,
      colorId: product.isCustomizable ? null : state.selectedColorId,
      optionSelections: optionSelections,
    );

    ref.read(cartProvider(params.slug).notifier).addItem(item);

    // ── Snackbar de confirmation avec action "Voir le panier" ─────────────
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.check_circle_outline,
                color: Colors.white, size: 18),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                '${state.quantity}× ${product.name} ajouté',
                style: const TextStyle(fontWeight: FontWeight.w600),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        action: SnackBarAction(
          label: 'Voir',
          textColor: Colors.white,
          onPressed: () => context.push('/cart/${params.slug}'),
        ),
        backgroundColor: const Color(0xFF2E7D32),
        behavior: SnackBarBehavior.floating,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.fromLTRB(16, 0, 16, 80),
        duration: const Duration(seconds: 3),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Sélecteur de quantité
// ─────────────────────────────────────────────────────────────────────────────

class _QtySelector extends StatelessWidget {
  final int qty;
  final VoidCallback onDecrement;
  final VoidCallback onIncrement;
  final ThemeData theme;

  const _QtySelector({
    required this.qty,
    required this.onDecrement,
    required this.onIncrement,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    final cs = theme.colorScheme;

    return Container(
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _QtyBtn(
            icon: Icons.remove_rounded,
            onTap: onDecrement,
            cs: cs,
          ),
          SizedBox(
            width: 36,
            child: Text(
              '$qty',
              textAlign: TextAlign.center,
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          _QtyBtn(
            icon: Icons.add_rounded,
            onTap: onIncrement,
            cs: cs,
          ),
        ],
      ),
    );
  }
}

class _QtyBtn extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final ColorScheme cs;

  const _QtyBtn({
    required this.icon,
    required this.onTap,
    required this.cs,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: cs.primary,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: cs.onPrimary, size: 18),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Back button flottant
// ─────────────────────────────────────────────────────────────────────────────

class _FloatingBackButton extends StatelessWidget {
  final VoidCallback onTap;

  const _FloatingBackButton({required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 38,
        height: 38,
        decoration: BoxDecoration(
          color: Colors.black.withValues(alpha: 0.38),
          shape: BoxShape.circle,
        ),
        child: const Icon(
          Icons.arrow_back_ios_new_rounded,
          color: Colors.white,
          size: 16,
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Loading & Error
// ─────────────────────────────────────────────────────────────────────────────

class _LoadingView extends StatelessWidget {
  final ThemeData theme;

  const _LoadingView({required this.theme});

  @override
  Widget build(BuildContext context) {
    final cs = theme.colorScheme;
    return Column(
      children: [
        // Shimmer image
        Container(
          height: 300,
          color: cs.surfaceContainerHighest,
        ),
        const SizedBox(height: 20),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _shimmerBox(240, 22, cs),
              const SizedBox(height: 10),
              _shimmerBox(100, 28, cs),
              const SizedBox(height: 20),
              _shimmerBox(double.infinity, 14, cs),
              const SizedBox(height: 8),
              _shimmerBox(200, 14, cs),
            ],
          ),
        ),
      ],
    );
  }

  Widget _shimmerBox(double w, double h, ColorScheme cs) {
    return Container(
      width: w,
      height: h,
      margin: const EdgeInsets.only(bottom: 4),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
      ),
    );
  }
}

class _ErrorView extends StatelessWidget {
  final String message;
  final VoidCallback onRetry;
  final ThemeData theme;

  const _ErrorView({
    required this.message,
    required this.onRetry,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    final cs = theme.colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.wifi_off_rounded, size: 56, color: cs.onSurfaceVariant),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: cs.onSurfaceVariant),
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded),
              label: const Text('Réessayer'),
              style: ElevatedButton.styleFrom(
                minimumSize: const Size(160, 46),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
