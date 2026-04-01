import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/cart_item.dart';

/// Local shopping cart for the store (API checks out one product per request).
class CartService extends ChangeNotifier {
  CartService._();

  static final CartService instance = CartService._();

  static const _prefsKey = 'store_cart_v1';

  List<CartItem> _items = [];
  bool _loaded = false;

  List<CartItem> get items => List.unmodifiable(_items);

  int get totalQuantity =>
      _items.fold<int>(0, (sum, e) => sum + e.quantity);

  double get subtotalEgp =>
      _items.fold<double>(0, (sum, e) => sum + e.lineTotal);

  Future<void> ensureLoaded() async {
    if (_loaded) return;
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_prefsKey);
    if (raw != null && raw.isNotEmpty) {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is List) {
          _items = decoded
              .map((e) => CartItem.fromJson((e as Map).cast<String, dynamic>()))
              .where((e) => e.productId.isNotEmpty && e.quantity > 0)
              .toList();
        }
      } catch (_) {
        _items = [];
      }
    }
    _loaded = true;
    notifyListeners();
  }

  Future<void> _persist() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _prefsKey,
      jsonEncode(_items.map((e) => e.toJson()).toList()),
    );
    notifyListeners();
  }

  /// Merge by [productId]: increases quantity if the product already exists.
  Future<void> addOrMerge(CartItem item) async {
    await ensureLoaded();
    if (item.productId.isEmpty || item.quantity < 1) return;
    final i = _items.indexWhere((x) => x.productId == item.productId);
    if (i >= 0) {
      final nextQty = _items[i].quantity + item.quantity;
      _items[i] = _items[i].copyWith(quantity: nextQty);
    } else {
      _items.add(item);
    }
    await _persist();
  }

  Future<void> setQuantity(String productId, int qty) async {
    await ensureLoaded();
    if (qty < 1) {
      await remove(productId);
      return;
    }
    final i = _items.indexWhere((x) => x.productId == productId);
    if (i < 0) return;
    _items[i] = _items[i].copyWith(quantity: qty);
    await _persist();
  }

  Future<void> remove(String productId) async {
    await ensureLoaded();
    _items.removeWhere((x) => x.productId == productId);
    await _persist();
  }

  Future<void> clear() async {
    await ensureLoaded();
    _items.clear();
    await _persist();
  }
}
