import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shimmer/shimmer.dart';
import '../../data/models/order_model.dart';
import '../../domain/providers/orders_provider.dart';

class OrderDetailScreen extends ConsumerWidget {
  final String storeName;
  final int orderId;

  const OrderDetailScreen({
    super.key,
    required this.storeName,
    required this.orderId,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final state = ref.watch(
      orderDetailProvider((store: storeName, id: orderId)),
    );
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Scaffold(
      backgroundColor: cs.surfaceContainerLowest,
      body: state.isLoading
          ? _buildShimmer(context, theme, cs)
          : state.hasError
              ? _buildError(context, theme, cs, ref, state.error!)
              : state.order != null
                  ? _buildContent(context, theme, cs, state.order!)
                  : const SizedBox.shrink(),
    );
  }

  // ── Shimmer loading ──────────────────────────────────────────────────────

  Widget _buildShimmer(
      BuildContext context, ThemeData theme, ColorScheme cs) {
    return Shimmer.fromColors(
      baseColor: cs.surfaceContainerHighest,
      highlightColor: cs.surface,
      child: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 200,
            backgroundColor: cs.surface,
            leading: IconButton(
              icon: const Icon(Icons.arrow_back_ios_new_rounded),
              onPressed: () =>
                  context.canPop() ? context.pop() : context.go('/orders'),
            ),
            flexibleSpace: FlexibleSpaceBar(
              background: Container(color: Colors.white),
            ),
          ),
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  _shimmerBox(height: 120, radius: 16),
                  const SizedBox(height: 12),
                  _shimmerBox(height: 200, radius: 16),
                  const SizedBox(height: 12),
                  _shimmerBox(height: 160, radius: 16),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _shimmerBox({required double height, required double radius}) {
    return Container(
      width: double.infinity,
      height: height,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(radius),
      ),
    );
  }

  // ── Error state ──────────────────────────────────────────────────────────

  Widget _buildError(
    BuildContext context,
    ThemeData theme,
    ColorScheme cs,
    WidgetRef ref,
    String error,
  ) {
    return CustomScrollView(
      slivers: [
        SliverAppBar(
          pinned: true,
          backgroundColor: cs.surface,
          leading: IconButton(
            icon: Icon(Icons.arrow_back_ios_new_rounded,
                color: cs.onSurface, size: 20),
            onPressed: () =>
                context.canPop() ? context.pop() : context.go('/orders'),
          ),
          title: Text('Détail commande',
              style: TextStyle(
                  color: cs.onSurface, fontWeight: FontWeight.w700)),
        ),
        SliverFillRemaining(
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 72,
                    height: 72,
                    decoration: BoxDecoration(
                      color: cs.errorContainer,
                      shape: BoxShape.circle,
                    ),
                    child: Icon(Icons.error_outline_rounded,
                        size: 36, color: cs.onErrorContainer),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    'Impossible de charger\ncette commande',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    error,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodySmall
                        ?.copyWith(color: cs.onSurfaceVariant),
                  ),
                  const SizedBox(height: 24),
                  FilledButton.icon(
                    onPressed: () => ref
                        .read(orderDetailProvider(
                                (store: storeName, id: orderId))
                            .notifier)
                        .loadDetail(),
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: const Text('Réessayer'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  // ── Main content ─────────────────────────────────────────────────────────

  Widget _buildContent(
    BuildContext context,
    ThemeData theme,
    ColorScheme cs,
    OrderDetailModel order,
  ) {
    return CustomScrollView(
      slivers: [
        // ── AppBar with store header ───────────────────────────────────
        _buildSliverAppBar(context, theme, cs, order),

        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // ── Status + progress timeline ─────────────────────
                _buildStatusCard(theme, cs, order),
                const SizedBox(height: 16),

                // ── Products ───────────────────────────────────────
                _buildProductsCard(theme, cs, order),
                const SizedBox(height: 16),

                // ── Price summary ──────────────────────────────────
                _buildPriceSummary(theme, cs, order),
                const SizedBox(height: 16),

                // ── Delivery info ──────────────────────────────────
                if (_hasDeliveryInfo(order))
                  _buildDeliveryCard(theme, cs, order),

                if (_hasDeliveryInfo(order)) const SizedBox(height: 16),

                // ── Payment info ───────────────────────────────────
                _buildPaymentCard(theme, cs, order),
                const SizedBox(height: 16),

                // ── Status history timeline ────────────────────────
                if (order.statusHistory.isNotEmpty)
                  _buildHistoryCard(theme, cs, order),
              ],
            ),
          ),
        ),
      ],
    );
  }

  bool _hasDeliveryInfo(OrderDetailModel order) =>
      order.customerName != null ||
      order.customerAddress != null ||
      order.customerPhone != null;

  // ── Sliver AppBar ─────────────────────────────────────────────────────────

  SliverAppBar _buildSliverAppBar(
    BuildContext context,
    ThemeData theme,
    ColorScheme cs,
    OrderDetailModel order,
  ) {
    return SliverAppBar(
      expandedHeight: 180,
      pinned: true,
      backgroundColor: cs.primary,
      surfaceTintColor: Colors.transparent,
      leading: IconButton(
        icon: const Icon(Icons.arrow_back_ios_new_rounded,
            color: Colors.white, size: 20),
        onPressed: () =>
            context.canPop() ? context.pop() : context.go('/orders'),
      ),
      flexibleSpace: FlexibleSpaceBar(
        collapseMode: CollapseMode.pin,
        background: Container(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                cs.primary,
                Color.lerp(cs.primary, cs.secondary, 0.35)!,
              ],
            ),
          ),
          child: SafeArea(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const SizedBox(height: 32),
                // Store logo
                Container(
                  width: 60,
                  height: 60,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                        color: Colors.white.withValues(alpha: 0.3), width: 1),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(15),
                    child: order.storeLogo != null && order.storeLogo!.isNotEmpty
                        ? CachedNetworkImage(
                            imageUrl: order.storeLogo!,
                            fit: BoxFit.cover,
                            errorWidget: (_, __, ___) =>
                                _storeInitials(order),
                          )
                        : _storeInitials(order),
                  ),
                ),
                const SizedBox(height: 10),
                Text(
                  order.storeDisplayName ?? order.storeName,
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                    fontSize: 17,
                  ),
                ),
                const SizedBox(height: 4),
                if (order.reference != null)
                  Text(
                    '#${order.reference}',
                    style: TextStyle(
                      color: Colors.white.withValues(alpha: 0.8),
                      fontSize: 12,
                    ),
                  ),
                const SizedBox(height: 16),
              ],
            ),
          ),
        ),
      ),
      title: Text(
        order.storeDisplayName ?? order.storeName,
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w700,
          fontSize: 17,
        ),
      ),
    );
  }

  Widget _storeInitials(OrderDetailModel order) {
    final name = order.storeDisplayName ?? order.storeName;
    return Center(
      child: Text(
        name.isNotEmpty ? name[0].toUpperCase() : '?',
        style: const TextStyle(
          color: Colors.white,
          fontWeight: FontWeight.w800,
          fontSize: 22,
        ),
      ),
    );
  }

  // ── Status card ──────────────────────────────────────────────────────────

  Widget _buildStatusCard(
      ThemeData theme, ColorScheme cs, OrderDetailModel order) {
    final statusColors = _statusColors(order.status, cs);

    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: statusColors.$1,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(_statusIcon(order.status),
                    size: 20, color: statusColors.$2),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Statut de la commande',
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: cs.onSurfaceVariant,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      order.status.label,
                      style: theme.textTheme.titleSmall?.copyWith(
                        color: statusColors.$2,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
              if (order.createdAt != null)
                Text(
                  _formatDateTime(order.createdAt!),
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: cs.onSurfaceVariant,
                  ),
                ),
            ],
          ),
          // Progress timeline for active orders
          if (order.status.isActive) ...[
            const SizedBox(height: 16),
            _buildProgressTimeline(theme, cs, order.status),
          ],
        ],
      ),
    );
  }

  Widget _buildProgressTimeline(
      ThemeData theme, ColorScheme cs, OrderStatus status) {
    const steps = [
      (OrderStatus.confirmed, Icons.check_rounded, 'Confirmée'),
      (OrderStatus.preparing, Icons.restaurant_rounded, 'Préparation'),
      (OrderStatus.delivering, Icons.delivery_dining_rounded, 'Livraison'),
      (OrderStatus.delivered, Icons.home_rounded, 'Livrée'),
    ];

    return Row(
      children: List.generate(steps.length * 2 - 1, (i) {
        if (i.isOdd) {
          final stepIndex = (i ~/ 2) + 1;
          final isCompleted = steps[stepIndex].$1.progressIndex < status.progressIndex ||
              (steps[stepIndex].$1.progressIndex <= status.progressIndex);
          return Expanded(
            child: Container(
              height: 2,
              margin: const EdgeInsets.symmetric(horizontal: 2),
              decoration: BoxDecoration(
                color: isCompleted ? cs.primary : cs.outlineVariant,
                borderRadius: BorderRadius.circular(1),
              ),
            ),
          );
        }
        final stepIndex = i ~/ 2;
        final (stepStatus, icon, label) = steps[stepIndex];
        final stepProgress = stepStatus.progressIndex;
        final isCompleted = stepProgress <= status.progressIndex;
        final isCurrent = stepProgress == status.progressIndex;

        return Column(
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 300),
              width: isCurrent ? 36 : 30,
              height: isCurrent ? 36 : 30,
              decoration: BoxDecoration(
                color: isCompleted
                    ? cs.primary
                    : cs.surfaceContainerHighest,
                shape: BoxShape.circle,
                border: isCurrent
                    ? Border.all(color: cs.primary, width: 2.5)
                    : null,
                boxShadow: isCurrent
                    ? [
                        BoxShadow(
                          color: cs.primary.withValues(alpha: 0.3),
                          blurRadius: 8,
                          spreadRadius: 2,
                        )
                      ]
                    : null,
              ),
              child: Icon(
                icon,
                size: isCurrent ? 18 : 14,
                color: isCompleted
                    ? cs.onPrimary
                    : cs.onSurfaceVariant.withValues(alpha: 0.4),
              ),
            ),
            const SizedBox(height: 4),
            Text(
              label,
              style: theme.textTheme.labelSmall?.copyWith(
                color: isCompleted ? cs.primary : cs.onSurfaceVariant,
                fontWeight: isCurrent ? FontWeight.w700 : FontWeight.w400,
                fontSize: 9,
              ),
            ),
          ],
        );
      }),
    );
  }

  // ── Products card ─────────────────────────────────────────────────────────

  Widget _buildProductsCard(
      ThemeData theme, ColorScheme cs, OrderDetailModel order) {
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionHeader(
            theme,
            cs,
            icon: Icons.shopping_bag_outlined,
            title: 'Articles commandés',
            trailing: '${order.products.length} article${order.products.length > 1 ? 's' : ''}',
          ),
          const SizedBox(height: 12),
          ...order.products.asMap().entries.map((entry) {
            final i = entry.key;
            final product = entry.value;
            return Column(
              children: [
                if (i > 0)
                  Divider(
                      height: 16,
                      color: cs.outlineVariant.withValues(alpha: 0.3)),
                _ProductLine(product: product),
              ],
            );
          }),
        ],
      ),
    );
  }

  // ── Price summary ─────────────────────────────────────────────────────────

  Widget _buildPriceSummary(
      ThemeData theme, ColorScheme cs, OrderDetailModel order) {
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionHeader(
            theme,
            cs,
            icon: Icons.receipt_long_outlined,
            title: 'Récapitulatif',
          ),
          const SizedBox(height: 12),
          _priceRow(theme, cs, 'Sous-total', order.subtotal),
          if (order.deliveryFee > 0) ...[
            const SizedBox(height: 8),
            _priceRow(theme, cs, 'Frais de livraison', order.deliveryFee,
                icon: Icons.delivery_dining_rounded),
          ],
          if (order.discount > 0) ...[
            const SizedBox(height: 8),
            _priceRow(theme, cs, 'Réduction', -order.discount,
                color: const Color(0xFF2E7D32),
                icon: Icons.local_offer_outlined),
          ],
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 12),
            child: Divider(
                color: cs.outlineVariant.withValues(alpha: 0.5),
                height: 1),
          ),
          Row(
            children: [
              Text(
                'Total',
                style: theme.textTheme.titleSmall?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: cs.onSurface,
                ),
              ),
              const Spacer(),
              Text(
                '${order.total.toStringAsFixed(2)} MAD',
                style: theme.textTheme.titleMedium?.copyWith(
                  fontWeight: FontWeight.w800,
                  color: cs.primary,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _priceRow(
    ThemeData theme,
    ColorScheme cs,
    String label,
    double amount, {
    IconData? icon,
    Color? color,
  }) {
    final displayColor = color ?? cs.onSurfaceVariant;
    final amountStr = amount < 0
        ? '- ${(-amount).toStringAsFixed(2)} MAD'
        : '${amount.toStringAsFixed(2)} MAD';

    return Row(
      children: [
        if (icon != null) ...[
          Icon(icon, size: 14, color: cs.onSurfaceVariant),
          const SizedBox(width: 6),
        ],
        Text(
          label,
          style: theme.textTheme.bodySmall?.copyWith(
            color: cs.onSurfaceVariant,
          ),
        ),
        const Spacer(),
        Text(
          amountStr,
          style: theme.textTheme.bodySmall?.copyWith(
            fontWeight: FontWeight.w600,
            color: displayColor,
          ),
        ),
      ],
    );
  }

  // ── Delivery card ─────────────────────────────────────────────────────────

  Widget _buildDeliveryCard(
      ThemeData theme, ColorScheme cs, OrderDetailModel order) {
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionHeader(
            theme,
            cs,
            icon: Icons.local_shipping_outlined,
            title: 'Informations de livraison',
          ),
          const SizedBox(height: 12),
          if (order.customerName != null)
            _infoRow(theme, cs,
                icon: Icons.person_outline_rounded,
                label: 'Client',
                value: order.customerName!),
          if (order.customerPhone != null) ...[
            const SizedBox(height: 10),
            _infoRow(theme, cs,
                icon: Icons.phone_outlined,
                label: 'Téléphone',
                value: order.customerPhone!),
          ],
          if (order.customerAddress != null) ...[
            const SizedBox(height: 10),
            _infoRow(theme, cs,
                icon: Icons.location_on_outlined,
                label: 'Adresse',
                value: order.customerAddress!),
          ],
        ],
      ),
    );
  }

  Widget _infoRow(
    ThemeData theme,
    ColorScheme cs, {
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          width: 32,
          height: 32,
          decoration: BoxDecoration(
            color: cs.primary.withValues(alpha: 0.08),
            borderRadius: BorderRadius.circular(8),
          ),
          child: Icon(icon, size: 16, color: cs.primary),
        ),
        const SizedBox(width: 10),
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
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  // ── Payment card ──────────────────────────────────────────────────────────

  Widget _buildPaymentCard(
      ThemeData theme, ColorScheme cs, OrderDetailModel order) {
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionHeader(
            theme,
            cs,
            icon: Icons.payment_rounded,
            title: 'Paiement',
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: cs.secondaryContainer,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  _paymentIcon(order.paymentMethod),
                  size: 20,
                  color: cs.onSecondaryContainer,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _paymentLabel(order.paymentMethod),
                      style: theme.textTheme.bodyMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    if (order.transactionId != null)
                      Text(
                        'Réf: ${order.transactionId}',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFE8F5E9),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: const Text(
                  'Payé',
                  style: TextStyle(
                    color: Color(0xFF2E7D32),
                    fontWeight: FontWeight.w700,
                    fontSize: 11,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  // ── Status history timeline ───────────────────────────────────────────────

  Widget _buildHistoryCard(
      ThemeData theme, ColorScheme cs, OrderDetailModel order) {
    return _card(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _sectionHeader(
            theme,
            cs,
            icon: Icons.timeline_rounded,
            title: 'Historique',
          ),
          const SizedBox(height: 16),
          ...order.statusHistory.asMap().entries.map((entry) {
            final i = entry.key;
            final hist = entry.value;
            final isLast = i == order.statusHistory.length - 1;
            return _HistoryEntry(
              history: hist,
              isLast: isLast,
              isFirst: i == 0,
            );
          }),
        ],
      ),
    );
  }

  // ── Section header ────────────────────────────────────────────────────────

  Widget _sectionHeader(
    ThemeData theme,
    ColorScheme cs, {
    required IconData icon,
    required String title,
    String? trailing,
  }) {
    return Row(
      children: [
        Icon(icon, size: 18, color: cs.primary),
        const SizedBox(width: 8),
        Text(
          title,
          style: theme.textTheme.titleSmall?.copyWith(
            fontWeight: FontWeight.w700,
            color: cs.onSurface,
          ),
        ),
        if (trailing != null) ...[
          const Spacer(),
          Text(
            trailing,
            style: theme.textTheme.labelSmall?.copyWith(
              color: cs.onSurfaceVariant,
            ),
          ),
        ],
      ],
    );
  }

  // ── Card wrapper ──────────────────────────────────────────────────────────

  Widget _card({required Widget child}) {
    return Builder(builder: (context) {
      final cs = Theme.of(context).colorScheme;
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: cs.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: cs.outlineVariant.withValues(alpha: 0.3),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: child,
      );
    });
  }

  // ── Helpers ───────────────────────────────────────────────────────────────

  (Color, Color) _statusColors(OrderStatus status, ColorScheme cs) {
    return switch (status) {
      OrderStatus.pending => (
          const Color(0xFFFFF8E1),
          const Color(0xFFF57F17)
        ),
      OrderStatus.confirmed => (
          const Color(0xFFE3F2FD),
          const Color(0xFF1565C0)
        ),
      OrderStatus.preparing => (
          const Color(0xFFF3E5F5),
          const Color(0xFF6A1B9A)
        ),
      OrderStatus.ready => (
          const Color(0xFFE8F5E9),
          const Color(0xFF2E7D32)
        ),
      OrderStatus.delivering => (cs.primaryContainer, cs.primary),
      OrderStatus.delivered => (
          const Color(0xFFE8F5E9),
          const Color(0xFF2E7D32)
        ),
      OrderStatus.cancelled => (
          const Color(0xFFFFEBEE),
          const Color(0xFFC62828)
        ),
      OrderStatus.refunded => (
          const Color(0xFFFFF3E0),
          const Color(0xFFE65100)
        ),
      OrderStatus.unknown => (
          cs.surfaceContainerHighest,
          cs.onSurfaceVariant
        ),
    };
  }

  IconData _statusIcon(OrderStatus status) => switch (status) {
        OrderStatus.pending => Icons.hourglass_top_rounded,
        OrderStatus.confirmed => Icons.check_circle_outline_rounded,
        OrderStatus.preparing => Icons.restaurant_rounded,
        OrderStatus.ready => Icons.done_all_rounded,
        OrderStatus.delivering => Icons.delivery_dining_rounded,
        OrderStatus.delivered => Icons.verified_rounded,
        OrderStatus.cancelled => Icons.cancel_rounded,
        OrderStatus.refunded => Icons.replay_rounded,
        OrderStatus.unknown => Icons.help_outline_rounded,
      };

  IconData _paymentIcon(String? method) {
    final m = method?.toLowerCase() ?? '';
    if (m.contains('stripe') || m.contains('card') || m.contains('visa')) {
      return Icons.credit_card_rounded;
    }
    if (m.contains('paypal')) return Icons.account_balance_wallet_rounded;
    if (m.contains('cmi') || m.contains('bank')) {
      return Icons.account_balance_rounded;
    }
    if (m.contains('cash') || m.contains('delivery')) {
      return Icons.payments_outlined;
    }
    return Icons.payment_rounded;
  }

  String _paymentLabel(String? method) {
    if (method == null) return 'Paiement';
    final m = method.toLowerCase();
    if (m == 'cod' || m.contains('cash') || m.contains('delivery')) {
      return 'Paiement à la livraison';
    }
    if (m == 'stripe') return 'Carte bancaire (Stripe)';
    if (m == 'paypal') return 'PayPal';
    if (m == 'cmi') return 'CMI (Carte Marocaine)';
    return method;
  }

  String _formatDateTime(DateTime dt) {
    const months = [
      'jan', 'fév', 'mar', 'avr', 'mai', 'juin',
      'juil', 'août', 'sep', 'oct', 'nov', 'déc'
    ];
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    return '${dt.day} ${months[dt.month - 1]}. ${dt.year} · $h:$m';
  }
}

// ── Product line widget ───────────────────────────────────────────────────────

class _ProductLine extends StatelessWidget {
  final OrderProductModel product;
  const _ProductLine({required this.product});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Thumbnail
        Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            color: cs.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
                color: cs.outlineVariant.withValues(alpha: 0.3)),
          ),
          child: product.imageUrl != null && product.imageUrl!.isNotEmpty
              ? ClipRRect(
                  borderRadius: BorderRadius.circular(9),
                  child: CachedNetworkImage(
                    imageUrl: product.imageUrl!,
                    fit: BoxFit.cover,
                    errorWidget: (_, __, ___) => Icon(
                        Icons.fastfood_rounded,
                        size: 24,
                        color: cs.onSurfaceVariant),
                  ),
                )
              : Icon(Icons.fastfood_rounded,
                  size: 24, color: cs.onSurfaceVariant),
        ),
        const SizedBox(width: 12),
        // Name + options
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                product.name,
                style: theme.textTheme.bodyMedium?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
              if (product.options != null && product.options!.isNotEmpty) ...[
                const SizedBox(height: 2),
                Text(
                  product.options!,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: cs.onSurfaceVariant,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ],
              const SizedBox(height: 4),
              Text(
                '${product.unitPrice.toStringAsFixed(2)} MAD × ${product.quantity}',
                style: theme.textTheme.labelSmall?.copyWith(
                  color: cs.onSurfaceVariant,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
        // Line total
        Text(
          '${product.lineTotal.toStringAsFixed(2)} MAD',
          style: theme.textTheme.bodySmall?.copyWith(
            fontWeight: FontWeight.w700,
            color: cs.primary,
          ),
        ),
      ],
    );
  }
}

// ── History entry widget ──────────────────────────────────────────────────────

class _HistoryEntry extends StatelessWidget {
  final OrderStatusHistoryModel history;
  final bool isFirst;
  final bool isLast;

  const _HistoryEntry({
    required this.history,
    required this.isFirst,
    required this.isLast,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Dot + vertical line
          SizedBox(
            width: 24,
            child: Column(
              children: [
                Container(
                  width: 12,
                  height: 12,
                  margin: const EdgeInsets.only(top: 3),
                  decoration: BoxDecoration(
                    color: isFirst ? cs.primary : cs.outlineVariant,
                    shape: BoxShape.circle,
                    border: isFirst
                        ? Border.all(color: cs.primary, width: 2)
                        : null,
                  ),
                ),
                if (!isLast)
                  Expanded(
                    child: Container(
                      width: 2,
                      margin: const EdgeInsets.symmetric(vertical: 4),
                      decoration: BoxDecoration(
                        color: cs.outlineVariant.withValues(alpha: 0.4),
                        borderRadius: BorderRadius.circular(1),
                      ),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          // Content
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 0 : 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    history.status.label,
                    style: theme.textTheme.bodySmall?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: isFirst ? cs.primary : cs.onSurface,
                    ),
                  ),
                  if (history.timestamp != null) ...[
                    const SizedBox(height: 2),
                    Text(
                      _formatTs(history.timestamp!),
                      style: theme.textTheme.labelSmall?.copyWith(
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                  ],
                  if (history.note != null && history.note!.isNotEmpty) ...[
                    const SizedBox(height: 3),
                    Text(
                      history.note!,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: cs.onSurfaceVariant,
                        fontStyle: FontStyle.italic,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _formatTs(DateTime dt) {
    const months = [
      'jan', 'fév', 'mar', 'avr', 'mai', 'juin',
      'juil', 'août', 'sep', 'oct', 'nov', 'déc'
    ];
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    return '${dt.day} ${months[dt.month - 1]}. ${dt.year} à $h:$m';
  }
}
