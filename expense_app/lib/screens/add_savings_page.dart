import 'package:flutter/material.dart';

// void main() => runApp(MaterialApp(
//   home: AddSavingsPage(),
// ));

class AddSavingsPage extends StatefulWidget {
  const AddSavingsPage({super.key});

  @override
  State<AddSavingsPage> createState() => _AddSavingsPageState();
}

class _AddSavingsPageState extends State<AddSavingsPage> {
  final nameController = TextEditingController();
  final targetController = TextEditingController();

  @override
  void dispose() {
    nameController.dispose();
    targetController.dispose();
    super.dispose();
  }

  void saveGoal() {
    String name = nameController.text.trim();
    double? target = double.tryParse(targetController.text);

    if (name.isEmpty || target == null || target <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Please enter a valid goal name and amount."),
        ),
      );
      return;
    }
    final goal = {'name': name, 'targetAmount': target, 'savedAmount': 0.0};
    Navigator.pop(context, goal);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: Text("Add Savings"),
        centerTitle: true,
        backgroundColor: const Color(0xFFD9D9D9),
        foregroundColor: const Color.fromARGB(255, 0, 0, 0),
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.fromLTRB(30, 40, 30, 0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const Text(
              "Goal Name",
              style: TextStyle(
                color: Color.fromARGB(255, 0, 0, 0),
                fontSize: 16,
              ),
            ),
            const SizedBox(height: 10),

            TextField(
              controller: nameController,
              style: const TextStyle(color: Color.fromARGB(255, 0, 0, 0)),
            ),

            const SizedBox(height: 25),


            const SizedBox(height: 10),
            TextField(
              controller: targetController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              style: const TextStyle(color: Color.fromARGB(255, 0, 0, 0)),
              decoration: const InputDecoration(
                hintText: "Enter target amount",
                hintStyle: TextStyle(color: Colors.grey),
                prefixIcon: Icon(Icons.attach_money, color: Colors.green),
                border: OutlineInputBorder(),
              ),
            ),

            const SizedBox(height: 35),

            SizedBox(
              height: 50,
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFA5DCD9),
                  foregroundColor: Colors.black,
                  padding: const EdgeInsets.symmetric(vertical: 15),
                ),
                onPressed: saveGoal,
                child: const Text(
                  "Create Goal",
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
