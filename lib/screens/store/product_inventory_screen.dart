import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../models/product_model.dart';

class ProductInventoryScreen extends StatelessWidget {
  const ProductInventoryScreen({super.key});

  void _showProductDialog(BuildContext context, {ProductModel? product}) {
    final nameController = TextEditingController(text: product?.name);
    final stockController = TextEditingController(text: product?.stockCount.toString() ?? "0");
    final minStockController = TextEditingController(text: product?.minStockLevel.toString() ?? "10");
    final catController = TextEditingController(text: product?.category ?? "General");

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(product == null ? "Add New Product" : "Edit Product"),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(controller: nameController, decoration: const InputDecoration(labelText: "Product Name")),
              TextField(controller: catController, decoration: const InputDecoration(labelText: "Category")),
              TextField(controller: stockController, decoration: const InputDecoration(labelText: "Current Stock"), keyboardType: TextInputType.number),
              TextField(controller: minStockController, decoration: const InputDecoration(labelText: "Minimum Alert Level"), keyboardType: TextInputType.number),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
          ElevatedButton(
            onPressed: () async {
              final data = {
                "name": nameController.text,
                "category": catController.text,
                "stockCount": int.tryParse(stockController.text) ?? 0,
                "minStockLevel": int.tryParse(minStockController.text) ?? 10,
              };
              if (product == null) {
                await FirebaseFirestore.instance.collection('products').add(data);
              } else {
                await FirebaseFirestore.instance.collection('products').doc(product.id).update(data);
              }
              Navigator.pop(context);
            },
            child: const Text("Save"),
          )
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("All Products Inventory"),
        actions: [
          IconButton(onPressed: () => _showProductDialog(context), icon: const Icon(Icons.add_box))
        ],
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('products').orderBy('name').snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          final products = snapshot.data!.docs.map((doc) => ProductModel.fromFirestore(doc)).toList();

          return ListView.builder(
            padding: const EdgeInsets.all(20),
            itemCount: products.length,
            itemBuilder: (context, index) {
              final p = products[index];
              bool isLow = p.stockCount < p.minStockLevel;

              return Card(
                child: ListTile(
                  title: Text(p.name, style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text("Category: ${p.category} | Alert: ${p.minStockLevel}"),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text("Stock: ${p.stockCount}", style: TextStyle(color: isLow ? Colors.red : Colors.green, fontWeight: FontWeight.bold)),
                      const SizedBox(width: 10),
                      IconButton(icon: const Icon(Icons.edit, size: 20), onPressed: () => _showProductDialog(context, product: p)),
                    ],
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}
