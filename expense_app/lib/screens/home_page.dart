import 'package:expense_app/Services/account_service.dart';
import 'package:flutter/material.dart';
import 'budget_page.dart';
import '../Services/budget_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class HomePage extends StatelessWidget {
  const HomePage({super.key});

  @override
  Widget build(BuildContext context) {
    final budgetService = BudgetService();
    final accountService = AccountService();

    return Scaffold(
      backgroundColor: Colors.white,
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: accountService.watchAccounts(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return const Text('Could not load net worth');
                }

                double totalAssets = 0;
                double totalLiabilities = 0;

                final accounts = snapshot.data?.docs ?? [];

                for (final doc in accounts) {
                  final data = doc.data();

                  final balance = (data['balance'] as num?)?.toDouble() ?? 0.0;
                  final type = data['type'] as String? ?? '';

                  if (type == 'Credit') {
                    totalLiabilities += balance.abs();
                  } else {
                    totalAssets += balance;
                  }
                }

                final netWorth = totalAssets - totalLiabilities;

                return Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(20),
                  margin: const EdgeInsets.only(bottom: 20),
                  decoration: BoxDecoration(
                    color: const Color.fromARGB(255, 77, 105, 141),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Total Net Worth',
                        style: TextStyle(fontSize: 16, color: Colors.white70),
                      ),

                      const SizedBox(height: 12),

                      Text(
                        '\$${netWorth.toStringAsFixed(2)}',
                        style: const TextStyle(
                          fontSize: 30,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),

                      const SizedBox(height: 18),

                      Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Total Assets',
                                style: TextStyle(color: Colors.white70),
                              ),
                              Text(
                                '\$${totalAssets.toStringAsFixed(2)}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),

                          Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              const Text(
                                'Total Liabilities',
                                style: TextStyle(color: Colors.white70),
                              ),
                              Text(
                                '\$${totalLiabilities.toStringAsFixed(2)}',
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ],
                  ),
                );
              },
            ),

            StreamBuilder<BudgetSummary?>(
              stream: budgetService.watchLatestBudgetSummary(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return Text(
                    'Could not load budget: ${snapshot.error}',
                    style: const TextStyle(color: Colors.red),
                  );
                }

                final budget = snapshot.data;

                if (budget == null) {
                  return GestureDetector(
                    onTap: () {
                      Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (context) => const BudgetPage(),
                        ),
                      );
                    },
                    child: _budgetCard(
                      child: const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Budget',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF142D4E),
                            ),
                          ),
                          SizedBox(height: 20),
                          Center(
                            child: Text(
                              'Set up Budget',
                              style: TextStyle(fontSize: 16),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }

                return _budgetCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'My Budget',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: Color(0xFF142D4E),
                        ),
                      ),

                      const SizedBox(height: 18),

                      _budgetRow('Total Budget', budget.amount),

                      _budgetRow('Spent', budget.spent),

                      _budgetRow('Save Up', budget.saveUp),

                      const Divider(height: 25),

                      _budgetRow(
                        'Remaining Money',
                        budget.remaining,
                        bold: true,
                      ),

                      _budgetRow('Daily Left', budget.dailyLeft, bold: true),

                      const SizedBox(height: 12),

                      Text(
                        '${budget.remainingDays} days remaining',
                        style: const TextStyle(
                          color: Colors.black54,
                          fontSize: 13,
                        ),
                      ),

                      const SizedBox(height: 10),

                      LinearProgressIndicator(
                        value: (budget.progressPercent / 100).clamp(0.0, 1.0),
                        backgroundColor: Colors.white,
                        color: const Color(0xFF142D4E),
                        minHeight: 9,
                      ),

                      const SizedBox(height: 5),

                      Text(
                        '${budget.progressPercent.toStringAsFixed(1)}% of budget used',
                        style: const TextStyle(fontSize: 12),
                      ),

                      const SizedBox(height: 12),

                      Align(
                        alignment: Alignment.centerRight,
                        child: TextButton(
                          onPressed: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => const BudgetPage(),
                              ),
                            );
                          },
                          child: const Text('Create New Budget'),
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _budgetCard({required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFFD9D9D9),
        borderRadius: BorderRadius.circular(12),
      ),
      child: child,
    );
  }

  Widget _budgetRow(String label, double amount, {bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontWeight: bold ? FontWeight.bold : FontWeight.normal,
              fontSize: 14,
            ),
          ),
          Text(
            '\$${amount.toStringAsFixed(2)}',
            style: TextStyle(
              fontWeight: bold ? FontWeight.bold : FontWeight.normal,
              fontSize: 14,
            ),
          ),
        ],
      ),
    );
  }
}
