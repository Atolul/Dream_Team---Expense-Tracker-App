
import 'package:cloud_firestore/cloud_firestore.dart';

class BudgetModel {
  final double amount;
  final DateTime startDate;
  final DateTime endDate;

  BudgetModel({
    required this.amount,
    required this.startDate,
    required this.endDate,
  });

  Map<String, dynamic> toMap() {
    return {
      'amount': amount,
      'startDate': Timestamp.fromDate(startDate),
      'endDate': Timestamp.fromDate(endDate),
    };
  }

  factory BudgetModel.fromMap(Map<String, dynamic> map) {
    DateTime convertDate(dynamic value) {
      if (value is Timestamp) {
        return value.toDate();
      }

      if (value is DateTime) {
        return value;
      }

      if (value is String) {
        return DateTime.parse(value);
      }

      throw FormatException('Invalid budget date: $value');
    }

    return BudgetModel(
      amount: (map['amount'] as num).toDouble(),
      startDate: convertDate(map['startDate']),
      endDate: convertDate(map['endDate']),
    );
  }
}
