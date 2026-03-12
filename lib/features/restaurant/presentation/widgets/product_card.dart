import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:shimmer/shimmer.dart';
import '../../data/models/product_model.dart';

class ProductCard extends StatelessWidget {
  final ProductModel product;
  final VoidCallback onTap;
  final VoidCallback? onAddToCart;

  const ProductCard({
    super.key,
    required this.product,
    required this.onTap,
    this.onAddToCart,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: cs.surfaceContainerLow,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: isDark ? 0.22 : 0.07),
              blurRadius: isDark ? 8 : 14,
              offset: const Offset(0, 4),
            ),
          ],
        ),
        // Stack permet d'ancrer le bouton "+" au coin bas-droit
        // indépendamment de la hauteur du texte
        child: Stack(
          children: [
            // ── Contenu principal ────────────────────────────────────
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // Image + badges
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(16)),
                  child: Stack(
                    children: [
                      _buildImage(theme, isDark),
                      // Badge réduction
                      if (product.hasDiscount)
                        Positioned(
                          top: 8,
                          left: 8,
                          child: _DiscountBadge(
                              label: product.discountLabel),
                        ),
                      // Overlay indisponible
                      if (!product.isAvailable)
                        Positioned.fill(
                          child: Container(
                            color: Colors.black.withValues(alpha: 0.55),
                            child: Center(
                              child: Container(
                                padding: const EdgeInsets.symmetric(
                                    horizontal: 10, vertical: 5),
                                decoration: BoxDecoration(
                                  color: Colors.black
                                      .withValues(alpha: 0.6),
                                  borderRadius: BorderRadius.circular(8),
                                  border: Border.all(
                                      color: Colors.white
                                          .withValues(alpha: 0.4),
                                      width: 1),
                                ),
                                child: Text(
                                  'Indisponible',
                                  style: theme.textTheme.labelSmall
                                      ?.copyWith(
                                    color: Colors.white,
                                    fontWeight: FontWeight.w700,
                                    letterSpacing: 0.4,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),

                // ── Infos : nom + prix (compacts, sans gap) ──────────
                Padding(
                  // Marge droite large pour ne pas chevaucher le bouton "+"
                  padding: EdgeInsets.fromLTRB(
                      10, 8, product.isAvailable ? 44 : 10, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Nom
                      Text(
                        product.name,
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                          height: 1.3,
                          fontSize: 13,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),

                      const SizedBox(height: 5),

                      // Prix final
                      Text(
                        product.formattedFinalPrice,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: cs.primary,
                          fontWeight: FontWeight.w700,
                          fontSize: 14,
                        ),
                      ),

                      // Prix original barré (si réduction)
                      if (product.hasDiscount)
                        Text(
                          product.formattedOriginalPrice,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: cs.onSurfaceVariant,
                            decoration: TextDecoration.lineThrough,
                            decorationColor: cs.onSurfaceVariant,
                            height: 1.4,
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),

            // ── Bouton "+" ancré en bas-à-droite ─────────────────────
            if (product.isAvailable)
              Positioned(
                bottom: 10,
                right: 10,
                child: GestureDetector(
                  onTap: onAddToCart,
                  child: Container(
                    width: 34,
                    height: 34,
                    decoration: BoxDecoration(
                      color: cs.primary,
                      borderRadius: BorderRadius.circular(11),
                      boxShadow: [
                        BoxShadow(
                          color: cs.primary.withValues(alpha: 0.35),
                          blurRadius: 8,
                          offset: const Offset(0, 3),
                        ),
                      ],
                    ),
                    child: Icon(
                      Icons.add_rounded,
                      color: cs.onPrimary,
                      size: 20,
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildImage(ThemeData theme, bool isDark) {
    if (product.image != null && product.image!.isNotEmpty) {
      return CachedNetworkImage(
        imageUrl: product.image!,
        height: 115,
        width: double.infinity,
        fit: BoxFit.cover,
        placeholder: (_, __) => _shimmerImage(isDark),
        errorWidget: (_, __, ___) => _fallbackImage(theme),
      );
    }
    return _fallbackImage(theme);
  }

  Widget _fallbackImage(ThemeData theme) {
    return Container(
      height: 115,
      color: theme.colorScheme.primary.withValues(alpha: 0.08),
      child: Center(
        child: Icon(
          Icons.fastfood_rounded,
          size: 38,
          color: theme.colorScheme.primary.withValues(alpha: 0.3),
        ),
      ),
    );
  }

  Widget _shimmerImage(bool isDark) {
    return Shimmer.fromColors(
      baseColor:
          isDark ? const Color(0xFF2C2C2C) : const Color(0xFFE0E0E0),
      highlightColor:
          isDark ? const Color(0xFF3D3D3D) : const Color(0xFFF5F5F5),
      child: Container(height: 115, color: Colors.white),
    );
  }
}

// ── Badge réduction ─────────────────────────────────────────────────────────

class _DiscountBadge extends StatelessWidget {
  final String label;
  const _DiscountBadge({required this.label});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.error,
        borderRadius: BorderRadius.circular(7),
      ),
      child: Text(
        label,
        style: Theme.of(context).textTheme.labelSmall?.copyWith(
              color: Colors.white,
              fontWeight: FontWeight.w800,
              fontSize: 10,
            ),
      ),
    );
  }
}
