import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import '../../widgets/stat_card.dart';
import 'store_entry_screen.dart';
import 'product_inventory_screen.dart';
import 'low_stock_screen.dart';
import 'order_history_screen.dart';
import '../../models/product_model.dart';

class StoreView extends StatefulWidget {
  const StoreView({super.key});

  @override
  State<StoreView> createState() => _StoreViewState();
}

class _StoreViewState extends State<StoreView> {
  String searchQuery = "";
  final TextEditingController _searchController = TextEditingController();

  void _showEditDialog(BuildContext context, ProductModel product) {
    final stockController = TextEditingController(text: product.stockCount.toString());
    final minStockController = TextEditingController(text: product.minStockLevel.toString());

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text("Edit ${product.name}"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(controller: stockController, decoration: const InputDecoration(labelText: "Current Stock"), keyboardType: TextInputType.number),
            TextField(controller: minStockController, decoration: const InputDecoration(labelText: "Alert Level"), keyboardType: TextInputType.number),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
          ElevatedButton(
            onPressed: () async {
              await FirebaseFirestore.instance.collection('products').doc(product.id).update({
                "stockCount": int.tryParse(stockController.text) ?? 0,
                "minStockLevel": int.tryParse(minStockController.text) ?? 10,
              });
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
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('products').snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) return const Center(child: Text("Error loading data"));
        
        List<ProductModel> allProducts = [];
        int lowStockCount = 0;

        if (snapshot.hasData) {
          for (var doc in snapshot.data!.docs) {
            final p = ProductModel.fromFirestore(doc);
            allProducts.add(p);
            if (p.stockCount < p.minStockLevel) {
              lowStockCount++;
            }
          }
        }

        List<ProductModel> filteredProducts = allProducts.where((p) => 
          p.name.toLowerCase().contains(searchQuery.toLowerCase())).toList();

        return SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 30),
          child: Center(
            child: Container(
              constraints: const BoxConstraints(maxWidth: 1100),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildHeader(context),
                  const SizedBox(height: 25),
                  _buildSearchBar(),
                  const SizedBox(height: 30),

                  searchQuery.isNotEmpty 
                    ? _buildSearchResults(filteredProducts)
                    : Column(
                        children: [
                          _buildStatCards(context, allProducts.length, lowStockCount),
                          const SizedBox(height: 40),
                          _buildRecentHistorySection(),
                        ],
                      ),
                ],
              ),
            ),
          ),
        );
      }
    );
  }

  Widget _buildSearchBar() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)],
      ),
      child: TextField(
        controller: _searchController,
        onChanged: (value) => setState(() => searchQuery = value),
        decoration: InputDecoration(
          hintText: "Search product in inventory...",
          border: InputBorder.none,
          icon: const Icon(Icons.search, color: Colors.blue),
          suffixIcon: searchQuery.isNotEmpty 
            ? IconButton(icon: const Icon(Icons.clear, size: 18), onPressed: () {
                _searchController.clear();
                setState(() => searchQuery = "");
              }) 
            : null,
        ),
      ),
    );
  }

  Widget _buildSearchResults(List<ProductModel> results) {
    if (results.isEmpty) return const Center(child: Padding(padding: EdgeInsets.all(20), child: Text("No products found!")));
    
    return Container(
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
      child: ListView.builder(
        shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        itemCount: results.length,
        itemBuilder: (context, index) {
          final p = results[index];
          bool isLow = p.stockCount < p.minStockLevel;
          return ListTile(
            title: Text(p.name, style: const TextStyle(fontWeight: FontWeight.bold)),
            subtitle: Text("Category: ${p.category} | Alert: ${p.minStockLevel}"),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text("${p.stockCount}", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: isLow ? Colors.red : Colors.green)),
                const SizedBox(width: 10),
                IconButton(icon: const Icon(Icons.edit, size: 20), onPressed: () => _showEditDialog(context, p)),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const Text("Store & Inventory", style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
        ElevatedButton.icon(
          onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const StoreEntryScreen())),
          icon: const Icon(Icons.swap_horiz), 
          label: const Text("Product In/Out"),
          style: ElevatedButton.styleFrom(backgroundColor: Colors.blue[800], foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15)),
        ),
      ],
    );
  }

  Widget _buildStatCards(BuildContext context, int total, int low) {
    return GridView.count(
      shrinkWrap: true,
      crossAxisCount: 3,
      crossAxisSpacing: 25,
      mainAxisSpacing: 25,
      childAspectRatio: 1.8,
      physics: const NeverScrollableScrollPhysics(),
      children: [
        StatCard(
          title: "Total Items", 
          value: total.toString(), 
          subtitle: "All Stock", 
          icon: Icons.inventory_2, 
          color: Colors.blue,
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const ProductInventoryScreen())),
        ),
        StatCard(
          title: "Low Stock Alerts", 
          value: low.toString(), 
          subtitle: "Urgent Restock", 
          icon: Icons.warning_amber, 
          color: Colors.orange,
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const LowStockScreen())),
        ),
        StatCard(
          title: "Complete Order", 
          value: "View", 
          subtitle: "History Log", 
          icon: Icons.history, 
          color: Colors.teal,
          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const OrderHistoryScreen())),
        ),
      ],
    );
  }

  Widget _buildRecentHistorySection() {
    return Container(
      padding: const EdgeInsets.all(25),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 20)]),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text("Recent Transactions History", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const Divider(height: 40),
          StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance.collection('inventory_transactions').orderBy('timestamp', descending: true).limit(10).snapshots(),
            builder: (context, snapshot) {
              if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
              final logs = snapshot.data!.docs;

              if (logs.isEmpty) return const Padding(padding: EdgeInsets.all(20), child: Text("No transaction history found."));

              return SizedBox(
                width: double.infinity,
                child: DataTable(
                  headingRowColor: MaterialStateProperty.all(Colors.grey[50]),
                  columns: const [
                    DataColumn(label: Text('Date')),
                    DataColumn(label: Text('Product')),
                    DataColumn(label: Text('Qty')),
                    DataColumn(label: Text('Type')),
                  ],
                  rows: logs.map((doc) {
                    final data = doc.data() as Map<String, dynamic>;
                    bool isOut = data['type'] == 'outStock';
                    return DataRow(cells: [
                      DataCell(Text(DateFormat('dd/MM HH:mm').format((data['timestamp'] as Timestamp).toDate()))),
                      DataCell(Text(data['productName'] ?? "N/A", style: const TextStyle(fontWeight: FontWeight.bold))),
                      DataCell(Text(data['quantity'].toString(), style: TextStyle(color: isOut ? Colors.red : Colors.green, fontWeight: FontWeight.bold))),
                      DataCell(
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                          decoration: BoxDecoration(color: (isOut ? Colors.red : Colors.green).withOpacity(0.1), borderRadius: BorderRadius.circular(5)),
                          child: Text(isOut ? "OUT" : "IN", style: TextStyle(color: isOut ? Colors.red : Colors.green, fontSize: 10, fontWeight: FontWeight.bold)),
                        )
                      ),
                    ]);
                  }).toList(),
                ),
              );
            }
          ),
        ],
      ),
    );
  }
}
