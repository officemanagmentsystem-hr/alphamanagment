import 'package:flutter/material.dart';
import '../../widgets/stat_card.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../widgets/add_data_modal.dart';

class AccountsView extends StatefulWidget {
  const AccountsView({super.key});

  @override
  State<AccountsView> createState() => _AccountsViewState();
}

class _AccountsViewState extends State<AccountsView> {
  List<Map<String, dynamic>> transactions = [
    {"name": "Software Client", "cat": "Service", "amount": 8000.0, "status": "Completed"},
    {"name": "Office Rent", "cat": "Housing", "amount": -2500.0, "status": "Paid"},
    {"name": "Internet Bill", "cat": "Utilities", "amount": -120.0, "status": "Paid"},
  ];

  double totalRevenue = 542890;
  double totalExpense = 125890;

  // এখানে ডাটা টাইপ Map<String, dynamic> করা হলো
  void _addNewTransaction(Map<String, dynamic> data) {
    setState(() {
      double amount = double.tryParse(data['value']?.toString() ?? '0') ?? 0;

      transactions.insert(0, {
        "name": data['name'],
        "cat": data['sub'],
        "amount": amount,
        "status": "Completed"
      });

      if (amount > 0) {
        totalRevenue += amount;
      } else {
        totalExpense += amount.abs();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 30),
      child: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 1100),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text("Accounts & Finance", style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Color(0xFF2B3350))),
                  ElevatedButton.icon(
                    onPressed: () {
                      showDialog(
                        context: context,
                        builder: (context) => AddDataModal(
                          title: "Transaction",
                          onSave: (data) => _addNewTransaction(data), 
                        ),
                      );
                    },
                    icon: const Icon(Icons.add, size: 18),
                    label: const Text("Add Transaction"),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 30),
              GridView.count(
                shrinkWrap: true,
                crossAxisCount: 4,
                crossAxisSpacing: 20,
                mainAxisSpacing: 20,
                childAspectRatio: 1.4,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  StatCard(title: "TOTAL REVENUE", value: "\$${totalRevenue.toStringAsFixed(0)}", subtitle: "Cash Inflow", icon: Icons.trending_up, color: Colors.green),
                  StatCard(title: "TOTAL EXPENSES", value: "\$${totalExpense.toStringAsFixed(0)}", subtitle: "Cash Outflow", icon: Icons.trending_down, color: Colors.redAccent),
                  StatCard(title: "NET PROFIT", value: "\$${(totalRevenue - totalExpense).toStringAsFixed(0)}", subtitle: "This Month", icon: Icons.account_balance, color: Colors.blue),
                  const StatCard(title: "PENDING INVOICE", value: "24", subtitle: "Due Payments", icon: Icons.description, color: Colors.orange),
                ],
              ),
              const SizedBox(height: 35),
              Row(
                children: [
                  Expanded(flex: 2, child: _buildExpenseChart()),
                  const SizedBox(width: 20),
                  Expanded(flex: 1, child: _buildBudgetDistribution()),
                ],
              ),
              const SizedBox(height: 35),
              Container(
                padding: const EdgeInsets.all(25),
                decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text("Recent Transactions", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    const Divider(height: 40),
                    _buildTransactionTable(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTransactionTable() {
    return SizedBox(
      width: double.infinity,
      child: DataTable(
        columns: const [
          DataColumn(label: Text('Description')),
          DataColumn(label: Text('Category')),
          DataColumn(label: Text('Amount')),
          DataColumn(label: Text('Status')),
        ],
        rows: transactions.map((item) {
          bool isIncome = item['amount'] > 0;
          return DataRow(cells: [
            DataCell(Text(item['name'])),
            DataCell(Text(item['cat'])),
            DataCell(Text("${isIncome ? '+' : ''}\$${item['amount'].toString().replaceAll('-', '')}", style: TextStyle(color: isIncome ? Colors.green : Colors.red, fontWeight: FontWeight.bold))),
            DataCell(Text(item['status'])),
          ]);
        }).toList(),
      ),
    );
  }

  Widget _buildExpenseChart() {
    return Container(
      padding: const EdgeInsets.all(25),
      height: 350,
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
      child: const Center(child: Text("Chart Placeholder")),
    );
  }

  Widget _buildBudgetDistribution() {
    return Container(
      padding: const EdgeInsets.all(25),
      height: 350,
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
      child: const Center(child: Text("Distribution Placeholder")),
    );
  }
}
