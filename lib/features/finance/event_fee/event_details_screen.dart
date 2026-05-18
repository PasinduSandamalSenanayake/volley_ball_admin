import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class EventDetailsScreen extends StatelessWidget {
  final String eventId;
  final String eventTitle;
  final double rate;

  const EventDetailsScreen({super.key, required this.eventId, required this.eventTitle, required this.rate});

  Future<void> _togglePaymentStatus(String paymentDocId, String currentStatus) async {
    String nextStatus = currentStatus == 'Paid' ? 'Pending' : 'Paid';
    FieldValue? paidTimeValue = nextStatus == 'Paid' ? FieldValue.serverTimestamp() : null;

    await FirebaseFirestore.instance.collection('event_payments').doc(paymentDocId).update({
      'status': nextStatus,
      'paidAt': paidTimeValue,
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(eventTitle), backgroundColor: Colors.orange),
      body: StreamBuilder<QuerySnapshot>(
        stream: FirebaseFirestore.instance
            .collection('event_payments')
            .where('targetEventId', isEqualTo: eventId)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
          if (!snapshot.hasData || snapshot.data!.docs.isEmpty) return const Center(child: Text("No tracking items linked to this event."));

          int paidCount = snapshot.data!.docs.where((doc) => doc['status'] == 'Paid').length;
          double totalCollected = paidCount * rate;

          return Column(
            children: [
              Card(
                margin: const EdgeInsets.all(12),
                color: Colors.orange.withOpacity(0.1),
                elevation: 0,
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                child: Padding(
                  padding: const EdgeInsets.all(16.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                    children: [
                      Column(children: [const Text("COLLECTED"), Text("Rs. ${totalCollected.toInt()}", style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.green))]),
                      Column(children: [const Text("PAID RATIO"), Text("$paidCount / ${snapshot.data!.docs.length} Players", style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600))]),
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
                    bool isPaid = doc['status'] == 'Paid';

                    return Card(
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
                      child: ListTile(
                        leading: CircleAvatar(
                          backgroundImage: doc['photoUrl'] != null ? NetworkImage(doc['photoUrl']) : null,
                          child: doc['photoUrl'] == null ? const Icon(Icons.person) : null,
                        ),
                        title: Text(doc['playerName'], style: const TextStyle(fontWeight: FontWeight.w500)),
                        subtitle: Text(isPaid ? "Received tournament fee" : "Outstanding entry fee"),
                        trailing: ElevatedButton(
                          onPressed: () => _togglePaymentStatus(doc.id, doc['status']),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: isPaid ? Colors.green : Colors.redAccent,
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                          ),
                          child: Text(isPaid ? "PAID" : "PENDING", style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                        ),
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