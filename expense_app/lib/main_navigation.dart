
import 'package:expense_app/screens/report_page.dart';
import 'package:flutter/material.dart';

import 'auth_service.dart';
import 'screens/home_page.dart';
import 'screens/transactions_page.dart';
import 'screens/savings_page.dart';
import 'screens/account_page.dart';

class MainNavigation extends StatelessWidget {
  const MainNavigation({super.key});

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 5,
      child: Scaffold(
        backgroundColor: Colors.white,

        appBar: AppBar(
          title: Row(
            children: [
              Image.asset(
                'assets/budgetcolor.png',
                height: 35,
                width: 35,
                fit: BoxFit.contain,
              ),
              const SizedBox(width: 10),
              const Text(
                'Expense Tracker',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),

          backgroundColor: const Color(0xFF142D4E),

          actions: [
            IconButton(
              tooltip: 'Logout',
              icon: const Icon(Icons.logout),
              onPressed: () async {
                await AuthService().signOut();
              },
            ),
          ],

         
        ),

        body: const TabBarView(
          children: [
            HomePage(),
            TransactionsPage(),
            SavingsPage(),
            AccountPage(),
            ReportPage()

          ],
        ),
         bottomNavigationBar: Container(
          margin: const EdgeInsets.fromLTRB(15, 15, 15, 50),
          decoration: BoxDecoration(
            border: Border.all(color: const Color.fromARGB(255, 105, 106, 150), width: 2),
            color: const Color.fromARGB(255, 250, 250, 250),
            borderRadius: BorderRadius.circular(50),
            
          ),
           child: const TabBar(
              labelStyle: TextStyle(
                fontSize: 10,
                fontWeight: FontWeight.bold,
              ),
              indicatorColor: Color.fromARGB(255, 241, 241, 241),
              indicatorWeight: 3,
              labelColor: Color.fromARGB(255, 7, 32, 116),
              unselectedLabelColor: Color.fromARGB(179, 27, 27, 27),
              tabs: [
                Tab(
                  icon: Icon(Icons.home),
                  text: 'Home',
                ),
                Tab(
                  icon: Icon(Icons.receipt_long),
                  text: 'Transactions',
                ),
                Tab(
                  icon: Icon(Icons.attach_money_outlined),
                  text: 'Savings',
                ),
                Tab(
                  icon: Icon(Icons.add_card_outlined),
                  text: 'Accounts',
                ),
                Tab(
                  icon: Icon(Icons.list_alt_outlined),
                  text: 'Report',
                ),
              ],
            ),
         ),
      ),
    );
  }
}
