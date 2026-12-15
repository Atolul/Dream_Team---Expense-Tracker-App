import 'package:expense_app/Services/transaction_service.dart';
import 'package:flutter/material.dart';
import '../Services/account_service.dart';

class AddTransactionPage extends StatefulWidget {
  const AddTransactionPage({super.key});

  @override
  State<AddTransactionPage> createState() => _AddTransactionPageState();
}

class _AddTransactionPageState extends State<AddTransactionPage> {
  final AccountService accountService = AccountService();
  String _transactionType = "Expense";
  DateTime? selectedDate;
  String? selectedAccountId;
  String? selectedCategory;
  String? selectedToAccountId;

  final titleController = TextEditingController();
  final amountController = TextEditingController();
  final notesController = TextEditingController();
  final withdrawController = TextEditingController();
  final noteController = TextEditingController();
  final transferAmountController = TextEditingController();

  @override
  void dispose() {
    titleController.dispose();
    amountController.dispose();
    notesController.dispose();
    withdrawController.dispose();
    noteController.dispose();
    transferAmountController.dispose();
    super.dispose();
  }

  // Save Function, connect form to Firestore
  Future<void> saveTransaction() async {
    // Validation

    if (_transactionType == "Transfer") {
      if (selectedAccountId == null ||
          selectedToAccountId == null ||
          transferAmountController.text.trim().isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Please fill in all required fields.")),
        );
        return;
      }

      if (selectedAccountId == selectedToAccountId) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text("Please select two different accounts."),
          ),
        );
        return;
      }
    } else {
      if (titleController.text.trim().isEmpty ||
          amountController.text.trim().isEmpty ||
          selectedAccountId == null ||
          selectedCategory == null ||
          selectedDate == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Please fill in all required fields.")),
        );
        return;
      }
    }

    // Get amount
    final amount = double.tryParse(
      _transactionType == "Transfer"
          ? transferAmountController.text.trim()
          : amountController.text.trim(),
    );

    if (amount == null || !amount.isFinite || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please enter a valid amount.")),
      );
      return;
    }

    // Transaction title
    String transactionTitle = titleController.text.trim();

    try {
      // EXPENSE

      if (_transactionType == "Expense") {
        final account = await accountService.getAccountById(selectedAccountId!);

        final currentBalance = (account['balance'] as num?)?.toDouble() ?? 0.0;

        final accountType = account['type'];

        final creditLimit = (account['creditLimit'] as num?)?.toDouble() ?? 0.0;

        double newBalance;
        double newCreditLimit = creditLimit;

        if (accountType == "Credit") {
          // Check available credit
          if (amount > creditLimit) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text("Insufficient credit limit.")),
            );
            return;
          }

          // Credit spending increases debt
          newBalance = currentBalance + amount;
          newCreditLimit = creditLimit - amount;
        } else {
          // Check Cash/Bank balance
          if (amount > currentBalance) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text("Insufficient balance.")),
            );
            return;
          }

          // Cash/Bank spending decreases balance
          newBalance = currentBalance - amount;
        }

        // Update account ONCE
        await accountService.updateAccount(selectedAccountId!, {
          'balance': newBalance,
          if (accountType == "Credit") 'creditLimit': newCreditLimit,
        });

        // Save Expense
        await TransactionService().addTransaction(
          title: transactionTitle,
          amount: amount,
          categoryId: selectedCategory!,
          type: "Expense",
          date: selectedDate!,
        );
      }
      // TRANSFER
      else if (_transactionType == "Transfer") {
        // Get source and destination accounts
        final fromAccount = await accountService.getAccountById(
          selectedAccountId!,
        );

        final toAccount = await accountService.getAccountById(
          selectedToAccountId!,
        );

        final fromType = fromAccount['type'];
        final toType = toAccount['type'];

        final fromBalance = (fromAccount['balance'] as num?)?.toDouble() ?? 0.0;

        final toBalance = (toAccount['balance'] as num?)?.toDouble() ?? 0.0;

        final toCreditLimit =
            (toAccount['creditLimit'] as num?)?.toDouble() ?? 0.0;

        // Prevent Credit as source
        if (fromType == "Credit") {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text(
                "You cannot transfer money out of a Credit account.",
              ),
            ),
          );
          return;
        }

        // Check source balance
        if (amount > fromBalance) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Insufficient balance.")),
          );
          return;
        }

        // Automatically create transfer title
        transactionTitle = "${fromAccount['name']} ➡️ ${toAccount['name']}";

        // DESTINATION: CREDIT
        if (toType == "Credit") {
          // Prevent paying more than the debt
          if (amount > toBalance) {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text(
                  "Transfer amount cannot exceed the Credit balance owed.",
                ),
              ),
            );
            return;
          }

          // Subtract from Cash/Bank
          await accountService.updateAccount(selectedAccountId!, {
            'balance': fromBalance - amount,
          });

          // Pay Credit:
          // Debt decreases
          // Available credit increases
          await accountService.updateAccount(selectedToAccountId!, {
            'balance': toBalance - amount,
            'creditLimit': toCreditLimit + amount,
          });
        }
        // DESTINATION: CASH / BANK
        else {
          // Subtract from source
          await accountService.updateAccount(selectedAccountId!, {
            'balance': fromBalance - amount,
          });

          // Add to destination
          await accountService.updateAccount(selectedToAccountId!, {
            'balance': toBalance + amount,
          });
        }

        // Save Transfer transaction
        await TransactionService().addTransaction(
          title: transactionTitle,
          amount: amount,
          categoryId: "Transfer",
          type: "Transfer",
          date: selectedDate ?? DateTime.now(),
        );
      }
      // INCOME
      else if (_transactionType == "Income") {
        final account = await accountService.getAccountById(selectedAccountId!);

        final currentBalance = (account['balance'] as num?)?.toDouble() ?? 0.0;

        // Income should go into Cash/Bank
        if (account['type'] == "Credit") {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text("Please select a Cash or Bank account for Income."),
            ),
          );
          return;
        }

        // Add income
        await accountService.updateAccount(selectedAccountId!, {
          'balance': currentBalance + amount,
        });

        // Save Income transaction
        await TransactionService().addTransaction(
          title: transactionTitle,
          amount: amount,
          categoryId: selectedCategory!,
          type: "Income",
          date: selectedDate!,
        );
      }

      // SUCCESS
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Transaction added successfully!")),
      );

      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text("Error: $e")));
    }
  }


  // DATE PICKER
  Future<void> pickDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: DateTime.now(),
      firstDate: DateTime(2000),
      lastDate: DateTime(2200),
    );

    if (date != null) {
      setState(() {
        selectedDate = date;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text("Add Transaction"),
        centerTitle: true,
        backgroundColor: const Color(0xFFD9D9D9),
        foregroundColor: const Color.fromARGB(255, 0, 0, 0),
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(30, 40, 30, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // DEFAULT TYPE: EXPENSE
            DropdownMenu(
              initialSelection: "Expense",
              width: MediaQuery.of(context).size.width - 50,
              inputDecorationTheme: InputDecorationTheme(
                filled: true,
                fillColor: const Color(0xFFD9D9D9),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(10),
                  borderSide: BorderSide.none,
                ),
              ),
              onSelected: (type) {
                if (type != null) {
                  setState(() {
                    _transactionType = type;
                  });
                }
              },
// -------------TYPE: INCOME, EXPENSE, TRANSFER ----------------------------------------

              dropdownMenuEntries: <DropdownMenuEntry<String>>[
                DropdownMenuEntry(value: "Expense", label: 'Expense'),
                DropdownMenuEntry(value: "Income", label: 'Income'),
                DropdownMenuEntry(value: "Transfer", label: 'Transfer'),
              ],
            ),
            SizedBox(height: 20),

// EXPENSE TYPE - FORMAT ---------------------------------------------------------------
            // ...[] means if the type is Expense, add the below widgets to the Column
            if (_transactionType == "Expense") ...[
              //NAME
              TextField(
                controller: titleController,
                keyboardType: TextInputType.text,
                decoration: InputDecoration(
                  hintText: 'Name',
                  filled: true,
                  fillColor: const Color(0xFFD9D9D9),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              SizedBox(height: 20),

              //AMOUNT
              TextField(
                controller: amountController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  hintText: 'Amount',
                  filled: true,
                  fillColor: const Color(0xFFD9D9D9),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              SizedBox(height: 20),

              StreamBuilder(
                stream: accountService.watchAccounts(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const CircularProgressIndicator();
                  }

                  if (snapshot.hasError) {
                    return Text("Error: ${snapshot.error}");
                  }

                  final accounts = snapshot.data?.docs ?? [];

                  return DropdownMenu<String>(
                    key: ValueKey(accounts.map((doc) => doc.id).join()),
                    initialSelection: selectedAccountId,
                    hintText: "Select an Account",
                    width: MediaQuery.of(context).size.width - 60,
                    leadingIcon: const Icon(Icons.add_card_rounded),
                    inputDecorationTheme: InputDecorationTheme(
                      filled: true,
                      fillColor: const Color(0xFFD9D9D9),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide.none,
                      ),
                    ),

                    onSelected: (value) {
                      setState(() {
                        selectedAccountId = value;
                      });
                    },
                    dropdownMenuEntries: accounts.map((doc) {
                      final account = doc.data();
                      final balance =
                          (account['balance'] as num?)?.toDouble() ?? 0.0;
                      return DropdownMenuEntry<String>(
                        value: doc.id,
                        label:
                            "${account['name']} (\$${balance.toStringAsFixed(2)})",
                      );
                    }).toList(),
                  );
                },
              ),

              SizedBox(height: 20),

              //CATEGORY
              DropdownMenu(
                hintText: "Choose a Category",
                leadingIcon: Icon(Icons.category),
                inputDecorationTheme: InputDecorationTheme(
                  filled: true,
                  fillColor: const Color(0xFFD9D9D9),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide.none,
                  ),
                ),

                width: MediaQuery.of(context).size.width - 50,
                menuHeight: 250,
                onSelected: (value) {
                  setState(() {
                    selectedCategory = value;
                  });
                },
                dropdownMenuEntries: <DropdownMenuEntry<String>>[
                  DropdownMenuEntry(
                    value: "Food & Dining",
                    label: 'Food & Dining',
                  ),
                  DropdownMenuEntry(value: "Transport", label: 'Transport'),
                  DropdownMenuEntry(
                    value: "Bills & Utilities",
                    label: 'Bills & Utilities',
                  ),
                  DropdownMenuEntry(value: "Housing", label: 'Housing'),
                  DropdownMenuEntry(value: "Shopping", label: 'Shopping'),
                  DropdownMenuEntry(value: "Education", label: 'Education'),
                  DropdownMenuEntry(value: "Health", label: 'Health'),
                  DropdownMenuEntry(value: "Children", label: 'Children'),
                  DropdownMenuEntry(value: "Financial", label: 'Financial'),
                  DropdownMenuEntry(value: "Pets", label: 'Pets'),
                  DropdownMenuEntry(value: "Social", label: 'Social'),
                  DropdownMenuEntry(value: "Other", label: 'Other'),
                ],
              ),
              SizedBox(height: 20),

              // DATE
              TextField(
                readOnly: true,
                onTap: pickDate,
                decoration: InputDecoration(
                  filled: true,
                  fillColor: const Color(0xFFD9D9D9),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide.none,
                  ),
                  prefixIcon: Icon(Icons.date_range),
                  hintText: selectedDate == null
                      ? "Select Date"
                      : "${selectedDate!.month}/${selectedDate!.day}/${selectedDate!.year}",
                ),
              ),
              SizedBox(height: 20),
              // NOTES
              TextField(
                controller: noteController,
                decoration: InputDecoration(
                  hintText: 'Notes',
                  filled: true,
                  fillColor: const Color(0xFFD9D9D9),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide.none,
                  ),
                  prefixIcon: Icon(Icons.notes),
                ),
              ),
              SizedBox(height: 20),

              SizedBox(
                height: 50,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFA5DCD9),
                    foregroundColor: Colors.black,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                  ),
                  onPressed: saveTransaction,

                  child: Text("Add Transaction"),
                ),
              ),

              SizedBox(height: 200),
            ]
// INCOME TYPE - FORMAT ---------------------------------------------------------------
            else if (_transactionType == "Income") ...[
              //NAME
              TextField(
                controller: titleController,
                keyboardType: TextInputType.text,
                decoration: InputDecoration(
                  hintText: 'Name',
                  filled: true,
                  fillColor: const Color(0xFFD9D9D9),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              SizedBox(height: 20),

              //AMOUNT
              TextField(
                controller: amountController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  hintText: 'Amount',
                  filled: true,
                  fillColor: const Color(0xFFD9D9D9),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
              SizedBox(height: 20),

              //ACCOUNT
              StreamBuilder(
                stream: accountService.watchAccounts(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const CircularProgressIndicator();
                  }

                  if (snapshot.hasError) {
                    return Text("Error: ${snapshot.error}");
                  }

                  final accounts = (snapshot.data?.docs ?? []).where((doc) {
                    final account = doc.data();
                    return account['type'] != 'Credit';
                  }).toList();

                  return DropdownMenu<String>(
                    hintText: "Select an Account",
                    key: ValueKey(accounts.map((doc) => doc.id).join()),
                    initialSelection: selectedAccountId,
                    width: MediaQuery.of(context).size.width - 60,
                    leadingIcon: const Icon(Icons.add_card_rounded),
                    inputDecorationTheme: InputDecorationTheme(
                      filled: true,
                      fillColor: const Color(0xFFD9D9D9),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide.none,
                      ),
                    ),

                    onSelected: (value) {
                      setState(() {
                        selectedAccountId = value;
                      });
                    },
                    dropdownMenuEntries: accounts.map((doc) {
                      final account = doc.data();
                      final balance = (account['balance'] as num).toDouble();
                      return DropdownMenuEntry<String>(
                        value: doc.id,
                        label:
                            "${account['name']} (\$${balance.toStringAsFixed(2)})",
                      );
                    }).toList(),
                  );
                },
              ),

              SizedBox(height: 20),

              // CATEGORY
              DropdownMenu(
                hintText: "Choose a Category",
                leadingIcon: Icon(Icons.category),
                inputDecorationTheme: InputDecorationTheme(
                  filled: true,
                  fillColor: const Color(0xFFD9D9D9),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide.none,
                  ),
                ),
                width: MediaQuery.of(context).size.width - 50,
                menuHeight: 250,
                onSelected: (value) {
                  setState(() {
                    selectedCategory = value;
                  });
                },
                dropdownMenuEntries: <DropdownMenuEntry<String>>[
                  DropdownMenuEntry(value: "Salary", label: 'Salary'),
                  DropdownMenuEntry(value: "Bonus", label: 'Bonus'),
                  DropdownMenuEntry(value: "Freelance", label: 'Freelance'),
                  DropdownMenuEntry(value: "Investment", label: 'Investment'),
                  DropdownMenuEntry(value: "Other", label: 'Other'),
                ],
              ),
              SizedBox(height: 20),

              // DATE
              TextField(
                readOnly: true,
                onTap: pickDate,
                decoration: InputDecoration(
                  filled: true,
                  fillColor: const Color(0xFFD9D9D9),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide.none,
                  ),
                  prefixIcon: Icon(Icons.date_range),
                  hintText: selectedDate == null
                      ? "Select Date"
                      : "${selectedDate!.month}/${selectedDate!.day}/${selectedDate!.year}",
                ),
              ),
              SizedBox(height: 20),

              //NOTES
              TextField(
                controller: noteController,
                decoration: InputDecoration(
                  hintText: 'Notes',
                  filled: true,
                  fillColor: const Color(0xFFD9D9D9),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide.none,
                  ),
                  prefixIcon: Icon(Icons.notes),
                ),
              ),
              SizedBox(height: 20),

              // BUTTON
              SizedBox(
                height: 50,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFA5DCD9),
                    foregroundColor: Colors.black,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                  ),
                  onPressed: saveTransaction,

                  child: Text("Add Transaction"),
                ),
              ),

              SizedBox(height: 200),
            ]
// TRANSFER TYPE - FORMAT ---------------------------------------------------------------
            else ...[
              TextField(
                controller: transferAmountController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  hintText: 'Enter Transfer Amount',
                  filled: true,
                  fillColor: const Color(0xFFD9D9D9),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide.none,
                  ),
                  prefixIcon: Icon(Icons.attach_money),
                ),
              ),

              SizedBox(height: 20),

              // FROM
              Text("From", style: TextStyle(fontSize: 16)),
              //ACCOUNT
              StreamBuilder(
                stream: accountService.watchAccounts(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const CircularProgressIndicator();
                  }

                  if (snapshot.hasError) {
                    return Text("Error: ${snapshot.error}");
                  }

                  final accounts = (snapshot.data?.docs ?? []).where((doc) {
                    final account = doc.data();
                    return account['type'] != 'Credit';
                  }).toList();

                  return DropdownMenu<String>(
                    hintText: "Select an Account",
                    key: ValueKey(accounts.map((doc) => doc.id).join()),
                    initialSelection: selectedAccountId,
                    width: MediaQuery.of(context).size.width - 60,
                    leadingIcon: const Icon(Icons.add_card_rounded),
                    inputDecorationTheme: InputDecorationTheme(
                      filled: true,
                      fillColor: const Color(0xFFD9D9D9),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide.none,
                      ),
                    ),

                    onSelected: (value) {
                      setState(() {
                        selectedAccountId = value;
                      });
                    },
                    dropdownMenuEntries: accounts.map((doc) {
                      final account = doc.data();
                      final balance = (account['balance'] as num).toDouble();
                      return DropdownMenuEntry<String>(
                        value: doc.id,
                        label:
                            "${account['name']} (\$${balance.toStringAsFixed(2)})",
                      );
                    }).toList(),
                  );
                },
              ),

              SizedBox(height: 20),
              //ARROW
              Icon(Icons.arrow_downward, size: 30),

              // TO
              Text("To", style: TextStyle(fontSize: 16)),
              StreamBuilder(
                stream: accountService.watchAccounts(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const CircularProgressIndicator();
                  }

                  if (snapshot.hasError) {
                    return Text("Error: ${snapshot.error}");
                  }

                  final accounts = (snapshot.data?.docs ?? []).toList();

                  return DropdownMenu<String>(
                    hintText: "Select an Account",
                    key: ValueKey(accounts.map((doc) => doc.id).join()),
                    initialSelection: selectedToAccountId,
                    width: MediaQuery.of(context).size.width - 60,
                    leadingIcon: const Icon(Icons.add_card_rounded),
                    inputDecorationTheme: InputDecorationTheme(
                      filled: true,
                      fillColor: const Color(0xFFD9D9D9),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(10),
                        borderSide: BorderSide.none,
                      ),
                    ),

                    onSelected: (value) {
                      setState(() {
                        selectedToAccountId = value;
                      });
                    },
                    dropdownMenuEntries: accounts.map((doc) {
                      final account = doc.data();
                      final balance = (account['balance'] as num).toDouble();
                      return DropdownMenuEntry<String>(
                        value: doc.id,
                        label:
                            "${account['name']} (\$${balance.toStringAsFixed(2)})",
                      );
                    }).toList(),
                  );
                },
              ),

              SizedBox(height: 20),

              //NOTES
              TextField(
                controller: noteController,
                decoration: InputDecoration(
                  hintText: 'Notes',
                  filled: true,
                  fillColor: const Color(0xFFD9D9D9),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide.none,
                  ),
                  prefixIcon: Icon(Icons.notes),
                ),
              ),
              SizedBox(height: 20),

              // BUTTON
              SizedBox(
                height: 50,
                child: ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFFA5DCD9),
                    foregroundColor: Colors.black,
                    padding: const EdgeInsets.symmetric(vertical: 15),
                  ),
                  onPressed: saveTransaction,

                  child: Text("Transfer Money"),
                ),
              ),

              SizedBox(height: 200),
            ],
// ----------------------------------------------------------------------------
          ],
        ),
      ),
    );
  }
}
