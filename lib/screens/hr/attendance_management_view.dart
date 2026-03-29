import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

class AttendanceManagementView extends StatefulWidget {
  const AttendanceManagementView({super.key});

  @override
  State<AttendanceManagementView> createState() => _AttendanceManagementViewState();
}

class _AttendanceManagementViewState extends State<AttendanceManagementView> {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  DateTime _selectedMonth = DateTime.now();
  bool _isLoading = false;

  Map<String, Map<String, String>> _attendanceData = {};
  List<Map<String, dynamic>> _employees = [];

  final List<String> _statusOptions = [
    "Present", "Absent", "Late", "Off Day", "Gov Offday", "Leave", "Evening", "Night", "N/A"
  ];

  @override
  void initState() {
    super.initState();
    _loadMonthlyData();
  }

  Future<void> _loadMonthlyData() async {
    setState(() => _isLoading = true);
    var empSnapshot = await _firestore.collection('employees').get();
    _employees = empSnapshot.docs.map((doc) => {...doc.data(), 'id': doc.id}).toList();

    String monthPrefix = DateFormat('yyyy-MM').format(_selectedMonth);
    _attendanceData.clear();

    for (var emp in _employees) {
      String empId = emp['id'];
      var logSnapshot = await _firestore.collection('employees').doc(empId)
          .collection('attendance_logs')
          .where('date', isGreaterThanOrEqualTo: "$monthPrefix-01")
          .where('date', isLessThanOrEqualTo: "$monthPrefix-31")
          .get();
      
      Map<String, String> empLogs = {};
      for (var doc in logSnapshot.docs) {
        empLogs[doc['date']] = doc['status'] ?? "";
      }
      _attendanceData[empId] = empLogs;
    }

    setState(() => _isLoading = false);
  }

  Future<void> _updateSingleAttendance(String empId, String date, String status) async {
    DocumentReference empRef = _firestore.collection('employees').doc(empId);
    DocumentReference logRef = empRef.collection('attendance_logs').doc(date);
    String today = DateFormat('yyyy-MM-dd').format(DateTime.now());

    try {
      await _firestore.runTransaction((transaction) async {
        // ১. বিস্তারিত লগ সেভ করা
        transaction.set(logRef, {
          'date': date,
          'status': status,
          'empId': empId,
          'updatedAt': FieldValue.serverTimestamp(),
        }, SetOptions(merge: true));

        // ২. যদি এটি আজকের তারিখ হয়, তবে মেইন এমপ্লয়ি ডকুমেন্টে আপডেট করা
        if (date == today) {
          transaction.update(empRef, {
            'today_status': status,
            'today_date': date,
          });
        }
      });

      setState(() {
        _attendanceData[empId]![date] = status;
      });
    } catch (e) {
      debugPrint("Update error: $e");
    }
  }

  int _getDaysInMonth(DateTime date) {
    return DateTime(date.year, date.month + 1, 0).day;
  }

  Future<void> _generatePdfReport() async {
    final pdf = pw.Document();
    final int daysCount = _getDaysInMonth(_selectedMonth);
    final String monthName = DateFormat('MMMM yyyy').format(_selectedMonth);

    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4.landscape,
        margin: const pw.EdgeInsets.all(10),
        build: (pw.Context context) {
          return [
            pw.Text("Monthly Attendance Report - $monthName", style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
            pw.SizedBox(height: 10),
            pw.Table(
              border: pw.TableBorder.all(),
              children: [
                pw.TableRow(
                  children: [
                    pw.Padding(padding: const pw.EdgeInsets.all(2), child: pw.Text("ID & Employee", style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 6))),
                    ...List.generate(daysCount, (index) => 
                      pw.Padding(padding: const pw.EdgeInsets.all(2), child: pw.Text("${index + 1}", style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 6)))
                    ),
                    pw.Padding(padding: const pw.EdgeInsets.all(2), child: pw.Text("Total", style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 6))),
                  ]
                ),
                ..._employees.map((emp) {
                  int pCount = 0;
                  String empId = emp['id'];
                  List<pw.Widget> cells = [
                    pw.Padding(padding: const pw.EdgeInsets.all(2), child: pw.Text("${emp['empId'] ?? ''} ${emp['name'] ?? ''}", style: const pw.TextStyle(fontSize: 5))),
                  ];
                  for (int i = 1; i <= daysCount; i++) {
                    String d = i < 10 ? "0$i" : "$i";
                    String dateKey = "${DateFormat('yyyy-MM').format(_selectedMonth)}-$d";
                    String status = _attendanceData[empId]?[dateKey] ?? "";
                    if (status == "Present" || status == "Evening" || status == "Night") pCount++;
                    cells.add(pw.Padding(padding: const pw.EdgeInsets.all(1), child: pw.Text(_getStatusInitial(status), style: const pw.TextStyle(fontSize: 5))));
                  }
                  cells.add(pw.Padding(padding: const pw.EdgeInsets.all(2), child: pw.Text("$pCount", style: const pw.TextStyle(fontSize: 6))));
                  return pw.TableRow(children: cells);
                }),
              ],
            ),
          ];
        },
      ),
    );
    await Printing.layoutPdf(onLayout: (format) async => pdf.save());
  }

  @override
  Widget build(BuildContext context) {
    int daysCount = _getDaysInMonth(_selectedMonth);
    String monthPrefix = DateFormat('yyyy-MM').format(_selectedMonth);

    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FA),
      appBar: AppBar(
        title: const Text("Monthly Attendance Board"),
        backgroundColor: Colors.white,
        foregroundColor: Colors.black,
        elevation: 1,
        actions: [
          IconButton(icon: const Icon(Icons.picture_as_pdf, color: Colors.red), onPressed: _isLoading ? null : _generatePdfReport),
          IconButton(icon: const Icon(Icons.refresh), onPressed: _loadMonthlyData)
        ],
      ),
      body: Column(
        children: [
          _buildMonthHeader(),
          Expanded(
            child: _isLoading 
              ? const Center(child: CircularProgressIndicator())
              : LayoutBuilder(
                  builder: (context, constraints) {
                    return SingleChildScrollView(
                      scrollDirection: Axis.vertical,
                      child: SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: ConstrainedBox(
                          constraints: BoxConstraints(minWidth: constraints.maxWidth),
                          child: DataTable(
                            columnSpacing: 10,
                            horizontalMargin: 10,
                            headingRowHeight: 40,
                            dataRowHeight: 45,
                            columns: [
                              const DataColumn(label: Text("ID & Employee Name", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
                              ...List.generate(daysCount, (index) => DataColumn(
                                label: SizedBox(width: 25, child: Text("${index + 1}", textAlign: TextAlign.center, style: const TextStyle(fontSize: 10)))
                              )),
                              const DataColumn(label: Text("Total", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
                            ],
                            rows: _employees.map((emp) {
                              String empId = emp['id'];
                              int presentCount = 0;
                              List<DataCell> cells = [
                                DataCell(SizedBox(
                                  width: 150,
                                  child: Text("${emp['empId'] ?? ''} - ${emp['name'] ?? ''}", style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 11), overflow: TextOverflow.ellipsis),
                                )),
                              ];
                              for (int i = 1; i <= daysCount; i++) {
                                String d = i < 10 ? "0$i" : "$i";
                                String dateKey = "$monthPrefix-$d";
                                String status = _attendanceData[empId]?[dateKey] ?? "";
                                if (status == "Present" || status == "Evening" || status == "Night") presentCount++;
                                cells.add(DataCell(
                                  InkWell(
                                    onTap: () => _showStatusPicker(empId, dateKey, status),
                                    child: Container(
                                      width: 25, height: 25, alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        color: _getStatusColor(status).withOpacity(0.1),
                                        borderRadius: BorderRadius.circular(4),
                                        border: Border.all(color: _getStatusColor(status).withOpacity(0.3))
                                      ),
                                      child: Text(_getStatusInitial(status), style: TextStyle(color: _getStatusColor(status), fontWeight: FontWeight.bold, fontSize: 9)),
                                    ),
                                  )
                                ));
                              }
                              cells.add(DataCell(Text("$presentCount", style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.blue, fontSize: 12))));
                              return DataRow(cells: cells);
                            }).toList(),
                          ),
                        ),
                      ),
                    );
                  }
                ),
          ),
        ],
      ),
    );
  }

  Widget _buildMonthHeader() {
    return Container(
      padding: const EdgeInsets.all(15),
      color: Colors.white,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              IconButton(icon: const Icon(Icons.chevron_left), onPressed: () {
                setState(() => _selectedMonth = DateTime(_selectedMonth.year, _selectedMonth.month - 1));
                _loadMonthlyData();
              }),
              Text(DateFormat('MMMM yyyy').format(_selectedMonth), style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              IconButton(icon: const Icon(Icons.chevron_right), onPressed: () {
                setState(() => _selectedMonth = DateTime(_selectedMonth.year, _selectedMonth.month + 1));
                _loadMonthlyData();
              }),
            ],
          ),
          const Text("Status updates dashboard in real-time", style: TextStyle(color: Colors.green, fontSize: 11, fontStyle: FontStyle.italic)),
        ],
      ),
    );
  }

  void _showStatusPicker(String empId, String date, String currentStatus) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => Container(
        padding: const EdgeInsets.symmetric(vertical: 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: _statusOptions.map((s) => ListTile(
            title: Text(s, style: TextStyle(color: _getStatusColor(s))),
            leading: CircleAvatar(backgroundColor: _getStatusColor(s).withOpacity(0.1), child: Text(_getStatusInitial(s), style: TextStyle(color: _getStatusColor(s), fontSize: 12))),
            onTap: () {
              _updateSingleAttendance(empId, date, s == "N/A" ? "" : s);
              Navigator.pop(context);
            },
          )).toList(),
        ),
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

  String _getStatusInitial(String status) {
    switch (status) {
      case "Present": return "P";
      case "Absent": return "A";
      case "Late": return "L";
      case "Off Day": return "OD";
      case "Gov Offday": return "GD";
      case "Leave": return "LV";
      case "Evening": return "EV";
      case "Night": return "NT";
      default: return "-";
    }
  }
}
