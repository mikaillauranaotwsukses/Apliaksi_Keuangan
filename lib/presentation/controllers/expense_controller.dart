import 'package:flutter/foundation.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../data/datasources/firestore_service.dart';
import '../../data/models/expense_model.dart';
import '../../data/models/category_model.dart';
import '../../core/utils/excel_exporter.dart';

class ExpenseController extends ChangeNotifier {
  final FirestoreService _firestoreService = FirestoreService();

  bool _isLoading = false;
  bool get isLoading => _isLoading;

  String? _errorMessage;
  String? get errorMessage => _errorMessage;

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  void _setError(String? message) {
    _errorMessage = message;
    notifyListeners();
  }

  // Mendapatkan uid user yang sedang login
  String? get _uid => FirebaseAuth.instance.currentUser?.uid;

  // Stream kategori milik user yang sedang login
  Stream<List<CategoryModel>> get categoriesStream {
    if (_uid == null) return const Stream.empty();
    return _firestoreService.categoriesStream(_uid!);
  }

  // Stream pengeluaran milik user yang sedang login (realtime, urut terbaru)
  Stream<List<ExpenseModel>> get expensesStream {
    if (_uid == null) return const Stream.empty();
    return _firestoreService.expensesStream(_uid!);
  }

  // Menghapus data pengeluaran
  Future<bool> deleteExpense(String expenseId) async {
    if (_uid == null) return false;
    try {
      await _firestoreService.deleteExpense(_uid!, expenseId);
      return true;
    } catch (e) {
      _setError(e.toString());
      return false;
    }
  }

  // Menyimpan satu data transaksi pengeluaran
  Future<bool> saveExpense({
    required DateTime date,
    required String category,
    required String itemName,
    required int quantity,
    required int price,
  }) async {
    if (_uid == null) {
      _setError('Anda belum login.');
      return false;
    }
    _setLoading(true);
    _setError(null);
    try {
      final expense = ExpenseModel(
        id: '',
        date: date,
        category: category,
        itemName: itemName,
        quantity: quantity,
        price: price,
        total: quantity * price,
      );
      await _firestoreService.addExpense(_uid!, expense);
      _setLoading(false);
      return true;
    } catch (e) {
      _setError(e.toString());
      _setLoading(false);
      return false;
    }
  }

  // Menyimpan list transaksi (dari review OCR) secara batch
  Future<bool> saveExpensesBatch(List<ExpenseModel> expenses) async {
    if (_uid == null) {
      _setError('Anda belum login.');
      return false;
    }
    if (expenses.isEmpty) return true;
    _setLoading(true);
    _setError(null);
    try {
      await _firestoreService.addExpenses(_uid!, expenses);
      _setLoading(false);
      return true;
    } catch (e) {
      _setError(e.toString());
      _setLoading(false);
      return false;
    }
  }

  // Ekspor pengeluaran untuk tanggal tertentu ke Excel lalu share
  Future<bool> exportExpensesByDate(DateTime date) async {
    if (_uid == null) {
      _setError('Anda belum login.');
      return false;
    }
    _setLoading(true);
    _setError(null);
    try {
      final expenses = await _firestoreService.getExpensesByDate(_uid!, date);

      if (expenses.isEmpty) {
        _setError('Tidak ada data pengeluaran untuk tanggal yang dipilih.');
        _setLoading(false);
        return false;
      }

      await ExcelExporter.exportByDayAndShare(expenses, date);
      _setLoading(false);
      return true;
    } catch (e) {
      _setError(e.toString());
      _setLoading(false);
      return false;
    }
  }

  // Ekspor pengeluaran untuk kategori tertentu ke Excel lalu share
  Future<bool> exportExpensesByCategory(String categoryName) async {
    if (_uid == null) {
      _setError('Anda belum login.');
      return false;
    }
    _setLoading(true);
    _setError(null);
    try {
      final allExpenses = await _firestoreService.getAllExpenses(_uid!);
      final filteredExpenses = allExpenses
          .where((e) => e.category.toLowerCase().trim() == categoryName.toLowerCase().trim())
          .toList();

      if (filteredExpenses.isEmpty) {
        _setError('Tidak ada data pengeluaran untuk kategori "$categoryName".');
        _setLoading(false);
        return false;
      }

      await ExcelExporter.exportByCategoryAndShare(filteredExpenses, categoryName);
      _setLoading(false);
      return true;
    } catch (e) {
      _setError(e.toString());
      _setLoading(false);
      return false;
    }
  }

  // Menambah kategori baru
  Future<bool> addCategory(String name, String iconKey) async {
    if (_uid == null) return false;
    try {
      await _firestoreService.addCategory(_uid!, name, iconKey);
      return true;
    } catch (e) {
      _setError(e.toString());
      return false;
    }
  }

  // Menghapus kategori
  Future<bool> deleteCategory(String categoryId) async {
    if (_uid == null) return false;
    try {
      await _firestoreService.deleteCategory(_uid!, categoryId);
      return true;
    } catch (e) {
      _setError(e.toString());
      return false;
    }
  }

  // Mengupdate nama kategori
  Future<bool> updateCategory(String categoryId, String newName, String iconKey) async {
    if (_uid == null) return false;
    try {
      await _firestoreService.updateCategory(_uid!, categoryId, newName, iconKey);
      return true;
    } catch (e) {
      _setError(e.toString());
      return false;
    }
  }
}
