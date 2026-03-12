import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shimmer/shimmer.dart';
import '../../data/models/order_model.dart';
import '../../domain/providers/orders_provider.dart';

class OrdersScreen extends ConsumerStatefulWidget {
  const OrdersScreen({super.key});

  @override
  ConsumerState<OrdersScreen> createState() => _OrdersScreenState();
}

class _OrdersScreenState extends ConsumerState<OrdersScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  static const _tabs = [
    _TabFilter(label: 'Toutes', statuses: null),
    _TabFilter(label: 'En cours', statuses: [
      OrderStatus.pending,
      OrderStatus.confirmed,
      OrderStatus.preparing,
      OrderStatus.ready,
      OrderStatus.delivering,
    ]),
    _TabFilter(label: 'Livrées', statuses: [OrderStatus.delivered]),
    _TabFilter(label: 'Annulées', statuses: [
      OrderStatus.cancelled,
      OrderStatus.refunded,
    ]),
  ];

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: _tabs.length, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  List<OrderSummaryModel> _filtered(
      List<OrderSummaryModel> orders, _TabFilter filter) {
    if (filter.statuses == null) return orders;
    return orders
        .where((o) => filter.statuses!.contains(o.status))
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final state = ref.watch(ordersProvider);

    return Scaffold(
      backgroundColor: cs.surfaceContainerLowest,
      // ── AppBar fixe avec titre + tabs ──────────────────────────────────────
      appBar: AppBar(
        backgroundColor: cs.surface,
        surfaceTintColor: cs.surfaceTint,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios_new_rounded,
              color: cs.onSurface, size: 20),
          onPressed: () =>
              context.canPop() ? context.pop() : context.go('/home'),
        ),
        title: Text(
          'Mes commandes',
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.w700,
            color: cs.onSurface,
            fontSize: 20,
          ),
        ),
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabAlignment: TabAlignment.start,
          indicatorColor: cs.primary,
          indicatorWeight: 3,
          labelColor: cs.primary,
          unselectedLabelColor: cs.onSurfaceVariant,
          labelStyle: theme.textTheme.labelLarge?.copyWith(
            fontWeight: FontWeight.w600,
          ),
          unselectedLabelStyle: theme.textTheme.labelLarge,
          dividerColor: cs.outlineVariant.withValues(alpha: 0.5),
          tabs: _tabs
              .map((t) => Tab(
                    child: _buildTabLabel(
                      t,
                      state.orders,
                      theme,
                      cs,
                    ),
                  ))
              .toList(),
        ),
      ),
      // ── Body ─────────────────────────────────────────────────────────────
      body: state.isLoading && !state.hasLoaded
          ? _buildShimmer(theme, cs)
          : state.hasError && state.orders.isEmpty
              ? _buildError(theme, cs, state.error!)
              : TabBarView(
                  controller: _tabController,
                  children: _tabs.map((filter) {
                    final filtered = _filtered(state.orders, filter);
                    return _buildOrderList(
                      context,
                      theme,
                      cs,
                      filtered,
                      filter,
                    );
                  }).toList(),
                ),
    );
  }

  Widget _buildTabLabel(
    _TabFilter filter,
    List<OrderSummaryModel> allOrders,
    ThemeData theme,
    ColorScheme cs,
  ) {
    final count = filter.statuses == null
        ? allOrders.length
        : allOrders.where((o) => filter.statuses!.contains(o.status)).length;

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(filter.label),
        if (count > 0) ...[
          const SizedBox(width: 6),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
            decoration: BoxDecoration(
              color: cs.primary.withValues(alpha: 0.15),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              count.toString(),
              style: theme.textTheme.labelSmall?.copyWith(
                color: cs.primary,
                fontWeight: FontWeight.w700,
                fontSize: 10,
              ),
            ),
          ),
        ],
      ],
    );
  }

  Widget _buildOrderList(
    BuildContext context,
    ThemeData theme,
    ColorScheme cs,
    List<OrderSummaryModel> orders,
    _TabFilter filter,
  ) {
    return RefreshIndicator(
      color: cs.primary,
      onRefresh: () => ref.read(ordersProvider.notifier).refresh(),
      child: orders.isEmpty
          ? _buildEmpty(theme, cs, filter)
          : ListView.builder(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
              itemCount: orders.length,
              itemBuilder: (context, i) => _OrderCard(
                order: orders[i],
                onTap: () => context.push(
                  '/orders/${orders[i].storeName}/${orders[i].id}',
                ),
              ),
            ),
    );
  }

  Widget _buildEmpty(ThemeData theme, ColorScheme cs, _TabFilter filter) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        physics: const AlwaysScrollableScrollPhysics(),
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 32),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Container(
                    width: 88,
                    height: 88,
                    decoration: BoxDecoration(
                      color: cs.primary.withValues(alpha: 0.08),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(
                      filter.statuses == null
                          ? Icons.receipt_long_outlined
                          : filter.statuses!.contains(OrderStatus.delivered)
                              ? Icons.check_circle_outline_rounded
                              : filter.statuses!
                                      .contains(OrderStatus.cancelled)
                                  ? Icons.cancel_outlined
                                  : Icons.local_shipping_outlined,
                      size: 40,
                      color: cs.primary.withValues(alpha: 0.5),
                    ),
                  ),
                  const SizedBox(height: 20),
                  Text(
                    filter.statuses == null
                        ? 'Aucune commande'
                        : 'Aucune commande\n${filter.label.toLowerCase()}',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: cs.onSurface,
                    ),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    filter.statuses == null
                        ? 'Vos commandes apparaîtront ici\naprès votre premier achat.'
                        : 'Vous n\'avez pas encore de commandes\ndans cette catégorie.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: cs.onSurfaceVariant,
                      height: 1.5,
                    ),
                  ),
                  if (filter.statuses == null) ...[
                    const SizedBox(height: 28),
                    FilledButton.icon(
                      onPressed: () => context.go('/home'),
                      icon: const Icon(Icons.storefront_rounded, size: 18),
                      label: const Text('Explorer les stores'),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildError(ThemeData theme, ColorScheme cs, String error) {
    return Center(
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
              child: Icon(Icons.wifi_off_rounded,
                  size: 36, color: cs.onErrorContainer),
            ),
            const SizedBox(height: 20),
            Text(
              'Une erreur est survenue',
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              error,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodySmall?.copyWith(
                color: cs.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: () => ref.read(ordersProvider.notifier).refresh(),
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Réessayer'),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildShimmer(ThemeData theme, ColorScheme cs) {
    return Shimmer.fromColors(
      baseColor: cs.surfaceContainerHighest,
      highlightColor: cs.surface,
      child: ListView.builder(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
        itemCount: 5,
        itemBuilder: (_, __) => const _OrderCardShimmer(),
      ),
    );
  }
}

// ── Tab filter model ──────────────────────────────────────────────────────────

class _TabFilter {
  final String label;
  final List<OrderStatus>? statuses;
  const _TabFilter({required this.label, required this.statuses});
}

// ── Order card ────────────────────────────────────────────────────────────────

class _OrderCard extends StatelessWidget {
  final OrderSummaryModel order;
  final VoidCallback onTap;

  const _OrderCard({required this.order, required this.onTap});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: cs.surface,
        borderRadius: BorderRadius.circular(16),
        elevation: 0,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: cs.outlineVariant.withValues(alpha: 0.4),
                width: 1,
              ),
            ),
            child: Column(
              children: [
                // ── Header: store + status ───────────────────────────
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
                  child: Row(
                    children: [
                      // Store logo
                      _StoreLogo(
                          logoUrl: order.storeLogo,
                          storeName: order.storeDisplayName ??
                              order.storeName),
                      const SizedBox(width: 12),
                      // Store name + date
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              order.storeDisplayName ?? order.storeName,
                              style: theme.textTheme.titleSmall?.copyWith(
                                fontWeight: FontWeight.w700,
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                            const SizedBox(height: 2),
                            if (order.createdAt != null)
                              Text(
                                _formatDate(order.createdAt!),
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: cs.onSurfaceVariant,
                                ),
                              ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      // Status badge
                      _StatusBadge(status: order.status),
                    ],
                  ),
                ),

                Divider(
                  height: 1,
                  color: cs.outlineVariant.withValues(alpha: 0.4),
                ),

                // ── Footer: items count + total + chevron ────────────
                Padding(
                  padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
                  child: Row(
                    children: [
                      // Reference
                      if (order.reference != null) ...[
                        Icon(Icons.tag_rounded,
                            size: 14,
                            color: cs.onSurfaceVariant),
                        const SizedBox(width: 4),
                        Text(
                          order.reference!,
                          style: theme.textTheme.labelSmall?.copyWith(
                            color: cs.onSurfaceVariant,
                            fontWeight: FontWeight.w500,
                          ),
                        ),
                        const SizedBox(width: 12),
                      ],
                      // Items count
                      Icon(Icons.shopping_bag_outlined,
                          size: 14, color: cs.onSurfaceVariant),
                      const SizedBox(width: 4),
                      Text(
                        '${order.itemsCount} article${order.itemsCount > 1 ? 's' : ''}',
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                      const Spacer(),
                      // Total
                      Text(
                        '${order.total.toStringAsFixed(2)} MAD',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w800,
                          color: cs.primary,
                        ),
                      ),
                      const SizedBox(width: 6),
                      Icon(Icons.chevron_right_rounded,
                          size: 18, color: cs.onSurfaceVariant),
                    ],
                  ),
                ),

                // ── Active order progress bar ────────────────────────
                if (order.status.isActive)
                  _OrderProgressBar(status: order.status),
              ],
            ),
          ),
        ),
      ),
    );
  }

  String _formatDate(DateTime dt) {
    const months = [
      'jan', 'fév', 'mar', 'avr', 'mai', 'juin',
      'juil', 'août', 'sep', 'oct', 'nov', 'déc'
    ];
    final now = DateTime.now();
    if (dt.year == now.year && dt.month == now.month && dt.day == now.day) {
      return "Aujourd'hui · ${dt.hour.toString().padLeft(2, '0')}:${dt.minute.toString().padLeft(2, '0')}";
    }
    return '${dt.day} ${months[dt.month - 1]}. ${dt.year}';
  }
}

// ── Store logo widget ─────────────────────────────────────────────────────────

class _StoreLogo extends StatelessWidget {
  final String? logoUrl;
  final String storeName;

  const _StoreLogo({this.logoUrl, required this.storeName});

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        color: cs.primary.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: cs.outlineVariant.withValues(alpha: 0.3),
        ),
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(11),
        child: logoUrl != null && logoUrl!.isNotEmpty
            ? CachedNetworkImage(
                imageUrl: logoUrl!,
                fit: BoxFit.cover,
                errorWidget: (_, __, ___) => _initials(cs),
              )
            : _initials(cs),
      ),
    );
  }

  Widget _initials(ColorScheme cs) {
    return Center(
      child: Text(
        storeName.isNotEmpty
            ? storeName[0].toUpperCase()
            : '?',
        style: TextStyle(
          color: cs.primary,
          fontWeight: FontWeight.w800,
          fontSize: 18,
        ),
      ),
    );
  }
}

// ── Status badge ──────────────────────────────────────────────────────────────

class _StatusBadge extends StatelessWidget {
  final OrderStatus status;
  const _StatusBadge({required this.status});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final colors = _badgeColors(theme.colorScheme);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: colors.$1,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(
              color: colors.$2,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 5),
          Text(
            status.label,
            style: theme.textTheme.labelSmall?.copyWith(
              color: colors.$2,
              fontWeight: FontWeight.w700,
              fontSize: 10,
            ),
          ),
        ],
      ),
    );
  }

  (Color, Color) _badgeColors(ColorScheme cs) {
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
      OrderStatus.delivering => (
          cs.primaryContainer,
          cs.primary
        ),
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
}

// ── Active order progress bar ─────────────────────────────────────────────────

class _OrderProgressBar extends StatelessWidget {
  final OrderStatus status;
  const _OrderProgressBar({required this.status});

  static const _steps = [
    (OrderStatus.confirmed, Icons.check_circle_outline),
    (OrderStatus.preparing, Icons.restaurant_rounded),
    (OrderStatus.ready, Icons.done_all_rounded),
    (OrderStatus.delivering, Icons.delivery_dining_rounded),
    (OrderStatus.delivered, Icons.home_rounded),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final currentIndex = status.progressIndex;

    return Container(
      padding: const EdgeInsets.fromLTRB(14, 10, 14, 14),
      decoration: BoxDecoration(
        color: cs.primary.withValues(alpha: 0.04),
        borderRadius: const BorderRadius.vertical(
          bottom: Radius.circular(16),
        ),
      ),
      child: Row(
        children: List.generate(_steps.length * 2 - 1, (i) {
          if (i.isOdd) {
            // Connector line
            final stepIndex = (i ~/ 2) + 1;
            final isCompleted = stepIndex < currentIndex;
            return Expanded(
              child: Container(
                height: 2,
                decoration: BoxDecoration(
                  color: isCompleted
                      ? cs.primary
                      : cs.outlineVariant.withValues(alpha: 0.5),
                  borderRadius: BorderRadius.circular(1),
                ),
              ),
            );
          }
          final stepIndex = i ~/ 2;
          final (stepStatus, icon) = _steps[stepIndex];
          final stepProgress = stepStatus.progressIndex;
          final isCompleted = stepProgress < currentIndex;
          final isCurrent = stepProgress == currentIndex;

          return Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              color: isCompleted
                  ? cs.primary
                  : isCurrent
                      ? cs.primary.withValues(alpha: 0.15)
                      : cs.surfaceContainerHighest,
              shape: BoxShape.circle,
              border: isCurrent
                  ? Border.all(color: cs.primary, width: 2)
                  : null,
            ),
            child: Icon(
              icon,
              size: 14,
              color: isCompleted
                  ? cs.onPrimary
                  : isCurrent
                      ? cs.primary
                      : cs.onSurfaceVariant.withValues(alpha: 0.4),
            ),
          );
        }),
      ),
    );
  }
}

// ── Shimmer card ──────────────────────────────────────────────────────────────

class _OrderCardShimmer extends StatelessWidget {
  const _OrderCardShimmer();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Container(
        height: 110,
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(16),
        ),
      ),
    );
  }
}
