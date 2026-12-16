import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:expense_app/Services/account_service.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:expense_app/Services/transaction_service.dart';

class ReportPage extends StatefulWidget {
  const ReportPage({super.key});

  @override
  State<ReportPage> createState() => _ReportPageState();
}

class _ReportPageState extends State<ReportPage> {
  final accountService = AccountService();
  final transactionService = TransactionService();

  // Get expense totals grouped by category
  Map<String, double> calculateCategoryExpenses(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
    DateTime start,
    DateTime end,
  ) {
    final Map<String, double> categories = {};

    for (final doc in docs) {
      final data = doc.data();

      if (data['type'] != 'Expense') continue;

      final timestamp = data['date'] as Timestamp?;
      if (timestamp == null) continue;

      final date = timestamp.toDate();

      if (date.isBefore(start) || !date.isBefore(end)) {
        continue;
      }

      final category = data['categoryId'] as String? ?? 'Other';
      final amount = (data['amount'] as num?)?.toDouble() ?? 0;

      categories[category] = (categories[category] ?? 0) + amount;
    }

    return categories;
  }

  // Get income and expense totals for the last 6 months
  Map<String, Map<String, double>> calculateMonthlyComparison(
    List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
  ) {
    final Map<String, Map<String, double>> monthlyData = {};
    final now = DateTime.now();

    for (int i = 5; i >= 0; i--) {
      final month = DateTime(now.year, now.month - i, 1);
      final key = '${month.year}-${month.month}';

      monthlyData[key] = {'Income': 0, 'Expense': 0};
    }

    for (final doc in docs) {
      final data = doc.data();
      final type = data['type'];

      if (type != 'Income' && type != 'Expense') continue;

      final timestamp = data['date'] as Timestamp?;

      if (timestamp == null) continue;

      final date = timestamp.toDate();
      final key = '${date.year}-${date.month}';

      if (!monthlyData.containsKey(key)) continue;
      final amount = (data['amount'] as num?)?.toDouble() ?? 0;
      monthlyData[key]![type] = monthlyData[key]![type]! + amount;
    }

    return monthlyData;
  }
  Widget buildCategoryChart(Map<String, double> categories) {
  final colors = [
    Colors.blue,
    Colors.purple,
    Colors.orange,
    Colors.green,
    Colors.red,
    Colors.teal,
  ];

  if (categories.isEmpty) {
    return const Center(
      child: Text('No expenses this month.'),
    );
  }

  final entries = categories.entries.toList();

  return SizedBox(
    height: 220,
    child: PieChart(
      PieChartData(
        sections: List.generate(entries.length, (index) {
          return PieChartSectionData(
            value: entries[index].value,
            title: '',
            color: colors[index % colors.length],
            radius: 65,
          );
        }),
        sectionsSpace: 3,
        centerSpaceRadius: 40,
      ),
    ),
  );
}

// Monthly chart
Widget buildMonthlyChart(
  Map<String, Map<String, double>> monthlyData,
) {
  final entries = monthlyData.entries.toList();

  return SizedBox(
    height: 280,
    child: BarChart(
      BarChartData(
        barGroups: List.generate(entries.length, (index) {
          final income = entries[index].value['Income'] ?? 0;
          final expense = entries[index].value['Expense'] ?? 0;

          return BarChartGroupData(
            x: index,
            barsSpace: 5,
            barRods: [
              BarChartRodData(
                toY: income,
                color: Colors.green,
                width: 10,
                borderRadius: BorderRadius.circular(3),
              ),
              BarChartRodData(
                toY: expense,
                color: Colors.redAccent,
                width: 10,
                borderRadius: BorderRadius.circular(3),
              ),
            ],
          );
        }),

        titlesData: FlTitlesData(
          leftTitles: const AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              reservedSize: 45,
            ),
          ),
          rightTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          topTitles: const AxisTitles(
            sideTitles: SideTitles(showTitles: false),
          ),
          bottomTitles: AxisTitles(
            sideTitles: SideTitles(
              showTitles: true,
              getTitlesWidget: (value, meta) {
                final index = value.toInt();

                if (index < 0 || index >= entries.length) {
                  return const SizedBox();
                }

                final month = int.parse(
                  entries[index].key.split('-')[1],
                );

                const months = [
                  'Jan', 'Feb', 'Mar', 'Apr',
                  'May', 'Jun', 'Jul', 'Aug',
                  'Sep', 'Oct', 'Nov', 'Dec',
                ];

                return Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    months[month - 1],
                    style: const TextStyle(fontSize: 11),
                  ),
                );
              },
            ),
          ),
        ),

        gridData: const FlGridData(show: true),
        borderData: FlBorderData(show: false),
      ),
    ),
  );
}


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      body: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(20, 40, 20, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Padding(
              padding: EdgeInsets.all(20),
              child: Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  "My Report",
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
            ),
            // NETWORTH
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
                    color: const Color.fromARGB(255, 39, 62, 92),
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
            const SizedBox(height: 25),

StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
  stream: transactionService.getTransactions(),
  builder: (context, snapshot) {

    if (snapshot.connectionState == ConnectionState.waiting) {
      return const Center(
        child: CircularProgressIndicator(),
      );
    }

    if (snapshot.hasError) {
      return Text('Could not load reports: ${snapshot.error}');
    }

    final docs = snapshot.data?.docs ?? [];

    final now = DateTime.now();

    final startOfMonth = DateTime(
      now.year,
      now.month,
      1,
    );

    final startOfNextMonth = DateTime(
      now.year,
      now.month + 1,
      1,
    );

    final categories = calculateCategoryExpenses(
      docs,
      startOfMonth,
      startOfNextMonth,
    );

    final monthlyData = calculateMonthlyComparison(docs);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [

        // EXPENSE CATEGORIES
        const Text(
          'Expense Categories',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),

        const SizedBox(height: 15),

        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: const Color(0xFFD9D9D9),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            children: [

              buildCategoryChart(categories),

              const SizedBox(height: 15),

              ...categories.entries.map((entry) {
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    mainAxisAlignment:
                        MainAxisAlignment.spaceBetween,
                    children: [
                      Text(entry.key),

                      Text(
                        '\$${entry.value.toStringAsFixed(2)}',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                );
              }),
            ],
          ),
        ),

        const SizedBox(height: 30),

        // MONTHLY COMPARISON
        const Text(
          'Monthly Comparison',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),

        const SizedBox(height: 15),

        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: const Color(0xFFD9D9D9),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Column(
            children: [

              buildMonthlyChart(monthlyData),

              const SizedBox(height: 15),

              const Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.square,
                    color: Colors.green,
                    size: 12,
                  ),
                  SizedBox(width: 5),
                  Text('Income'),

                  SizedBox(width: 20),

                  Icon(
                    Icons.square,
                    color: Colors.redAccent,
                    size: 12,
                  ),
                  SizedBox(width: 5),
                  Text('Expenses'),
                ],
              ),
            ],
          ),
        ),
      ],
    );
  },
),

          ],
        ),
      ),
      
    );
  }
}
