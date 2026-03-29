import 'package:cloud_firestore/cloud_firestore.dart';

class DatabaseInitializer {
  static final FirebaseFirestore _db = FirebaseFirestore.instance;

  static Future<void> setupCollections() async {
    // পণ্যের তালিকা
    final List<String> productNames = [
      "2P TJ", "4P TJ", "8P TJ", "Tai", "Sleeves", "Patch cord", "Connector",
      "Alco Pad", "Wall Clip", "Maskin Tap", "Adapter", "1:16", "1:8", "1:2",
      "GPON", "EPON", "SFP", "Cat5", "Tisue", "Toilet Tisue", 
      "Black Pen", "Red Pen", "T-bag", "A4 Paper", "Mouse", "Key Board"
    ];

    for (var name in productNames) {
      await _db.collection('products').doc(name.replaceAll(' ', '_').toLowerCase()).set({
        "name": name,
        "category": name.contains("Pen") || name.contains("Paper") ? "Office Product" : "Network Item",
        "stockCount": 100, // ডিফল্ট স্টক
        "createdAt": FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));
    }

    print("Store Products Initialized Successfully!");
  }
}
