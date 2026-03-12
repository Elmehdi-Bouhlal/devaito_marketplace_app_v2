import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/api/api_client.dart';
import '../../../../core/constants/api_constants.dart';
import '../models/store_model.dart';
import '../models/category_model.dart';

final homeRepositoryProvider = Provider<HomeRepository>((ref) {
  return HomeRepository(ref.watch(apiClientProvider));
});

class HomeRepository {
  final ApiClient _api;

  HomeRepository(this._api);

  /// GET /get-products-restaurant → list of all stores
  Future<List<StoreModel>> getStores({int? limit, int? page}) async {
    try {
      final response = await _api.get(
        ApiConstants.stores,
        queryParameters: {
          if (limit != null) 'limit': limit,
          if (page != null) 'page': page,
        },
      );

      final body = response.data as Map<String, dynamic>;
      final data = body['data'];

      if (data is Map<String, dynamic>) {
        return parseStoresResponse(data);
      }
      return [];
    } on DioException catch (e) {
      throw HomeException(e.userMessage);
    }
  }

  /// GET /global-categories — optionally filtered by ?parent_id=
  Future<List<CategoryModel>> getCategories({int? parentId}) async {
    try {
      final response = await _api.get(
        ApiConstants.globalCategories,
        queryParameters: {
          if (parentId != null) 'parent_id': parentId,
        },
      );

      final body = response.data as Map<String, dynamic>;
      final data = body['data'];

      if (data is List) {
        return parseCategoriesResponse(data);
      }
      return [];
    } on DioException catch (e) {
      throw HomeException(e.userMessage);
    }
  }
}

class HomeException implements Exception {
  final String message;
  const HomeException(this.message);
  @override
  String toString() => message;
}
