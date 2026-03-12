import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../domain/providers/cart_provider.dart';

/// Section coupon : champ de saisie + bouton "Appliquer".
/// Affiche le résultat si un coupon est déjà appliqué.
class CouponSection extends ConsumerStatefulWidget {
  final String slug;

  const CouponSection({super.key, required this.slug});

  @override
  ConsumerState<CouponSection> createState() => _CouponSectionState();
}

class _CouponSectionState extends ConsumerState<CouponSection> {
  final _controller = TextEditingController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _apply() {
    final code = _controller.text.trim();
    if (code.isEmpty) return;
    ref.read(cartProvider(widget.slug).notifier).applyCoupon(code);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final cartState = ref.watch(cartProvider(widget.slug));

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            'Code promo',
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),

          // ── Coupon déjà appliqué ─────────────────────────────────────────
          if (cartState.hasCoupon)
            _CouponApplied(
              state: cartState,
              onRemove: () {
                ref.read(cartProvider(widget.slug).notifier).removeCoupon();
                _controller.clear();
              },
              theme: theme,
              cs: cs,
            )
          else ...[
            // ── Champ + bouton ───────────────────────────────────────────
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    textCapitalization: TextCapitalization.characters,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                      letterSpacing: 1.2,
                    ),
                    decoration: InputDecoration(
                      hintText: 'Ex : PROMO20',
                      hintStyle: theme.textTheme.bodyMedium?.copyWith(
                        color: cs.onSurfaceVariant,
                        letterSpacing: 0,
                        fontWeight: FontWeight.normal,
                      ),
                      filled: true,
                      fillColor: cs.surfaceContainerHighest,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      suffixIcon: cartState.couponError != null
                          ? Icon(Icons.error_outline_rounded,
                              color: cs.error, size: 20)
                          : null,
                    ),
                    onSubmitted: (_) => _apply(),
                  ),
                ),
                const SizedBox(width: 10),
                ElevatedButton(
                    onPressed: cartState.isApplyingCoupon ? null : _apply,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: cs.primary,
                      foregroundColor: cs.onPrimary,
                      // minimumSize contrôle la hauteur sans imposer de largeur infinie
                      minimumSize: const Size(0, 48),
                      tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                      elevation: 0,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                    ),
                    child: cartState.isApplyingCoupon
                        ? const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text(
                            'Appliquer',
                            style: TextStyle(fontWeight: FontWeight.w700),
                          ),
                  ),
              ],
            ),

            // ── Message d'erreur ─────────────────────────────────────────
            if (cartState.couponError != null)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Row(
                  children: [
                    Icon(Icons.info_outline_rounded,
                        size: 14, color: cs.error),
                    const SizedBox(width: 4),
                    Expanded(
                      child: Text(
                        cartState.couponError!,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: cs.error,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Coupon appliqué avec succès
// ─────────────────────────────────────────────────────────────────────────────

class _CouponApplied extends StatelessWidget {
  final CartState state;
  final VoidCallback onRemove;
  final ThemeData theme;
  final ColorScheme cs;

  const _CouponApplied({
    required this.state,
    required this.onRemove,
    required this.theme,
    required this.cs,
  });

  @override
  Widget build(BuildContext context) {
    final result = state.couponResult!;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: cs.primaryContainer,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: cs.primary.withValues(alpha: 0.3),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Icon(Icons.local_offer_rounded, color: cs.primary, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '"${result.couponCode}" appliqué',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: cs.onPrimaryContainer,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  'Économie : ${result.currencySymbol}${result.discountAmount.toStringAsFixed(2)}',
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: cs.onPrimaryContainer.withValues(alpha: 0.8),
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onRemove,
            icon: Icon(Icons.close_rounded,
                color: cs.onPrimaryContainer, size: 18),
            padding: EdgeInsets.zero,
            constraints:
                const BoxConstraints(minWidth: 28, minHeight: 28),
          ),
        ],
      ),
    );
  }
}
