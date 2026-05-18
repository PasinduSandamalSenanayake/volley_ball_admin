import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'add_expense_dialog.dart';

class ExpensesScreen extends StatelessWidget {
  const ExpensesScreen({super.key});

  // --- 🟢 NEW: DELETE LOGIC FUNCTION ---
  Future<void> _deleteExpense(BuildContext context, String docId) async {
    bool confirm = await showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Delete Expense Record"),
        content: const Text("Are you sure you want to permanently remove this expense statement? This will reverse the balance deduction."),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text("Cancel"),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text("Delete", style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    ) ?? false;

    if (confirm) {
      try {
        await FirebaseFirestore.instance.collection('expenses').doc(docId).delete();
        if (context.mounted) {
          Navigator.pop(context); // Close the detail preview sheet overlay
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Expense statement removed."), backgroundColor: Colors.red),
          );
        }
      } catch (e) {
        if (context.mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text("Error deleting: $e"), backgroundColor: Colors.red),
          );
        }
      }
    }
  }

  // --- 🟢 UPDATED: COMPLETE VIEW DETAIL DIALOG POPUP ---
  void _showExpenseDetails(BuildContext context, String docId, Map<String, dynamic> data) {
    String title = data['title'] ?? 'Expense Item';
    String desc = data['description'] ?? 'No description provided';
    int amount = (data['amount'] ?? 0).toInt();
    String? imageUrl = data['billUrl'];

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(child: Text(title, style: const TextStyle(fontWeight: FontWeight.bold))),
            IconButton(
              icon: const Icon(Icons.delete_forever, color: Colors.red, size: 28),
              onPressed: () => _deleteExpense(context, docId), // Calls deletion function
            ),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // 1. Amount Row Card Layout
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: Colors.red.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  "Outflow: Rs. $amount.00",
                  style: const TextStyle(color: Colors.red, fontSize: 18, fontWeight: FontWeight.bold),
                  textAlign: TextAlign.center,
                ),
              ),
              const SizedBox(height: 16),

              // 2. Description Header
              const Text("Description / Notes:", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey)),
              const SizedBox(height: 4),
              Text(desc, style: const TextStyle(fontSize: 15)),
              const SizedBox(height: 20),

              // 3. Bill Image Section
              const Text("Attached Bill Copy:", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.grey)),
              const SizedBox(height: 8),
              imageUrl != null
                  ? Container(
                height: 220,
                width: double.infinity,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: Colors.grey[300]!),
                ),
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(10),
                  child: InteractiveViewer(
                    child: Image.network(imageUrl, fit: BoxFit.cover),
                  ),
                ),
              )
                  : Container(
                width: double.infinity,
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.grey[100],
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Column(
                  children: [
                    Icon(Icons.money_off, size: 40, color: Colors.grey),
                    SizedBox(height: 4),
                    Text("No receipt photo uploaded", style: TextStyle(color: Colors.grey, fontSize: 12)),
                  ],
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Close", style: TextStyle(fontWeight: FontWeight.bold)),
          )
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Team Expenses"), backgroundColor: Colors.orange),
      floatingActionButton: FloatingActionButton(
        onPressed: () => showDialog(
          context: context,
          builder: (context) => const AddExpenseDialog(),
        ),
        backgroundColor: Colors.orange,
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('expenses')
            .orderBy('createdAt', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
            return const Center(child: Text("No expenses logged yet. Click + to record one."));
          }

          double totalExpenses = 0.0;
          for (var doc in snapshot.data!.docs) {
            totalExpenses += (doc['amount'] ?? 0.0).toDouble();
          }

          return Column(
            children: [
              Card(
                margin: const EdgeInsets.all(12),
                color: Colors.red.withOpacity(0.1),
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Column(
                        children: [
                          const Text("TOTAL EXPENDITURE", style: TextStyle(fontWeight: FontWeight.w500)),
                          const SizedBox(height: 4),
                          Text("Rs. ${totalExpenses.toInt()}/=",
                              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.red)),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  itemCount: snapshot.data!.docs.length,
                  itemBuilder: (context, index) {
                    var doc = snapshot.data!.docs[index];
                    var data = doc.data() as Map<String, dynamic>;
                    bool hasBill = data['billUrl'] != null;

                    return Card(
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundColor: Colors.red.withOpacity(0.1),
                          child: Icon(hasBill ? Icons.receipt : Icons.money_off, color: Colors.red),
                        ),
                        title: Text(data['title'] ?? 'Expense Item', style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Text(data['description'] ?? 'No description'),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              "- Rs. ${(data['amount'] ?? 0).toInt()}",
                              style: const TextStyle(color: Colors.red, fontWeight: FontWeight.bold, fontSize: 16),
                            ),
                            if (hasBill) ...[
                              const SizedBox(width: 8),
                              const Icon(Icons.remove_red_eye, size: 18, color: Colors.grey),
                            ]
                          ],
                        ),
                        // 🟢 Tapping now triggers the comprehensive descriptive details view popup card
                        onTap: () => _showExpenseDetails(context, doc.id, data),
                      ),
                    );
                  },
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}