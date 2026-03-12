import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

// ── Résultat du WebView de paiement ──────────────────────────────────────────

enum PaymentWebViewStatus { success, cancelled, failed }

// ── Modes d'initialisation ────────────────────────────────────────────────────

/// Mode URL directe (PayPal, etc.)
class PaymentWebViewUrlMode {
  final String url;
  const PaymentWebViewUrlMode(this.url);
}

/// Mode formulaire HTML POST (CMI)
/// Le WebView génère une page HTML avec un <form method="POST"> et auto-soumet.
class PaymentWebViewFormMode {
  final String actionUrl;
  final Map<String, String> formFields;
  const PaymentWebViewFormMode({
    required this.actionUrl,
    required this.formFields,
  });
}

// ── Écran WebView ─────────────────────────────────────────────────────────────

/// Écran générique pour les paiements via WebView (PayPal, CMI).
///
/// Deux modes :
/// - [PaymentWebViewUrlMode] : charge une URL directe (PayPal approval_url)
/// - [PaymentWebViewFormMode] : génère un formulaire HTML POST (CMI gateway)
class PaymentWebViewScreen extends StatefulWidget {
  final String title;
  final String provider;
  final PaymentWebViewUrlMode? urlMode;
  final PaymentWebViewFormMode? formMode;

  const PaymentWebViewScreen._({
    super.key,
    required this.title,
    required this.provider,
    this.urlMode,
    this.formMode,
  });

  /// Constructeur pour URL directe (PayPal)
  factory PaymentWebViewScreen.url({
    Key? key,
    required String url,
    required String title,
    required String provider,
  }) =>
      PaymentWebViewScreen._(
        key: key,
        title: title,
        provider: provider,
        urlMode: PaymentWebViewUrlMode(url),
      );

  /// Constructeur pour formulaire POST (CMI)
  factory PaymentWebViewScreen.form({
    Key? key,
    required String actionUrl,
    required Map<String, String> formFields,
    required String title,
    required String provider,
  }) =>
      PaymentWebViewScreen._(
        key: key,
        title: title,
        provider: provider,
        formMode: PaymentWebViewFormMode(
          actionUrl: actionUrl,
          formFields: formFields,
        ),
      );

  @override
  State<PaymentWebViewScreen> createState() => _PaymentWebViewScreenState();
}

class _PaymentWebViewScreenState extends State<PaymentWebViewScreen> {
  late final WebViewController _controller;
  bool _isLoading = true;
  bool _hasError = false;
  bool _handled = false;

  // ── Détection des URLs de la passerelle ──────────────────────────────────────

  /// Retourne true si l'URL appartient encore à la passerelle de paiement.
  bool _isGatewayUrl(String url) {
    final u = url.toLowerCase();
    switch (widget.provider) {
      case 'paypal':
        return u.contains('paypal.com') ||
            u.contains('paypalobjects.com') ||
            u.contains('paypal-europe.com');
      case 'cmi':
        // Pour CMI on autorise TOUTES les navigations intermédiaires
        // (page CMI, banque pour 3D Secure, etc.)
        // On n'intercepte que les URLs de résultat final.
        return !_isCmiFinalUrl(u);
      default:
        return false;
    }
  }

  /// Détecte si l'URL est l'URL de résultat final CMI (okUrl/failUrl du backend).
  bool _isCmiFinalUrl(String url) {
    return url.contains('/payment-cmi-success') ||
        url.contains('/payment-cmi-fail') ||
        url.contains('/payment-cmi-callback') ||
        url.contains('cmi/success') ||
        url.contains('cmi/fail') ||
        url.contains('cmi-return') ||
        // Détecte la redirection vers le domaine marchand après CMI
        (url.contains('devaito.com') &&
            (url.contains('success') ||
                url.contains('fail') ||
                url.contains('payment')));
  }

  /// Interprète l'URL finale pour déterminer succès / échec / annulation.
  PaymentWebViewStatus _detectStatus(String url) {
    final u = url.toLowerCase();

    // Indicateurs explicites d'annulation / échec
    if (u.contains('cancel') ||
        u.contains('cancelled') ||
        u.contains('annul') ||
        u.contains('refused') ||
        u.contains('refus') ||
        u.contains('failed') ||
        u.contains('echec') ||
        u.contains('failure') ||
        u.contains('fail')) {
      return PaymentWebViewStatus.failed;
    }

    // PayPal : présence de PayerID = paiement approuvé
    if (widget.provider == 'paypal' &&
        (u.contains('payerid') || u.contains('payer_id'))) {
      return PaymentWebViewStatus.success;
    }

    // Indicateurs de succès
    if (u.contains('success') ||
        u.contains('approved') ||
        u.contains('complete') ||
        u.contains('confirmed') ||
        u.contains('confirm') ||
        u.contains('valide') ||
        u.contains('accepted')) {
      return PaymentWebViewStatus.success;
    }

    // Redirigé vers URL marchande sans indicateur → succès (redirect = paiement traité)
    return PaymentWebViewStatus.success;
  }

  /// Traite un changement d'URL et ferme le WebView si nécessaire.
  void _handleUrl(String url) {
    if (_handled) return;
    if (_isGatewayUrl(url)) return;

    // Pour PayPal : ignorer l'URL initiale
    if (widget.urlMode != null && url == widget.urlMode!.url) return;

    _handled = true;
    final status = _detectStatus(url);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) Navigator.of(context).pop(status);
    });
  }

  // ── HTML pour CMI (form POST) ─────────────────────────────────────────────

  /// Génère la page HTML avec le formulaire CMI auto-soumis.
  String _buildCmiFormHtml(String actionUrl, Map<String, String> fields) {
    final inputs = fields.entries
        .map((e) =>
            '<input type="hidden" name="${_escapeHtml(e.key)}" value="${_escapeHtml(e.value)}" />')
        .join('\n    ');

    return '''<!DOCTYPE html>
<html>
<head>
  <meta charset="UTF-8" />
  <meta name="viewport" content="width=device-width, initial-scale=1.0" />
  <title>Redirection vers CMI...</title>
  <style>
    body {
      font-family: -apple-system, sans-serif;
      display: flex;
      flex-direction: column;
      align-items: center;
      justify-content: center;
      min-height: 100vh;
      margin: 0;
      background: #f5f5f5;
      color: #333;
    }
    .spinner {
      width: 48px; height: 48px;
      border: 4px solid #e0e0e0;
      border-top-color: #006633;
      border-radius: 50%;
      animation: spin 0.9s linear infinite;
      margin-bottom: 20px;
    }
    @keyframes spin { to { transform: rotate(360deg); } }
    p { font-size: 15px; color: #666; margin: 0; }
  </style>
</head>
<body onload="document.getElementById('cmi-form').submit()">
  <div class="spinner"></div>
  <p>Redirection vers le paiement CMI...</p>
  <form id="cmi-form" method="POST" action="${_escapeHtml(actionUrl)}">
    $inputs
  </form>
</body>
</html>''';
  }

  String _escapeHtml(String text) => text
      .replaceAll('&', '&amp;')
      .replaceAll('"', '&quot;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;');

  // ── Init ─────────────────────────────────────────────────────────────────────

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(Colors.white)
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (url) {
            if (mounted) setState(() => _isLoading = true);
            // Intercepte les redirections POST (3D Secure, etc.)
            _handleUrl(url);
          },
          onPageFinished: (url) {
            if (mounted) setState(() => _isLoading = false);
          },
          onWebResourceError: (error) {
            if (error.isForMainFrame ?? true) {
              if (mounted) {
                setState(() {
                  _isLoading = false;
                  _hasError = true;
                });
              }
            }
          },
          onNavigationRequest: (request) {
            final url = request.url;
            if (_isGatewayUrl(url)) return NavigationDecision.navigate;
            _handleUrl(url);
            return NavigationDecision.prevent;
          },
        ),
      );

    // Charger selon le mode
    if (widget.formMode != null) {
      final html = _buildCmiFormHtml(
        widget.formMode!.actionUrl,
        widget.formMode!.formFields,
      );
      _controller.loadHtmlString(html);
    } else if (widget.urlMode != null) {
      _controller.loadRequest(Uri.parse(widget.urlMode!.url));
    }
  }

  void _retry() {
    setState(() {
      _hasError = false;
      _isLoading = true;
      _handled = false;
    });
    if (widget.formMode != null) {
      final html = _buildCmiFormHtml(
        widget.formMode!.actionUrl,
        widget.formMode!.formFields,
      );
      _controller.loadHtmlString(html);
    } else if (widget.urlMode != null) {
      _controller.loadRequest(Uri.parse(widget.urlMode!.url));
    }
  }

  // ── Build ─────────────────────────────────────────────────────────────────────

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cs = theme.colorScheme;

    return Scaffold(
      backgroundColor: cs.surface,
      appBar: AppBar(
        backgroundColor: cs.surface,
        elevation: 0,
        surfaceTintColor: Colors.transparent,
        scrolledUnderElevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close_rounded),
          tooltip: 'Annuler le paiement',
          onPressed: () =>
              Navigator.of(context).pop(PaymentWebViewStatus.cancelled),
        ),
        title: Row(
          children: [
            _ProviderIcon(provider: widget.provider),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                widget.title,
                style: theme.textTheme.titleMedium
                    ?.copyWith(fontWeight: FontWeight.w700),
              ),
            ),
          ],
        ),
        actions: [
          if (!_isLoading && !_hasError)
            IconButton(
              icon: const Icon(Icons.refresh_rounded, size: 20),
              onPressed: () => _controller.reload(),
            ),
        ],
        bottom: _isLoading
            ? PreferredSize(
                preferredSize: const Size.fromHeight(3),
                child: LinearProgressIndicator(
                  minHeight: 3,
                  backgroundColor: cs.surfaceContainerHighest,
                  valueColor: AlwaysStoppedAnimation<Color>(cs.primary),
                ),
              )
            : null,
      ),
      body: _hasError
          ? _ErrorView(onRetry: _retry, theme: theme)
          : WebViewWidget(controller: _controller),
    );
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Icône du provider
// ─────────────────────────────────────────────────────────────────────────────

class _ProviderIcon extends StatelessWidget {
  final String provider;
  const _ProviderIcon({required this.provider});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 32,
      height: 32,
      decoration: BoxDecoration(
        color: _bgColor(),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Icon(_icon(), size: 18, color: Colors.white),
    );
  }

  Color _bgColor() {
    switch (provider) {
      case 'paypal':
        return const Color(0xFF003087);
      case 'cmi':
        return const Color(0xFF006633);
      default:
        return Colors.grey.shade600;
    }
  }

  IconData _icon() {
    switch (provider) {
      case 'paypal':
        return Icons.account_balance_wallet_rounded;
      case 'cmi':
        return Icons.credit_card_rounded;
      default:
        return Icons.payment_rounded;
    }
  }
}

// ─────────────────────────────────────────────────────────────────────────────
// Vue d'erreur
// ─────────────────────────────────────────────────────────────────────────────

class _ErrorView extends StatelessWidget {
  final VoidCallback onRetry;
  final ThemeData theme;
  const _ErrorView({required this.onRetry, required this.theme});

  @override
  Widget build(BuildContext context) {
    final cs = theme.colorScheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: cs.errorContainer,
                shape: BoxShape.circle,
              ),
              child: Icon(Icons.wifi_off_rounded,
                  color: cs.onErrorContainer, size: 34),
            ),
            const SizedBox(height: 20),
            Text(
              'Impossible de charger\nla page de paiement',
              style: theme.textTheme.titleMedium
                  ?.copyWith(fontWeight: FontWeight.w700),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              'Vérifiez votre connexion internet\net réessayez.',
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: cs.onSurfaceVariant),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              onPressed: onRetry,
              icon: const Icon(Icons.refresh_rounded, size: 18),
              label: const Text('Réessayer'),
              style: FilledButton.styleFrom(
                minimumSize: const Size(160, 44),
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
