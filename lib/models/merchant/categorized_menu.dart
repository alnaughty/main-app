import 'package:nomnom/models/merchant/menu_item.dart';

class MenuResult {
  final List<MenuItem> popularItems;
  final List<CategorizedMenu> categorizedMenu;
  MenuResult({
    List<MenuItem>? popularItems,
    List<CategorizedMenu>? categorizedMenu,
  }) : popularItems = popularItems ?? [],
       categorizedMenu = categorizedMenu ?? [];
  factory MenuResult.fromJson(Map<String, dynamic> json) {
    return MenuResult(
      popularItems: (json['popular_items'] as List)
          .map((item) => MenuItem.fromJson(item))
          .toList(),
      categorizedMenu: json['group_data'].isEmpty
          ? []
          : (json['group_data'] as Map<String, dynamic>)
                .map((categoryName, itemsList) {
                  return MapEntry(
                    categoryName == '' ? "Uncategorized" : categoryName,
                    CategorizedMenu.fromData(
                      categoryName,
                      itemsList as List<dynamic>,
                    ),
                  );
                })
                .values
                .toList(),
    );
  }
  Map<String, dynamic> toJson() {
    return {
      'popular_items': popularItems.map((item) => item.toJson()).toList(),
      'categorized_menu': categorizedMenu,
    };
  }

  @override
  String toString() => "${toJson()}";
}

class CategorizedMenu {
  final String name;
  final DateTime createdAt;
  final List<MenuItem> items;

  const CategorizedMenu({
    required this.name,
    required this.items,
    required this.createdAt,
  });
  factory CategorizedMenu.fromData(
    String categoryName,
    List<dynamic> itemsList,
  ) {
    // Extract the category name from the map keys
    final items = itemsList.map((item) => MenuItem.fromJson(item)).toList();
    return CategorizedMenu(
      createdAt: items.isNotEmpty
          ? items
                .map((item) => item.createdAt)
                .reduce((a, b) => a.isBefore(b) ? a : b)
          : DateTime.now(),
      name: categoryName,
      items: items,
    );
  }
  Map<String, dynamic> toJson() {
    return {
      'created_at': createdAt,
      'category_name': name,
      'items': items.map((item) => item.toJson()).toList(),
    };
  }

  @override
  String toString() => '${toJson()}';
}
