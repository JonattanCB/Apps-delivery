import '../models/json.dart';
import '../models/product.dart';
import '../services/api_service.dart';
import 'app_controller.dart';
import 'base_controller.dart';

class CatalogController extends BaseController {
  CatalogController(this.app);
  final AppController app;
  List<Product> products = [];
  List<MenuCategory> categories = [];
  List<String> units = [];
  Future<void> fetch() async {
    final responses = await Future.wait([
      app.api.catalog(),
      app.api.categories(),
    ]);
    final data = object(responses[0]['data']);
    products = rows(data['item']).map(Product.new).toList();
    categories = rows(responses[1]['data']).map(MenuCategory.new).toList();
  }

  Future<bool> load() => run(fetch);
  Future<void> toggle(Product product) async {
    await app.api.productStatus(product.id, !product.active);
    await fetch();
  }

  Future<void> delete(Product product) async {
    await app.api.deleteProduct(product.id);
    await fetch();
  }

  Future<void> category(Json values) async {
    await app.api.saveCategory(values);
    await fetch();
  }

  Future<void> deleteCategory(MenuCategory category) async {
    await app.api.deleteCategory(category.id);
    await fetch();
  }

  Future<String> save(
    Json values,
    List<PriceVariant> variants, {
    String? id,
    List<int>? photo,
    String filename = 'product.jpg',
  }) async {
    if (!present(values['name']) || !present(values['category_id'])) {
      throw const ApiException('Completa el nombre y la categoría.');
    }
    if (variants.isEmpty ||
        variants.any(
          (v) => v.unit.trim().isEmpty || v.price <= 0 || !v.price.isFinite,
        )) {
      throw const ApiException(
        'Cada presentación debe tener una unidad y un precio mayor a cero.',
      );
    }
    final result = await app.api.saveProduct(
      {
        ...values,
        'variant_unit': variants.map((v) => v.unit.trim()).toList(),
        'variant_price': variants.map((v) => v.price).toList(),
      },
      id: id,
      photo: photo,
      filename: filename,
    );
    return string(result['id'], id ?? '');
  }
}
