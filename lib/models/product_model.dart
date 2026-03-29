import 'package:cloud_firestore/cloud_firestore.dart';

class ProductModel {
  final String id;
  final String name;
  final String category;
  final int stockCount;
  final int minStockLevel; // নতুন ফিল্ড

  ProductModel({
    required this.id,
    required this.name,
    required this.category,
    required this.stockCount,
    this.minStockLevel = 10, // ডিফল্ট ১০
  });

  factory ProductModel.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return ProductModel(
      id: doc.id,
      name: data['name'] ?? '',
      category: data['category'] ?? '',
      stockCount: data['stockCount'] ?? 0,
      minStockLevel: data['minStockLevel'] ?? 10,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'name': name,
      'category': category,
      'stockCount': stockCount,
      'minStockLevel': minStockLevel,
    };
  }
}
