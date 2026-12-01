import '../../core/constants.dart';
import '../api/api_client.dart';
import '../models/product.dart';
import '../models/client.dart';
import '../models/stock_in.dart';
import '../models/stock_out.dart';
import 'product_repository.dart';
import 'client_repository.dart';

class StockRepository {
  static final List<StockInModel> _mockIn = [];
  static final List<StockOutModel> _mockOut = [];

  // ============ BARANG MASUK ============
  Future<void> addStockIn(StockInModel s) async {
    if (AppConstants.authMode == 'local') { 
      _mockIn.insert(0, s);
      for (var item in s.items) {
        await _updateProductStock(item.productNama, item.kg, item.total); 
      }
      return; 
    }
    await ApiClient().dio.post('/stock/in', data: s.toJson());
  }

  Future<void> updateStockIn(StockInModel newS) async {
    if (AppConstants.authMode == 'local') {
      final i = _mockIn.indexWhere((e) => e.id == newS.id);
      if (i >= 0) {
        final oldS = _mockIn[i];
        _mockIn[i] = newS;

        for (var oldItem in oldS.items) {
          await _updateProductStock(oldItem.productNama, oldItem.kg, -oldItem.total);
        }
        for (var newItem in newS.items) {
          await _updateProductStock(newItem.productNama, newItem.kg, newItem.total);
        }
        
        // Cek Auto-Delete setelah edit
        await _checkAndCleanupProducts();
      }
      return;
    }
    await ApiClient().dio.put('/stock/in/${newS.id}', data: newS.toJson());
  }

  Future<void> deleteStockIn(String id) async {
    if (AppConstants.authMode == 'local') { 
      final i = _mockIn.indexWhere((e) => e.id == id);
      if (i >= 0) {
        final oldS = _mockIn[i];
        _mockIn.removeAt(i);
        for (var oldItem in oldS.items) {
          await _updateProductStock(oldItem.productNama, oldItem.kg, -oldItem.total); 
        }
        
        // Cek Auto-Delete setelah hapus
        await _checkAndCleanupProducts();
      }
      return; 
    }
    await ApiClient().dio.delete('/stock/in/$id');
  }

  Future<List<StockInModel>> getStockInByDate(String date) async {
    if (AppConstants.authMode == 'local') {
      if (date.isEmpty) return List.from(_mockIn);
      return _mockIn.where((e) => e.tanggal == date).toList();
    }
    final res = await ApiClient().dio.get('/stock/in', queryParameters: {'tanggal': date});
    return (res.data as List).map((e) => StockInModel.fromJson(e)).toList();
  }

  // ============ BARANG KELUAR ============
  Future<void> addStockOut(StockOutModel s) async {
    if (AppConstants.authMode == 'local') { 
      _mockOut.insert(0, s); 
      for (var item in s.items) {
        await _updateProductStock(item.productNama, item.kg, -item.pcs);
      }
      await _updateClientSaldo(s.clientId, -s.grandTotal); 
      return; 
    }
    await ApiClient().dio.post('/stock/out', data: s.toJson());
  }

  Future<void> updateStockOut(StockOutModel newS) async {
    if (AppConstants.authMode == 'local') {
      final i = _mockOut.indexWhere((e) => e.id == newS.id);
      if (i >= 0) {
        final oldS = _mockOut[i];
        _mockOut[i] = newS;
        
        for (var oldItem in oldS.items) {
          await _updateProductStock(oldItem.productNama, oldItem.kg, oldItem.pcs);
        }
        await _updateClientSaldo(oldS.clientId, oldS.grandTotal);

        for (var newItem in newS.items) {
          await _updateProductStock(newItem.productNama, newItem.kg, -newItem.pcs);
        }
        await _updateClientSaldo(newS.clientId, -newS.grandTotal);
        
        await _checkAndCleanupProducts();
      }
      return;
    }
    await ApiClient().dio.put('/stock/out/${newS.id}', data: newS.toJson());
  }

  Future<void> deleteStockOut(String id) async {
    if (AppConstants.authMode == 'local') { 
      final i = _mockOut.indexWhere((e) => e.id == id);
      if (i >= 0) {
        final oldS = _mockOut[i];
        _mockOut.removeAt(i);
        for (var oldItem in oldS.items) {
          await _updateProductStock(oldItem.productNama, oldItem.kg, oldItem.pcs);
        }
        await _updateClientSaldo(oldS.clientId, oldS.grandTotal);
        
        await _checkAndCleanupProducts();
      }
      return; 
    }
    await ApiClient().dio.delete('/stock/out/$id');
  }

  Future<List<StockOutModel>> getStockOutByDate(String date) async {
    if (AppConstants.authMode == 'local') {
      if (date.isEmpty) return List.from(_mockOut);
      return _mockOut.where((e) => e.tanggal == date).toList();
    }
    final res = await ApiClient().dio.get('/stock/out', queryParameters: {'tanggal': date});
    return (res.data as List).map((e) => StockOutModel.fromJson(e)).toList();
  }

  // ============ FUNGSI BANTUAN ============
  Future<void> _updateProductStock(String productNama, double kg, int delta) async {
    final products = await ProductRepository().getAll();
    try {
      final p = products.firstWhere((e) => e.nama.toLowerCase() == productNama.toLowerCase() && e.kg == kg);
      final newStok = p.stokTotal + delta;
      await ProductRepository().update(ProductModel(
        id: p.id, nama: p.nama, deskripsi: p.deskripsi, kg: p.kg, harga: p.harga, 
        stokTotal: newStok < 0 ? 0 : newStok 
      ));
    } catch (e) {
      print('Gagal update stok: Produk varian tidak ditemukan.');
    }
  }

  Future<void> _updateClientSaldo(String clientId, double delta) async {
    final clients = await ClientRepository().getAll();
    try {
      final c = clients.firstWhere((e) => e.id == clientId);
      await ClientRepository().update(ClientModel(
        id: c.id, nama: c.nama, kontak: c.kontak, alamat: c.alamat, 
        saldo: c.saldo + delta
      ));
    } catch (e) {
      print('Gagal update saldo: Client tidak ditemukan.');
    }
  }

  // Tugas #37: Hapus produk otomatis jika tidak ada di nota manapun
  Future<void> _checkAndCleanupProducts() async {
    final products = await ProductRepository().getAll();
    for (var p in products) {
      bool existsInIn = _mockIn.any((nota) => nota.items.any((item) => 
        item.productNama.toLowerCase() == p.nama.toLowerCase() && item.kg == p.kg
      ));
      bool existsInOut = _mockOut.any((nota) => nota.items.any((item) => 
        item.productNama.toLowerCase() == p.nama.toLowerCase() && item.kg == p.kg
      ));

      if (!existsInIn && !existsInOut) {
        await ProductRepository().delete(p.id!);
      }
    }
  }
}