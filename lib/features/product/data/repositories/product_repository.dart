import '../../../../core/api/api_client.dart';
import '../../../../core/constants/api_constants.dart';
import '../models/product_detail_model.dart';

class ProductRepository {
  final ApiClient _api;
  ProductRepository(this._api);

  /// Charge le détail d'un produit (customizable ou basic).
  /// Endpoint : GET /get-products-restaurant-v2/{slug}/{id}
  Future<ProductDetailModel> getProductDetail(String slug, int id) async {
    final response = await _api.get(ApiConstants.productDetailV2(slug, id));
    final body = response.data as Map<String, dynamic>;
    return ProductDetailModel.fromJson(body);
  }
}
