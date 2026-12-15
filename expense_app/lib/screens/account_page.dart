import 'package:flutter/material.dart';

import 'account_card.dart';
import 'add_account_page.dart';
import '../Services/account_service.dart';

class AccountPage extends StatefulWidget {
  const AccountPage({super.key});

  @override
  State<AccountPage> createState() => _AccountPageState();
}

class _AccountPageState extends State<AccountPage> {
  final AccountService accountService = AccountService();

  Future<void> deleteAccount(String accountId) async {
    await accountService.deleteAccount(accountId);
  }

  Future<void> editAccount(String accountId, Map<String, dynamic> account,) async {
    final updatedAccount = await Navigator.push<Map<String, dynamic>>(
      context, MaterialPageRoute(builder: (context) => AddAccountPage(account: account),),
    
    );

    if (!mounted || updatedAccount == null) return;

    if (updatedAccount['action'] == 'delete') {
      await deleteAccount(accountId);
    } else if (updatedAccount['action'] == 'save') {
      await accountService.updateAccount(accountId, updatedAccount['account']);
    }
  }

  Future<void> openAddAccount() async {
    final newAccount = await Navigator.push<Map<String, dynamic>>(
      context,
      MaterialPageRoute(builder: (context) => const AddAccountPage()),
    );

    if (!mounted || newAccount == null) return;

    await accountService.addAccount(
      name: newAccount['name'], 
      type: newAccount['type'],
      balance: (newAccount['balance'] as num).toDouble(),
      creditLimit: newAccount['creditLimit'] == null ? null : (newAccount['creditLimit'] as num).toDouble(),
      );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color.fromARGB(255, 76, 130, 175),
        foregroundColor: Colors.white,
        onPressed: () {
          openAddAccount();
        },
        child: const Icon(Icons.add),
      ),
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
                  "My Accounts",
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                ),
              ),
            ),
            StreamBuilder(
              stream: accountService.watchAccounts(),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                if (snapshot.hasError) {
                  return Center(child: Text("Error: ${snapshot.error}"));
                }

                final accounts = snapshot.data?.docs ?? [];

                if (accounts.isEmpty) {
                  return const Center(child: Text("No Accounts"));
                }

                return ListView.builder(
                  shrinkWrap: true,
                  physics: const NeverScrollableScrollPhysics(),
                  itemCount: accounts.length,
                  itemBuilder: (context, index) {
                    final doc = accounts[index];
                    final account = doc.data();

                    return AccountCard(
                      name: account['name'], 
                      type: account['type'], 
                      balance: (account['balance'] as num).toDouble(), 
                      creditLimit: account['creditLimit'] == null ? null 
                      : (account['creditLimit'] as num).toDouble(),
                      onEdit: () {
                        editAccount(doc.id, account);
                      }, 
                      onDelete: (){
                        deleteAccount(doc.id);
                      });
                  },
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
