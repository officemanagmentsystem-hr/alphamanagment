import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/product_model.dart';

class LowStockScreen extends StatelessWidget {
  const LowStockScreen({super.key});

  void _showProductDialog(BuildContext context, {ProductModel? product}) {
    final nameController = TextEditingController(text: product?.name);
    final stockController = TextEditingController(text: product?.stockCount.toString() ?? "0");
    final minStockController = TextEditingController(text: product?.minStockLevel.toString() ?? "10");

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Refill Stock"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: nameController, decoration: const InputDecoration(labelText: "Product"), readOnly: true),
            TextField(controller: stockController, decoration: const InputDecoration(labelText: "Current Stock"), keyboardType: TextInputType.number),
            TextField(controller: minStockController, decoration: const InputDecoration(labelText: "Alert Level"), keyboardType: TextInputType.number),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
          ElevatedButton(
            onPressed: () async {
              if (product != null) {
                await FirebaseFirestore.instance.collection('products').doc(product.id).update({
                  "stockCount": int.tryParse(stockController.text) ?? 0,
                  "minStockLevel": int.tryParse(minStockController.text) ?? 10,
                });
              }
              Navigator.pop(context);
            },
            child: const Text("Update"),
          )
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Low Stock Alerts")),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('products').snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          
          // এখানে অ্যাপ সাইডে ফিল্টার করা হচ্ছে যেহেতু Firestore এ ডাইনামিক ফিল্ড কম্পারিজন (field1 < field2) সরাসরি করা যায় না
          final allProducts = snapshot.data!.docs.map((doc) => ProductModel.fromFirestore(doc)).toList();
          final lowStockProducts = allProducts.where((p) => p.stockCount < p.minStockLevel).toList();

          if (lowStockProducts.isEmpty) {
            return const Center(child: Text("No low stock alerts at this moment."));
          }

          return ListView.builder(
            padding: const EdgeInsets.all(20),
            itemCount: lowStockProducts.length,
            itemBuilder: (context, index) {
              final p = lowStockProducts[index];
              return Card(
                color: Colors.red.shade50,
                child: ListTile(
                  leading: const Icon(Icons.warning, color: Colors.red),
                  title: Text(p.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text("Current: ${p.stockCount} (Min: ${p.minStockLevel})"),
                  trailing: IconButton(icon: const Icon(Icons.add_circle_outline), onPressed: () => _showProductDialog(context, product: p)),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
