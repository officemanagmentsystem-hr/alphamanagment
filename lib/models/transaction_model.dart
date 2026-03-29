import 'package:cloud_firestore/cloud_firestore.dart';

enum TransactionType { inStock, outStock }

class TransactionModel {
  final String? id;
  final String productId;
  final String productName;
  final String department;
  final int quantity;
  final TransactionType type;
  final DateTime timestamp;
  final String? note;

  TransactionModel({
    this.id,
    required this.productId,
    required this.productName,
    required this.department,
    required this.quantity,
    required this.type,
    required this.timestamp,
    this.note,
  });

  factory TransactionModel.fromFirestore(DocumentSnapshot doc) {
    Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
    return TransactionModel(
      id: doc.id,
      productId: data['productId'] ?? '',
      productName: data['productName'] ?? '',
      department: data['department'] ?? '',
      quantity: data['quantity'] ?? 0,
      type: data['type'] == 'inStock' ? TransactionType.inStock : TransactionType.outStock,
      timestamp: (data['timestamp'] as Timestamp).toDate(),
      note: data['note'],
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'productId': productId,
      'productName': productName,
      'department': department,
      'quantity': quantity,
      'type': type == TransactionType.inStock ? 'inStock' : 'outStock',
      'timestamp': FieldValue.serverTimestamp(),
      'note': note,
    };
  }
}
