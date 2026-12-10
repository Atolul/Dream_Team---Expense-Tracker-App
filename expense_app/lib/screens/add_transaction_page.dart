import 'package:expense_app/Services/transaction_service.dart';
import 'package:flutter/material.dart';

import 'account_data.dart';
import '../Services/transaction_service.dart';

void main() => runApp(MaterialApp(home: AddTransactionPage()));

class AddTransactionPage extends StatefulWidget {
  const new({super.key});

  @override
  State<AddTransactionPage> createState() => _AddTransactionPageState();
}

class _AddTransactionPageState extends State<AddTransactionPage> {
  String _transactionType = "Expense";
  DateTime? selectedDate;
  String? selectedAccountName;
  String? selectedCategory;

  final titleController = TextEditingController();
  final amountController = TextEditingController();
  final notesController = TextEditingController();
  final withdrawController = TextEditingController();
  final noteController = TextEditingController();

  @override
  void dispose() {
    titleController.dispose();
    amountController.dispose();
    notesController.dispose();
    super.dispose();
  }

  // Save Function, connect form to Firestore
  Future<void> saveTransaction() async {
    if (titleController.text.trim().isEmpty ||
        amountController.text.trim().isEmpty ||
        selectedAccountName == null ||
        selectedCategory == null ||
        selectedDate == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please fill in all required fields.")),
      );
      return;
    }

    final amount = double.tryParse(amountController.text.trim());
    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Please enter a valid amount")),
      );
      return;
    }

    try {
      await TransactionService().addTransaction(
        title: titleController.text.trim(),
        amount: amount,
        categoryId: selectedCategory!,
        type: _transactionType,
        date: selectedDate!,
      );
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
                     borderSide: BorderSide.none,)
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
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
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
               DropdownMenu<String>(
                hintText: "Choose an account",
                leadingIcon: const Icon(Icons.add_card_rounded),
                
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
                    selectedAccountName = value;
                  });
                },
                dropdownMenuEntries: AccountData.accounts.map((account){
                  return DropdownMenuEntry<String>(
                    value: account['name'].toString(),
                    label: 
                      "${account['name']} (\$${account['balance'].toStringAsFixed(2)})",
                  );
                }).toList(),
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
                     borderSide: BorderSide.none,),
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

// WITHDRAW
              TextField(
                controller: withdrawController,
                decoration: InputDecoration(
                  filled: true,
                  fillColor: const Color(0xFFD9D9D9),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                     borderSide: BorderSide.none,
                  ),
                  prefixIcon: Icon(Icons.add_card_rounded),
                  hint: const Text("Withdraw From Savings"),
                ),
                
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
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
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
               DropdownMenu<String>(
                hintText: "Choose an account",
                leadingIcon: const Icon(Icons.add_card_rounded),
                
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
                    selectedAccountName = value;
                  });
                },
                dropdownMenuEntries: AccountData.accounts.map((account){
                  return DropdownMenuEntry<String>(
                    value: account['name'].toString(),
                    label: 
                      "${account['name']} (\$${account['balance'].toStringAsFixed(2)})",
                  );
                }).toList(),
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
                     borderSide: BorderSide.none,),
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
// FROM              
              Text("From", style: TextStyle(fontSize: 16)),
              //ACCOUNT
              DropdownMenu<String>(
                hintText: "Choose an account",
                leadingIcon: const Icon(Icons.add_card_rounded),
                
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
                    selectedAccountName = value;
                  });
                },
                dropdownMenuEntries: AccountData.accounts.map((account){
                  return DropdownMenuEntry<String>(
                    value: account['name'].toString(),
                    label: 
                      "${account['name']} (\$${account['balance'].toStringAsFixed(2)})",
                  );
                }).toList(),
                ),

              SizedBox(height: 20),
//ARROW
              Icon(Icons.arrow_downward, size: 30),

// TO
              Text("To", style: TextStyle(fontSize: 16)),
             DropdownMenu<String>(
                hintText: "Choose an account",
                leadingIcon: const Icon(Icons.add_card_rounded),
                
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
                    selectedAccountName = value;
                  });
                },
                dropdownMenuEntries: AccountData.accounts.map((account){
                  return DropdownMenuEntry<String>(
                    value: account['name'].toString(),
                    label: 
                      "${account['name']} (\$${account['balance'].toStringAsFixed(2)})",
                  );
                }).toList(),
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
            // ----------------------------------------------------------------------------
          ],
        ),
      ),
    );
  }
}
