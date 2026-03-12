import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../../domain/providers/cart_provider.dart';
import '../../data/models/cart_item_model.dart';

class GlobalCartScreen extends ConsumerWidget {
  const GlobalCartScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final registry = ref.watch(cartRegistryProvider);

    // Filtrer les slugs dont le panier est réellement non-vide
    final activeSlugs = registry
        .where((slug) => !ref.watch(cartProvider(slug)).isEmpty)
        .toList();

    return Scaffold(
      backgroundColor: cs.surface,
      appBar: AppBar(
        backgroundColor: cs.surface,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 1,
        shadowColor: Colors.black12,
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
        title: const Text(
          'Mon Panier',
          style: TextStyle(fontWeight: FontWeight.w700),
        ),
        actions: [
          if (activeSlugs.isNotEmpty)
            TextButton(
              onPressed: () => _confirmClearAll(context, ref, activeSlugs),
              child: Text(
                'Tout vider',
                style: TextStyle(
                  color: cs.error,
                  fontSize: 13,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
      body: activeSlugs.isEmpty
          ? _buildEmpty(context, theme)
          : ListView.separated(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 40),
              itemCount: activeSlugs.length,
              separatorBuilder: (_, __) => const SizedBox(height: 12),
              itemBuilder: (_, index) {
                return _StoreCartCard(slug: activeSlugs[index]);
              },
            ),
    );
  }

  // ── Confirmer "tout vider" ─────────────────────────────────────────────────

  void _confirmClearAll(
      BuildContext context, WidgetRef ref, List<String> slugs) {
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Vider le panier ?',
            style: TextStyle(fontWeight: FontWeight.w700)),
        content: const Text(
            'Tous les articles de tous les restaurants seront supprimés.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Annuler'),
          ),
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              for (final slug in slugs) {
                ref.read(cartProvider(slug).notifier).clearCart();
              }
            },
            child: Text(
              'Vider',
              style: TextStyle(
                color: Theme.of(context).colorScheme.error,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ── État vide ─────────────────────────────────────────────────────────────

  Widget _buildEmpty(BuildContext context, ThemeData theme) {
    final cs = theme.colorScheme;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.shopping_cart_outlined,
            size: 80,
            color: cs.onSurfaceVariant.withValues(alpha: 0.3),
          ),
          const SizedBox(height: 20),
          Text(
            'Votre panier est vide',
            style: theme.textTheme.titleMedium?.copyWith(
              fontWeight: FontWeight.w700,
              color: cs.onSurface,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Ajoutez des produits depuis un restaurant',
            style: theme.textTheme.bodySmall?.copyWith(
              color: cs.onSurfaceVariant,
            ),
          ),
          const SizedBox(height: 32),
          FilledButton.icon(
            onPressed: () => context.go('/home'),
            icon: const Icon(Icons.storefront_rounded, size: 18),
            label: const Text('Explorer les restaurants'),
            style: FilledButton.styleFrom(
              padding:
                  const EdgeInsets.symmetric(horizontal: 24, vertical: 13),
              shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(14)),
            ),
          ),
        ],
      ),
    );
  }
}

// ── Carte d'un store dans le panier global ─────────────────────────────────────

class _StoreCartCard extends ConsumerWidget {
  final String slug;

  const _StoreCartCard({required this.slug});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cartState = ref.watch(cartProvider(slug));
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    if (cartState.isEmpty) return const SizedBox.shrink();

    final logoUrl = cartState.storeLogoUrl;
    final name = cartState.storeName ?? slug;
    final totalQty = cartState.totalQuantity;
    final total = cartState.total;
    final devise = cartState.devise;

    return GestureDetector(
      onTap: () => context.push('/cart/$slug'),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: cs.surfaceContainerLow,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: cs.outlineVariant),
        ),
        child: Row(
          children: [
            // ── Logo store ───────────────────────────────────────────────
            _StoreLogo(logoUrl: logoUrl, size: 64),
            const SizedBox(width: 14),

            // ── Infos ────────────────────────────────────────────────────
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Nom du store
                  Text(
                    name,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.w700,
                    ),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 4),

                  // Nombre d'articles
                  Text(
                    '$totalQty article${totalQty > 1 ? 's' : ''}',
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 8),

                  // Aperçu des articles
                  _ItemsPreview(items: cartState.items),
                ],
              ),
            ),
            const SizedBox(width: 12),

            // ── Total + bouton flèche ─────────────────────────────────────
            Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${total.toStringAsFixed(2)} $devise',
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.w800,
                    color: cs.primary,
                  ),
                ),
                const SizedBox(height: 10),
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: cs.primary,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    Icons.arrow_forward_ios_rounded,
                    color: cs.onPrimary,
                    size: 15,
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

// ── Logo du store ──────────────────────────────────────────────────────────────

class _StoreLogo extends StatelessWidget {
  final String? logoUrl;
  final double size;

  const _StoreLogo({this.logoUrl, required this.size});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return ClipRRect(
      borderRadius: BorderRadius.circular(12),
      child: SizedBox(
        width: size,
        height: size,
        child: (logoUrl != null && logoUrl!.isNotEmpty)
            ? CachedNetworkImage(
                imageUrl: logoUrl!,
                fit: BoxFit.cover,
                placeholder: (_, __) => Container(
                  color: cs.primary.withValues(alpha: 0.1),
                ),
                errorWidget: (_, __, ___) => _fallback(cs),
              )
            : _fallback(cs),
      ),
    );
  }

  Widget _fallback(ColorScheme cs) {
    return Container(
      color: cs.primary.withValues(alpha: 0.1),
      child: Icon(Icons.storefront_rounded,
          color: cs.primary.withValues(alpha: 0.5), size: 28),
    );
  }
}

// ── Aperçu des articles (noms concaténés) ─────────────────────────────────────

class _ItemsPreview extends StatelessWidget {
  final List<CartItem> items;

  const _ItemsPreview({required this.items});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final preview = items.take(3).map((i) => i.productName).join(' · ');
    final extra = items.length > 3 ? ' +${items.length - 3}' : '';

    return Text(
      '$preview$extra',
      style: theme.textTheme.bodySmall?.copyWith(
        color: cs.onSurfaceVariant,
        fontSize: 11,
      ),
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
    );
  }
}
