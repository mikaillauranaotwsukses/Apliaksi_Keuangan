import 'package:cloud_firestore/cloud_firestore.dart';

class ExpenseModel {
  final String id;
  final DateTime date;
  final String category;
  final String itemName;
  final int quantity;
  final int price;
  final int total;

  ExpenseModel({
    required this.id,
    required this.date,
    required this.category,
    required this.itemName,
    required this.quantity,
    required this.price,
    required this.total,
  });

  // Konversi dari Map (Firestore DocumentData) ke Model Dart
  factory ExpenseModel.fromMap(Map<String, dynamic> map, String documentId) {
    return ExpenseModel(
      id: documentId,
      date: map['date'] != null 
          ? (map['date'] as Timestamp).toDate() 
          : DateTime.now(),
      category: map['category'] ?? '',
      itemName: map['itemName'] ?? '',
      quantity: map['quantity'] ?? 1,
      price: map['price'] ?? 0,
      total: map['total'] ?? 0,
    );
  }

  // Konversi dari Model Dart ke Map untuk disimpan di Firestore
  Map<String, dynamic> toMap() {
    return {
      'date': Timestamp.fromDate(date),
      'category': category,
      'itemName': itemName,
      'quantity': quantity,
      'price': price,
      'total': quantity * price, // Otomatis hitung total
    };
  }

  // Helper untuk membuat copy dengan modifikasi
  ExpenseModel copyWith({
    String? id,
    DateTime? date,
    String? category,
    String? itemName,
    int? quantity,
    int? price,
    int? total,
  }) {
    return ExpenseModel(
      id: id ?? this.id,
      date: date ?? this.date,
      category: category ?? this.category,
      itemName: itemName ?? this.itemName,
      quantity: quantity ?? this.quantity,
      price: price ?? this.price,
      total: total ?? (quantity != null || price != null 
          ? (quantity ?? this.quantity) * (price ?? this.price) 
          : this.total),
    );
  }
}
