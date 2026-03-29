import 'package:flutter/material.dart';
import 'employee_detail_view.dart';

class EmployeeListView extends StatefulWidget {
  final List<Map<String, dynamic>> employees;
  final String initialFilter; 

  const EmployeeListView({
    super.key, 
    required this.employees, 
    this.initialFilter = "All"
  });

  @override
  State<EmployeeListView> createState() => _EmployeeListViewState();
}

class _EmployeeListViewState extends State<EmployeeListView> {
  late String selectedFilter;
  String searchQuery = "";

  @override
  void initState() {
    super.initState();
    selectedFilter = widget.initialFilter;
  }

  // স্ট্যাটাস ম্যাপিং ফাংশন
  String _getDisplayStatus(String? todayStatus) {
    if (["Present", "Late", "Evening", "Night"].contains(todayStatus)) {
      return "Active";
    } else if (["Leave", "Gov Offday", "Off Day"].contains(todayStatus)) {
      return "On Leave";
    } else if (todayStatus == "Absent") {
      return "Absent";
    }
    return "Not Marked";
  }

  Color _getStatusColor(String displayStatus) {
    switch (displayStatus) {
      case "Active": return Colors.green;
      case "On Leave": return Colors.orange;
      case "Absent": return Colors.red;
      default: return Colors.grey;
    }
  }

  @override
  Widget build(BuildContext context) {
    String currentMonth = DateTime.now().toString().substring(0, 7);

    var filteredList = widget.employees.where((emp) {
      String todayStatus = emp['today_status'] ?? "Not Marked";
      String displayStatus = _getDisplayStatus(todayStatus);

      bool matchesFilter = true;
      if (selectedFilter == "Active") {
        matchesFilter = displayStatus == "Active";
      } else if (selectedFilter == "On Leave") {
        matchesFilter = displayStatus == "On Leave";
      } else if (selectedFilter == "New Joinees") {
        matchesFilter = emp['join_date'].toString().contains(currentMonth);
      }

      bool matchesSearch = emp['name'].toString().toLowerCase().contains(searchQuery.toLowerCase()) || 
                           emp['empId'].toString().toLowerCase().contains(searchQuery.toLowerCase());
      
      return matchesFilter && matchesSearch;
    }).toList();

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FD),
      appBar: AppBar(
        title: Text("$selectedFilter Employees", style: const TextStyle(fontWeight: FontWeight.bold)),
        elevation: 0, backgroundColor: Colors.white, foregroundColor: Colors.black,
      ),
      body: Column(
        children: [
          _buildFilterTabs(),
          _buildSearchBar(),
          Expanded(
            child: filteredList.isEmpty 
              ? const Center(child: Text("No records found for today"))
              : _buildEmployeeList(filteredList),
          ),
        ],
      ),
    );
  }

  Widget _buildFilterTabs() {
    return Container(
      height: 60,
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: const EdgeInsets.symmetric(horizontal: 20),
        children: [
          _filterChip("All"),
          _filterChip("Active"),
          _filterChip("On Leave"),
          _filterChip("New Joinees"),
        ],
      ),
    );
  }

  Widget _filterChip(String label) {
    bool isSelected = selectedFilter == label;
    return GestureDetector(
      onTap: () => setState(() => selectedFilter = label),
      child: Container(
        margin: const EdgeInsets.only(right: 10),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        decoration: BoxDecoration(
          color: isSelected ? Colors.blue : Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: isSelected ? Colors.blue : Colors.grey.shade300),
        ),
        child: Text(label, style: TextStyle(color: isSelected ? Colors.white : Colors.black, fontWeight: FontWeight.bold)),
      ),
    );
  }

  Widget _buildSearchBar() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
      child: TextField(
        onChanged: (v) => setState(() => searchQuery = v),
        decoration: InputDecoration(
          hintText: "Search by Name or ID...",
          prefixIcon: const Icon(Icons.search),
          filled: true, fillColor: Colors.white,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(15), borderSide: BorderSide.none),
          isDense: true,
        ),
      ),
    );
  }

  Widget _buildEmployeeList(List<Map<String, dynamic>> list) {
    return ListView.builder(
      padding: const EdgeInsets.symmetric(horizontal: 20),
      itemCount: list.length,
      itemBuilder: (context, index) {
        final emp = list[index];
        String displayStatus = _getDisplayStatus(emp['today_status']);
        Color statusColor = _getStatusColor(displayStatus);

        return Card(
          elevation: 0,
          margin: const EdgeInsets.only(bottom: 10),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15), side: BorderSide(color: Colors.grey.shade100)),
          child: ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 15, vertical: 5),
            leading: CircleAvatar(
              backgroundColor: Colors.blue.shade50,
              child: Text(emp['name'][0], style: const TextStyle(color: Colors.blue, fontWeight: FontWeight.bold)),
            ),
            title: Text(emp['name'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
            subtitle: Text("${emp['empId'] ?? 'N/A'} | ${emp['dept'] ?? 'N/A'}", style: const TextStyle(fontSize: 12)),
            trailing: Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(color: statusColor.withOpacity(0.1), borderRadius: BorderRadius.circular(20)),
              child: Text(displayStatus, style: TextStyle(color: statusColor, fontSize: 10, fontWeight: FontWeight.bold)),
            ),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => EmployeeDetailView(employee: emp))),
          ),
        );
      },
    );
  }
}
