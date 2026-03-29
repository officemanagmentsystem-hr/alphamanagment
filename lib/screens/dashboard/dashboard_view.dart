import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../widgets/stat_card.dart';
import 'charts_section.dart';

class DashboardView extends StatelessWidget {
  final Function(String)? onCardClick;

  const DashboardView({super.key, this.onCardClick});

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 30),
      child: Center(
        child: Container(
          constraints: const BoxConstraints(maxWidth: 1100),
          child: Column(
            children: [
              const Text(
                  "Office Management System",
                  style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Color(0xFF2B3350))
              ),
              const SizedBox(height: 40),

              StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance.collection('employees').snapshots(),
                builder: (context, empSnapshot) {
                  int hrCount = empSnapshot.hasData ? empSnapshot.data!.docs.length : 0;

                  return StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance.collection('products').snapshots(),
                    builder: (context, prodSnapshot) {
                      int totalStock = 0;
                      if (prodSnapshot.hasData) {
                        for (var doc in prodSnapshot.data!.docs) {
                          totalStock += (doc.data() as Map<String, dynamic>)['stockCount'] as int? ?? 0;
                        }
                      }

                      return GridView.count(
                        shrinkWrap: true,
                        crossAxisCount: 3,
                        crossAxisSpacing: 25,
                        mainAxisSpacing: 25,
                        childAspectRatio: 2.1,
                        physics: const NeverScrollableScrollPhysics(),
                        children: [
                          StatCard(
                            title: "ACCOUNTS",
                            value: "Upcoming",
                            subtitle: "TOTAL EXPENSES",
                            icon: Icons.account_balance_wallet,
                            color: const Color(0xFF4A90E2),
                            onTap: () => onCardClick?.call("Accounts"),
                          ),
                          StatCard(
                            title: "HR",
                            value: hrCount.toString(),
                            subtitle: "TOTAL EMPLOYEES",
                            icon: Icons.person,
                            color: const Color(0xFF7ED321),
                            onTap: () => onCardClick?.call("HR"),
                          ),
                          StatCard(
                            title: "STORE",
                            value: totalStock.toString(),
                            subtitle: "TOTAL QUANTITY",
                            icon: Icons.shopping_cart,
                            color: const Color(0xFFF5A623),
                            onTap: () => onCardClick?.call("Store"),
                          ),
                          StatCard(
                            title: "CALL CENTER",
                            value: "Upcoming",
                            subtitle: "OPEN TICKETS",
                            icon: Icons.headset_mic,
                            color: const Color(0xFF9192E8),
                            onTap: () => onCardClick?.call("Dashboard"),
                          ),
                          StatCard(
                            title: "NOC",
                            value: "Upcoming",
                            subtitle: "SYSTEM HEALTH",
                            icon: Icons.lan,
                            color: const Color(0xFF50C2B3),
                            onTap: () => onCardClick?.call("Dashboard"),
                          ),
                          StatCard(
                            title: "TECHNICIAN",
                            value: "Upcoming",
                            subtitle: "ACTIVE TASKS",
                            icon: Icons.build,
                            color: const Color(0xFFF8E71C),
                            onTap: () => onCardClick?.call("Dashboard"),
                          ),
                        ],
                      );
                    }
                  );
                }
              ),
              const SizedBox(height: 35),
              const ChartsSection(),
            ],
          ),
        ),
      ),
    );
  }
}
