import 'package:cloud_firestore/cloud_firestore.dart';

class CategoryModel {
  final String id;
  final String name;
  final String iconKey;
  final DateTime createdAt;

  CategoryModel({
    required this.id,
    required this.name,
    required this.iconKey,
    required this.createdAt,
  });

  factory CategoryModel.fromMap(Map<String, dynamic> map, String documentId) {
    return CategoryModel(
      id: documentId,
      name: map['name'] ?? '',
      iconKey: map['iconKey'] ?? 'category',
      createdAt: map['createdAt'] != null
          ? (map['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'iconKey': iconKey,
      'createdAt': Timestamp.fromDate(createdAt),
    };
  }
}
