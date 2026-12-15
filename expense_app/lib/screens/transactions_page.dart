
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:expense_app/Services/transaction_service.dart';
import 'package:expense_app/screens/add_transaction_page.dart';
import 'package:flutter/material.dart';

class TransactionsPage extends StatefulWidget {
  const TransactionsPage({super.key});

  @override
  State<TransactionsPage> createState() => _TransactionsPageState();
}

class _TransactionsPageState extends State<TransactionsPage> {

  final TextEditingController searchController = TextEditingController();
  String searchQuery = "";
  
  @override
  Widget build(BuildContext context) {
    final transactionService = TransactionService();

    return Scaffold(
      backgroundColor: Colors.white,
    
      body: Column(
        children: [
          Padding(padding: const EdgeInsets.all(20),
          child: TextField(
            controller: searchController,
            decoration: InputDecoration(
              hintText: "Search transactions...",
              prefixIcon: const Icon(Icons.search),
              filled: true,
              fillColor: const Color.fromARGB(255, 221, 221, 221),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide.none,
              )
            ),
            onChanged:(value) {
              setState(() {
                searchQuery = value.toLowerCase();
              });
            }
          ),
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
            stream: transactionService.getTransactions(),
            builder: (context, snapshot){
              //Loading 
              if (snapshot.connectionState == ConnectionState.waiting){
                return const Center(child: CircularProgressIndicator(color: Colors.green),);
              }
              if (snapshot.hasError){
                  return Center(
                    child: Text("Error: ${snapshot.error}")
                  );        
            }
          
            // Empty transaction list
            if (!snapshot.hasData || snapshot.data!.docs.isEmpty){
              return Center(
                child: Column(mainAxisAlignment: MainAxisAlignment.center,
                children: const [
                  
                  Icon(
                    Icons.receipt_long, size: 70, color: Color.fromARGB(255, 145, 182, 231),
                  ),
                  SizedBox(height: 20),
          
                  Text(
                    "Your Transactions",
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.black
                    )
                  ),
                  SizedBox(height: 10),
          
                  Text(
                    'Your transactions will appear here.',
                    style: TextStyle(
                      fontSize: 15,
                      color: Color.fromARGB(255, 0, 0, 0),
                    )
                  )
                ],
                ),
              );
            }

            // Search Logic
            final transactions = snapshot.data!.docs.where((transaction){
              final data = transaction.data();
              final type = data['type'] ?? 'Expense';
              final isTransfer = type == 'Transfer';

              final title = (data['title'] ?? '').toString().toLowerCase();
              final category = isTransfer ? 'Transfer' : data['categoryId'] ?? 'Other';
              final amount = (data['amount']??'').toString();

              // Search by timestamp
              final dateValue = data['date'];
              String date = '';

              if (dateValue is Timestamp){
                final transactionDate = dateValue.toDate();
                date = "${transactionDate.month}/"
                "${transactionDate.day}/"
                "${transactionDate.year}";
              }

              return title.contains(searchQuery) || category.contains(searchQuery)
              || date.contains(searchQuery) || amount.contains(searchQuery);
            }).toList();

            // Display transactions
            return ListView.builder(padding: const EdgeInsets.all(20),
            itemCount: transactions.length,
            itemBuilder: (context, index){
              final transaction = transactions[index];
              final data = transaction.data();
              final type = data['type'] ?? 'Expense';
              final isIncome = type == 'Income';
              final isTransfer = type == 'Transfer';
          
              final title = data['title'] ?? 'Untitle';
              final amount = (data['amount'] as num?)?.toDouble()?? 0.0;
              final category = data['categoryId'] ?? 'Other';
              
          
              final dateValue = data['date'];
          
              String date = '';
          
              if (dateValue is Timestamp){
                final transactionDate = dateValue.toDate();
          
                date = "${transactionDate.month}/${transactionDate.day}/${transactionDate.year}";
              }
          
          
              final amountColor = isIncome ? Colors.green : isTransfer ? Colors.blue : const Color.fromARGB(255, 185, 94, 88);
              final amountPrefix = isIncome ? '+' : isTransfer ? '' : '-';
          
              return Card(
                color: Colors.white,
                elevation: 0,
                margin: const EdgeInsets.only(bottom: 12),
          
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                  side: const BorderSide(
                    color: Color.fromARGB(255, 96, 132, 161),
                    width: 2,
                  )
                ),
          
                child: ListTile(
                  leading: CircleAvatar(
                    backgroundColor: const Color.fromARGB(255, 87, 138, 168),
                    child: Icon(
                      isIncome ? Icons.arrow_upward : isTransfer ? Icons.swap_horiz : Icons.arrow_downward,
                      color: const Color.fromARGB(255, 230, 230, 230),
                    )
                  ),
          
                  // Transaction name
                  title: Text(title.toString(), style: const TextStyle(fontWeight: FontWeight.bold,
                  color: Color.fromARGB(255, 0, 0, 0)),),
          
                  //Category and date
                  subtitle: Text("$category $date",
                  style: const TextStyle(color: Color.fromARGB(255, 126, 126, 126)),
                  ),
                  trailing: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text("$amountPrefix\$${amount.toStringAsFixed(2)}",
                      style: TextStyle(
                        color: amountColor, fontWeight: FontWeight.bold, 
                        fontSize: 18,
                      ),
                      ),
          
                      PopupMenuButton<String>(
                        onSelected: (value) async{
                          if (value == 'delete') {
                            try {
                              await transactionService.deleteTransaction(transactionId: transaction.id);
          
                            } catch (e) {
                              if (!context.mounted) return;
          
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text("Delete failed: $e"))
                              );
                            }
                          }
                        },
                        itemBuilder: (context) => [
                          const PopupMenuItem(
                            value: 'delete',
                            child: Text('delete'),
                          )
                        ],
                      )
                    ],
                  ),
                ),
              );
            }
            );
            },
          ),
      ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: const Color.fromARGB(255, 76, 130, 175),
        foregroundColor: Colors.white,
        onPressed: () {
          Navigator.push(context, MaterialPageRoute(builder: (context) => const AddTransactionPage()));

        },
        child: const Icon(Icons.add),
      ),   
    );
  }
}
