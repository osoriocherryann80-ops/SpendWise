import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

const categories = ['Food', 'Transportation', 'School', 'Bills', 'Shopping', 'Other'];

class Budget {
  final double amount;
  final String period; // 'weekly' or 'monthly'
  final DateTime startDate;
  final DateTime endDate;

  Budget(this.amount, this.period, this.startDate, this.endDate);

  factory Budget.fromMap(Map<String, dynamic> m) => Budget(
        (m['amount'] as num).toDouble(),
        m['period'] as String,
        (m['startDate'] as Timestamp).toDate(),
        (m['endDate'] as Timestamp).toDate(),
      );
}

class Expense {
  final String id;
  final double amount;
  final String description;
  final String category;
  final DateTime date;

  Expense(this.id, this.amount, this.description, this.category, this.date);

  factory Expense.fromDoc(QueryDocumentSnapshot<Map<String, dynamic>> d) {
    final m = d.data();
    return Expense(
      d.id,
      (m['amount'] as num).toDouble(),
      m['description'] as String? ?? '',
      m['category'] as String? ?? 'Other',
      (m['date'] as Timestamp).toDate(),
    );
  }
}

class FirestoreService {
  final _db = FirebaseFirestore.instance;

  String get _uid => FirebaseAuth.instance.currentUser!.uid;
  DocumentReference<Map<String, dynamic>> get _userDoc => _db.collection('users').doc(_uid);
  CollectionReference<Map<String, dynamic>> get _expenses => _userDoc.collection('expenses');

  Stream<Budget?> budgetStream() => _userDoc.snapshots().map((s) {
        final b = s.data()?['budget'];
        return b == null ? null : Budget.fromMap(Map<String, dynamic>.from(b));
      });

  Future<void> saveBudget(double amount, String period) {
    final now = DateTime.now();
    final start = DateTime(now.year, now.month, now.day);
    final end = period == 'weekly'
        ? start.add(const Duration(days: 6))
        : DateTime(start.year, start.month + 1, start.day).subtract(const Duration(days: 1));
    return _userDoc.set({
      'budget': {
        'amount': amount,
        'period': period,
        'startDate': Timestamp.fromDate(start),
        'endDate': Timestamp.fromDate(end),
      }
    }, SetOptions(merge: true));
  }

  Stream<List<Expense>> expensesStream() => _expenses
      .orderBy('date', descending: true)
      .snapshots()
      .map((s) => s.docs.map(Expense.fromDoc).toList());

  Future<void> addExpense(double amount, String description, String category, DateTime date) =>
      _expenses.add({
        'amount': amount,
        'description': description,
        'category': category,
        'date': Timestamp.fromDate(date),
      });

  Future<void> updateExpense(
          String id, double amount, String description, String category, DateTime date) =>
      _expenses.doc(id).update({
        'amount': amount,
        'description': description,
        'category': category,
        'date': Timestamp.fromDate(date),
      });

  Future<void> deleteAllExpenses() async {
    final snap = await _expenses.get();
    final batch = _db.batch();
    for (final d in snap.docs) {
      batch.delete(d.reference);
    }
    await batch.commit();
  }

  Future<void> deleteExpense(String id) => _expenses.doc(id).delete();
}
