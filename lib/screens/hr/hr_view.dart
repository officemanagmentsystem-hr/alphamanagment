import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:intl/intl.dart';
import '../../widgets/stat_card.dart';
import '../../widgets/add_data_modal.dart';
import 'employee_list_view.dart';
import 'employee_detail_view.dart';
import 'attendance_management_view.dart';

class HRView extends StatefulWidget {
  const HRView({super.key});

  @override
  State<HRView> createState() => _HRViewState();
}

class _HRViewState extends State<HRView> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  String searchQuery = "";

  @override
  Widget build(BuildContext context) {
    String today = DateFormat('yyyy-MM-dd').format(DateTime.now());

    return StreamBuilder<QuerySnapshot>(
      stream: _firestore.collection('employees').snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

        final List<Map<String, dynamic>> employees = snapshot.data!.docs.map((doc) {
          Map<String, dynamic> data = doc.data() as Map<String, dynamic>;
          data['id'] = doc.id;

          // আজকের তারিখের সাথে ম্যাচ না করলে স্ট্যাটাস 'Not Marked' দেখাবে
          if (data['today_date'] != today) {
            data['today_status'] = "Not Marked";
          }
          
          return data;
        }).toList();

        final filteredEmployees = employees.where((emp) {
          String name = emp['name']?.toString().toLowerCase() ?? "";
          String id = emp['empId']?.toString().toLowerCase() ?? "";
          return name.contains(searchQuery.toLowerCase()) || id.contains(searchQuery.toLowerCase());
        }).toList();

        return SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 40, vertical: 30),
          child: Center(
            child: Container(
              constraints: const BoxConstraints(maxWidth: 1100),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildHeader(context),
                  const SizedBox(height: 30),
                  _buildStatCards(employees),
                  const SizedBox(height: 30),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(flex: 2, child: _buildDirectorySection(filteredEmployees)),
                      const SizedBox(width: 25),
                      Expanded(flex: 1, child: _buildAttendanceChart(employees)),
                    ],
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildHeader(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text("HR Management", style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: Color(0xFF2B3350))),
            Text("Real-time employee tracking dashboard", style: TextStyle(color: Colors.grey)),
          ],
        ),
        ElevatedButton.icon(
          onPressed: () => showDialog(
            context: context,
            builder: (context) => AddDataModal(
              title: "Employee",
              onSave: (data) async {
                await _firestore.collection('employees').add({
                  ...data,
                  "join_date": DateFormat('yyyy-MM-dd').format(DateTime.now()),
                  "createdAt": FieldValue.serverTimestamp(),
                });
              },
            ),
          ),
          icon: const Icon(Icons.person_add_alt_1),
          label: const Text("Hire New Employee"),
          style: ElevatedButton.styleFrom(
            backgroundColor: Colors.blue[700],
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 25, vertical: 18),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          ),
        ),
      ],
    );
  }

  Widget _buildStatCards(List<Map<String, dynamic>> employees) {
    int present = employees.where((e) => ["Present", "Late", "Evening", "Night"].contains(e['today_status'])).length;
    int leave = employees.where((e) => ["Leave", "Gov Offday", "Off Day"].contains(e['today_status'])).length;
    double performance = employees.isEmpty ? 0 : (present / employees.length) * 100;

    return Row(
      children: [
        Expanded(child: _statItem("Total Staff", employees.length.toString(), "Registered", Icons.people, Colors.blue, () {
           Navigator.push(context, MaterialPageRoute(builder: (context) => EmployeeListView(employees: employees, initialFilter: "All")));
        })),
        const SizedBox(width: 15),
        Expanded(child: _statItem("Present Today", present.toString(), "In Office", Icons.check_circle, Colors.green, () {
           Navigator.push(context, MaterialPageRoute(builder: (context) => EmployeeListView(employees: employees, initialFilter: "Active")));
        })),
        const SizedBox(width: 15),
        Expanded(child: _statItem("On Leave Today", leave.toString(), "Away", Icons.event_busy, Colors.orange, () {
           Navigator.push(context, MaterialPageRoute(builder: (context) => EmployeeListView(employees: employees, initialFilter: "On Leave")));
        })),
        const SizedBox(width: 15),
        Expanded(child: _statItem("Performance", "${performance.toInt()}%", performance > 80 ? "Excellent" : "Average", Icons.trending_up, Colors.purple, () {})),
      ],
    );
  }

  Widget _statItem(String title, String val, String sub, IconData icon, Color color, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(15),
      child: StatCard(title: title, value: val, subtitle: sub, icon: icon, color: color),
    );
  }

  Widget _buildAttendanceChart(List<Map<String, dynamic>> employees) {
    int present = employees.where((e) => ["Present", "Late", "Evening", "Night"].contains(e['today_status'])).length;
    int absent = employees.where((e) => e['today_status'] == "Absent").length;
    int leave = employees.where((e) => ["Leave", "Gov Offday", "Off Day"].contains(e['today_status'])).length;
    int notMarked = employees.length - (present + absent + leave);
    
    return InkWell(
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const AttendanceManagementView())),
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.all(25),
        decoration: BoxDecoration(
          color: Colors.white, 
          borderRadius: BorderRadius.circular(20), 
          boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10)],
          border: Border.all(color: Colors.blue.withOpacity(0.05))
        ),
        child: Column(
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text("Today's Presence", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                const Icon(Icons.edit_calendar, size: 18, color: Colors.blue),
              ],
            ),
            const SizedBox(height: 20),
            SizedBox(
              height: 150,
              child: PieChart(
                PieChartData(
                  sections: [
                    PieChartSectionData(value: present.toDouble(), color: Colors.green, title: present > 0 ? '$present' : '', radius: 40, titleStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                    PieChartSectionData(value: absent.toDouble(), color: Colors.red, title: absent > 0 ? '$absent' : '', radius: 40, titleStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                    PieChartSectionData(value: leave.toDouble(), color: Colors.orange, title: leave > 0 ? '$leave' : '', radius: 40, titleStyle: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                    PieChartSectionData(value: notMarked.toDouble(), color: Colors.grey.shade200, title: notMarked > 0 ? '$notMarked' : '', radius: 40, titleStyle: const TextStyle(color: Colors.black54, fontWeight: FontWeight.bold)),
                  ],
                  centerSpaceRadius: 35,
                ),
              ),
            ),
            const SizedBox(height: 25),
            _chartLabel("Present", Colors.green, present),
            _chartLabel("Absent", Colors.red, absent),
            _chartLabel("Leave/Off", Colors.orange, leave),
            _chartLabel("Not Marked", Colors.grey, notMarked),
          ],
        ),
      ),
    );
  }

  Widget _chartLabel(String text, Color color, int count) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(width: 10, height: 10, decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
              const SizedBox(width: 10),
              Text(text, style: const TextStyle(fontSize: 13, color: Colors.blueGrey)),
            ],
          ),
          Text(count.toString(), style: const TextStyle(fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }

  Widget _buildDirectorySection(List<Map<String, dynamic>> filteredEmployees) {
    return Container(
      padding: const EdgeInsets.all(25),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10)]),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text("Staff Directory", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              SizedBox(
                width: 300,
                child: TextField(
                  onChanged: (v) => setState(() => searchQuery = v),
                  decoration: InputDecoration(
                    hintText: "Search name or ID...",
                    prefixIcon: const Icon(Icons.search, size: 20),
                    filled: true, fillColor: Colors.grey.shade50,
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                    isDense: true,
                  ),
                ),
              ),
            ],
          ),
          const Divider(height: 40),
          _buildEmployeeTable(filteredEmployees),
        ],
      ),
    );
  }

  Widget _buildEmployeeTable(List<Map<String, dynamic>> filteredEmployees) {
    return SizedBox(
      width: double.infinity,
      child: DataTable(
        headingRowColor: WidgetStateProperty.all(Colors.grey.shade50),
        columns: const [
          DataColumn(label: Text('ID No')),
          DataColumn(label: Text('Employee')),
          DataColumn(label: Text('Today Status')),
          DataColumn(label: Text('Action')),
        ],
        rows: filteredEmployees.map((emp) {
          return DataRow(cells: [
            DataCell(Text(emp['empId'] ?? "N/A", style: const TextStyle(fontWeight: FontWeight.bold))),
            DataCell(
              InkWell(
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => EmployeeDetailView(employee: emp))),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(emp['name'] ?? "N/A", style: const TextStyle(color: Colors.blue, fontWeight: FontWeight.bold)),
                    Text(emp['dept'] ?? "", style: const TextStyle(fontSize: 10, color: Colors.grey)),
                  ],
                ),
              )
            ),
            DataCell(_buildStatusBadge(emp['today_status'] ?? "Not Marked")),
            DataCell(
              IconButton(icon: const Icon(Icons.arrow_forward_ios, size: 14, color: Colors.grey), onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (context) => EmployeeDetailView(employee: emp)))),
            ),
          ]);
        }).toList(),
      ),
    );
  }

  Widget _buildStatusBadge(String status) {
    Color color;
    switch (status) {
      case "Present": case "Evening": case "Night": color = Colors.green; break;
      case "Late": color = Colors.orange; break;
      case "Absent": color = Colors.red; break;
      case "Leave": case "Gov Offday": case "Off Day": color = Colors.blue; break;
      default: color = Colors.grey;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(20)),
      child: Text(status == "Not Marked" ? "Pending" : status, style: TextStyle(color: color, fontSize: 10, fontWeight: FontWeight.bold)),
    );
  }
}
