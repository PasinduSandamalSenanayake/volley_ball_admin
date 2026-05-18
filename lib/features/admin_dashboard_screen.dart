import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:volley_ball_admin/features/player_mngt/player_list_screen.dart';
import 'package:volley_ball_admin/features/finance/finance_screen.dart';

import '../auth/admin_login_screen.dart';


class AdminDashboard extends StatelessWidget {
  const AdminDashboard({super.key});

  // Helper method to stream and calculate the live wallet balance from multiple collections
  // 🟢 UPDATED: Streams both monthly and event payments to calculate the absolute true total balance
  // 🟢 UPDATED: Calculates the true net balance: (Monthly + Events) - Expenses
  // 🟢 ALTERNATIVE BULLETPROOF METHOD: Updates flawlessly every time a transaction changes
  Stream<double> _getBalanceStream() {
    // This looks at a combination stream stream that triggers automatically
    return Stream.fromFuture(Future.value(1)).asyncExpand((_) {
      return Stream.periodic(const Duration(seconds: 1)).asyncMap((_) async {

        // Fetch Targets
        var eventTargetsSnap = await FirebaseFirestore.instance.collection('event_targets').get();
        Map<String, double> eventRates = {};
        for (var doc in eventTargetsSnap.docs) {
          eventRates[doc.id] = (doc['amountPerPlayer'] ?? 0.0).toDouble();
        }

        // Fetch Incomes & Outflows
        var monthlySnap = await FirebaseFirestore.instance.collection('monthly_payments').where('status', isEqualTo: 'Paid').get();
        var eventSnap = await FirebaseFirestore.instance.collection('event_payments').where('status', isEqualTo: 'Paid').get();
        var expensesSnap = await FirebaseFirestore.instance.collection('expenses').get();

        double totalMonthlyIncome = monthlySnap.docs.length * 100.0;
        double totalEventIncome = 0.0;
        double totalExpenses = 0.0;

        for (var doc in eventSnap.docs) {
          String eventId = doc['targetEventId'] ?? '';
          if (eventRates.containsKey(eventId)) {
            totalEventIncome += eventRates[eventId]!;
          }
        }

        for (var doc in expensesSnap.docs) {
          totalExpenses += (doc['amount'] ?? 0.0).toDouble();
        }

        return (totalMonthlyIncome + totalEventIncome) - totalExpenses;
      });
    }).distinct();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Admin Dashboard"),
        backgroundColor: Colors.orange,
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await FirebaseAuth.instance.signOut();
              if (!context.mounted) return;
              Navigator.of(context).pushAndRemoveUntil(
                MaterialPageRoute(builder: (context) => const AdminLoginScreen()),
                    (route) => false,
              );
            },
            tooltip: "Logout",
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // 🟢 LIVE ACCOUNT BALANCE BANNER CARD
            StreamBuilder<double>(
                stream: _getBalanceStream(),
                builder: (context, snapshot) {
                  double currentBalance = snapshot.data ?? 0.0;

                  return Card(
                    elevation: 5,
                    color: Colors.green[700],
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
                    child: Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(20.0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          const Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.account_balance, color: Colors.white70, size: 20),
                              SizedBox(width: 8),
                              Text(
                                "TOTAL SQUAD BALANCE",
                                style: TextStyle(color: Colors.white70, fontWeight: FontWeight.bold, fontSize: 12, letterSpacing: 1.2),
                              ),
                            ],
                          ),
                          const SizedBox(height: 10),
                          Text(
                            "Rs. ${currentBalance.toInt()}.00",
                            style: const TextStyle(color: Colors.white, fontSize: 32, fontWeight: FontWeight.bold),
                          ),
                          const SizedBox(height: 4),
                          const Text(
                            "Live metrics synced from collections",
                            style: TextStyle(color: Colors.white60, fontSize: 11, fontStyle: FontStyle.italic),
                          ),
                        ],
                      ),
                    ),
                  );
                }
            ),

            const SizedBox(height: 24),
            const Text(
              "Management Portals",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 12),

            // GRID VIEW TARGET CHANNELS
            Expanded(
              child: GridView.count(
                crossAxisCount: 2,
                crossAxisSpacing: 16,
                mainAxisSpacing: 16,
                children: [
                  _buildDashboardCard(
                    context,
                    title: "Squad",
                    subtitle: "Manage Players",
                    icon: Icons.group,
                    color: Colors.blue,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => const PlayerListScreen()),
                    ),
                  ),
                  _buildDashboardCard(
                    context,
                    title: "Finance",
                    subtitle: "Income & Expenses",
                    icon: Icons.account_balance_wallet,
                    color: Colors.green,
                    onTap: () => Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => const FinanceScreen()),
                    ),
                  ),
                  _buildDashboardCard(
                    context,
                    title: "Matches",
                    subtitle: "Upcoming Games",
                    icon: Icons.sports_volleyball,
                    color: Colors.orange,
                    onTap: () {},
                  ),
                  _buildDashboardCard(
                    context,
                    title: "Settings",
                    subtitle: "App Configuration",
                    icon: Icons.settings,
                    color: Colors.grey,
                    onTap: () {},
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDashboardCard(
      BuildContext context, {
        required String title,
        required String subtitle,
        required IconData icon,
        required Color color,
        required VoidCallback onTap,
      }) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(15),
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, size: 40, color: color),
              const SizedBox(height: 12),
              Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              Text(subtitle, textAlign: TextAlign.center, style: TextStyle(fontSize: 12, color: Colors.grey[600])),
            ],
          ),
        ),
      ),
    );
  }
}