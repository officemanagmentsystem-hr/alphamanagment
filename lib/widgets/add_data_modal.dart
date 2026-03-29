import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'package:flutter/foundation.dart' show kIsWeb;

class AddDataModal extends StatefulWidget {
  final String title;
  final Function(Map<String, dynamic>) onSave;

  const AddDataModal({super.key, required this.title, required this.onSave});

  @override
  State<AddDataModal> createState() => _AddDataModalState();
}

class _AddDataModalState extends State<AddDataModal> {
  final _formKey = GlobalKey<FormState>();
  final Map<String, dynamic> _formData = {};
  XFile? _imageFile;

  final List<String> departments = ["NOC", "Marketing", "CRM", "Operation", "HR & Admin", "Graphic", "Accounts", "Sales & Service"];

  Future<void> _pickImage() async {
    final ImagePicker picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: ImageSource.gallery);
    if (image != null) {
      setState(() => _imageFile = image);
    }
  }

  @override
  Widget build(BuildContext context) {
    bool isEmployee = widget.title == "Employee";

    return Dialog(
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Container(
        padding: const EdgeInsets.all(25),
        width: isEmployee ? 900 : 500,
        child: Form(
          key: _formKey,
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildHeader(),
                const Divider(),
                const SizedBox(height: 20),
                
                if (isEmployee) ...[
                  _buildPhotoSection(),
                  const SizedBox(height: 20),
                  Row(
                    children: [
                      Expanded(child: _buildInput("name", "নাম (বাংলা)", Icons.person)),
                      const SizedBox(width: 15),
                      Expanded(child: _buildInput("name_en", "Name (English)", Icons.person_outline)),
                    ],
                  ),
                  const SizedBox(height: 15),
                  Row(
                    children: [
                      Expanded(child: _buildInput("empId", "আইডি নং (ID No)", Icons.badge)),
                      const SizedBox(width: 15),
                      Expanded(child: _buildDropdown("dept", "ডিপার্টমেন্ট")),
                      const SizedBox(width: 15),
                      Expanded(child: _buildInput("role", "পদবি (Role)", Icons.work)),
                    ],
                  ),
                  const SizedBox(height: 15),
                  Row(
                    children: [
                      Expanded(child: _buildInput("father_name", "পিতার নাম", Icons.family_restroom)),
                      const SizedBox(width: 15),
                      Expanded(child: _buildInput("mother_name", "মাতার নাম", Icons.family_restroom)),
                    ],
                  ),
                  const SizedBox(height: 15),
                  Row(
                    children: [
                      Expanded(child: _buildInput("dob", "জন্ম তারিখ", Icons.calendar_today)),
                      const SizedBox(width: 15),
                      Expanded(child: _buildInput("religion", "ধর্ম", Icons.mosque)),
                      const SizedBox(width: 15),
                      Expanded(child: _buildInput("bloodGroup", "রক্তের গ্রুপ", Icons.bloodtype)),
                    ],
                  ),
                  const SizedBox(height: 15),
                  Row(
                    children: [
                      Expanded(child: _buildInput("nid", "NID / Passport No", Icons.article)),
                      const SizedBox(width: 15),
                      Expanded(child: _buildInput("phone", "মোবাইল নম্বর", Icons.phone_android)),
                    ],
                  ),
                  const SizedBox(height: 15),
                  _buildInput("present_address", "বর্তমান ঠিকানা", Icons.home),
                  const SizedBox(height: 15),
                  _buildInput("permanent_address", "স্থায়ী ঠিকানা", Icons.home_work),
                  const SizedBox(height: 15),
                  Row(
                    children: [
                      Expanded(child: _buildInput("education", "শিক্ষাগত যোগ্যতা", Icons.school)),
                      const SizedBox(width: 15),
                      Expanded(child: _buildInput("passing_year", "পাশের সন", Icons.event_available)),
                    ],
                  ),
                ] else ...[
                  _buildInput("name", "Description", Icons.edit),
                  const SizedBox(height: 15),
                  _buildInput("value", "Value/Amount", Icons.money),
                  const SizedBox(height: 15),
                  _buildInput("sub", "Category", Icons.category),
                ],

                const SizedBox(height: 35),
                _buildActionButtons(),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Text("Add New ${widget.title}", style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
        IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close)),
      ],
    );
  }

  Widget _buildPhotoSection() {
    return Column(
      children: [
        CircleAvatar(
          radius: 50,
          backgroundColor: Colors.grey[200],
          backgroundImage: _imageFile != null 
            ? (kIsWeb ? NetworkImage(_imageFile!.path) : FileImage(File(_imageFile!.path)) as ImageProvider)
            : null,
          child: _imageFile == null ? const Icon(Icons.camera_alt, size: 40, color: Colors.grey) : null,
        ),
        TextButton(onPressed: _pickImage, child: const Text("ছবি আপলোড করুন")),
      ],
    );
  }

  Widget _buildInput(String key, String label, IconData icon) {
    return TextFormField(
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, size: 18),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      ),
      onSaved: (v) => _formData[key] = v,
    );
  }

  Widget _buildDropdown(String key, String label) {
    return DropdownButtonFormField<String>(
      decoration: InputDecoration(labelText: label, border: OutlineInputBorder(borderRadius: BorderRadius.circular(10))),
      items: departments.map((d) => DropdownMenuItem(value: d, child: Text(d))).toList(),
      onChanged: (v) => _formData[key] = v,
    );
  }

  Widget _buildActionButtons() {
    return SizedBox(
      width: double.infinity,
      height: 55,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(backgroundColor: Colors.blue[800], foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
        onPressed: () {
          if (_formKey.currentState!.validate()) {
            _formKey.currentState!.save();
            if (_imageFile != null) _formData['profile_image'] = _imageFile!.path;
            widget.onSave(_formData);
            Navigator.pop(context);
          }
        },
        child: const Text("Confirm & Save", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
      ),
    );
  }
}
