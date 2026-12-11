import 'package:flutter/material.dart';
import 'account_card.dart';
import 'add_account_page.dart';
import 'account_data.dart';

class AccountPage extends StatefulWidget{
  const new({super.key});

  @override
  State<AccountPage> createState() => _AccountPageState();
}

class _AccountPageState extends State<AccountPage> {
  void deleteAccount(int index){
    setState(() {
      AccountData.accounts.removeAt(index);
    });
  }

  Future<void> editAccount(int index) async {
    final account = AccountData.accounts[index];

    final updatedAccount = await Navigator.push<Map<String, dynamic>>(
      context, 
      MaterialPageRoute(builder: (context) => AddAccountPage(
        account: account,
      ))
    );

    if (!mounted || updatedAccount == null) return;

    if (updatedAccount['action'] == 'delete'){
      deleteAccount(index);
    } else if(updatedAccount['action'] == 'save'){
      setState(() {
        AccountData.accounts[index] = updatedAccount['account'];
      });
    }
  }
 

  Future<void> openAddAccount() async {
    final newAccount = await Navigator.push<Map<String, dynamic>>(context,
    MaterialPageRoute(builder: (context) => const AddAccountPage(),
    ), );

    if (newAccount != null){
      setState(() {
        AccountData.accounts.add(newAccount);
      });
    }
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
                  const Padding(padding: EdgeInsets.all(20),
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: Text("My Accounts", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                  ),
                  ),
                

                  if (AccountData.accounts.isEmpty)
                  const Center(
                    child: Text("No Accounts"),
                  ) else
                  ListView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: AccountData.accounts.length,
                    itemBuilder: (context, index){
                      final account = AccountData.accounts[index];

                      return AccountCard(
                        name: account['name'], 
                        type: account['type'], 
                        balance: account['balance'],
                        creditLimit: account['creditLimit'],

                        onEdit: (){
                          editAccount(index);

                        },

                        onDelete: (){
                          deleteAccount(index);
                        },
                        
                        );
                    },
                    
                  )
                  
           
                    ]           
            ),
        ),
      );
    }
}