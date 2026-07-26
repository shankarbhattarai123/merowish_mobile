import 'package:merowish/core/notification/service/notification_service.dart';
import 'package:merowish/core/auth/controller/auth_controller.dart';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:flutter_network_library/flutter_network_library.dart';
import '../../../models/product_models.dart';
import '../../../models/google_search_model.dart';
import '../service/google_search_service.dart';

class HomeController extends GetxController {
  final RxBool isLoading = true.obs;
  final RxList<BannerModel> banners = <BannerModel>[].obs;
  final RxList<StoreModel> partnerStores = <StoreModel>[].obs;
  final RxList<ProductModel> trendingProducts = <ProductModel>[].obs;
  final Rxn<FestiveOfferModel> festiveOffer = Rxn<FestiveOfferModel>();
  
  // Track products with failed images to filter them out of the UI
  final RxSet<String> failedImageProductIds = <String>{}.obs;

  void markProductImageFailed(String id) {
    failedImageProductIds.add(id);
  }

  // Search State
  final RxBool isSearching = false.obs;
  final RxList<GoogleSearchResult> searchResults = <GoogleSearchResult>[].obs;
  final GoogleSearchService _searchService = GoogleSearchService();

  @override
  void onInit() {
    super.onInit();
    fetchAllData();
    _syncFcmToken();
  }

  void _syncFcmToken() async {
    try {
      if (Get.isRegistered<NotificationService>() &&
          Get.isRegistered<AuthController>()) {
        final token = await Get.find<NotificationService>().getToken();
        if (token != null) {
          Get.find<AuthController>().updateFcmToken(token);
        }
      }
    } catch (e) {
      debugPrint('HomeController: FCM Sync Error: $e');
    }
  }

  void fetchAllData() async {
    if (isLoading.value && (banners.isNotEmpty || festiveOffer.value != null)) {
      return; // Avoid redundant fetches if data exists
    }

    isLoading.value = true;
    debugPrint('HomeController: Fetching all home data from consolidated endpoint...');

    try {
      await fetchHomeData().timeout(
        const Duration(seconds: 15),
        onTimeout: () {
          debugPrint('HomeController: Fetch home data timed out after 15s');
        },
      );
    } catch (e) {
      debugPrint('HomeController: Error fetching home data: $e');
    } finally {
      isLoading.value = false;
      debugPrint(
        'HomeController: Fetch complete. Loading state: ${isLoading.value}',
      );
    }
  }

  Future<void> fetchHomeData() async {
    await RESTExecutor(
      domain: 'home',
      label: 'index',
      method: 'GET',
      successCallback: (res) {
        final data = res.data is Map && res.data.containsKey('data')
            ? res.data['data']
            : res.data;
        if (data is Map) {
          // Parse Hero (which wraps banners and festive_offer)
          if (data['hero'] is Map) {
            final hero = data['hero'] as Map;
            final type = hero['type']?.toString();
            
            // Check if festive offer is present and active
            if (type == 'festive_offer' && hero['festive_offer'] is Map) {
              final festiveMap = Map<String, dynamic>.from(hero['festive_offer']);
              festiveMap['enabled'] = true; // force enabled as type is festive_offer
              festiveOffer.value = FestiveOfferModel.fromJson(festiveMap);
              banners.clear();
              debugPrint('HomeController: Parsed active festive_offer from hero');
            } else {
              festiveOffer.value = null;
            }

            // Parse Banners (if type is banner)
            if (type == 'banner' && hero['banners'] is List) {
              banners.value = (hero['banners'] as List)
                  .map((e) => BannerModel.fromJson(Map<String, dynamic>.from(e)))
                  .toList();
              debugPrint('HomeController: Parsed ${banners.length} banners from hero');
            } else if (hero['banners'] is List && type != 'festive_offer') {
              banners.value = (hero['banners'] as List)
                  .map((e) => BannerModel.fromJson(Map<String, dynamic>.from(e)))
                  .toList();
            }
          } else {
            // Backward compatibility fallbacks if hero is missing
            if (data['banners'] is List) {
              banners.value = (data['banners'] as List)
                  .map((e) => BannerModel.fromJson(Map<String, dynamic>.from(e)))
                  .toList();
            }
            if (data['festive_offer'] is Map) {
              final festiveMap = Map<String, dynamic>.from(data['festive_offer']);
              festiveOffer.value = FestiveOfferModel.fromJson(festiveMap);
            } else {
              festiveOffer.value = null;
            }
          }

          // Parse Partner Stores
          if (data['partner_stores'] is List) {
            partnerStores.value = (data['partner_stores'] as List)
                .map((e) => StoreModel.fromJson(Map<String, dynamic>.from(e)))
                .toList();
            debugPrint('HomeController: Parsed ${partnerStores.length} partner stores');
          }

          // Parse Trending Products
          if (data['trending_products'] is List) {
            trendingProducts.value = (data['trending_products'] as List)
                .map((e) => ProductModel.fromJson(Map<String, dynamic>.from(e)))
                .toList();
            debugPrint('HomeController: Parsed ${trendingProducts.length} trending products');
          }
        }
      },
      errorCallback: (err) {
        debugPrint('HomeController: Error fetching home index: ${err.toString()}');
        Get.snackbar(
          'Home Error',
          'Failed to load home data: ${err.toString()}',
          snackPosition: SnackPosition.BOTTOM,
          backgroundColor: Colors.red.withOpacity(0.1),
        );
      },
    ).execute();
  }

  Future<void> performSearch(String query) async {
    if (query.trim().isEmpty) {
      searchResults.clear();
      return;
    }
    isSearching.value = true;
    try {
      searchResults.value = await _searchService.search(query);
    } catch (e) {
      print('Search Error: $e');
    } finally {
      isSearching.value = false;
    }
  }

  /// Fire-and-forget: stores the searched keyword on the backend for analytics.
  Future<void> storeSearchKeyword(String keyword) async {
    if (keyword.trim().isEmpty) return;
    await RESTExecutor(
      domain: 'home',
      label: 'search-keywords',
      method: 'POST',
      successCallback: (res) {
        debugPrint('HomeController: Search keyword stored: $keyword');
      },
      errorCallback: (err) {
        debugPrint('HomeController: Failed to store search keyword: $err');
      },
    ).execute(data: {'keyword': keyword.trim()});
  }
}
