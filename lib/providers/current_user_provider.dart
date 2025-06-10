import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nomnom/models/user/user_model.dart';
import 'package:nomnom/services/api/auth.dart';

final currentUserProvider =
    StateNotifierProvider<CurrentUserNotifier, UserModel?>(
  (reff) => CurrentUserNotifier(null),
);

class CurrentUserNotifier extends StateNotifier<UserModel?> {
  CurrentUserNotifier(super.state);
  void update(UserModel m) {
    state = m;
  }

  void updateDefaultAddress(int id) {
    if (state == null) return;
    final UserModel n = state!.copyWith(
      defaultAddress: id,
    );
    state = n;
  }

  reset() {
    state = null;
  }

  Future<void> fetchFromBackend() async {
    final AuthApi api = AuthApi();
    final result = await api.getUserDetails();
    result.fold((onResult) {
      state = onResult;
    }, (err) {});
  }
}
