import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'event_details_screen.dart';

class EventFeesScreen extends StatefulWidget {
  const EventFeesScreen({super.key});

  @override
  State<EventFeesScreen> createState() => _EventFeesScreenState();
}

class _EventFeesScreenState extends State<EventFeesScreen> {
  // Function to create a new event fee track record safely
  Future<void> _createNewEventCampaign(String eventName, double eventFee) async {
    String documentId = "${eventName.replaceAll(" ", "_").toLowerCase()}_${DateTime.now().millisecondsSinceEpoch}";

    try {
      // 1. Fetch all active players to instantiate their event payment profiles
      QuerySnapshot playersSnapshot = await FirebaseFirestore.instance
          .collection('users')
          .where('role', isEqualTo: 'user')
          .get();

      // 2. Create the event target root document
      await FirebaseFirestore.instance.collection('event_targets').doc(documentId).set({
        'title': eventName,
        'amountPerPlayer': eventFee,
        'createdAt': FieldValue.serverTimestamp(),
      });

      // 3. Instantiate individual tracking rows for every player via batch write
      WriteBatch batch = FirebaseFirestore.instance.batch();
      for (var playerDoc in playersSnapshot.docs) {
        DocumentReference paymentRef = FirebaseFirestore.instance
            .collection('event_payments')
            .doc("${documentId}_${playerDoc.id}");

        batch.set(paymentRef, {
          'targetEventId': documentId,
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
          SnackBar(content: Text("Event '$eventName' initialized at Rs. ${eventFee.toInt()}!"), backgroundColor: Colors.green),
        );
      }
    } catch (e) {
      debugPrint("Event creation failed: $e");
    }
  }

  void _showAddEventDialog() {
    final nameController = TextEditingController();
    final feeController = TextEditingController();

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("New Event Campaign"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameController,
              decoration: const InputDecoration(
                labelText: "Event Name (e.g., National Tourney)",
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: feeController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                labelText: "Fee per Player (Rs.)",
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
          ElevatedButton(
            onPressed: () {
              String name = nameController.text.trim();
              double? fee = double.tryParse(feeController.text.trim());

              if (name.isNotEmpty && fee != null) {
                _createNewEventCampaign(name, fee);
                Navigator.pop(context);
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text("Please enter a valid name and amount"), backgroundColor: Colors.red),
                );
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
      appBar: AppBar(title: const Text("Event Fees Management"), backgroundColor: Colors.orange),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddEventDialog,
        backgroundColor: Colors.orange,
        child: const Icon(Icons.add, color: Colors.white),
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance.collection('event_targets').orderBy('createdAt', descending: true).snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) return const Center(child: Text("No tournament or event campaigns set yet. Click + to begin."));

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
                  leading: const CircleAvatar(backgroundColor: Colors.green, child: Icon(Icons.emoji_events, color: Colors.white)),
                  title: Text(doc['title'], style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                  subtitle: Text("Entry Rate: Rs. ${doc['amountPerPlayer'].toInt()}"),
                  trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                  onTap: () => Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (context) => EventDetailsScreen(
                        eventId: doc.id,
                        eventTitle: doc['title'],
                        rate: doc['amountPerPlayer'].toDouble(),
                      ),
                    ),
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