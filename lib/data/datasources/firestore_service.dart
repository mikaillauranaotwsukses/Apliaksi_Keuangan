import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/expense_model.dart';
import '../models/category_model.dart';

class FirestoreService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  // Referensi ke sub-koleksi pengeluaran milik user tertentu
  CollectionReference _expensesRef(String uid) =>
      _firestore.collection('users').doc(uid).collection('expenses');

  // Referensi ke sub-koleksi kategori milik user tertentu
  CollectionReference _categoriesRef(String uid) =>
      _firestore.collection('users').doc(uid).collection('categories');

  // ─── EXPENSES ───────────────────────────────────────────────────────────────

  // Menyimpan satu pengeluaran
  Future<void> addExpense(String uid, ExpenseModel expense) async {
    await _expensesRef(uid).add(expense.toMap());
  }

  // Menyimpan banyak pengeluaran sekaligus (batch — untuk review OCR)
  Future<void> addExpenses(String uid, List<ExpenseModel> expenses) async {
    if (expenses.isEmpty) return;
    final batch = _firestore.batch();
    for (var expense in expenses) {
      final docRef = _expensesRef(uid).doc();
      batch.set(docRef, expense.toMap());
    }
    await batch.commit();
  }

  // Mengambil pengeluaran berdasarkan tanggal tertentu (satu hari)
  Future<List<ExpenseModel>> getExpensesByDate(String uid, DateTime date) async {
    final startOfDay = DateTime(date.year, date.month, date.day, 0, 0, 0);
    final endOfDay = DateTime(date.year, date.month, date.day, 23, 59, 59, 999);

    final querySnapshot = await _expensesRef(uid)
        .where('date', isGreaterThanOrEqualTo: Timestamp.fromDate(startOfDay))
        .where('date', isLessThanOrEqualTo: Timestamp.fromDate(endOfDay))
        .orderBy('date')
        .get();

    return querySnapshot.docs.map((doc) {
      return ExpenseModel.fromMap(doc.data() as Map<String, dynamic>, doc.id);
    }).toList();
  }

  // Mengambil semua pengeluaran dalam satu waktu (untuk ekspor data)
  Future<List<ExpenseModel>> getAllExpenses(String uid) async {
    final querySnapshot = await _expensesRef(uid)
        .orderBy('date')
        .get();

    return querySnapshot.docs.map((doc) {
      return ExpenseModel.fromMap(doc.data() as Map<String, dynamic>, doc.id);
    }).toList();
  }

  // Mengambil semua pengeluaran, di-listen secara realtime (urut dari terbaru)
  Stream<List<ExpenseModel>> expensesStream(String uid) {
    return _expensesRef(uid)
        .orderBy('date', descending: true)
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) =>
                ExpenseModel.fromMap(doc.data() as Map<String, dynamic>, doc.id))
            .toList());
  }

  // Menghapus satu pengeluaran
  Future<void> deleteExpense(String uid, String expenseId) async {
    await _expensesRef(uid).doc(expenseId).delete();
  }

  // ─── CATEGORIES ─────────────────────────────────────────────────────────────

  // Mengambil semua kategori milik user, di-listen secara realtime
  Stream<List<CategoryModel>> categoriesStream(String uid) {
    return _categoriesRef(uid)
        .orderBy('createdAt')
        .snapshots()
        .map((snapshot) => snapshot.docs
            .map((doc) =>
                CategoryModel.fromMap(doc.data() as Map<String, dynamic>, doc.id))
            .toList());
  }

  // Mengambil semua kategori satu kali (untuk digunakan saat export)
  Future<List<CategoryModel>> getCategories(String uid) async {
    final snapshot = await _categoriesRef(uid).orderBy('createdAt').get();
    return snapshot.docs
        .map((doc) =>
            CategoryModel.fromMap(doc.data() as Map<String, dynamic>, doc.id))
        .toList();
  }

  // Menambah kategori baru
  Future<void> addCategory(String uid, String categoryName, String iconKey) async {
    await _categoriesRef(uid).add({
      'name': categoryName,
      'iconKey': iconKey,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  // Menghapus kategori
  Future<void> deleteCategory(String uid, String categoryId) async {
    await _categoriesRef(uid).doc(categoryId).delete();
  }

  // Mengupdate nama kategori
  Future<void> updateCategory(
      String uid, String categoryId, String newName, String iconKey) async {
    await _categoriesRef(uid).doc(categoryId).update({
      'name': newName,
      'iconKey': iconKey,
    });
  }
}
