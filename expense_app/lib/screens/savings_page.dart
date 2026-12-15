import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../Services/savings_service.dart';
import 'package:flutter/material.dart';
import 'dart:async';
import 'add_savings_page.dart';

// void main() => runApp(MaterialApp(
//   home: SavingsPage(),
// ));

class SavingsPage extends StatefulWidget {
  const SavingsPage({super.key});

  @override
  State<SavingsPage> createState() => _SavingsPageState();
}


class _SavingsPageState extends State<SavingsPage> {
  
  double generalSavings = 0.0;
  List<Map<String, dynamic>> savingsGoals = [];
  List<Map<String, dynamic>> savingsHistory = [];

  final SavingsService savingsService = SavingsService();

  StreamSubscription? goalsSubscription;
  StreamSubscription? generalSubscription;
  StreamSubscription? historySubscription;

// EDIT - Edit Goal
  Future<void> editGoal(Map<String, dynamic> goal) async {
  final nameController = TextEditingController(
    text: goal['name'].toString(),
  );

  final targetController = TextEditingController(
    text: goal['targetAmount'].toString(),
  );

  try {
    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: const Text("Edit Savings Goal"),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: nameController,
                decoration: const InputDecoration(
                  labelText: "Goal Name",
                ),
              ),
              const SizedBox(height: 15),
              TextField(
                controller: targetController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: "Target Amount",
                  prefixText: "\$",
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text("Cancel"),
            ),
            ElevatedButton(
              onPressed: () {
                final name = nameController.text.trim();
                final target = double.tryParse(targetController.text);

                if (name.isEmpty || target == null || target <= 0) {
                  ScaffoldMessenger.of(dialogContext).showSnackBar(
                    const SnackBar(
                      content: Text("Enter a valid name and target amount."),
                    ),
                  );
                  return;
                }

                Navigator.pop(dialogContext, {
                  'name': name,
                  'targetAmount': target,
                });
              },
              child: const Text("Save"),
            ),
          ],
        );
      },
    );

    if (result == null) return;

    await savingsService.updateGoal(
      goal['id'].toString(),
      name: result['name'],
      targetAmount: result['targetAmount'],
    );

  } catch (e) {
    if (!mounted) return;

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text("Failed to update goal: $e")),
    );
  } finally {
    nameController.dispose();
    targetController.dispose();
  }
}

// EDIT - Delete Goal
Future<void> deleteGoal(String goalId) async {
  final confirm = await showDialog<bool>(
    context: context,
    builder: (dialogContext) => AlertDialog(
      title: const Text("Delete Goal"),
      content: const Text("Are you sure you want to delete this goal?"),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, false),
          child: const Text("Cancel"),
        ),
        TextButton(
          onPressed: () => Navigator.pop(dialogContext, true),
          child: const Text(
            "Delete",
            style: TextStyle(color: Color.fromARGB(255, 146, 43, 36)),
          ),
        ),
      ],
    ),
  );

  if (confirm != true) return;

  await savingsService.deleteGoal(goalId);
}




  @override
  void initState() {
    super.initState();

    // Listen to savings goals
    goalsSubscription = savingsService.watchGoals().listen((snapshot) {
      if (!mounted) return;

      setState(() {
        savingsGoals = snapshot.docs.map((doc) {
          return {'id': doc.id, ...doc.data()};
        }).toList();
      });
    });

    // Listen to general savings
    generalSubscription = savingsService.watchGeneralSavings().listen((doc) {
      if (!mounted) return;

      setState(() {
        generalSavings = (doc.data()?['balance'] as num?)?.toDouble() ?? 0.0;
      });
    });

    // Listen to savings history
    historySubscription = savingsService.watchSavingsHistory().listen((
      snapshot,
    ) {
      if (!mounted) return;

      setState(() {
        savingsHistory = snapshot.docs.map((doc) {
          final data = doc.data();

          return {
            'id': doc.id,
            ...data,
            'date': (data['createdAt'] as Timestamp).toDate(),
          };
        }).toList();
      });
    });
  }

  @override
  void dispose() {
    goalsSubscription?.cancel();
    generalSubscription?.cancel();
    historySubscription?.cancel();

    super.dispose();
  }

  // Calculate total savings
  double get totalSavings {
    double goalSavings = savingsGoals.fold(
      0.0,
      (total, goal) =>
          total + ((goal['savedAmount'] as num?)?.toDouble() ?? 0.0),
    );
    return generalSavings + goalSavings;
  }

  // Opean add savings page
  Future<void> openAddSavings() async {
    final newGoal = await Navigator.push<Map<String, dynamic>>(
      context,
      MaterialPageRoute(builder: (context) => AddSavingsPage()),
    );
    if (newGoal != null) {
      try {
        await savingsService.addGoal(
          name: newGoal['name'],
          targetAmount: (newGoal['targetAmount'] as num).toDouble(),
        );
      } catch (e) {
        if (!mounted) return;

        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text("Failed to create goal: $e")));
      }
    }
  }

  // Add money or withdraw money
  Future<void> updateSavings(bool isDeposit) async {
    String amountText = '';
    String selectedTarget = 'general';
    String? selectedAccountId;
    String? selectedAccountName;

    final uid = FirebaseAuth.instance.currentUser!.uid;

    final result = await showDialog<Map<String, dynamic>>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, dialogSetState) {
            return AlertDialog(
              title: Text(isDeposit ? "Add Money" : "Withdraw Money"),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  DropdownButtonFormField<String>(
                    initialValue: selectedTarget,
                    decoration: const InputDecoration(
                      labelText: "Select Savings",
                      border: OutlineInputBorder(),
                    ),
                    items: [
                      const DropdownMenuItem(
                        value: 'general',
                        child: Text("General Savings"),
                      ),

                      ...savingsGoals.map((goal) {
                        return DropdownMenuItem<String>(
                          value: goal['id'].toString(),
                          child: Text(goal['name'].toString()),
                        );
                      }),
                    ],
                    onChanged: (value) {
                      if (value == null) return;

                      dialogSetState(() {
                        selectedTarget = value;
                      });
                    },
                  ),
                  const SizedBox(height: 20),

                  // Select account
                  StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                    stream: FirebaseFirestore.instance
                        .collection('users')
                        .doc(uid)
                        .collection('accounts')
                        .snapshots(),
                    builder: (context, snapshot) {
                      if (!snapshot.hasData) {
                        return const CircularProgressIndicator();
                      }

                      final accounts = snapshot.data!.docs.where((account) {
                        final data = account.data();
                        return data['type'] != 'Credit';
                      }).toList();

                      return DropdownButtonFormField<String>(
                        initialValue: selectedAccountId,
                        decoration: const InputDecoration(
                          labelText: "Select Account",
                          border: OutlineInputBorder(),
                        ),
                        items: accounts.map((account) {
                          final data = account.data();

                          return DropdownMenuItem<String>(
                            value: account.id,
                            child: Text(
                              "${data['name']} (\$${(data['balance'] as num).toStringAsFixed(2)})",
                            ),
                          );
                        }).toList(),
                        onChanged: (value) {
                          dialogSetState(() {
                            selectedAccountId = value;

                            if (value != null) {
                              final account = accounts.firstWhere(
                                (account) => account.id == value,
                              );

                              selectedAccountName = account
                                  .data()['name']
                                  .toString();
                            }
                          });
                        },
                      );
                    },
                  ),

                  const SizedBox(height: 20),

                  // Amount
                  TextField(
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    onChanged: (value) {
                      amountText = value;
                    },
                    decoration: const InputDecoration(
                      labelText: "Amount",
                      prefixText: "\$",
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
              ),

              actions: [
                TextButton(
                  onPressed: () {
                    final amount = double.tryParse(amountText);

                    if (selectedAccountId == null ||
                        amount == null ||
                        amount <= 0) {
                      ScaffoldMessenger.of(this.context).showSnackBar(
                        const SnackBar(
                          content: Text(
                            "Select an account and enter a valid amount",
                          ),
                        ),
                      );
                      return;
                    }

                    final selectedGoal = selectedTarget == 'general'
                        ? null
                        : savingsGoals.firstWhere(
                            (goal) => goal['id'] == selectedTarget,
                          );

                    final double available = selectedTarget == 'general'
                        ? generalSavings
                        : (selectedGoal!['savedAmount'] as num).toDouble();

                    if (!isDeposit && amount > available) {
                      ScaffoldMessenger.of(this.context).showSnackBar(
                        const SnackBar(
                          content: Text("Insufficient savings balance"),
                        ),
                      );
                      return;
                    }

                    final String targetName = selectedTarget == 'general'
                        ? 'General Savings'
                        : selectedGoal!['name'].toString();

                    Navigator.pop(dialogContext, {
                      'target': selectedTarget,
                      'targetName': targetName,
                      'accountId': selectedAccountId,
                      'accountName': selectedAccountName,
                      'amount': amount,
                    });
                  },

                  child: const Text("Confirm"),
                ),
              ],
            );
          },
        );
      },
    );

    if (result == null) return;

    try {
      await savingsService.updateSavings(
        isDeposit: isDeposit,
        accountId: result['accountId'],
        targetId: result['target'],
        targetName: result['targetName'],
        amount: result['amount'],
        accountName: result['accountName'],
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Savings updated successfully!")),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text("Transaction failed: $e")));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,

      body: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(15, 40, 15, 15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Savings balance
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    "Total Savings Balance",
                    style: TextStyle(color: Color.fromARGB(255, 0, 0, 0)),
                  ),

                  const SizedBox(height: 20),

                  Text(
                    "\$${totalSavings.toStringAsFixed(2)}",
                    style: const TextStyle(
                      color: Color.fromARGB(255, 61, 61, 61),
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 10),

            // Add and withdraw buttons
            Row(
              children: [
                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => updateSavings(true),
                    icon: const Icon(Icons.add),
                    label: const Text("Add money"),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.amberAccent,
                      foregroundColor: Colors.black,
                    ),
                  ),
                ),
                const SizedBox(width: 10),

                Expanded(
                  child: ElevatedButton.icon(
                    onPressed: () => updateSavings(false),
                    icon: const Icon(Icons.remove),
                    label: const Text("Withdraw"),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 30),

            ElevatedButton.icon(
              onPressed: openAddSavings,
              icon: const Icon(Icons.add),
              label: const Text("Create Saving Goal"),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFA5DCD9),
                foregroundColor: const Color.fromARGB(255, 20, 20, 20),
                padding: const EdgeInsets.symmetric(vertical: 15),
              ),
            ),
            const SizedBox(height: 10),

            // Savings goals
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: const Color.fromARGB(255, 245, 245, 245),
                border: Border.all(
                  color: const Color.fromARGB(255, 43, 75, 60),
                  width: 2,
                ),
                borderRadius: BorderRadius.circular(15),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Text(
                    "My Goals",
                    style: TextStyle(
                      color: Color.fromARGB(255, 7, 7, 7),
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),

                  const SizedBox(height: 15),
                  if (savingsGoals.isEmpty)
                    const Padding(
                      padding: EdgeInsets.all(20),
                      child: Text(
                        "No savings goals yet",
                        textAlign: TextAlign.center,
                        style: TextStyle(color: Colors.blueGrey),
                      ),
                    ),
                  ...savingsGoals.map((goal) {
                    final saved = (goal['savedAmount'] as num).toDouble();
                    final target = (goal['targetAmount'] as num).toDouble();
                    final progress = (saved / target).clamp(0.0, 1.0);
                    final completed = saved >= target;

                    return Container(
                      margin: const EdgeInsets.only(bottom: 12),
                      padding: const EdgeInsets.all(12),

                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.black),
                        borderRadius: BorderRadius.circular(20),
                      ),

                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Expanded(
                              child: Text(
                                goal['name'],
                                style: const TextStyle(
                                  color: Colors.black,
                                  fontWeight: FontWeight.bold,
                                  fontSize: 15,
                                ),
                              ),
                            ),

                            if (completed)
                              const Text(
                                "Completed",
                                style: TextStyle(color: Colors.green),
                              ),

                            IconButton(
                              icon: const Icon(
                                Icons.edit,
                                color: Color.fromARGB(255, 163, 206, 241),
                              ),
                              onPressed: () => editGoal(goal),
                            ),

                            IconButton(
                              icon: const Icon(
                                Icons.delete,
                                color: Colors.red,
                              ),
                              onPressed: () => deleteGoal(goal['id'].toString()),
                            ),
                          ],
                        ),


                          const SizedBox(height: 20),

                          Text(
                            "\$${saved.toStringAsFixed(2)} / \$${target.toStringAsFixed(2)}",
                            style: const TextStyle(
                              color: Color.fromARGB(255, 26, 26, 26),
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                            ),
                          ),

                          const SizedBox(height: 10),

                          ClipRRect(
                            borderRadius: BorderRadius.circular(10),
                            child: LinearProgressIndicator(
                              value: progress,
                              minHeight: 8,
                              backgroundColor: const Color.fromARGB(
                                255,
                                48,
                                48,
                                48,
                              ),
                              valueColor: const AlwaysStoppedAnimation(
                                Color.fromARGB(255, 84, 170, 81),
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),

                          Text(
                            "${(progress * 100).toStringAsFixed(1)}% completed",
                            style: const TextStyle(
                              color: Color.fromARGB(255, 0, 0, 0),
                              fontSize: 10,
                            ),
                          ),
                        ],
                      ),
                    );
                  }),

                  const SizedBox(height: 10),

                  // Create goal
                ],
              ),
            ),

            // Add Savings History
            const SizedBox(height: 30),

            const Text(
              "Savings History",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),

            const SizedBox(height: 20),

            if (savingsHistory.isEmpty) const Text("No transactions yet"),

            ...savingsHistory.map((item) {
              final isDeposit = item['type'] == 'Deposit';
              final date = item['date'] as DateTime;

              return ListTile(
                leading: Icon(
                  isDeposit ? Icons.add_circle : Icons.remove_circle,
                  color: isDeposit ? Colors.green : const Color.fromARGB(255, 202, 66, 56),
                ),
                title: Text(item['type']),
                subtitle: Text(
                  "${item['target']} ${date.month}/${date.day}/${date.year}",
                ),
                trailing: Text(
                  "${isDeposit ? '+' : '-'}\$${(item['amount'] as num).toStringAsFixed(2)}",
                ),
              );
            }),
          ],
        ),
      ),
    );
  }
}
