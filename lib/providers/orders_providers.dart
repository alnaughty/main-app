import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nomnom/models/orders/firebase_delivery_model.dart';

final activeOrdersProvider =
    StateNotifierProvider<_ActiveOrdersNotifier, List<DeliveryModel>>(
        (ref) => _ActiveOrdersNotifier(
              [],
            ));
final pastOrdersProvider =
    StateNotifierProvider<_PastOrdersNotifier, List<DeliveryModel>>(
        (ref) => _PastOrdersNotifier([]));

class _ActiveOrdersNotifier extends StateNotifier<List<DeliveryModel>> {
  _ActiveOrdersNotifier(super.state);
  update(List<DeliveryModel> m) {
    state = m;
  }

  reset() {
    state = [];
  }
}

class _PastOrdersNotifier extends StateNotifier<List<DeliveryModel>> {
  _PastOrdersNotifier(super.state);
  update(List<DeliveryModel> m) {
    state = m;
  }

  reset() {
    state = [];
  }
}
