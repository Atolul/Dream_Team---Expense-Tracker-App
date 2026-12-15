
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class BudgetSummary {
  const BudgetSummary({
    required this.amount,
    required this.spent,
    required this.saveUp,
    required this.todaySpent,
    required this.remaining,
    required this.dailyLeft,
    required this.remainingDays,
    required this.progressPercent,
  });

  final double amount;
  final double spent;
  final double saveUp;
  final double todaySpent;
  final double remaining;
  final double dailyLeft;
  final int remainingDays;
  final double progressPercent;
}

class BudgetService {
   // Listen for the latest budget and its summary.
  Stream<BudgetSummary?> watchLatestBudgetSummary() {
    return _budgets
        .orderBy('createdAt', descending: true)
        .limit(1)
        .snapshots()
        .asyncMap((snapshot) async {
      if (snapshot.docs.isEmpty) {
        return null;
      }

      final budgetId = snapshot.docs.first.id;

      return getBudgetSummary(
        budgetId: budgetId,
      );
    });
  }
  
  BudgetService({this.saveUpType = 'save up'});

  final String saveUpType;

  final FirebaseFirestore _firestore =
      FirebaseFirestore.instance;

  final FirebaseAuth _auth = FirebaseAuth.instance;

  String get _userId {
    final user = _auth.currentUser;

    if (user == null) {
      throw StateError('No user is currently logged in.');
    }

    return user.uid;
  }

  CollectionReference<Map<String, dynamic>> get _budgets =>
      _firestore
          .collection('users')
          .doc(_userId)
          .collection('budgets');

  CollectionReference<Map<String, dynamic>> get _transactions =>
      _firestore
          .collection('users')
          .doc(_userId)
          .collection('transactions');

  // Create and save a new budget.
  Future<String> createBudget({
    required double amount,
    required DateTime startDate,
    required DateTime endDate,
  }) async {
    if (amount <= 0) {
      throw ArgumentError.value(
        amount,
        'amount',
        'Must be greater than zero.',
      );
    }

    if (endDate.isBefore(startDate)) {
      throw ArgumentError(
        'End date must be on or after the start date.',
      );
    }

    final start = DateTime(
      startDate.year,
      startDate.month,
      startDate.day,
    );

    final end = DateTime(
      endDate.year,
      endDate.month,
      endDate.day,
    );

    final budget = await _budgets.add({
      'amount': amount,
      'startDate': Timestamp.fromDate(start),
      'endDate': Timestamp.fromDate(end),
      'createdAt': FieldValue.serverTimestamp(),
    });

    return budget.id;
  }

  // Calculate budget totals using Firestore transactions.
  Future<BudgetSummary> getBudgetSummary({
    required String budgetId,
    DateTime? asOf,
  }) async {
    final budgetDoc = await _budgets.doc(budgetId).get();

    if (!budgetDoc.exists) {
      throw StateError('Budget not found.');
    }

    final data = budgetDoc.data()!;

    final amount = (data['amount'] as num).toDouble();

    final startDate =
        (data['startDate'] as Timestamp).toDate();

    final endDate =
        (data['endDate'] as Timestamp).toDate();

    final start = DateTime(
      startDate.year,
      startDate.month,
      startDate.day,
    );

    final end = DateTime(
      endDate.year,
      endDate.month,
      endDate.day,
    );

    final now = asOf ?? DateTime.now();

    final today = DateTime(
      now.year,
      now.month,
      now.day,
    );

    final tomorrow = today.add(
      const Duration(days: 1),
    );

    final endExclusive = end.add(
      const Duration(days: 1),
    );

    // Do not include future transactions.
    final queryEnd = endExclusive.isBefore(tomorrow)
        ? endExclusive
        : tomorrow;

    double spent = 0;
    double saveUp = 0;
    double todaySpent = 0;

    if (queryEnd.isAfter(start)) {
      final transactionDocs = await _transactions
          .where(
            'date',
            isGreaterThanOrEqualTo: Timestamp.fromDate(start),
          )
          .where(
            'date',
            isLessThan: Timestamp.fromDate(queryEnd),
          )
          .get();

      for (final transaction in transactionDocs.docs) {
        final transactionData = transaction.data();

        final type = (
          transactionData['type'] as String? ?? ''
        ).trim().toLowerCase();

        final transactionDate =
            (transactionData['date'] as Timestamp).toDate();

        final transactionDay = DateTime(
          transactionDate.year,
          transactionDate.month,
          transactionDate.day,
        );

        final transactionAmount =
            (transactionData['amount'] as num?)
                    ?.toDouble() ??
                0;

        if (type == saveUpType.trim().toLowerCase()) {
          saveUp += transactionAmount;
        } else if (type == 'expense') {
          spent += transactionAmount;

          if (transactionDay == today) {
            todaySpent += transactionAmount;
          }
        }
      }
    }

    // Calculate remaining money.
    final remaining = amount - (spent + saveUp);

    // Calculate remaining days, including today.
    final firstRemainingDay =
        start.isAfter(today) ? start : today;

    final remainingDays = end.isBefore(firstRemainingDay)
        ? 0
        : end.difference(firstRemainingDay).inDays + 1;

    // Calculate available daily spending money.
    final dailyLeft = remainingDays == 0
        ? 0.0
        : remaining / remainingDays;

    // Calculate percentage of budget used.
    final progressPercent = amount == 0
        ? 0.0
        : ((spent + saveUp) / amount) * 100;

    return BudgetSummary(
      amount: amount,
      spent: spent,
      saveUp: saveUp,
      todaySpent: todaySpent,
      remaining: remaining,
      dailyLeft: dailyLeft,
      remainingDays: remainingDays,
      progressPercent: progressPercent,
    );
  }
}
