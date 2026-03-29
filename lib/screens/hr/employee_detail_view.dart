import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'attendance_history_view.dart';

class EmployeeDetailView extends StatefulWidget {
  final Map<String, dynamic> employee;
  const EmployeeDetailView({super.key, required this.employee});

  @override
  State<EmployeeDetailView> createState() => _EmployeeDetailViewState();
}

class _EmployeeDetailViewState extends State<EmployeeDetailView> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final ImagePicker _picker = ImagePicker();

  Future<void> _pickAndUploadImage(String id) async {
    final XFile? image = await _picker.pickImage(source: ImageSource.gallery, imageQuality: 50);
    if (image != null) {
      await _firestore.collection('employees').doc(id).update({
        'profile_image': image.path,
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Profile image updated!")));
      }
    }
  }

  Future<void> _printCV(Map<String, dynamic> data) async {
    final pdf = pw.Document();
    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (pw.Context context) {
          return pw.Padding(
            padding: const pw.EdgeInsets.all(30),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.start,
              children: [
                pw.Center(child: pw.Text("EMPLOYEE CURRICULUM VITAE", style: pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold))),
                pw.Divider(),
                pw.SizedBox(height: 20),
                pw.Text("Full Name: ${data['name']}", style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
                pw.Text("Employee ID: ${data['empId'] ?? 'N/A'}"),
                pw.Text("Position: ${data['role'] ?? 'N/A'}"),
                pw.SizedBox(height: 20),
                pw.Text("PERSONAL INFORMATION", style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                pw.Text("Father's Name: ${data['father_name'] ?? 'N/A'}"),
                pw.Text("Mother's Name: ${data['mother_name'] ?? 'N/A'}"),
                pw.Text("Date of Birth: ${data['dob'] ?? 'N/A'}"),
                pw.Text("Blood Group: ${data['bloodGroup'] ?? 'N/A'}"),
                pw.Text("NID/Passport: ${data['nid'] ?? 'N/A'}"),
                pw.SizedBox(height: 20),
                pw.Text("CONTACT DETAILS", style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
                pw.Text("Phone: ${data['phone'] ?? 'N/A'}"),
                pw.Text("Email: ${data['email'] ?? 'N/A'}"),
                pw.Text("Address: ${data['present_address'] ?? 'N/A'}"),
              ],
            ),
          );
        },
      ),
    );
    await Printing.layoutPdf(onLayout: (format) async => pdf.save());
  }

  void _showEditDialog(Map<String, dynamic> data) {
    final controllers = {
      "name": TextEditingController(text: data['name']),
      "role": TextEditingController(text: data['role']),
      "phone": TextEditingController(text: data['phone']),
      "email": TextEditingController(text: data['email']),
      "bloodGroup": TextEditingController(text: data['bloodGroup']),
      "present_address": TextEditingController(text: data['present_address']),
    };

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Edit Basic Info"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: controllers.entries.map((e) => TextField(
            controller: e.value,
            decoration: InputDecoration(labelText: e.key.toUpperCase()),
          )).toList(),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
          ElevatedButton(
            onPressed: () async {
              Map<String, dynamic> updateData = {};
              controllers.forEach((key, c) => updateData[key] = c.text);
              await _firestore.collection('employees').doc(data['id']).update(updateData);
              if (mounted) Navigator.pop(context);
            }, 
            child: const Text("Update")
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    String currentMonth = DateFormat('yyyy-MM').format(DateTime.now());

    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FA),
      appBar: AppBar(
        title: const Text("Employee Portfolio"),
        backgroundColor: Colors.white, foregroundColor: Colors.black, elevation: 1,
        actions: [
          StreamBuilder<DocumentSnapshot>(
            stream: _firestore.collection('employees').doc(widget.employee['id']).snapshots(),
            builder: (context, snapshot) {
              if (!snapshot.hasData) return const SizedBox();
              var data = snapshot.data!.data() as Map<String, dynamic>;
              return IconButton(icon: const Icon(Icons.picture_as_pdf), onPressed: () => _printCV(data));
            }
          ),
        ],
      ),
      body: StreamBuilder<DocumentSnapshot>(
        stream: _firestore.collection('employees').doc(widget.employee['id']).snapshots(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
          var data = snapshot.data!.data() as Map<String, dynamic>;
          data['id'] = snapshot.data!.id;

          return StreamBuilder<QuerySnapshot>(
            stream: _firestore.collection('employees').doc(data['id'])
                .collection('attendance_logs')
                .where('date', isGreaterThanOrEqualTo: "$currentMonth-01")
                .snapshots(),
            builder: (context, attSnapshot) {
              int totalDays = attSnapshot.hasData ? attSnapshot.data!.docs.length : 0;
              int presentDays = attSnapshot.hasData ? attSnapshot.data!.docs.where((d) => ["Present", "Evening", "Night"].contains(d['status'])).length : 0;
              double perfRate = totalDays == 0 ? 0 : (presentDays / totalDays) * 100;

              return SingleChildScrollView(
                padding: const EdgeInsets.all(25),
                child: Column(
                  children: [
                    _buildProfileHeader(data, perfRate.toInt()),
                    const SizedBox(height: 25),
                    _buildInfoCard("Personal Information", [
                      _infoRow(Icons.person, "Name (Bangla)", data['name'] ?? "N/A"),
                      _infoRow(Icons.person_outline, "Name (English)", data['name_en'] ?? "N/A"),
                      _infoRow(Icons.family_restroom, "Father's Name", data['father_name'] ?? "N/A"),
                      _infoRow(Icons.calendar_today, "DOB", data['dob'] ?? "N/A"),
                      _infoRow(Icons.bloodtype, "Blood Group", data['bloodGroup'] ?? "N/A", valueColor: Colors.red),
                      _infoRow(Icons.article, "NID / Passport", data['nid'] ?? "N/A"),
                    ]),
                    const SizedBox(height: 20),
                    _buildInfoCard("Contact & Address", [
                      _infoRow(Icons.phone_android, "Mobile", data['phone'] ?? "N/A"),
                      _infoRow(Icons.email, "Email", data['email'] ?? "N/A"),
                      _infoRow(Icons.home, "Address", data['present_address'] ?? "N/A"),
                    ]),
                  ],
                ),
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildProfileHeader(Map<String, dynamic> data, int rate) {
    return Container(
      padding: const EdgeInsets.all(30),
      decoration: BoxDecoration(
        gradient: const LinearGradient(colors: [Color(0xFF0984E3), Color(0xFF74B9FF)]),
        borderRadius: BorderRadius.circular(25),
      ),
      child: Row(
        children: [
          Stack(
            children: [
              CircleAvatar(
                radius: 50, backgroundColor: Colors.white,
                child: CircleAvatar(
                  radius: 46, backgroundColor: Colors.blue.shade50,
                  backgroundImage: data['profile_image'] != null 
                    ? (data['profile_image'].startsWith('http') ? NetworkImage(data['profile_image']) : FileImage(File(data['profile_image'])) as ImageProvider)
                    : null,
                  child: data['profile_image'] == null ? const Icon(Icons.person, size: 55, color: Colors.blue) : null,
                ),
              ),
              Positioned(
                bottom: 0, right: 0,
                child: InkWell(
                  onTap: () => _pickAndUploadImage(data['id']),
                  child: const CircleAvatar(radius: 15, backgroundColor: Colors.white, child: Icon(Icons.camera_alt, size: 16, color: Colors.blue)),
                ),
              )
            ],
          ),
          const SizedBox(width: 25),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(data['name'] ?? "N/A", style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white)),
                Text(data['role'] ?? "N/A", style: const TextStyle(color: Colors.white70, fontSize: 14)),
                const SizedBox(height: 15),
                Row(
                  children: [
                    _headerActionBtn(Icons.edit, "Edit", () => _showEditDialog(data)),
                    const SizedBox(width: 10),
                    _headerActionBtn(Icons.auto_graph, "Performance: $rate%", () => Navigator.push(context, MaterialPageRoute(builder: (context) => AttendanceHistoryView(employee: data)))),
                  ],
                )
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _headerActionBtn(IconData icon, String label, VoidCallback onTap) {
    return InkWell(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        decoration: BoxDecoration(color: Colors.white.withOpacity(0.2), borderRadius: BorderRadius.circular(12)),
        child: Row(
          children: [
            Icon(icon, color: Colors.white, size: 14),
            const SizedBox(width: 5),
            Text(label, style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11)),
          ],
        ),
      ),
    );
  }

  Widget _buildInfoCard(String title, List<Widget> children) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(25),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 10)]),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Colors.blueGrey)),
        const Divider(height: 30),
        ...children,
      ]),
    );
  }

  Widget _infoRow(IconData icon, String label, String value, {Color? valueColor}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(icon, size: 18, color: Colors.blueGrey.shade100),
        const SizedBox(width: 15),
        SizedBox(width: 120, child: Text(label, style: const TextStyle(color: Colors.blueGrey, fontSize: 13))),
        const Text(" :  ", style: TextStyle(color: Colors.blueGrey)),
        Expanded(child: Text(value, style: TextStyle(fontWeight: FontWeight.bold, color: valueColor ?? Colors.black87, fontSize: 13))),
      ]),
    );
  }
}
