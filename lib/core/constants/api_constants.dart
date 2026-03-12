class ApiConstants {
  ApiConstants._();

  static const String baseUrl = 'https://acessro.devaito.com//api';

  // Auth
  static const String register = '/register-customer';
  static const String login = '/login-customer';
  static const String logout = '/log-out-customer';
  static const String profile = '/user-customer';
  static const String updateProfile = '/update-profile-customer';

  // App-level info & theme (global, no slug needed)
  static const String storeInfo = '/get-info-store';
  static const String storeThemeGlobal = '/get-theme-store';

  // Stores (sans slug = liste, avec slug = produits)
  static const String stores = '/get-products-restaurant';
  static const String globalCategories = '/global-categories';

  // Products
  static String productsByStore(String slug) =>
      '/get-products-restaurant/$slug';
  static String productDetail(String slug, int id) =>
      '/get-products-restaurant/$slug/$id';

  /// Product detail v2 — supporte customizable & basic (avec variants/couleurs)
  static String productDetailV2(String slug, int id) =>
      '/get-products-restaurant-v2/$slug/$id';

  // Catégories d'un store spécifique → /get-all-categories/{slug}
  // Retourne : { "entities": [...], "pagination": { "total_pages": X } }
  static String categoriesOfStore(String slug) =>
      '/get-all-categories/$slug';

  // Produits filtrés par catégorie → ?slug={category_slug}
  // Retourne : { "products": [...] }
  static String categoriesByStore(String slug) =>
      '/get-all-products-categorie/$slug';

  static String searchInStore(String slug) =>
      '/search-products-restaurant/$slug';
  static const String globalSearch = '/search-products-restaurant';

  // Cart
  static String applyCoupon(String slug) => '/cart/apply-coupon/$slug';

  // Payment
  static String paymentMethods(String slug) => '/payment-methods/$slug';
  static const String makePayment = '/make-payment-restaurent';

  // Orders
  static const String orders = '/restaurent/order';
  static String orderDetail(String slug, int id) =>
      '/restaurent/order/$slug/$id';

  // Notifications
  static const String saveToken = '/marketplace/save-token-app-controller';

  // Storage keys
  static const String tokenKey = 'auth_token';
}
