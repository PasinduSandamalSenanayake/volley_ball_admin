import 'dart:io';
import 'dart:typed_data'; // Handles raw image byte arrays
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AddExpenseDialog extends StatefulWidget {
  const AddExpenseDialog({super.key});

  @override
  State<AddExpenseDialog> createState() => _AddExpenseDialogState();
}

class _AddExpenseDialogState extends State<AddExpenseDialog> {
  final _titleController = TextEditingController();
  final _descController = TextEditingController();
  final _amountController = TextEditingController();
  File? _selectedBillImage;
  bool _isSaving = false;

  // --- IMAGE PICKER LOGIC ---
  Future<void> _pickBillImage(void Function(void Function()) setDialogState) async {
    try {
      final pickedFile = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        imageQuality: 50, // Keeps file size lightweight for faster uploads
      );

      if (pickedFile != null) {
        File imageFile = File(pickedFile.path);
        if (await imageFile.exists()) {
          setState(() => _selectedBillImage = imageFile);
          setDialogState(() {}); // Force the dialog preview box to repaint immediately
        }
      }
    } catch (e) {
      debugPrint("Error picking bill image: $e");
    }
  }

  // --- FIREBASE STORAGE UPLOAD LOGIC ---
  Future<String?> _uploadBillImage(String uniqueId) async {
    if (_selectedBillImage == null) return null;
    try {
      final ref = FirebaseStorage.instance.ref().child('expense_bills/$uniqueId.jpg');

      // Convert physical file into raw memory data bytes to bypass Android URI path locks
      final Uint8List imageBytes = await _selectedBillImage!.readAsBytes();

      // Pass content type metadata so browsers render the image cleanly instead of forcing a download
      final metadata = SettableMetadata(contentType: 'image/jpeg');

      // Upload the raw byte stream payload
      UploadTask uploadTask = ref.putData(imageBytes, metadata);
      TaskSnapshot snapshot = await uploadTask;

      // Grab and return the public live download URL link string
      String downloadUrl = await snapshot.ref.getDownloadURL();
      debugPrint("🟢 Storage Upload Successful. URL: $downloadUrl");
      return downloadUrl;
    } catch (e) {
      debugPrint("❌ Firebase Storage Upload Failed: $e");
      return null;
    }
  }

  // --- SAVE EXPENSE ENTRY TO FIRESTORE ---
  Future<void> _saveExpense(void Function(void Function()) setDialogState) async {
    String title = _titleController.text.trim();
    String desc = _descController.text.trim();
    double? amount = double.tryParse(_amountController.text.trim());

    if (title.isEmpty || amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please enter a valid title and amount"), backgroundColor: Colors.red),
      );
      return;
    }

    setDialogState(() => _isSaving = true);
    setState(() => _isSaving = true);

    try {
      // 1. Pre-generate a clear unique document ID reference key from Firestore
      String expenseId = FirebaseFirestore.instance.collection('expenses').doc().id;

      // 2. Execute background picture file stream upload if a picture exists
      String? billUrl;
      if (_selectedBillImage != null) {
        billUrl = await _uploadBillImage(expenseId);
      }

      // 3. Document write stream operation block straight to your database parameters
      await FirebaseFirestore.instance.collection('expenses').doc(expenseId).set({
        'title': title,
        'description': desc.isEmpty ? "Logged by Admin" : desc,
        'amount': amount,
        'billUrl': billUrl, // Saves the download link string or null cleanly
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (mounted) {
        Navigator.pop(context); // Dismiss the dialog box overlay
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Expense and bill logged successfully!"), backgroundColor: Colors.green),
        );
      }
    } catch (e) {
      debugPrint("❌ Firestore Save Operation Failed: $e");
    } finally {
      setDialogState(() => _isSaving = false);
      if (mounted) setState(() => _isSaving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return StatefulBuilder(
      builder: (context, setDialogState) => AlertDialog(
        title: const Text("Log Team Expense"),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // 📸 IMAGE CONTAINER TAP CHANNEL TARGET
              GestureDetector(
                onTap: () => _pickBillImage(setDialogState),
                child: Container(
                  width: double.infinity,
                  height: 130,
                  decoration: BoxDecoration(
                    color: Colors.orange.withOpacity(0.05),
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: Colors.orange.withOpacity(0.3),
                      style: BorderStyle.solid,
                      width: 1.5,
                    ),
                  ),
                  child: _selectedBillImage == null
                      ? Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.receipt_long_outlined, size: 36, color: Colors.orange[400]),
                      const SizedBox(height: 6),
                      const Text(
                        "Attach Bill / Receipt Photo",
                        style: TextStyle(fontSize: 13, color: Colors.grey, fontWeight: FontWeight.w500),
                      ),
                    ],
                  )
                      : ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: Image.file(_selectedBillImage!, fit: BoxFit.cover),
                  ),
                ),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: _titleController,
                decoration: const InputDecoration(labelText: "Expense Item (e.g., Net Purchase)", border: OutlineInputBorder()),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _descController,
                decoration: const InputDecoration(labelText: "Description (Optional)", border: OutlineInputBorder()),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: _amountController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(labelText: "Amount (Rs.)", border: OutlineInputBorder()),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
          ElevatedButton(
            onPressed: _isSaving ? null : () => _saveExpense(setDialogState),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
            child: _isSaving
                ? const SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
            )
                : const Text("Log Outflow", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descController.dispose();
    _amountController.dispose();
    super.dispose();
  }
}