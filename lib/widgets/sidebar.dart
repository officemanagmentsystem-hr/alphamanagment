import 'package:flutter/material.dart';

class Sidebar extends StatelessWidget {
  final String activeSection;
  final Function(String) onSectionSelect;

  const Sidebar({
    super.key,
    required this.activeSection,
    required this.onSectionSelect
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.all(20), // ভাসমান ডিজাইন
      width: 100,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 20,
              offset: const Offset(0, 10)
          )
        ],
      ),
      child: Column(
        children: [
          const SizedBox(height: 30),

          // --- লোগো সেকশন ---
          GestureDetector(
            onTap: () => onSectionSelect("Dashboard"),
            child: Container(
              padding: const EdgeInsets.all(5),
              decoration: BoxDecoration(
                color: Colors.blue.withOpacity(0.05),
                shape: BoxShape.circle,
              ),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(5),
                child: Image.asset(
                  'assets/logo.png',
                  width: 80,
                  height: 80,
                  fit: BoxFit.contain,
                  errorBuilder: (context, error, stackTrace) => const Icon(
                      Icons.business_center,
                      color: Colors.blue,
                      size: 30
                  ),
                ),
              ),
            ),
          ),

          const SizedBox(height: 10),

          // মেনু অপশনগুলো - এখানে এররগুলো ফিক্স করা হয়েছে
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                children: [
                  _menuItem(Icons.dashboard_outlined, "Dashboard"),
                  _menuItem(Icons.account_balance_wallet_outlined, "Accounts"),
                  _menuItem(Icons.people_outline, "HR"),
                  _menuItem(Icons.shopping_cart_outlined, "Store"),
                  _menuItem(Icons.call, "CALL CENTER"),
                  _menuItem(Icons.build, "NOC"), 
                  _menuItem(Icons.home_repair_service_outlined, "TECHNICIAN"), 
                  _menuItem(Icons.settings_outlined, "Settings"),
                ],
              ),
            ),
          ),

          // ডার্ক মোড সুইচ
          const Text("Dark Mode", style: TextStyle(fontSize: 10, color: Colors.grey)),
          const SizedBox(height: 5),
          Transform.scale(
            scale: 0.7,
            child: Switch(
              value: false,
              onChanged: (v) {},
              activeColor: Colors.blue,
            ),
          ),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _menuItem(IconData icon, String name) {
    bool isActive = activeSection == name;

    return GestureDetector(
      onTap: () => onSectionSelect(name),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.symmetric(vertical: 15),
        decoration: BoxDecoration(
          border: isActive
              ? const Border(right: BorderSide(color: Colors.redAccent, width: 3))
              : null,
        ),
        child: Column(
          children: [
            Icon(
                icon,
                color: isActive ? Colors.redAccent : Colors.grey[400],
                size: 24
            ),
            const SizedBox(height: 4),
            Text(
              name,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 9, 
                color: isActive ? Colors.redAccent : Colors.grey[400],
                fontWeight: isActive ? FontWeight.bold : FontWeight.normal,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
