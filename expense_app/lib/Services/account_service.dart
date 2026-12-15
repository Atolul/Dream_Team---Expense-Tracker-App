import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AccountService {
    final FirebaseFirestore _firestore =
    FirebaseFirestore.instance;

    final FirebaseAuth _auth =
    FirebaseAuth.instance;


// Get current logged-in user's ID
String get userId {
    final user = _auth.currentUser;

    if (user == null) {
        throw StateError("No user is currently logged in");
    }

    return user.uid;
}

// Reference to the logged-in user's accounts
CollectionReference<Map<String, dynamic>> userAccounts() {
    return _firestore
    .collection('users').doc(userId).collection('accounts');
}

// Add account
Future<void> addAccount({
    required String name,
    required String type,
    required double balance,
    double? creditLimit,
}) async {
    final data = <String, dynamic>{
        'name': name,
        'type': type,
        'balance': balance,
        'createdAt': FieldValue.serverTimestamp(),
    };

    if (creditLimit != null){
        data['creditLimit'] = creditLimit;
    }

    await userAccounts().add(data);
}

// Get accounts (real-time)
Stream<QuerySnapshot<Map<String, dynamic>>> watchAccounts(){
    return userAccounts().orderBy('createdAt', descending: true).snapshots();
}

// Get one account
Future<void> updateAccount(
    String accountId,
    Map<String, dynamic> data,)async{
        await userAccounts().doc(accountId).update(data);
    }

// Update Account Balance
Future<void> updateBalance(
    String accountId,
    double newBalance,
) async {
    await userAccounts().doc(accountId).update({
        'balance': newBalance,
    });
}

// Delete Account
Future<void> deleteAccount(String accountId) async {
    await userAccounts().doc(accountId).delete();
}

Future<Map<String, dynamic>> getAccountById(String accountId) async {
    final doc = await _firestore.collection('users').doc(userId).collection('accounts')
    .doc(accountId).get();

    if (!doc.exists){
        throw Exception("Account not found");
    } return doc.data()!;
}

}

