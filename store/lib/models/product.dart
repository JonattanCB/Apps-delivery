import 'json.dart';

class PriceVariant {
  PriceVariant(this.unit, this.price);
  String unit;
  double price;
  factory PriceVariant.fromJson(Json row) =>
      PriceVariant(string(row['unit']), number(row['price']));
}

class Product {
  Product(this.data);
  final Json data;
  String get id => string(data['id']);
  String get name => string(data['name']);
  String get categoryId => string(data['cate_id'] ?? data['category_id']);
  String get category => string(data['cate_name']);
  String get description => string(data['desc'] ?? data['description']);
  bool get active => number(data['status']) == 0;
  List<PriceVariant> get variants {
    final list = rows(data['variants']).map(PriceVariant.fromJson).toList();
    if (list.isNotEmpty) return list;
    for (final pair in [
      ('unit1', 's_price'),
      ('unit2', 'm_price'),
      ('unit3', 'l_price'),
    ]) {
      if (number(data[pair.$2]) > 0) {
        list.add(
          PriceVariant(string(data[pair.$1], 'Unidad'), number(data[pair.$2])),
        );
      }
    }
    return list;
  }
}

class MenuCategory {
  MenuCategory(this.data);
  final Json data;
  String get id => string(data['id']);
  String get name => string(data['name']);
  bool get active => number(data['status']) == 0;
}

class StorePlan {
  StorePlan(this.data);
  final Json data;
  String get id => string(data['id']);
  String get name => string(data['name']);
  double get price => number(data['price']);
  String get description => string(data['desc']);
  List<String> get features =>
      data['feat'] is List ? (data['feat'] as List).map(string).toList() : [];
}
