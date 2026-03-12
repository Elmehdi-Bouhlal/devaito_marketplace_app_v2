import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import '../../domain/providers/cart_provider.dart';
import '../widgets/cart_item_tile.dart';
import '../widgets/coupon_section.dart';

class CartScreen extends ConsumerWidget {
  final String slug;

  const CartScreen({super.key, required this.slug});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final theme = Theme.of(context);
    final state = ref.watch(cartProvider(slug));

    return Scaffold(
      backgroundColor: theme.colorScheme.surface,
      appBar: AppBar(
        backgroundColor: theme.colorScheme.surface,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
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
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              'Mon panier',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            if (state.totalQuantity > 0)
              Text(
                '${state.totalQuantity} article${state.totalQuantity > 1 ? 's' : ''}',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
          ],
        ),
        actions: [
          if (state.itemCount > 0)
            TextButton(
              onPressed: () =>
                  ref.read(cartProvider(slug).notifier).clearCart(),
              child: Text(
                'Vider',
                style: TextStyle(
                  color: theme.colorScheme.error,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
        ],
      ),
      body: state.isEmpty
          ? _EmptyCart(theme: theme)
          : Column(
              children: [
                // ── Liste des articles ──────────────────────────────────
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.only(top: 8, bottom: 16),
                    itemCount: state.items.length,
                    itemBuilder: (_, i) {
                      final item = state.items[i];
                      return CartItemTile(
                        item: item,
                        onQtyChanged: (newQty) => ref
                            .read(cartProvider(slug).notifier)
                            .updateQty(item.itemKey, newQty),
                        onRemove: () => ref
                            .read(cartProvider(slug).notifier)
                            .removeItem(item.itemKey),
                      );
                    },
                  ),
                ),

                // ── Panel récap + coupon + bouton Commander ─────────────
                _CartSummary(slug: slug, state: state, theme: theme),
              ],
            ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Panel récapitulatif fixe en bas
// ─────────────────────────────────────────────────────────────────────────────

class _CartSummary extends StatelessWidget {
  final String slug;
  final CartState state;
  final ThemeData theme;

  const _CartSummary({
    required this.slug,
    required this.state,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    final cs = theme.colorScheme;

    return Container(
      decoration: BoxDecoration(
        color: cs.surfaceContainerLow,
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
          // ── Poignée ───────────────────────────────────────────────────
          Container(
            margin: const EdgeInsets.only(top: 10),
            width: 36,
            height: 4,
            decoration: BoxDecoration(
              color: cs.outlineVariant,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 14),

          // ── Section coupon ────────────────────────────────────────────
          CouponSection(slug: slug),
          const SizedBox(height: 14),

          Divider(
            height: 1,
            color: cs.outlineVariant,
            indent: 16,
            endIndent: 16,
          ),
          const SizedBox(height: 12),

          // ── Totaux ────────────────────────────────────────────────────
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _SummaryRow(
                  label: 'Sous-total',
                  value:
                      '${state.devise} ${state.subtotal.toStringAsFixed(2)}',
                  theme: theme,
                ),
                if (state.hasCoupon) ...[
                  const SizedBox(height: 6),
                  _SummaryRow(
                    label: 'Remise (${state.couponResult!.couponCode})',
                    value:
                        '− ${state.couponResult!.currencySymbol}${state.discount.toStringAsFixed(2)}',
                    valueColor: cs.primary,
                    theme: theme,
                  ),
                ],
                const SizedBox(height: 10),
                Divider(height: 1, color: cs.outlineVariant),
                const SizedBox(height: 10),
                _SummaryRow(
                  label: 'Total',
                  value:
                      '${state.devise} ${state.total.toStringAsFixed(2)}',
                  isBold: true,
                  theme: theme,
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),

          // ── Bouton Commander ──────────────────────────────────────────
          Padding(
            padding: EdgeInsets.fromLTRB(
              16,
              0,
              16,
              MediaQuery.of(context).padding.bottom + 12,
            ),
            child: SizedBox(
              width: double.infinity,
              height: 52,
              child: ElevatedButton(
                onPressed: () => context.push('/checkout/$slug'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: cs.primary,
                  foregroundColor: cs.onPrimary,
                  elevation: 0,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.payment_rounded, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      'Commander  •  ${state.devise} ${state.total.toStringAsFixed(2)}',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: cs.onPrimary,
                      ),
                    ),
                  ],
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
// Ligne récapitulative (label + valeur)
// ─────────────────────────────────────────────────────────────────────────────

class _SummaryRow extends StatelessWidget {
  final String label;
  final String value;
  final bool isBold;
  final Color? valueColor;
  final ThemeData theme;

  const _SummaryRow({
    required this.label,
    required this.value,
    this.isBold = false,
    this.valueColor,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    final cs = theme.colorScheme;
    final style = isBold
        ? theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w700)
        : theme.textTheme.bodyMedium;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: style?.copyWith(color: cs.onSurface)),
        Text(
          value,
          style: style?.copyWith(
            color: valueColor ?? (isBold ? cs.primary : cs.onSurface),
            fontWeight: isBold ? FontWeight.w800 : FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// État vide
// ─────────────────────────────────────────────────────────────────────────────

class _EmptyCart extends StatelessWidget {
  final ThemeData theme;

  const _EmptyCart({required this.theme});

  @override
  Widget build(BuildContext context) {
    final cs = theme.colorScheme;

    return Center(
      child: Padding(
        padding: const EdgeInsets.all(40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 90,
              height: 90,
              decoration: BoxDecoration(
                color: cs.primaryContainer,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.shopping_cart_outlined,
                size: 44,
                color: cs.primary,
              ),
            ),
            const SizedBox(height: 24),
            Text(
              'Votre panier est vide',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Ajoutez des produits depuis le menu du restaurant',
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: cs.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 28),
            OutlinedButton.icon(
              onPressed: () {
                if (context.canPop()) {
                  context.pop();
                } else {
                  context.go('/home');
                }
              },
              icon: const Icon(Icons.arrow_back_rounded, size: 18),
              label: const Text('Retour au menu'),
              style: OutlinedButton.styleFrom(
                minimumSize: const Size(180, 46),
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
