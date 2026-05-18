import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'month_details_screen.dart';

class MonthlyFeesScreen extends StatefulWidget {
  const MonthlyFeesScreen({super.key});

  @override
  State<MonthlyFeesScreen> createState() => _MonthlyFeesScreenState();
}

class _MonthlyFeesScreenState extends State<MonthlyFeesScreen> {
  final double _defaultFee = 100.0;

  // Function to create a new month track record safely
  Future<void> _createNewMonthCampaign(String monthName) async {
    String documentId = monthName.replaceAll(" ", "_").toLowerCase();

    try {
      // 1. Check if this month already exists to prevent duplication overwrite
      DocumentSnapshot docCheck = await FirebaseFirestore.instance
          .collection('monthly_targets')
          .doc(documentId)
          .get();

      if (docCheck.exists) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("This month campaign already exists!"), backgroundColor: Colors.red),
          );
        }
        return;
      }

      // 2. Fetch all active players to instantiate their payment profiles
      QuerySnapshot playersSnapshot = await FirebaseFirestore.instance
          .collection('users')
          .where('role', isEqualTo: 'user')
          .get();

      // 3. Create the campaign target root document
      await FirebaseFirestore.instance.collection('monthly_targets').doc(documentId).set({
        'title': monthName,
        'amountPerPlayer': _defaultFee,
        'createdAt': FieldValue.serverTimestamp(),
      });

      // 4. Instantiate individual tracking rows for every player batch write
      WriteBatch batch = FirebaseFirestore.instance.batch();
      for (var playerDoc in playersSnapshot.docs) {
        DocumentReference paymentRef = FirebaseFirestore.instance
            .collection('monthly_payments')
            .doc("${documentId}_${playerDoc.id}");

        batch.set(paymentRef, {
          'targetMonthId': documentId,
          'playerId': playerDoc.id,
          'playerName': playerDoc.get('name') ?? 'Unknown Player',
          'photoUrl': playerDoc.data().toString().contains('photoUrl') ? playerDoc.get('photoUrl') : null,
          'status': 'Pending',
          'paidAt': null,
        });
      }

      await batch.commit();

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("$monthName initialized at Rs. $_defaultFee per player!"), backgroundColor: Colors.green),
        );
      }
    } catch (e) {
      debugPrint("Campaign creation failed: $e");
    }
  }

  void _showAddMonthDialog() {
    final monthController = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("New Collection Month"),
        content: TextField(
          controller: monthController,
          decoration: const InputDecoration(
            labelText: "e.g., May 2026",
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
          ElevatedButton(
            onPressed: () {
              if (monthController.text.trim().isNotEmpty) {
                _createNewMonthCampaign(monthController.text.trim());
                Navigator.pop(context);
              }
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.orange),
            child: const Text("Create", style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text("Monthly Fees Management"), backgroundColor: Colors.orange),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddMonthDialog,
        backgroundColor: Colors.orange,
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('monthly_targets').orderBy('createdAt', descending: true).snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) return const Center(child: Text("No monthly targets set yet. Click + to begin."));

          return ListView.builder(
            padding: const EdgeInsets.all(12),
            itemCount: snapshot.data!.docs.length,
            itemBuilder: (context, index) {
              var doc = snapshot.data!.docs[index];
              return Card(
                elevation: 3,
                margin: const EdgeInsets.only(bottom: 12),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                child: ListTile(
                  leading: const CircleAvatar(backgroundColor: Colors.blueAccent, child: Icon(Icons.calendar_month, color: Colors.white)),
                  title: Text(doc['title'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                  subtitle: Text("Target Rate: Rs. ${doc['amountPerPlayer']}"),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(builder: (context) => MonthDetailsScreen(monthId: doc.id, monthTitle: doc['title'], rate: doc['amountPerPlayer'].toDouble())),
                  ),
                ),
              );
            },
          );
        },
      ),
    );
  }
}