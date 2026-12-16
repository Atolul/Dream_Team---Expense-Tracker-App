import 'package:flutter/material.dart';

// void main() => runApp(MaterialApp(
//   home: AddAccountPage(),
// ));

class AddAccountPage extends StatefulWidget {
  final Map<String, dynamic>? account;
  const AddAccountPage({super.key, this.account});

  @override
  State<AddAccountPage> createState() => _AddAccountPageState();
}

class _AddAccountPageState extends State<AddAccountPage> {
  String _transactionType = "Cash";

  final nameController = TextEditingController();
  final balanceController = TextEditingController();
  final creditLimitController = TextEditingController();

  @override
  void initState() {
    super.initState();

    if (widget.account != null) {
      _transactionType = widget.account!['type'] ?? "Cash";

      nameController.text = widget.account!['name'] ?? '';

      balanceController.text = (widget.account!['balance'] ?? 0).toString();

      creditLimitController.text = (widget.account!['creditLimit'] ?? '')
          .toString();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text(widget.account == null ? "Add Account" : "Edit Account"),
        centerTitle: true,
        backgroundColor: const Color(0xFFD9D9D9),
        foregroundColor: const Color.fromARGB(255, 0, 0, 0),
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(30, 40, 30, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // DEFAULT TYPE: CASH
            DropdownMenu(
              initialSelection: "Cash",
              inputDecorationTheme: InputDecorationTheme(
                  filled: true,
                  fillColor: const Color(0xFFD9D9D9),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                     borderSide: BorderSide.none,),
                ),
              width: MediaQuery.of(context).size.width - 50,
              onSelected: (type) {
                if (type != null) {
                  setState(() {
                    _transactionType = type;
                  });
                }
              },
              // -------------TYPE: INCOME, EXPENSE, TRANSFER ----------------------------------------

              dropdownMenuEntries: <DropdownMenuEntry<String>>[
                DropdownMenuEntry(value: "Cash", label: 'Cash'),
                DropdownMenuEntry(value: "Bank", label: 'Bank'),
                DropdownMenuEntry(value: "Credit", label: 'Credit'),
                DropdownMenuEntry(value: "Other", label: 'Other'),
              ],
            ),
            SizedBox(height: 20),

            // CREDIT TYPE - FORMAT ---------------------------------------------------------------
            // ...[] means if the type is Expense, add the below widgets to the Column
            if (_transactionType == "Credit") ...[
              TextField(
                controller: nameController,
                decoration: InputDecoration(
                  hintText: 'Name',
                  filled: true,
                  fillColor: const Color(0xFFD9D9D9),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide.none,
                  ),
                  prefixIcon: Icon(Icons.add_card_rounded)
                ),
              ),
              SizedBox(height: 20),

              TextField(
                controller: balanceController,
                keyboardType: TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  hintText: 'Current Balance',
                  filled: true,
                  fillColor: const Color(0xFFD9D9D9),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide.none,
                  ),
                  prefixIcon: Icon(Icons.attach_money)
                ),
              ),
              SizedBox(height: 20),

              TextField(
                controller: creditLimitController,
                decoration: InputDecoration(
                  hintText: 'Credit Limit',
                  filled: true,
                  fillColor: const Color(0xFFD9D9D9),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide.none,
                  ),
                  prefixIcon: Icon(Icons.attach_money)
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
                  onPressed: () {
                    final name = nameController.text.trim();
                    final balance =
                        double.tryParse(balanceController.text) ?? 0.0;
                    final creditLimit =
                        double.tryParse(creditLimitController.text) ?? 0.0;

                    final account = {
                      'name': name,
                      'type': _transactionType,
                      'balance': balance,
                      'creditLimit': creditLimit,
                    };

                    if (widget.account == null) {
                      Navigator.pop(context, account);
                    } else {
                      Navigator.pop(context, {
                        'action': 'save',
                        'account': account,
                      });
                    }
                  },
                  child: Text("Save Account"),
                ),
              ),

              SizedBox(height: 200),
            ]
            // OTHER TYPE - FORMAT ---------------------------------------------------------------
            else ...[
              TextField(
                controller: nameController,
                decoration: InputDecoration(
                  hintText: 'Name',
                  filled: true,
                  fillColor: const Color(0xFFD9D9D9),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide.none,
                  ),
                  prefixIcon: Icon(Icons.add_card_rounded)
                ),
              ),
              SizedBox(height: 20),

              TextField(
                controller: balanceController,
                keyboardType: TextInputType.numberWithOptions(decimal: true),
                decoration: InputDecoration(
                  hintText: 'Balance',
                  filled: true,
                  fillColor: const Color(0xFFD9D9D9),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(10),
                    borderSide: BorderSide.none,
                  ),
                  prefixIcon: Icon(Icons.attach_money)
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
                  onPressed: () {
                    final name = nameController.text.trim();
                    final balance =
                        double.tryParse(balanceController.text) ?? 0.0;
                    final creditLimit =
                        double.tryParse(creditLimitController.text) ?? 0.0;

                    final account = {
                      'name': name,
                      'type': _transactionType,
                      'balance': balance,
                      'creditLimit': creditLimit,
                    };

                    if (widget.account == null) {
                      Navigator.pop(context, account);
                    } else {
                      Navigator.pop(context, {
                        'action': 'save',
                        'account': account,
                      });
                    }
                  },
                  child: Text("Save Account"),
                ),
              ),

              SizedBox(height: 200),
            ],
          ],
        ),
      ),
      bottomNavigationBar: (widget.account != null)
          ? SafeArea(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(30, 10, 30, 15),
                child: SizedBox(
                  height: 50,
                  child: ElevatedButton(
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color.fromARGB(255, 230, 118, 110),
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 15),
                    ),
                    onPressed: () {
                      Navigator.pop(context, {'action': 'delete'});
                    },
                    child: const Text("Delete Account"),
                  ),
                ),
              ),
            )
          : null,
    );
  }
}
