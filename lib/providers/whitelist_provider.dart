import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nomnom/models/location/whitelist_location_model.dart';
import 'package:nomnom/services/api/app.dart';

final FutureProvider<List<WhitelistLocationModel>> whiteListProvider =
    FutureProvider<List<WhitelistLocationModel>>((ref) async {
      final AppApi api = AppApi();
      final res = await api.getWhiteList();
      ref.read(whiteListStateProvider.notifier).update((r) => res);

      return res;
    });

final StateProvider<List<WhitelistLocationModel>> whiteListStateProvider =
    StateProvider((ref) => []);
