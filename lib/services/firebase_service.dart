import 'package:cloud_firestore/cloud_firestore.dart';
import '../models/product_model.dart';
import '../models/transaction_model.dart';

class FirebaseService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // সব পণ্য রিয়েল-টাইমে গেট করার স্ট্রিম
  Stream<List<ProductModel>> streamProducts() {
    return _db.collection('products').orderBy('name').snapshots().map((snapshot) {
      return snapshot.docs.map((doc) => ProductModel.fromFirestore(doc)).toList();
    });
  }

  // একটি নতুন আদান-প্রদান রেকর্ড করা এবং স্টক আপডেট করা (অটো প্লাস-মাইনাস)
  Future<void> logTransaction(TransactionModel transaction) async {
    WriteBatch batch = _db.batch();

    // ১. ট্রানজ্যাকশন রেকর্ড সেভ করা
    DocumentReference transRef = _db.collection('inventory_transactions').doc();
    batch.set(transRef, transaction.toMap());

    // ২. পণ্য কালেকশনে স্টক কাউন্ট আপডেট করা
    DocumentReference prodRef = _db.collection('products').doc(transaction.productId);
    int adjustment = transaction.type == TransactionType.inStock ? transaction.quantity : -transaction.quantity;

    batch.update(prodRef, {'stockCount': FieldValue.increment(adjustment)});

    return await batch.commit();
  }

  // ট্রানজ্যাকশন হিস্ট্রি গেট করা
  Stream<List<TransactionModel>> streamTransactions() {
    return _db.collection('inventory_transactions').orderBy('timestamp', descending: true).snapshots().map((snapshot) {
      return snapshot.docs.map((doc) => TransactionModel.fromFirestore(doc)).toList();
    });
  }
}
