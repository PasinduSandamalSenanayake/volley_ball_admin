import 'package:flutter/material.dart';
import 'package:volley_ball_admin/features/finance/event_fee/event_fees_screen.dart';
import 'package:volley_ball_admin/features/finance/expense/expenses_screen.dart';

import 'monthly_fee/monthly_fees_screen.dart';

class FinanceScreen extends StatelessWidget {
  const FinanceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Team Finances"),
        backgroundColor: Colors.orange,
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Financial Categories",
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              "Select a category to manage incoming club collections or log team expenditures.",
              style: TextStyle(color: Colors.grey[600], fontSize: 14),
            ),
            const SizedBox(height: 24),

            // 1. MONTHLY FEE CARD
            _buildFinanceCategoryCard(
              context,
              title: "Monthly Fees",
              subtitle: "Track standard monthly squad collections",
              icon: Icons.calendar_month,
              iconColor: Colors.blue,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const MonthlyFeesScreen()),
              ),
            ),
            const SizedBox(height: 16),

            // 2. EVENT FEE CARD
            _buildFinanceCategoryCard(
              context,
              title: "Event Fees",
              subtitle: "Tournament registration & special event entries",
              icon: Icons.emoji_events,
              iconColor: Colors.green,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const EventFeesScreen()),
              ),
            ),
            const SizedBox(height: 16),

            // 3. EXPENSES CARD
            _buildFinanceCategoryCard(
              context,
              title: "Expenses",
              subtitle: "Log court rents, net replacements, and equipment costs",
              icon: Icons.money_off,
              iconColor: Colors.red,
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => const ExpensesScreen()),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFinanceCategoryCard(
      BuildContext context, {
        required String title,
        required String subtitle,
        required IconData icon,
        required Color iconColor,
        required VoidCallback onTap,
      }) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(15),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20.0, vertical: 24.0),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: iconColor.withOpacity(0.1),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 32, color: iconColor),
              ),
              const SizedBox(width: 20),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: TextStyle(fontSize: 13, color: Colors.grey[600]),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey),
            ],
          ),
        ),
      ),
    );
  }
}