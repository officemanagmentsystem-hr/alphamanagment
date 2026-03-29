import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

class AttendanceHistoryView extends StatefulWidget {
  final Map<String, dynamic> employee;
  const AttendanceHistoryView({super.key, required this.employee});

  @override
  State<AttendanceHistoryView> createState() => _AttendanceHistoryViewState();
}

class _AttendanceHistoryViewState extends State<AttendanceHistoryView> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  DateTime _selectedMonth = DateTime.now();

  // ডাটা সিংক্রোনাইজেশন লজিকসহ আপডেট ফাংশন
  Future<void> _updateAttendance(DateTime date, String status) async {
    String dateStr = DateFormat('yyyy-MM-dd').format(date);
    String today = DateFormat('yyyy-MM-dd').format(DateTime.now());
    
    DocumentReference empRef = _firestore.collection('employees').doc(widget.employee['id']);
    DocumentReference logRef = empRef.collection('attendance_logs').doc(dateStr);

    // ১. বিস্তারিত লগ সেভ করা
    await logRef.set({
      'date': dateStr,
      'status': status,
      'empId': widget.employee['id'],
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    // ২. যদি এটি আজকের তারিখ হয়, তবে মেইন এমপ্লয়ি ডকুমেন্টে (Today Status) আপডেট করা
    if (dateStr == today) {
      await empRef.update({
        'today_status': status,
        'today_date': dateStr,
      });
    }
  }

  void _showEditAttendanceDialog([DateTime? initialDate, String? initialStatus]) {
    DateTime date = initialDate ?? DateTime.now();
    String status = initialStatus ?? "Present";

    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text("Mark/Edit Attendance"),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                title: Text("Date: ${DateFormat('dd MMM yyyy').format(date)}"),
                trailing: const Icon(Icons.calendar_today),
                onTap: () async {
                  DateTime? picked = await showDatePicker(
                    context: context,
                    initialDate: date,
                    firstDate: DateTime(2020),
                    lastDate: DateTime.now(),
                  );
                  if (picked != null) setDialogState(() => date = picked);
                },
              ),
              DropdownButtonFormField<String>(
                value: status,
                decoration: const InputDecoration(labelText: "Status"),
                items: ["Present", "Absent", "Late", "Off Day", "Gov Offday", "Leave", "Evening", "Night"]
                    .map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
                onChanged: (v) => setDialogState(() => status = v!),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
            ElevatedButton(
              onPressed: () async {
                await _updateAttendance(date, status);
                if (mounted) Navigator.pop(context);
              },
              child: const Text("Save Record"),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _printAttendanceReport(List<QueryDocumentSnapshot> logs) async {
    final pdf = pw.Document();
    final String monthStr = DateFormat('MMMM yyyy').format(_selectedMonth);

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              pw.Header(
                level: 0,
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text("Attendance Report", style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold)),
                    pw.Text(monthStr),
                  ],
                ),
              ),
              pw.SizedBox(height: 20),
              pw.Text("Employee Name: ${widget.employee['name']}"),
              pw.Text("Employee ID: ${widget.employee['empId'] ?? 'N/A'}"),
              pw.SizedBox(height: 20),
              pw.TableHelper.fromTextArray(
                headers: ['Date', 'Status'],
                data: logs.map((doc) {
                  final data = doc.data() as Map<String, dynamic>;
                  return [data['date'], data['status']];
                }).toList(),
              ),
            ],
          );
        },
      ),
    );

    await Printing.layoutPdf(onLayout: (PdfPageFormat format) async => pdf.save());
  }

  @override
  Widget build(BuildContext context) {
    String monthPrefix = DateFormat('yyyy-MM').format(_selectedMonth);

    return StreamBuilder<QuerySnapshot>(
      stream: _firestore.collection('employees').doc(widget.employee['id'])
          .collection('attendance_logs')
          .where('date', isGreaterThanOrEqualTo: "$monthPrefix-01")
          .where('date', isLessThanOrEqualTo: "$monthPrefix-31")
          .orderBy('date', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        int mPresent = 0;
        int mAbsent = 0;
        int mLate = 0;
        List<QueryDocumentSnapshot> logs = [];

        if (snapshot.hasData) {
          logs = snapshot.data!.docs;
          for (var doc in logs) {
            String status = (doc.data() as Map<String, dynamic>)['status'] ?? "";
            if (["Present", "Evening", "Night"].contains(status)) mPresent++;
            if (status == "Absent") mAbsent++;
            if (status == "Late") mLate++;
          }
        }

        return Scaffold(
          backgroundColor: const Color(0xFFF4F7FA),
          appBar: AppBar(
            title: Text("${widget.employee['name']} - History"),
            backgroundColor: Colors.white,
            foregroundColor: Colors.black,
            elevation: 1,
            actions: [
              IconButton(
                icon: const Icon(Icons.print, color: Colors.blue),
                onPressed: logs.isEmpty ? null : () => _printAttendanceReport(logs),
                tooltip: "Print Monthly Report",
              ),
              IconButton(
                icon: const Icon(Icons.add_circle_outline),
                onPressed: () => _showEditAttendanceDialog(),
                tooltip: "Add Record",
              )
            ],
          ),
          body: SingleChildScrollView(
            padding: const EdgeInsets.all(25),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildSummaryCards(mPresent, mAbsent, mLate),
                const SizedBox(height: 30),
                _buildMonthPicker(),
                const SizedBox(height: 20),
                _buildAttendanceList(logs),
              ],
            ),
          ),
        );
      }
    );
  }

  Widget _buildMonthPicker() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 5),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(10)),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            icon: const Icon(Icons.chevron_left),
            onPressed: () => setState(() => _selectedMonth = DateTime(_selectedMonth.year, _selectedMonth.month - 1)),
          ),
          Text(
            DateFormat('MMMM yyyy').format(_selectedMonth),
            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          IconButton(
            icon: const Icon(Icons.chevron_right),
            onPressed: () => setState(() => _selectedMonth = DateTime(_selectedMonth.year, _selectedMonth.month + 1)),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCards(int p, int a, int l) {
    return Row(
      children: [
        _statBox("Monthly Present", p.toString(), Colors.green),
        const SizedBox(width: 15),
        _statBox("Monthly Absent", a.toString(), Colors.red),
        const SizedBox(width: 15),
        _statBox("Monthly Late", l.toString(), Colors.orange),
      ],
    );
  }

  Widget _statBox(String label, String val, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: color.withOpacity(0.1),
          borderRadius: BorderRadius.circular(15),
          border: Border.all(color: color.withOpacity(0.3)),
        ),
        child: Column(
          children: [
            Text(label, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 11)),
            const SizedBox(height: 5),
            Text(val, style: TextStyle(color: color, fontSize: 24, fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    );
  }

  Widget _buildAttendanceList(List<QueryDocumentSnapshot> logs) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text("Detailed Logs: ${DateFormat('MMMM yyyy').format(_selectedMonth)}", style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const Divider(height: 30),
          if (logs.isEmpty)
            const Center(child: Padding(padding: EdgeInsets.all(20), child: Text("No records for this month.")))
          else
            ...logs.map((doc) {
              var data = doc.data() as Map<String, dynamic>;
              String status = data['status'] ?? "Present";
              Color color = _getStatusColor(status);
              DateTime logDate = DateFormat('yyyy-MM-dd').parse(data['date']);

              return _logRow(DateFormat('dd MMM yyyy').format(logDate), status, color, logDate);
            }),
        ],
      ),
    );
  }

  Color _getStatusColor(String status) {
    switch (status) {
      case "Present": return Colors.green;
      case "Absent": return Colors.red;
      case "Late": return Colors.orange;
      case "Off Day": return Colors.blueGrey;
      case "Gov Offday": return Colors.purple;
      case "Leave": return Colors.blue;
      case "Evening": return Colors.teal;
      case "Night": return Colors.indigo;
      default: return Colors.grey;
    }
  }

  Widget _logRow(String date, String status, Color color, DateTime rawDate) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(date, style: const TextStyle(fontWeight: FontWeight.w500)),
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(20)),
                child: Text(status, style: TextStyle(color: color, fontWeight: FontWeight.bold, fontSize: 12)),
              ),
              const SizedBox(width: 10),
              IconButton(
                icon: const Icon(Icons.edit, size: 18, color: Colors.blueGrey),
                onPressed: () => _showEditAttendanceDialog(rawDate, status),
              )
            ],
          ),
        ],
      ),
    );
  }
}
