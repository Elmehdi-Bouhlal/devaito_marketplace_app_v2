import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../data/models/cart_item_model.dart';

/// Tuile d'un article du panier.
/// - Swipe gauche → droite pour supprimer (Dismissible)
/// - Boutons +/- pour modifier la quantité
class CartItemTile extends StatelessWidget {
  final CartItem item;
  final void Function(int newQty) onQtyChanged;
  final VoidCallback onRemove;

  const CartItemTile({
    super.key,
    required this.item,
    required this.onQtyChanged,
    required this.onRemove,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Dismissible(
      key: Key(item.itemKey),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => onRemove(),
      background: _buildDismissBackground(cs),
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: cs.surfaceContainerLow,
          borderRadius: BorderRadius.circular(16),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Row(
          children: [
            // ── Vignette ────────────────────────────────────────────────
            _buildThumbnail(cs),
            const SizedBox(width: 12),

            // ── Infos + contrôles ────────────────────────────────────────
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Nom
                  Text(
                    item.productName,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                  ),

                  // Résumé de configuration (options / variante)
                  if (item.configSummary != null &&
                      item.configSummary!.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 2),
                      child: Text(
                        item.configSummary!,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: cs.onSurfaceVariant,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),

                  const SizedBox(height: 8),

                  Row(
                    children: [
                      // Prix total de la ligne
                      Text(
                        '${item.devise} ${item.totalPrice.toStringAsFixed(2)}',
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: cs.primary,
                          fontWeight: FontWeight.w800,
                        ),
                      ),

                      const Spacer(),

                      // Contrôles +/-
                      _QtyControls(
                        qty: item.quantity,
                        onDecrement: () => onQtyChanged(item.quantity - 1),
                        onIncrement: () => onQtyChanged(item.quantity + 1),
                        cs: cs,
                        theme: theme,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ── Widgets internes ─────────────────────────────────────────────────────

  Widget _buildThumbnail(ColorScheme cs) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: SizedBox(
        width: 70,
        height: 70,
        child: item.thumbnail != null && item.thumbnail!.isNotEmpty
            ? CachedNetworkImage(
                imageUrl: item.thumbnail!,
                fit: BoxFit.cover,
                placeholder: (_, __) => Container(
                  color: cs.surfaceContainerHighest,
                ),
                errorWidget: (_, __, ___) => _thumbnailFallback(cs),
              )
            : _thumbnailFallback(cs),
      ),
    );
  }

  Widget _thumbnailFallback(ColorScheme cs) {
    return Container(
      color: cs.surfaceContainerHighest,
      child: Icon(
        Icons.fastfood_rounded,
        size: 28,
        color: cs.onSurfaceVariant.withValues(alpha: 0.4),
      ),
    );
  }

  Widget _buildDismissBackground(ColorScheme cs) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      decoration: BoxDecoration(
        color: cs.error,
        borderRadius: BorderRadius.circular(16),
      ),
      alignment: Alignment.centerRight,
      padding: const EdgeInsets.only(right: 20),
      child: const Icon(
        Icons.delete_outline_rounded,
        color: Colors.white,
        size: 26,
      ),
    );
  }
}

// ── Contrôles de quantité ─────────────────────────────────────────────────────

class _QtyControls extends StatelessWidget {
  final int qty;
  final VoidCallback onDecrement;
  final VoidCallback onIncrement;
  final ColorScheme cs;
  final ThemeData theme;

  const _QtyControls({
    required this.qty,
    required this.onDecrement,
    required this.onIncrement,
    required this.cs,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 32,
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _btn(Icons.remove_rounded, onDecrement),
          SizedBox(
            width: 28,
            child: Text(
              '$qty',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          _btn(Icons.add_rounded, onIncrement),
        ],
      ),
    );
  }

  Widget _btn(IconData icon, VoidCallback onTap) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color: cs.primary,
          borderRadius: BorderRadius.circular(10),
        ),
        child: Icon(icon, color: cs.onPrimary, size: 16),
      ),
    );
  }
}
