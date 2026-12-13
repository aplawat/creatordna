import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

import '../core/app_state.dart';
import '../core/config.dart';

/// Store-native subscriptions. The 7-day free trial is configured as an introductory offer
/// in Google Play Console / App Store Connect, so the stores handle trial + billing for free.
class SubscriptionService extends ChangeNotifier {
  SubscriptionService(this._state);

  final AppState _state;
  final InAppPurchase _iap = InAppPurchase.instance;
  StreamSubscription<List<PurchaseDetails>>? _sub;

  bool storeAvailable = false;
  bool loading = false;
  String? error;
  List<ProductDetails> products = [];

  Future<void> init() async {
    if (kIsWeb) return;
    try {
      storeAvailable = await _iap.isAvailable();
      if (!storeAvailable) return;
      _sub = _iap.purchaseStream.listen(_onPurchases, onError: (e) {
        error = e.toString();
        notifyListeners();
      });
      final res = await _iap.queryProductDetails(AppConfig.productIds);
      products = List.of(res.productDetails)..sort((a, b) => a.rawPrice.compareTo(b.rawPrice));
      if (res.notFoundIDs.isNotEmpty) {
        error = 'Products not set up in store yet: ${res.notFoundIDs.join(', ')}';
      }
    } catch (e) {
      error = e.toString();
    }
    notifyListeners();
  }

  Future<void> buy(ProductDetails product) async {
    loading = true;
    error = null;
    notifyListeners();
    try {
      await _iap.buyNonConsumable(purchaseParam: PurchaseParam(productDetails: product));
    } catch (e) {
      error = e.toString();
      loading = false;
      notifyListeners();
    }
  }

  Future<void> restore() async {
    loading = true;
    notifyListeners();
    await _iap.restorePurchases();
    loading = false;
    notifyListeners();
  }

  Future<void> _onPurchases(List<PurchaseDetails> purchases) async {
    for (final p in purchases) {
      switch (p.status) {
        case PurchaseStatus.purchased:
        case PurchaseStatus.restored:
          if (AppConfig.productIds.contains(p.productID)) await _state.setPro(true);
        case PurchaseStatus.error:
          error = p.error?.message ?? 'Purchase failed';
        case PurchaseStatus.canceled:
        case PurchaseStatus.pending:
          break;
      }
      if (p.pendingCompletePurchase) await _iap.completePurchase(p);
    }
    loading = false;
    notifyListeners();
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
