import '../../core/constants.dart';
import '../api/api_client.dart';
import '../models/product.dart';

class ProductRepository {
  // Data default dikosongkan (Tugas #39)
  static final List<ProductModel> _mock = [];

  Future<List<ProductModel>> getAll() async {
    if (AppConstants.authMode == 'local') return List.from(_mock);
    final res = await ApiClient().dio.get('/products');
    return (res.data as List).map((e) => ProductModel.fromJson(e)).toList();
  }

  Future<ProductModel?> findProduct(String nama, double kg) async {
    final products = await getAll();
    try {
      return products.firstWhere((p) => 
        p.nama.toLowerCase() == nama.toLowerCase() && 
        p.kg == kg
      );
    } catch (e) {
      return null;
    }
  }

  Future<void> create(ProductModel p) async {
    if (AppConstants.authMode == 'local') {
      final newId = 'p${DateTime.now().millisecondsSinceEpoch}';
      _mock.add(ProductModel(id: newId, nama: p.nama, deskripsi: p.deskripsi, kg: p.kg, harga: p.harga, stokTotal: p.stokTotal));
      return;
    }
    await ApiClient().dio.post('/products', data: p.toJson());
  }

  Future<void> update(ProductModel p) async {
    if (AppConstants.authMode == 'local') {
      final i = _mock.indexWhere((e) => e.id == p.id);
      if (i >= 0) {
        _mock[i] = p;
      }
      return;
    }
    await ApiClient().dio.put('/products/${p.id}', data: p.toJson());
  }

  Future<void> delete(String id) async {
    if (AppConstants.authMode == 'local') {
      _mock.removeWhere((e) => e.id == id);
      return;
    }
    await ApiClient().dio.delete('/products/$id');
  }
}