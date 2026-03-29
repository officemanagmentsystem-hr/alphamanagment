import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';

class OrderHistoryScreen extends StatefulWidget {
  const OrderHistoryScreen({super.key});

  @override
  State<OrderHistoryScreen> createState() => _OrderHistoryScreenState();
}

class _OrderHistoryScreenState extends State<OrderHistoryScreen> {
  String searchQuery = "";
  String? selectedDept = "All";
  DateTimeRange? selectedDateRange;
  final List<String> departments = ['All', 'Babubazar POP', 'Samoli POP', 'Narayanganj', 'Dhaka Store'];

  // একক প্রোডাক্টের সব হিস্ট্রি এবং PDF এর জন্য ডায়ালগ
  void _showProductHistory(String productName, List<DocumentSnapshot> allLogs) {
    final productLogs = allLogs.where((doc) => doc['productName'] == productName).toList();
    int totalIn = 0;
    int totalOut = 0;

    for (var doc in productLogs) {
      if (doc['type'] == 'inStock') totalIn += (doc['quantity'] as int);
      else totalOut += (doc['quantity'] as int);
    }

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(child: Text("$productName - Total History", style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold))),
            IconButton(icon: const Icon(Icons.print, color: Colors.blue), onPressed: () => _generateProductReportPdf(productName, productLogs, totalIn, totalOut)),
          ],
        ),
        content: SizedBox(
          width: 600,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _summaryBox("Total IN", totalIn.toString(), Colors.green),
                  _summaryBox("Total OUT", totalOut.toString(), Colors.red),
                ],
              ),
              const Divider(height: 30),
              SizedBox(
                height: 300,
                child: ListView.builder(
                  itemCount: productLogs.length,
                  itemBuilder: (context, index) {
                    final data = productLogs[index].data() as Map<String, dynamic>;
                    bool isOut = data['type'] == 'outStock';
                    return ListTile(
                      title: Text("${data['department']} - ${data['quantity']} pcs"),
                      subtitle: Text(DateFormat('dd MMM yyyy').format((data['timestamp'] as Timestamp).toDate())),
                      trailing: Icon(isOut ? Icons.arrow_upward : Icons.arrow_downward, color: isOut ? Colors.red : Colors.green, size: 16),
                    );
                  },
                ),
              )
            ],
          ),
        ),
      ),
    );
  }

  Widget _summaryBox(String label, String val, Color color) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(10)),
      child: Column(children: [Text(label, style: TextStyle(color: color, fontSize: 12)), Text(val, style: TextStyle(color: color, fontSize: 20, fontWeight: FontWeight.bold))]),
    );
  }

  // প্রোডাক্ট ভিত্তিক PDF রিপোর্ট জেনারেটর
  Future<void> _generateProductReportPdf(String name, List<DocumentSnapshot> logs, int tin, int tout) async {
    final pdf = pw.Document();
    pdf.addPage(pw.Page(
      pageFormat: PdfPageFormat.a4,
      build: (pw.Context context) {
        return pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.center,
          children: [
            pw.Text("Alpha Broadway System", style: pw.TextStyle(fontSize: 22, fontWeight: pw.FontWeight.bold)),
            pw.Text("Product Inventory Report: $name", style: const pw.TextStyle(fontSize: 14)),
            if (selectedDateRange != null)
              pw.Text("Date Range: ${DateFormat('dd/MM/yy').format(selectedDateRange!.start)} - ${DateFormat('dd/MM/yy').format(selectedDateRange!.end)}"),
            pw.Divider(),
            pw.SizedBox(height: 20),
            pw.Row(mainAxisAlignment: pw.MainAxisAlignment.spaceAround, children: [
              pw.Text("Total IN: $tin"), pw.Text("Total OUT: $tout"), pw.Text("Balance: ${tin - tout}"),
            ]),
            pw.SizedBox(height: 20),
            pw.TableHelper.fromTextArray(
              border: pw.TableBorder.all(),
              headerDecoration: const pw.BoxDecoration(color: PdfColors.grey300),
              data: <List<String>>[
                <String>['Date', 'Department', 'Qty', 'Type', 'Note'],
                ...logs.map((doc) => [
                  DateFormat('dd/MM/yy').format((doc['timestamp'] as Timestamp).toDate()),
                  doc['department'],
                  doc['quantity'].toString(),
                  doc['type'] == 'inStock' ? 'IN' : 'OUT',
                  doc['note'] ?? "-"
                ])
              ],
            ),
          ],
        );
      },
    ));
    await Printing.layoutPdf(onLayout: (PdfPageFormat format) async => pdf.save());
  }

  // সিংগেল ট্রানজ্যাকশন PDF (আগের মতো)
  Future<void> _generatePdfFromHistory(Map<String, dynamic> data) async {
    final pdf = pw.Document();
    final date = DateFormat('dd/MM/yyyy').format((data['timestamp'] as Timestamp).toDate());
    pdf.addPage(pw.Page(
      pageFormat: PdfPageFormat.a4,
      build: (pw.Context context) {
        return pw.Padding(
          padding: const pw.EdgeInsets.all(30),
          child: pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.center,
            children: [
              pw.Text("Alpha Broadway System", style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold)),
              pw.SizedBox(height: 20),
              pw.Text("Purchase Order Request (Log Copy)", style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
              pw.SizedBox(height: 30),
              pw.Align(alignment: pw.Alignment.centerLeft, child: pw.Text("Date: $date")),
              pw.SizedBox(height: 10),
              pw.TableHelper.fromTextArray(
                border: pw.TableBorder.all(),
                data: [
                  ['Product', data['productName']],
                  ['Department', data['department']],
                  ['Qty', "${data['quantity']} pcs"],
                  ['Type', data['type']],
                  ['Reference/Note', data['note'] ?? "-"],
                ],
              ),
            ],
          ),
        );
      },
    ));
    await Printing.layoutPdf(onLayout: (PdfPageFormat format) async => pdf.save());
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F7FA),
      appBar: AppBar(title: const Text("Advanced Inventory History"), centerTitle: true, elevation: 0),
      body: Column(
        children: [
          _buildFilterBar(),
          Expanded(child: _buildTransactionList()),
        ],
      ),
    );
  }

  Widget _buildFilterBar() {
    return Container(
      padding: const EdgeInsets.all(20),
      color: Colors.white,
      child: Row(
        children: [
          Expanded(flex: 2, child: TextField(onChanged: (v) => setState(() => searchQuery = v), decoration: const InputDecoration(hintText: "Search product...", prefixIcon: Icon(Icons.search), border: OutlineInputBorder()))),
          const SizedBox(width: 15),
          Expanded(child: DropdownButtonFormField<String>(value: selectedDept, items: departments.map((d) => DropdownMenuItem(value: d, child: Text(d, style: const TextStyle(fontSize: 12)))).toList(), onChanged: (v) => setState(() => selectedDept = v))),
          const SizedBox(width: 15),
          IconButton(
            icon: Icon(Icons.date_range, color: selectedDateRange != null ? Colors.blue : Colors.grey),
            onPressed: () async {
              final range = await showDateRangePicker(
                context: context, 
                firstDate: DateTime(2020), 
                lastDate: DateTime.now(),
                initialDateRange: selectedDateRange
              );
              if (range != null) setState(() => selectedDateRange = range);
            }
          ),
          if (selectedDateRange != null) IconButton(icon: const Icon(Icons.clear, color: Colors.red), onPressed: () => setState(() => selectedDateRange = null)),
        ],
      ),
    );
  }

  Widget _buildTransactionList() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('inventory_transactions').orderBy('timestamp', descending: true).snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());
        
        final allDocs = snapshot.data!.docs;
        final filteredLogs = allDocs.where((doc) {
          final data = doc.data() as Map<String, dynamic>;
          bool matchesSearch = data['productName'].toString().toLowerCase().contains(searchQuery.toLowerCase());
          bool matchesDept = selectedDept == "All" || data['department'] == selectedDept;
          
          bool matchesDate = true;
          if (selectedDateRange != null) {
            DateTime transDate = (data['timestamp'] as Timestamp).toDate();
            // Normalize dates to remove time for comparison
            DateTime start = DateTime(selectedDateRange!.start.year, selectedDateRange!.start.month, selectedDateRange!.start.day);
            DateTime end = DateTime(selectedDateRange!.end.year, selectedDateRange!.end.month, selectedDateRange!.end.day, 23, 59, 59);
            matchesDate = transDate.isAfter(start) && transDate.isBefore(end);
          }
          
          return matchesSearch && matchesDept && matchesDate;
        }).toList();

        return ListView.builder(
          padding: const EdgeInsets.all(20),
          itemCount: filteredLogs.length,
          itemBuilder: (context, index) {
            final data = filteredLogs[index].data() as Map<String, dynamic>;
            bool isOut = data['type'] == 'outStock';
            return Card(
              margin: const EdgeInsets.only(bottom: 10),
              child: ListTile(
                onTap: () => _showProductHistory(data['productName'], filteredLogs), // ফিল্টার করা ডেটা অনুযায়ী হিস্ট্রি দেখাবে
                leading: Icon(isOut ? Icons.arrow_upward : Icons.arrow_downward, color: isOut ? Colors.red : Colors.green),
                title: Text(data['productName'] ?? "N/A", style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.blue, decoration: TextDecoration.underline)),
                subtitle: Text("${data['department']} | ${data['quantity']} pcs\n${DateFormat('dd MMM, hh:mm a').format((data['timestamp'] as Timestamp).toDate())}"),
                trailing: IconButton(icon: const Icon(Icons.picture_as_pdf), onPressed: () => _generatePdfFromHistory(data)),
              ),
            );
          },
        );
      },
    );
  }
}
