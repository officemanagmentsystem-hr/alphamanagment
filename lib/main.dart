import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'firebase_options.dart';
// import 'services/db_initializer.dart'; // এখন আর প্রয়োজন নেই
import 'widgets/sidebar.dart';
import 'screens/dashboard/dashboard_view.dart';
import 'screens/hr/hr_view.dart';
import 'screens/store/store_view.dart';
import 'screens/accounts/accounts_view.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );
  
  // এই লাইনটি কমেন্ট করা হলো যাতে প্রতিবার রিফ্রেশে স্টক রিসেট না হয়।
  // await DatabaseInitializer.setupCollections();
  
  runApp(const OfficeApp());
}

class OfficeApp extends StatelessWidget {
  const OfficeApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'Alpha Broadway Management',
      theme: ThemeData(
        scaffoldBackgroundColor: const Color(0xFFF3F7FB),
        fontFamily: 'Poppins',
        useMaterial3: true,
      ),
      home: const MainLayout(),
    );
  }
}

class MainLayout extends StatefulWidget {
  const MainLayout({super.key});

  @override
  State<MainLayout> createState() => _MainLayoutState();
}

class _MainLayoutState extends State<MainLayout> {
  String currentSection = "Dashboard";

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Row(
        children: [
          Sidebar(
            activeSection: currentSection,
            onSectionSelect: (name) {
              setState(() => currentSection = name);
            },
          ),
          Expanded(
            child: AnimatedSwitcher(
              duration: const Duration(milliseconds: 400),
              transitionBuilder: (Widget child, Animation<double> animation) {
                return FadeTransition(opacity: animation, child: child);
              },
              child: _buildBody(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBody() {
    switch (currentSection) {
      case "Dashboard":
        return DashboardView(
          key: const ValueKey("Dashboard"),
          onCardClick: (sectionName) {
            setState(() => currentSection = sectionName);
          },
        );
      case "HR":
        return const HRView(key: ValueKey("HR"));
      case "Store":
        return const StoreView(key: ValueKey("Store"));
      case "Accounts":
        return const AccountsView(key: ValueKey("Accounts"));
      case "Settings":
        return const Center(
          key: ValueKey("Settings"),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.settings, size: 80, color: Colors.blueGrey),
              SizedBox(height: 20),
              Text("System Settings", style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
              Text("Manage your office configurations here", style: TextStyle(color: Colors.grey)),
            ],
          ),
        );
      default:
        return DashboardView(
          onCardClick: (sectionName) {
            setState(() => currentSection = sectionName);
          },
        );
    }
  }
}
