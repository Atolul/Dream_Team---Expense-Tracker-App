
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class SavingsService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  String get uid {
    final user = _auth.currentUser;
    if (user == null) {
      throw Exception("User is not logged in");
    }
    return user.uid;
  }

  // Savings goals collection
  CollectionReference<Map<String, dynamic>> get savingsGoals =>
      _db.collection('users').doc(uid).collection('savingsGoals');

  // Savings history collection
  CollectionReference<Map<String, dynamic>> get savingsTransactions =>
      _db.collection('users').doc(uid).collection('savingsTransactions');

  // General savings document
  DocumentReference<Map<String, dynamic>> get generalSavings =>
      _db.collection('users').doc(uid)
          .collection('savings').doc('general');


  // Create Savings Goal
  Future<void> addGoal({
    required String name,
    required double targetAmount,
  }) async {
    await savingsGoals.add({
      'name': name,
      'targetAmount': targetAmount,
      'savedAmount': 0.0,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }


  // Watch savoings goals
  Stream<QuerySnapshot<Map<String, dynamic>>> watchGoals() {
    return savingsGoals
        .orderBy('createdAt', descending: true)
        .snapshots();
  }


  // Watch general savings
  Stream<DocumentSnapshot<Map<String, dynamic>>> watchGeneralSavings() {
    return generalSavings.snapshots();
  }

  // Watch savings history
  Stream<QuerySnapshot<Map<String, dynamic>>> watchSavingsHistory() {
    return savingsTransactions
        .orderBy('createdAt', descending: true)
        .snapshots();
  }

  Future<void> updateGoal(
  String goalId, {
  required String name,
  required double targetAmount,
}) async {
  final uid = FirebaseAuth.instance.currentUser!.uid;

  await FirebaseFirestore.instance
      .collection('users')
      .doc(uid)
      .collection('savingsGoals')
      .doc(goalId)
      .update({
    'name': name,
    'targetAmount': targetAmount,
  });
}

Future<void> deleteGoal(String goalId) async {
  final uid = FirebaseAuth.instance.currentUser!.uid;

  await FirebaseFirestore.instance
      .collection('users')
      .doc(uid)
      .collection('savingsGoals')
      .doc(goalId)
      .delete();
}



  // Add/withdraw Money
  Future<void> updateSavings({
    required bool isDeposit,
    required String accountId,
    required String targetId,
    required String targetName,
    required double amount,
    required String accountName,
  }) async {
    if (amount <= 0) {
      throw Exception("Amount must be greater than zero");
    }

    final accountRef = _db
        .collection('users')
        .doc(uid)
        .collection('accounts')
        .doc(accountId);

    final DocumentReference<Map<String, dynamic>> savingsRef =
        targetId == 'general'
            ? generalSavings
            : savingsGoals.doc(targetId);

    final historyRef = savingsTransactions.doc();

    await _db.runTransaction((transaction) async {
      // Read account and savings documents first.
      final accountSnapshot = await transaction.get(accountRef);
      final savingsSnapshot = await transaction.get(savingsRef);

      if (!accountSnapshot.exists) {
        throw Exception("Account not found");
      }

      final accountBalance =
          (accountSnapshot.data()?['balance'] as num).toDouble();

      final savingsBalance = targetId == 'general'
          ? (savingsSnapshot.data()?['balance'] as num? ?? 0).toDouble()
          : (savingsSnapshot.data()?['savedAmount'] as num).toDouble();

      if (isDeposit && accountBalance < amount) {
        throw Exception("Insufficient account balance");
      }

      if (!isDeposit && savingsBalance < amount) {
        throw Exception("Insufficient savings balance");
      }

      final newAccountBalance =
          isDeposit
              ? accountBalance - amount
              : accountBalance + amount;

      final newSavingsBalance =
          isDeposit
              ? savingsBalance + amount
              : savingsBalance - amount;

      // Update account
      transaction.update(accountRef, {
        'balance': newAccountBalance,
      });

      // Update savings
      if (targetId == 'general') {
        transaction.set(generalSavings, {
          'balance': newSavingsBalance,
        }, SetOptions(merge: true));
      } else {
        transaction.update(savingsRef, {
          'savedAmount': newSavingsBalance,
        });
      }

      // Save transaction history
      transaction.set(historyRef, {
        'type': isDeposit ? 'Deposit' : 'Withdrawal',
        'amount': amount,
        'target': targetName,
        'accountId': accountId,
        'accountName': accountName,
        'createdAt': FieldValue.serverTimestamp(),
      });
    });
  }
}
