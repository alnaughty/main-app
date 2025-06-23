class AppRemoteConfig {
  final bool isMaintenance;
  final bool showFBBtn;
  const AppRemoteConfig({required this.isMaintenance, required this.showFBBtn});

  static final AppRemoteConfig def = AppRemoteConfig(
    isMaintenance: false,
    showFBBtn: true,
  );

  factory AppRemoteConfig.fromFirestore(Map<String, dynamic> json) =>
      AppRemoteConfig(
        isMaintenance: int.parse(json['is_maintenance'].toString()) == 1,
        showFBBtn: int.parse(json['show_facebook_login_btn'].toString()) == 1,
      );
}
