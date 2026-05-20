import 'dart:io';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class AddExpenseDialog extends StatefulWidget {
  const AddExpenseDialog({super.key});

  // Helper method to display this smoothly as a premium Bottom Sheet overlay
  static void show(BuildContext context) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => const AddExpenseDialog(),
    );
  }

  @override
  State<AddExpenseDialog> createState() => _AddExpenseDialogState();
}

class _AddExpenseDialogState extends State<AddExpenseDialog> {
  final _titleController = TextEditingController();
  final _descController = TextEditingController();
  final _amountController = TextEditingController();
  File? _selectedBillImage;
  bool _isSaving = false;

  // --- IMAGE PICKER LOGIC (Adapted from PlayerListScreen) ---
  Future<void> _pickBillImage(void Function(void Function()) setDialogState) async {
    try {
      final pickedFile = await ImagePicker().pickImage(
        source: ImageSource.gallery,
        imageQuality: 50, // Lightweight file compression
      );

      if (pickedFile != null) {
        // Set state for both the screen and the dialog view structure
        setState(() => _selectedBillImage = File(pickedFile.path));
        setDialogState(() {}); // Force the dialog preview container to repaint
      }
    } catch (e) {
      debugPrint("Error picking bill image: $e");
    }
  }

  // --- FIREBASE STORAGE UPLOAD LOGIC (Corrected to use putFile) ---
  Future<String?> _uploadBillImage(String uniqueId) async {
    if (_selectedBillImage == null) return null;
    try {
      // 🟢 Automatically triggers creation of your folder instantly inside Firebase storage bucket
      final ref = FirebaseStorage.instance.ref().child('expense_bills/$uniqueId.jpg');

      // Using direct putFile stream approach matching PlayerListScreen logic
      await ref.putFile(_selectedBillImage!);

      String downloadUrl = await ref.getDownloadURL();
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
      // Pre-generate unique document reference identifier
      String expenseId = FirebaseFirestore.instance.collection('expenses').doc().id;

      // Execute photo storage directory push
      String? billUrl;
      if (_selectedBillImage != null) {
        billUrl = await _uploadBillImage(expenseId);
      }

      // Write document variables to Firestore indices
      await FirebaseFirestore.instance.collection('expenses').doc(expenseId).set({
        'title': title,
        'description': desc.isEmpty ? "Logged by Admin" : desc,
        'amount': amount,
        'billUrl': billUrl,
        'createdAt': FieldValue.serverTimestamp(),
      });

      if (mounted) {
        Navigator.pop(context); // Dismiss form sheet overlay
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
    final keyboardPadding = MediaQuery.of(context).viewInsets.bottom;

    return StatefulBuilder(
      builder: (context, setDialogState) => Material(
        color: Colors.transparent,
        child: Container(
          padding: EdgeInsets.fromLTRB(24, 24, 24, 24 + keyboardPadding),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.only(
              topLeft: Radius.circular(32),
              topRight: Radius.circular(32),
            ),
          ),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 48,
                    height: 5,
                    decoration: BoxDecoration(color: Colors.grey[300], borderRadius: BorderRadius.circular(10)),
                  ),
                ),
                const SizedBox(height: 24),

                Row(
                  children: [
                    CircleAvatar(
                      backgroundColor: const Color(0xFFE53935).withOpacity(0.08),
                      child: const Icon(Icons.account_balance_wallet_rounded, color: Color(0xFFE53935)),
                    ),
                    const SizedBox(width: 14),
                    const Text(
                      "Log Team Expense",
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.black87),
                    ),
                  ],
                ),
                const SizedBox(height: 24),

                // 📸 RECEIPT PREVIEW CONTAINER TARGET
                GestureDetector(
                  onTap: () => _pickBillImage(setDialogState),
                  child: Container(
                    width: double.infinity,
                    height: 140,
                    decoration: BoxDecoration(
                      color: const Color(0xFFEF5350).withOpacity(0.03),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: const Color(0xFFEF5350).withOpacity(0.2),
                        style: BorderStyle.solid,
                        width: 1.5,
                      ),
                    ),
                    child: _selectedBillImage == null
                        ? Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.add_a_photo_rounded, size: 32, color: Colors.red[300]),
                        const SizedBox(height: 8),
                        Text(
                          "Attach Bill / Receipt Photo",
                          style: TextStyle(fontSize: 13, color: Colors.grey[600], fontWeight: FontWeight.w600),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          "Tap to browse device files",
                          style: TextStyle(fontSize: 11, color: Colors.grey[400]),
                        ),
                      ],
                    )
                        : ClipRRect(
                      borderRadius: BorderRadius.circular(16),
                      child: Image.file(_selectedBillImage!, fit: BoxFit.cover),
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                TextField(
                  controller: _titleController,
                  decoration: const InputDecoration(
                    labelText: "Expense Item (e.g., Volleyballs Purchase)",
                    prefixIcon: Icon(Icons.shopping_bag_outlined, color: Color(0xFFE53935)),
                    border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(12))),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.all(Radius.circular(12)),
                      borderSide: BorderSide(color: Color(0xFFE53935), width: 2),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _descController,
                  decoration: const InputDecoration(
                    labelText: "Description / Notes (Optional)",
                    prefixIcon: Icon(Icons.description_outlined, color: Color(0xFFE53935)),
                    border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(12))),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.all(Radius.circular(12)),
                      borderSide: BorderSide(color: Color(0xFFE53935), width: 2),
                    ),
                  ),
                ),
                const SizedBox(height: 14),
                TextField(
                  controller: _amountController,
                  keyboardType: const TextInputType.numberWithOptions(decimal: true),
                  decoration: const InputDecoration(
                    labelText: "Amount Outflow (Rs.)",
                    prefixIcon: Icon(Icons.money, color: Color(0xFFE53935)),
                    border: OutlineInputBorder(borderRadius: BorderRadius.all(Radius.circular(12))),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.all(Radius.circular(12)),
                      borderSide: BorderSide(color: Color(0xFFE53935), width: 2),
                    ),
                  ),
                ),
                const SizedBox(height: 24),

                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 50,
                        child: TextButton(
                          onPressed: _isSaving ? null : () => Navigator.pop(context),
                          child: Text("Cancel", style: TextStyle(color: Colors.grey[600], fontWeight: FontWeight.bold)),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: SizedBox(
                        height: 50,
                        child: ElevatedButton(
                          onPressed: _isSaving ? null : () => _saveExpense(setDialogState),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: const Color(0xFFE53935),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                            elevation: 0,
                          ),
                          child: _isSaving
                              ? const SizedBox(
                            width: 24,
                            height: 24,
                            child: CircularProgressIndicator(strokeWidth: 2.5, color: Colors.white),
                          )
                              : const Text("Log Outflow", style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15)),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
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