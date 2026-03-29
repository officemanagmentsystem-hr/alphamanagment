import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:uuid/uuid.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../../models/product_model.dart';
import '../../models/transaction_model.dart';
import '../../services/firebase_service.dart';

class StoreEntryScreen extends StatefulWidget {
  const StoreEntryScreen({super.key});

  @override
  State<StoreEntryScreen> createState() => _StoreEntryScreenState();
}

class _StoreEntryScreenState extends State<StoreEntryScreen> {
  final FirebaseService _firebase = FirebaseService();
  final _uuid = const Uuid();
  
  String? _selectedDepartment;
  int _requestNo = 0;
  TransactionType _transactionType = TransactionType.outStock;
  String _selectedCause = "Operations"; 
  
  final List<Map<String, dynamic>> _items = []; 
  final TextEditingController _requestedFrom = TextEditingController();
  final TextEditingController _customDeptController = TextEditingController();

  // আপডেট করা ডিপার্টমেন্ট লিস্ট
  List<String> _departments = ['Babubazar', 'NG', 'Shamoly', 'Dhaka', 'Nazira Bazar'];
  final List<String> _causes = ['Operations', 'Office Usages'];

  @override
  void initState() {
    super.initState();
    _addNewItem();
  }

  void _addNewItem() {
    setState(() {
      _items.add({"product": null, "quantity": 1});
    });
  }

  // ডিপার্টমেন্ট অনুযায়ী রিকোয়েস্ট নম্বর শুরুর লজিক
  void _fetchNextRequestNo(String dept) async {
    int startNo = 0;
    
    // আপনার দেওয়া স্টার্টিং নম্বরগুলো সেট করা হয়েছে
    switch (dept) {
      case 'Babubazar': startNo = 97; break;
      case 'NG': startNo = 100; break;
      case 'Shamoly': startNo = 31; break;
      case 'Dhaka': startNo = 11; break;
      case 'Nazira Bazar': startNo = 7; break;
      default: startNo = 1;
    }

    final query = await FirebaseFirestore.instance
        .collection('inventory_transactions')
        .where('department', isEqualTo: dept)
        .get();
    
    setState(() {
      _requestNo = startNo + query.docs.length;
    });
  }

  void _showAddDeptDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Add New Department"),
        content: TextField(controller: _customDeptController, decoration: const InputDecoration(hintText: "Enter Dept Name")),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
          ElevatedButton(
            onPressed: () {
              if (_customDeptController.text.isNotEmpty) {
                setState(() {
                  _departments.add(_customDeptController.text);
                  _selectedDepartment = _customDeptController.text;
                });
                _fetchNextRequestNo(_customDeptController.text);
                _customDeptController.clear();
                Navigator.pop(context);
              }
            },
            child: const Text("Add"),
          )
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    String currentDateTime = DateFormat('dd/MM/yyyy HH:mm:ss').format(DateTime.now());

    return Scaffold(
      backgroundColor: Colors.grey[200],
      appBar: AppBar(
        title: const Text("Purchase Order Form"),
        backgroundColor: Colors.white, foregroundColor: Colors.black, elevation: 1,
        actions: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            child: Row(
              children: [
                const Text("Mode: ", style: TextStyle(fontWeight: FontWeight.bold)),
                DropdownButton<TransactionType>(
                  value: _transactionType,
                  items: const [
                    DropdownMenuItem(value: TransactionType.inStock, child: Text("Stock IN (+)")),
                    DropdownMenuItem(value: TransactionType.outStock, child: Text("Stock OUT (-)")),
                  ],
                  onChanged: (v) => setState(() => _transactionType = v!),
                ),
              ],
            ),
          )
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(30),
        child: Center(
          child: Column(
            children: [
              Container(
                width: 850,
                padding: const EdgeInsets.all(50),
                decoration: BoxDecoration(color: Colors.white, border: Border.all(color: Colors.black, width: 0.5)),
                child: Column(
                  children: [
                    _buildCompanyHeader(currentDateTime),
                    const SizedBox(height: 30),
                    _buildFormDetailsGrid(),
                    const SizedBox(height: 20),
                    _buildProductTable(),
                    const SizedBox(height: 20),
                    Align(alignment: Alignment.centerLeft, child: TextButton.icon(onPressed: _addNewItem, icon: const Icon(Icons.add_circle_outline), label: const Text("Add More Item"))),
                    const SizedBox(height: 60),
                    _buildSignatureSection(),
                  ],
                ),
              ),
              const SizedBox(height: 30),
              ElevatedButton.icon(
                onPressed: _saveAndPrint,
                icon: const Icon(Icons.print),
                label: const Text("Save Transaction & Print PDF"),
                style: ElevatedButton.styleFrom(backgroundColor: Colors.blue[800], foregroundColor: Colors.white, padding: const EdgeInsets.symmetric(horizontal: 50, vertical: 20)),
              ),
              const SizedBox(height: 50),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _saveAndPrint() async {
    if (_selectedDepartment == null || _items.any((i) => i['product'] == null)) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Fill all fields!")));
      return;
    }

    try {
      final dateTime = DateFormat('dd/MM/yyyy HH:mm:ss').format(DateTime.now());
      final pdf = pw.Document();

      pdf.addPage(pw.Page(
        pageFormat: PdfPageFormat.a4,
        build: (pw.Context context) {
          return pw.Padding(
            padding: const pw.EdgeInsets.all(30),
            child: pw.Column(
              crossAxisAlignment: pw.CrossAxisAlignment.center,
              children: [
                pw.Text("Alpha Broadway System", style: pw.TextStyle(fontSize: 24, fontWeight: pw.FontWeight.bold)),
                pw.Text("43, Hatkhola road, Tikatuli, Dhaka-1203.", style: const pw.TextStyle(fontSize: 10)),
                pw.SizedBox(height: 20),
                pw.Container(
                  padding: const pw.EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                  decoration: pw.BoxDecoration(border: pw.Border.all(), color: PdfColors.grey200),
                  child: pw.Text("Purchase Order Request", style: pw.TextStyle(fontWeight: pw.FontWeight.bold, fontSize: 14)),
                ),
                pw.SizedBox(height: 20),
                pw.Align(alignment: pw.Alignment.centerLeft, child: pw.Text("Date & Time: $dateTime", style: pw.TextStyle(fontWeight: pw.FontWeight.bold))),
                pw.SizedBox(height: 10),
                pw.Container(
                  decoration: pw.BoxDecoration(border: pw.Border.all(width: 0.5)),
                  child: pw.Column(children: [
                    _pdfGridRow(["Request No: $_requestNo", "Received To: Store"]),
                    _pdfGridRow(["Request From: ${_requestedFrom.text}", "Requested To: Store"]),
                    _pdfGridRow(["Department: $_selectedDepartment", "Cause: $_selectedCause"]),
                  ]),
                ),
                pw.SizedBox(height: 20),
                pw.TableHelper.fromTextArray(
                  border: pw.TableBorder.all(width: 0.5),
                  headerStyle: pw.TextStyle(fontWeight: pw.FontWeight.bold),
                  headerDecoration: const pw.BoxDecoration(color: PdfColors.grey300),
                  data: <List<String>>[
                    <String>['SL', 'Products Name', 'Quantity', 'Unit'],
                    ..._items.asMap().entries.map((e) => [
                      (e.key + 1).toString(),
                      e.value['product'].name,
                      "${e.value['quantity']}",
                      "pcs"
                    ])
                  ],
                ),
                pw.Spacer(),
                pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    _pdfSign("Prepared by"), _pdfSign("Received by"), _pdfSign("Accounts"), _pdfSign("CEO"),
                  ],
                ),
              ],
            ),
          );
        },
      ));

      for (var item in _items) {
        ProductModel p = item['product'];
        TransactionModel trans = TransactionModel(
          productId: p.id,
          productName: p.name,
          department: _selectedDepartment!,
          quantity: item['quantity'],
          type: _transactionType,
          timestamp: DateTime.now(),
          note: "Req#$_requestNo | From: ${_requestedFrom.text} | Cause: $_selectedCause",
        );
        await _firebase.logTransaction(trans);
      }

      await Printing.layoutPdf(onLayout: (PdfPageFormat format) async => pdf.save());
      if (mounted) Navigator.pop(context);
    } catch (e) {
      print("PDF Error: $e");
    }
  }

  pw.Widget _pdfGridRow(List<String> texts) {
    return pw.Container(
      decoration: const pw.BoxDecoration(border: pw.Border(bottom: pw.BorderSide(width: 0.5))),
      padding: const pw.EdgeInsets.all(5),
      child: pw.Row(children: texts.map((t) => pw.Expanded(child: pw.Text(t, style: const pw.TextStyle(fontSize: 10)))).toList()),
    );
  }

  pw.Widget _pdfSign(String label) {
    return pw.Column(children: [
      pw.Container(width: 80, decoration: const pw.BoxDecoration(border: pw.Border(top: pw.BorderSide(width: 1)))),
      pw.Text(label, style: const pw.TextStyle(fontSize: 8)),
    ]);
  }

  Widget _buildCompanyHeader(String dateTime) {
    return Column(
      children: [
        const Text("Alpha Broadway System", style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold)),
        const Text("43, Hatkhola road, Tikatuli, Dhaka-1203.", style: TextStyle(fontSize: 12, color: Colors.blueGrey)),
        const SizedBox(height: 20),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 25, vertical: 8),
          decoration: BoxDecoration(color: Colors.grey[200], border: Border.all(color: Colors.black)),
          child: const Text("Purchase Order Request", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        ),
        const SizedBox(height: 20),
        Align(alignment: Alignment.centerLeft, child: Text("Date & Time: $dateTime", style: const TextStyle(fontWeight: FontWeight.bold))),
      ],
    );
  }

  Widget _buildFormDetailsGrid() {
    return Container(
      decoration: BoxDecoration(border: Border.all(color: Colors.black, width: 0.5)),
      child: Column(
        children: [
          _gridRow([_gridItem("Request No: $_requestNo"), _gridItem("Received To: Store")]),
          _gridRow([_gridInputItem("Request From:", _requestedFrom), _gridItem("Requested To: Store")]),
          _gridRow([
            _gridDropdownItem("Department Name:", _departments, isDept: true),
            _gridDropdownItem("Cause For Request:", _causes),
          ]),
        ],
      ),
    );
  }

  Widget _buildProductTable() {
    return Column(
      children: [
        Container(
          decoration: BoxDecoration(color: Colors.grey[300], border: Border.all(color: Colors.black, width: 0.5)),
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: const Row(
            children: [
              Expanded(flex: 1, child: Center(child: Text("SL"))),
              Expanded(flex: 4, child: Text("Products Name")),
              Expanded(flex: 2, child: Text("Quantity")),
              Expanded(flex: 2, child: Text("Action")),
            ],
          ),
        ),
        ...List.generate(_items.length, (index) => _buildProductRow(index)),
      ],
    );
  }

  Widget _buildProductRow(int index) {
    return Container(
      decoration: const BoxDecoration(border: Border(left: BorderSide(width: 0.5), right: BorderSide(width: 0.5), bottom: BorderSide(width: 0.5))),
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Expanded(flex: 1, child: Center(child: Text("${index + 1}"))),
          Expanded(flex: 4, child: _buildProductPicker(index)),
          Expanded(flex: 2, child: _gridTextField(onChanged: (v) => setState(() => _items[index]['quantity'] = int.tryParse(v) ?? 1))),
          Expanded(flex: 2, child: IconButton(icon: const Icon(Icons.close, size: 14, color: Colors.red), onPressed: () => setState(() => _items.removeAt(index)))),
        ],
      ),
    );
  }

  Widget _buildProductPicker(int index) {
    return StreamBuilder<List<ProductModel>>(
      stream: _firebase.streamProducts(),
      builder: (context, snapshot) {
        return InkWell(
          onTap: () async {
            if (snapshot.hasData) {
              final prod = await showSearch(context: context, delegate: ProductSearchDelegate(products: snapshot.data!));
              if (prod != null) setState(() => _items[index]['product'] = prod);
            }
          },
          child: Text(_items[index]['product']?.name ?? "Select Product...", style: const TextStyle(fontSize: 13, color: Colors.blue)),
        );
      },
    );
  }

  Widget _buildSignatureSection() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        _signBlock("Prepared by"), _signBlock("Received by"), _signBlock("Accounts"), _signBlock("CEO"),
      ],
    );
  }

  Widget _signBlock(String label) {
    return Column(children: [const SizedBox(width: 100, child: Divider(color: Colors.black)), Text(label, style: const TextStyle(fontSize: 10))]);
  }

  Widget _gridRow(List<Widget> children) => Container(decoration: const BoxDecoration(border: Border(bottom: BorderSide(width: 0.5))), child: Row(children: children));
  Widget _gridItem(String text) => Expanded(child: Container(padding: const EdgeInsets.all(10), decoration: const BoxDecoration(border: Border(right: BorderSide(width: 0.5))), child: Text(text, style: const TextStyle(fontSize: 12))));
  Widget _gridInputItem(String label, TextEditingController ctrl) => Expanded(child: Container(padding: const EdgeInsets.symmetric(horizontal: 10), decoration: const BoxDecoration(border: Border(right: BorderSide(width: 0.5))), child: Row(children: [Text(label, style: const TextStyle(fontSize: 12)), const SizedBox(width: 5), Expanded(child: TextField(controller: ctrl, style: const TextStyle(fontSize: 12), decoration: const InputDecoration(border: InputBorder.none)))])));
  
  Widget _gridDropdownItem(String label, List<String> items, {bool isDept = false}) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10),
        decoration: const BoxDecoration(border: Border(right: BorderSide(width: 0.5))),
        child: Row(
          children: [
            Text(label, style: const TextStyle(fontSize: 11)),
            const SizedBox(width: 5),
            Expanded(
              child: DropdownButton<String>(
                isExpanded: true,
                value: isDept ? _selectedDepartment : _selectedCause,
                style: const TextStyle(fontSize: 11, color: Colors.black, fontWeight: FontWeight.bold),
                underline: const SizedBox(),
                items: [
                  ...items.map((e) => DropdownMenuItem(value: e, child: Text(e))),
                  if (isDept) const DropdownMenuItem(value: "ADD_NEW", child: Text("+ Add New", style: TextStyle(color: Colors.blue))),
                ],
                onChanged: (v) {
                  if (v == "ADD_NEW") {
                    _showAddDeptDialog();
                  } else {
                    setState(() {
                      if (isDept) {
                        _selectedDepartment = v;
                        _fetchNextRequestNo(v!);
                      } else {
                        _selectedCause = v!;
                      }
                    });
                  }
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _gridTextField({required Function(String) onChanged}) => Container(width: 50, child: TextField(keyboardType: TextInputType.number, decoration: const InputDecoration(isDense: true), onChanged: onChanged));
}

class ProductSearchDelegate extends SearchDelegate<ProductModel?> {
  final List<ProductModel> products;
  ProductSearchDelegate({required this.products});

  @override
  List<Widget>? buildActions(BuildContext context) => [IconButton(icon: const Icon(Icons.clear), onPressed: () => query = '')];
  @override
  Widget? buildLeading(BuildContext context) => IconButton(icon: const Icon(Icons.arrow_back), onPressed: () => close(context, null));
  @override
  Widget buildResults(BuildContext context) => _buildList();
  @override
  Widget buildSuggestions(BuildContext context) => _buildList();

  Widget _buildList() {
    final list = query.isEmpty ? products : products.where((p) => p.name.toLowerCase().contains(query.toLowerCase())).toList();
    return ListView.builder(
      itemCount: list.length,
      itemBuilder: (context, i) => ListTile(
        title: Text(list[i].name),
        subtitle: Text("Stock: ${list[i].stockCount}"),
        onTap: () => close(context, list[i]),
      ),
    );
  }
}
