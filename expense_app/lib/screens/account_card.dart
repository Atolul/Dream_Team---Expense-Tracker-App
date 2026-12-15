import 'package:flutter/material.dart';

class AccountCard extends StatelessWidget{
  final String name;
  final String type;
  final double balance;
  final double? creditLimit;

  final VoidCallback onEdit;
  final VoidCallback onDelete;

  const AccountCard({
    super.key,
    required this.name,
    required this.type,
    required this.balance,
    this.creditLimit,
    required this.onEdit,
    required this.onDelete
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: const Color.fromARGB(255, 255, 255, 255),
        borderRadius: BorderRadius.circular(15),
        border: Border.all(
          color: const Color.fromARGB(255, 82, 82, 82),
          width: 2,
        )
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(10, 20, 10, 20),
        child: Row(children: [
        const CircleAvatar(
          backgroundColor: Color.fromARGB(255, 178, 205, 228),
          child: Icon(Icons.account_balance_wallet),
        ),
        const SizedBox(width: 10),

        Expanded(child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(name, style: const TextStyle(
              fontWeight: FontWeight.bold,
            ),
            overflow: TextOverflow.ellipsis,
            ),
            Text(
              type == "Credit" ? "Credi Limit: \$${(creditLimit?? 0.0)!.toStringAsFixed(2)}"
              : type, overflow: TextOverflow.ellipsis,
            )
          ],
        ),),
        const SizedBox(width: 5),

        Text("\$${balance.toStringAsFixed(2)}",
        style: const TextStyle(
          fontWeight: FontWeight.bold,
          fontSize: 14,
        ),
        ),
        IconButton(
          constraints: const BoxConstraints(
            minWidth: 35, minHeight: 35,
          ),
          padding: EdgeInsets.zero,
          iconSize: 20,
          icon: const Icon(Icons.edit, color: Color.fromARGB(255, 163, 206, 241)),
          onPressed: onEdit,
        )
      ],))
      
    );
  }

}