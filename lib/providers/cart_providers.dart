import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nomnom/models/cart/cart_model.dart';

final cartProvider =
    StateNotifierProvider<_CartListingNotifier, List<CartModel>>(
  (ref) => _CartListingNotifier([]),
);

class _CartListingNotifier extends StateNotifier<List<CartModel>> {
  _CartListingNotifier(super.state);

  update(List<CartModel> data) {
    state = data;
  }

  reset() {
    state = [];
  }
}
