import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_stripe/flutter_stripe.dart';
import 'package:go_router/go_router.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:dio/dio.dart';

import '../../domain/providers/checkout_provider.dart';
import '../../data/models/payment_method_model.dart';
import '../../data/models/payment_result_model.dart';
import '../screens/payment_webview_screen.dart';
import '../../../cart/domain/providers/cart_provider.dart';
import '../../../cart/data/models/cart_item_model.dart';
import '../../../auth/domain/providers/auth_provider.dart';

class CheckoutScreen extends ConsumerStatefulWidget {
  final String slug;
  const CheckoutScreen({super.key, required this.slug});

  @override
  ConsumerState<CheckoutScreen> createState() => _CheckoutScreenState();
}

class _CheckoutScreenState extends ConsumerState<CheckoutScreen> {
  final _nameCtrl = TextEditingController();
  final _phoneCtrl = TextEditingController();
  final _addressCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final user = ref.read(currentUserProvider);
      if (user != null) {
        _nameCtrl.text = user.name;
        _phoneCtrl.text = user.phone ?? '';
        ref.read(checkoutProvider(widget.slug).notifier)
          ..updateCustomerName(user.name)
          ..updateCustomerPhone(user.phone ?? '');
      }
    });
  }

  @override
  void dispose() {
    _nameCtrl.dispose();
    _phoneCtrl.dispose();
    _addressCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final state = ref.watch(checkoutProvider(widget.slug));
    final cartState = ref.watch(cartProvider(widget.slug));

    // Écoute l'état orderPlaced (cash on delivery)
    ref.listen<CheckoutState>(checkoutProvider(widget.slug), (prev, next) {
      if (next.orderPlaced && !(prev?.orderPlaced ?? false)) {
        _showSuccessDialog();
      }
    });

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
          onPressed: () => context.pop(),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Finaliser la commande',
                style: theme.textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700)),
            Text(widget.slug,
                style: theme.textTheme.labelSmall
                    ?.copyWith(color: cs.onSurfaceVariant)),
          ],
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.only(bottom: 100),
        children: [
          // ── Récapitulatif ──────────────────────────────────────────────
          _OrderSummaryCard(cartState: cartState, theme: theme),

          // ── Livraison ──────────────────────────────────────────────────
          _SectionTitle(title: 'Informations de livraison', theme: theme),
          _DeliveryForm(
            slug: widget.slug,
            nameCtrl: _nameCtrl,
            phoneCtrl: _phoneCtrl,
            addressCtrl: _addressCtrl,
            theme: theme,
          ),

          // ── Mode de paiement ───────────────────────────────────────────
          _SectionTitle(title: 'Mode de paiement', theme: theme),
          if (state.isLoadingMethods)
            const _PaymentMethodsShimmer()
          else if (state.methodsError != null)
            _PaymentMethodsError(
              error: state.methodsError!,
              onRetry: () => ref
                  .read(checkoutProvider(widget.slug).notifier)
                  .loadPaymentMethods(),
              theme: theme,
            )
          else
            _PaymentMethodsList(
              methods: state.paymentMethods,
              selectedId: state.selectedPaymentMethodId,
              onSelect: (id) => ref
                  .read(checkoutProvider(widget.slug).notifier)
                  .selectPaymentMethod(id),
              theme: theme,
            ),

          // ── Bannière d'erreur ──────────────────────────────────────────
          if (state.orderError != null)
            _OrderErrorBanner(error: state.orderError!, theme: theme),
        ],
      ),

      // ── Bouton commander ───────────────────────────────────────────────
      bottomNavigationBar: _PlaceOrderBar(
        slug: widget.slug,
        cartState: cartState,
        checkoutState: state,
        theme: theme,
        onPlaceOrder: _handlePlaceOrder,
      ),
    );
  }

  // ── Dispatch paiement ────────────────────────────────────────────────────

  Future<void> _handlePlaceOrder() async {
    final result = await ref
        .read(checkoutProvider(widget.slug).notifier)
        .placeOrder();

    if (result == null || !mounted) return;

    switch (result) {
      case CashOnDeliveryResult():
        // Géré par ref.listen → _showSuccessDialog()
        break;

      case StripePaymentResult():
        await _handleStripe(result);

      case PayPalPaymentResult():
        if (result.approvalUrl.isEmpty ||
            !result.approvalUrl.startsWith('http')) {
          _showPaymentError(
              'URL de paiement PayPal invalide. Veuillez contacter le support.');
          return;
        }
        await _handleWebViewUrl(
          url: result.approvalUrl,
          title: 'Paiement PayPal',
          provider: 'paypal',
        );

      case CmiPaymentResult():
        if (result.gatewayUrl.isEmpty ||
            !result.gatewayUrl.startsWith('http')) {
          _showPaymentError(
              'Configuration CMI invalide. Veuillez contacter le support.');
          return;
        }
        await _handleWebViewForm(
          actionUrl: result.gatewayUrl,
          formFields: result.formData,
          title: 'Paiement CMI',
          provider: 'cmi',
        );
    }
  }

  // ── Stripe ───────────────────────────────────────────────────────────────

  Future<void> _handleStripe(StripePaymentResult result) async {
    // Capturer la couleur primaire avant tout await (async gap)
    final primaryColor = Theme.of(context).colorScheme.primary;

    try {
      // Clé publique dynamique fournie par l'API
      Stripe.publishableKey = result.publicKey;
      await Stripe.instance.applySettings();

      // Initialise le payment sheet
      await Stripe.instance.initPaymentSheet(
        paymentSheetParameters: SetupPaymentSheetParameters(
          paymentIntentClientSecret: result.clientSecret,
          merchantDisplayName: 'Marketplace',
          style: ThemeMode.system,
          appearance: PaymentSheetAppearance(
            colors: PaymentSheetAppearanceColors(
              primary: primaryColor,
            ),
            shapes: PaymentSheetShape(
              borderRadius: 14,
            ),
          ),
        ),
      );

      // Affiche le sheet natif Stripe
      await Stripe.instance.presentPaymentSheet();

      // ── Succès ─────────────────────────────────────────────────────────
      if (!mounted) return;
      ref.read(checkoutProvider(widget.slug).notifier).markOrderPlaced();
    } on StripeException catch (e) {
      if (!mounted) return;
      if (e.error.code == FailureCode.Canceled) return; // annulé par l'user
      _showPaymentError(e.error.localizedMessage ?? 'Paiement Stripe échoué');
    } catch (e) {
      if (!mounted) return;
      _showPaymentError(e.toString().replaceFirst('Exception: ', ''));
    }
  }

  // ── WebView URL directe (PayPal) ─────────────────────────────────────────

  Future<void> _handleWebViewUrl({
    required String url,
    required String title,
    required String provider,
  }) async {
    final status = await Navigator.push<PaymentWebViewStatus>(
      context,
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => PaymentWebViewScreen.url(
          url: url,
          title: title,
          provider: provider,
        ),
      ),
    );
    if (!mounted) return;
    _handleWebViewResult(status);
  }

  // ── WebView formulaire POST (CMI) ─────────────────────────────────────────

  Future<void> _handleWebViewForm({
    required String actionUrl,
    required Map<String, String> formFields,
    required String title,
    required String provider,
  }) async {
    final status = await Navigator.push<PaymentWebViewStatus>(
      context,
      MaterialPageRoute(
        fullscreenDialog: true,
        builder: (_) => PaymentWebViewScreen.form(
          actionUrl: actionUrl,
          formFields: formFields,
          title: title,
          provider: provider,
        ),
      ),
    );
    if (!mounted) return;
    _handleWebViewResult(status);
  }

  void _handleWebViewResult(PaymentWebViewStatus? status) {
    switch (status) {
      case PaymentWebViewStatus.success:
        ref.read(checkoutProvider(widget.slug).notifier).markOrderPlaced();
      case PaymentWebViewStatus.failed:
        _showPaymentError('Le paiement a échoué. Veuillez réessayer.');
      case PaymentWebViewStatus.cancelled:
      case null:
        break; // Annulé par l'utilisateur → rien faire
    }
  }

  // ── Dialogs & snackbars ───────────────────────────────────────────────────

  void _showSuccessDialog() {
    if (!mounted) return;
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => _OrderSuccessDialog(onDone: () => context.go('/home')),
    );
  }

  void _showPaymentError(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.error_outline_rounded,
                color: Colors.white, size: 18),
            const SizedBox(width: 10),
            Expanded(
                child: Text(message,
                    style: const TextStyle(color: Colors.white))),
          ],
        ),
        backgroundColor: Theme.of(context).colorScheme.error,
        behavior: SnackBarBehavior.floating,
        shape:
            RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
        duration: const Duration(seconds: 4),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Section title
// ─────────────────────────────────────────────────────────────────────────────

class _SectionTitle extends StatelessWidget {
  final String title;
  final ThemeData theme;
  const _SectionTitle({required this.title, required this.theme});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 24, 20, 12),
      child: Text(
        title,
        style: theme.textTheme.titleSmall
            ?.copyWith(fontWeight: FontWeight.w800, letterSpacing: 0.2),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Récapitulatif de la commande
// ─────────────────────────────────────────────────────────────────────────────

class _OrderSummaryCard extends StatelessWidget {
  final CartState cartState;
  final ThemeData theme;
  const _OrderSummaryCard({required this.cartState, required this.theme});

  @override
  Widget build(BuildContext context) {
    final cs = theme.colorScheme;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: cs.surfaceContainerLow,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: cs.outlineVariant),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Récapitulatif',
              style: theme.textTheme.titleSmall
                  ?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 12),
          ...cartState.items.map((item) => _ItemRow(item: item, theme: theme)),
          const SizedBox(height: 8),
          Divider(height: 1, color: cs.outlineVariant),
          const SizedBox(height: 8),
          _TotalRow(
            label: 'Sous-total',
            value:
                '${cartState.devise} ${cartState.subtotal.toStringAsFixed(2)}',
            theme: theme,
          ),
          if (cartState.hasCoupon) ...[
            const SizedBox(height: 4),
            _TotalRow(
              label: 'Coupon (${cartState.couponResult!.couponCode})',
              value:
                  '− ${cartState.couponResult!.currencySymbol}${cartState.discount.toStringAsFixed(2)}',
              valueColor: cs.primary,
              theme: theme,
            ),
          ],
          const SizedBox(height: 8),
          Divider(height: 1, color: cs.outlineVariant),
          const SizedBox(height: 8),
          _TotalRow(
            label: 'Total',
            value:
                '${cartState.devise} ${cartState.total.toStringAsFixed(2)}',
            isBold: true,
            theme: theme,
          ),
        ],
      ),
    );
  }
}

class _ItemRow extends StatelessWidget {
  final CartItem item;
  final ThemeData theme;
  const _ItemRow({required this.item, required this.theme});

  @override
  Widget build(BuildContext context) {
    final cs = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(
              width: 44,
              height: 44,
              child: item.thumbnail != null && item.thumbnail!.isNotEmpty
                  ? CachedNetworkImage(
                      imageUrl: item.thumbnail!,
                      fit: BoxFit.cover,
                      errorWidget: (_, __, ___) => _thumbFallback(cs),
                    )
                  : _thumbFallback(cs),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(item.productName,
                    style: theme.textTheme.bodySmall
                        ?.copyWith(fontWeight: FontWeight.w600),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
                if (item.configSummary != null)
                  Text(item.configSummary!,
                      style: theme.textTheme.labelSmall
                          ?.copyWith(color: cs.onSurfaceVariant),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Text(
            '×${item.quantity}  ${item.devise}${item.totalPrice.toStringAsFixed(2)}',
            style: theme.textTheme.bodySmall?.copyWith(
              fontWeight: FontWeight.w700,
              color: cs.primary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _thumbFallback(ColorScheme cs) => Container(
        color: cs.surfaceContainerHighest,
        child: Icon(Icons.fastfood_rounded,
            color: cs.onSurfaceVariant.withValues(alpha: 0.3), size: 22),
      );
}

class _TotalRow extends StatelessWidget {
  final String label;
  final String value;
  final bool isBold;
  final Color? valueColor;
  final ThemeData theme;
  const _TotalRow({
    required this.label,
    required this.value,
    this.isBold = false,
    this.valueColor,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    final style = isBold
        ? theme.textTheme.titleSmall?.copyWith(fontWeight: FontWeight.w800)
        : theme.textTheme.bodySmall;
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text(label, style: style),
        Text(value,
            style: style?.copyWith(
                color: valueColor ??
                    (isBold ? theme.colorScheme.primary : null))),
      ],
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Formulaire de livraison
// ─────────────────────────────────────────────────────────────────────────────

class _DeliveryForm extends ConsumerWidget {
  final String slug;
  final TextEditingController nameCtrl;
  final TextEditingController phoneCtrl;
  final TextEditingController addressCtrl;
  final ThemeData theme;

  const _DeliveryForm({
    required this.slug,
    required this.nameCtrl,
    required this.phoneCtrl,
    required this.addressCtrl,
    required this.theme,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final cs = theme.colorScheme;
    final notifier = ref.read(checkoutProvider(slug).notifier);

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          _InputField(
            controller: nameCtrl,
            label: 'Nom complet',
            icon: Icons.person_outline_rounded,
            onChanged: notifier.updateCustomerName,
            theme: theme,
          ),
          const SizedBox(height: 12),
          _InputField(
            controller: phoneCtrl,
            label: 'Téléphone',
            icon: Icons.phone_outlined,
            keyboardType: TextInputType.phone,
            onChanged: notifier.updateCustomerPhone,
            theme: theme,
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Expanded(
                child: _InputField(
                  controller: addressCtrl,
                  label: 'Adresse de livraison',
                  icon: Icons.location_on_outlined,
                  maxLines: 2,
                  onChanged: notifier.updateCustomerAddress,
                  theme: theme,
                ),
              ),
              const SizedBox(width: 10),
              GestureDetector(
                onTap: () => _openMapPicker(context, ref, cs),
                child: Container(
                  width: 52,
                  height: 52,
                  decoration: BoxDecoration(
                    color: cs.primaryContainer,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(Icons.map_rounded,
                      color: cs.onPrimaryContainer, size: 24),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _openMapPicker(
      BuildContext context, WidgetRef ref, ColorScheme cs) async {
    final result = await showModalBottomSheet<_MapPickerResult>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => const _MapPickerSheet(),
    );
    if (result != null) {
      addressCtrl.text = result.address;
      ref.read(checkoutProvider(slug).notifier)
        ..updateCustomerAddress(result.address)
        ..updateCustomerLatLng(result.latLng);
    }
  }
}

class _InputField extends StatelessWidget {
  final TextEditingController controller;
  final String label;
  final IconData icon;
  final TextInputType? keyboardType;
  final int maxLines;
  final void Function(String) onChanged;
  final ThemeData theme;

  const _InputField({
    required this.controller,
    required this.label,
    required this.icon,
    this.keyboardType,
    this.maxLines = 1,
    required this.onChanged,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    final cs = theme.colorScheme;
    return TextField(
      controller: controller,
      onChanged: onChanged,
      keyboardType: keyboardType,
      maxLines: maxLines,
      style: theme.textTheme.bodyMedium,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, size: 20, color: cs.onSurfaceVariant),
        filled: true,
        fillColor: cs.surfaceContainerLow,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: cs.outlineVariant),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: cs.outlineVariant),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(14),
          borderSide: BorderSide(color: cs.primary, width: 1.5),
        ),
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Map picker bottom sheet
// ─────────────────────────────────────────────────────────────────────────────

class _MapPickerResult {
  final LatLng latLng;
  final String address;
  const _MapPickerResult({required this.latLng, required this.address});
}

class _MapPickerSheet extends StatefulWidget {
  const _MapPickerSheet();

  @override
  State<_MapPickerSheet> createState() => _MapPickerSheetState();
}

class _MapPickerSheetState extends State<_MapPickerSheet> {
  static const _defaultCenter = LatLng(33.5892, -7.6026);

  final _mapController = MapController();
  LatLng _center = _defaultCenter;
  String _address = '';
  bool _isGeocoding = false;

  @override
  void initState() {
    super.initState();
    _reverseGeocode(_defaultCenter);
  }

  @override
  void dispose() {
    _mapController.dispose();
    super.dispose();
  }

  Future<void> _reverseGeocode(LatLng pos) async {
    setState(() => _isGeocoding = true);
    try {
      final dio = Dio();
      final response = await dio.get(
        'https://nominatim.openstreetmap.org/reverse',
        queryParameters: {
          'lat': pos.latitude,
          'lon': pos.longitude,
          'format': 'json',
          'accept-language': 'fr',
        },
        options: Options(
          headers: {'User-Agent': 'MarketplaceApp/1.0'},
          receiveTimeout: const Duration(seconds: 8),
        ),
      );
      final name = response.data['display_name'] as String? ?? '';
      if (mounted) setState(() => _address = name);
    } catch (_) {
      if (mounted) {
        setState(() => _address =
            '${pos.latitude.toStringAsFixed(5)}, ${pos.longitude.toStringAsFixed(5)}');
      }
    } finally {
      if (mounted) setState(() => _isGeocoding = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;
    final bottomPadding = MediaQuery.of(context).viewInsets.bottom;

    return Container(
      height: MediaQuery.of(context).size.height * 0.78,
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        children: [
          Container(
            margin: const EdgeInsets.only(top: 10),
            width: 36,
            height: 4,
            decoration: BoxDecoration(
              color: cs.outlineVariant,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 16, 8),
            child: Row(
              children: [
                Expanded(
                  child: Text('Choisir sur la carte',
                      style: theme.textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700)),
                ),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
          ),
          Expanded(
            child: Stack(
              children: [
                FlutterMap(
                  mapController: _mapController,
                  options: MapOptions(
                    initialCenter: _defaultCenter,
                    initialZoom: 14,
                    onPositionChanged: (camera, hasGesture) {
                      if (hasGesture) _center = camera.center;
                    },
                    onMapEvent: (event) {
                      if (event is MapEventMoveEnd ||
                          event is MapEventScrollWheelZoom) {
                        _reverseGeocode(_center);
                      }
                    },
                  ),
                  children: [
                    TileLayer(
                      urlTemplate:
                          'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                      userAgentPackageName: 'com.devaito.marketplace',
                    ),
                  ],
                ),
                IgnorePointer(
                  child: Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.location_pin, size: 48, color: cs.primary),
                        const SizedBox(height: 24),
                      ],
                    ),
                  ),
                ),
                Positioned(
                  bottom: 4,
                  right: 8,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.8),
                      borderRadius: BorderRadius.circular(4),
                    ),
                    child: const Text('© OpenStreetMap',
                        style:
                            TextStyle(fontSize: 9, color: Colors.black87)),
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding:
                EdgeInsets.fromLTRB(16, 12, 16, 12 + bottomPadding),
            decoration: BoxDecoration(
              color: cs.surface,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.08),
                  blurRadius: 12,
                  offset: const Offset(0, -4),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Icon(Icons.location_on_rounded,
                        color: cs.primary, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _isGeocoding
                          ? LinearProgressIndicator(
                              minHeight: 2,
                              color: cs.primary,
                              backgroundColor: cs.surfaceContainerHighest,
                            )
                          : Text(
                              _address.isEmpty
                                  ? 'Déplacez la carte pour choisir'
                                  : _address,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: _address.isEmpty
                                    ? cs.onSurfaceVariant
                                    : cs.onSurface,
                              ),
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                            ),
                    ),
                  ],
                ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton.icon(
                    onPressed: _address.isEmpty || _isGeocoding
                        ? null
                        : () => Navigator.pop(
                              context,
                              _MapPickerResult(
                                  latLng: _center, address: _address),
                            ),
                    icon: const Icon(Icons.check_rounded, size: 18),
                    label: const Text('Utiliser cette adresse'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: cs.primary,
                      foregroundColor: cs.onPrimary,
                      shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14)),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Liste des méthodes de paiement
// ─────────────────────────────────────────────────────────────────────────────

class _PaymentMethodsList extends StatelessWidget {
  final List<PaymentMethodModel> methods;
  final int? selectedId;
  final void Function(int) onSelect;
  final ThemeData theme;

  const _PaymentMethodsList({
    required this.methods,
    required this.selectedId,
    required this.onSelect,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: methods
            .map((m) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _PaymentMethodCard(
                    method: m,
                    isSelected: m.id == selectedId,
                    onTap: () => onSelect(m.id),
                    theme: theme,
                  ),
                ))
            .toList(),
      ),
    );
  }
}

class _PaymentMethodCard extends StatelessWidget {
  final PaymentMethodModel method;
  final bool isSelected;
  final VoidCallback onTap;
  final ThemeData theme;

  const _PaymentMethodCard({
    required this.method,
    required this.isSelected,
    required this.onTap,
    required this.theme,
  });

  @override
  Widget build(BuildContext context) {
    final cs = theme.colorScheme;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 200),
      decoration: BoxDecoration(
        color: isSelected
            ? cs.primaryContainer.withValues(alpha: 0.5)
            : cs.surfaceContainerLow,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: isSelected ? cs.primary : cs.outlineVariant,
          width: isSelected ? 2 : 1,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Row(
            children: [
              // Logo
              Container(
                width: 48,
                height: 48,
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: cs.outlineVariant),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(6),
                  child: method.logo != null
                      ? CachedNetworkImage(
                          imageUrl: method.logo!,
                          fit: BoxFit.contain,
                          errorWidget: (_, __, ___) => Icon(
                            Icons.payment_rounded,
                            color: cs.primary,
                            size: 24,
                          ),
                        )
                      : Icon(Icons.payment_rounded,
                          color: cs.primary, size: 24),
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      method.name,
                      style: theme.textTheme.bodyMedium
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    if (method.instruction != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        method.instruction!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: cs.onSurfaceVariant,
                        ),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ],
                  ],
                ),
              ),
              // Radio indicator
              AnimatedContainer(
                duration: const Duration(milliseconds: 200),
                width: 22,
                height: 22,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isSelected ? cs.primary : Colors.transparent,
                  border: Border.all(
                    color: isSelected ? cs.primary : cs.outlineVariant,
                    width: 2,
                  ),
                ),
                child: isSelected
                    ? Icon(Icons.check_rounded, size: 13, color: cs.onPrimary)
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Shimmer + Erreur pour les méthodes de paiement
// ─────────────────────────────────────────────────────────────────────────────

class _PaymentMethodsShimmer extends StatelessWidget {
  const _PaymentMethodsShimmer();

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: List.generate(
          2,
          (_) => Container(
            margin: const EdgeInsets.only(bottom: 10),
            height: 76,
            decoration: BoxDecoration(
              color: cs.surfaceContainerLow,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: cs.outlineVariant),
            ),
          ),
        ),
      ),
    );
  }
}

class _PaymentMethodsError extends StatelessWidget {
  final String error;
  final VoidCallback onRetry;
  final ThemeData theme;
  const _PaymentMethodsError(
      {required this.error, required this.onRetry, required this.theme});

  @override
  Widget build(BuildContext context) {
    final cs = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        children: [
          Text(error,
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: cs.onSurfaceVariant)),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: onRetry,
            child: const Text('Réessayer'),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Bannière d'erreur commande
// ─────────────────────────────────────────────────────────────────────────────

class _OrderErrorBanner extends StatelessWidget {
  final String error;
  final ThemeData theme;
  const _OrderErrorBanner({required this.error, required this.theme});

  @override
  Widget build(BuildContext context) {
    final cs = theme.colorScheme;
    return Container(
      margin: const EdgeInsets.fromLTRB(16, 16, 16, 0),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: cs.errorContainer,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline_rounded,
              color: cs.onErrorContainer, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Text(error,
                style: theme.textTheme.bodySmall
                    ?.copyWith(color: cs.onErrorContainer)),
          ),
        ],
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Barre du bas : bouton "Passer la commande"
// ─────────────────────────────────────────────────────────────────────────────

class _PlaceOrderBar extends StatelessWidget {
  final String slug;
  final CartState cartState;
  final CheckoutState checkoutState;
  final ThemeData theme;
  final Future<void> Function() onPlaceOrder;

  const _PlaceOrderBar({
    required this.slug,
    required this.cartState,
    required this.checkoutState,
    required this.theme,
    required this.onPlaceOrder,
  });

  @override
  Widget build(BuildContext context) {
    final cs = theme.colorScheme;
    final isLoading = checkoutState.isPlacingOrder;
    final canPress = checkoutState.canPlaceOrder;

    return Container(
      padding: EdgeInsets.fromLTRB(
          16, 12, 16, MediaQuery.of(context).padding.bottom + 12),
      decoration: BoxDecoration(
        color: cs.surface,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SizedBox(
        width: double.infinity,
        height: 54,
        child: ElevatedButton(
          onPressed: canPress ? onPlaceOrder : null,
          style: ElevatedButton.styleFrom(
            backgroundColor: cs.primary,
            disabledBackgroundColor: cs.primary.withValues(alpha: 0.4),
            foregroundColor: cs.onPrimary,
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
          child: isLoading
              ? const SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    valueColor:
                        AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                )
              : Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.check_circle_outline_rounded, size: 20),
                    const SizedBox(width: 8),
                    Text(
                      'Passer la commande  •  ${cartState.devise} ${cartState.total.toStringAsFixed(2)}',
                      style: theme.textTheme.titleSmall?.copyWith(
                        fontWeight: FontWeight.w700,
                        color: cs.onPrimary,
                      ),
                    ),
                  ],
                ),
        ),
      ),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Dialog succès
// ─────────────────────────────────────────────────────────────────────────────

class _OrderSuccessDialog extends StatelessWidget {
  final VoidCallback onDone;
  const _OrderSuccessDialog({required this.onDone});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 80,
              height: 80,
              decoration: const BoxDecoration(
                color: Color(0xFFE8F5E9),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.check_rounded,
                  color: Color(0xFF2E7D32), size: 44),
            ),
            const SizedBox(height: 20),
            Text(
              'Commande passée !',
              style: theme.textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.w800),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'Votre commande a été envoyée au restaurant. Vous serez contacté sous peu.',
              style: theme.textTheme.bodyMedium
                  ?.copyWith(color: cs.onSurfaceVariant),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton(
                onPressed: onDone,
                style: ElevatedButton.styleFrom(
                  backgroundColor: cs.primary,
                  foregroundColor: cs.onPrimary,
                  shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14)),
                ),
                child: const Text('Retour à l\'accueil'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
