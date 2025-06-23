import 'package:upgrader/upgrader.dart';
import 'package:version/version.dart';

class CustomStoreUpgrader extends UpgraderStore {
  CustomStoreUpgrader({
    required this.storeListingUrl,
    required this.storeVersion,
  });
  final String storeListingUrl;
  final String storeVersion;
  @override
  Future<UpgraderVersionInfo> getVersionInfo({
    required UpgraderState state,
    required Version installedVersion,
    required String? country,
    required String? language,
  }) async {
    final appStoreVersion = Version.parse(
      storeVersion,
    ); // Replace with your actual version
    final releaseNotes = 'Bug fixes and performance improvements';

    return UpgraderVersionInfo(
      appStoreListingURL: storeListingUrl,
      appStoreVersion: appStoreVersion,
      installedVersion: installedVersion,
      releaseNotes: releaseNotes,
    );
  }
}
