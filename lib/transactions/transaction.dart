import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class TransactionsPage extends StatefulWidget {
  final String accountId;
  final String accountName;

  const TransactionsPage({
    super.key,
    required this.accountId,
    required this.accountName,
  });

  @override
  State<TransactionsPage> createState() => _TransactionsPageState();
}

class _TransactionsPageState extends State<TransactionsPage> {
  final amountCtrl = TextEditingController();
  bool isInbound = true;

  Future<void> addTransaction() async {
    if (amountCtrl.text.isEmpty) return;

    final amount = double.tryParse(amountCtrl.text.trim());
    if (amount == null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Enter a valid number')));
      return;
    }

    final accountRef =
        FirebaseFirestore.instance.collection('accounts').doc(widget.accountId);

    try {
      await FirebaseFirestore.instance.runTransaction((transaction) async {
        final snapshot = await transaction.get(accountRef);
        final currentBalance = (snapshot['balance'] as num).toDouble();

        final newBalance =
            isInbound ? currentBalance + amount : currentBalance - amount;

        transaction.update(accountRef, {'balance': newBalance});

        transaction.set(
          accountRef.collection('transactions').doc(),
          {
            'type': isInbound ? 'IN' : 'OUT',
            'amount': amount,
            'createdAt': Timestamp.now(),
          },
        );
      });

      amountCtrl.clear();
      FocusScope.of(context).unfocus();
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Transaction added')));
    } catch (e) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Error: $e')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: Text(widget.accountName),
        backgroundColor: Colors.cyanAccent,
        foregroundColor: Colors.black,
      ),
      body: Column(
        children: [
          _transactionInput(),
          Expanded(child: _transactionList()),
        ],
      ),
    );
  }

  /// ---------- INPUT CARD ----------
  Widget _transactionInput() {
    return Card(
      margin: const EdgeInsets.all(16),
      elevation: 8,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              'Add Transaction',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 16),

            TextField(
              controller: amountCtrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                labelText: 'Amount',
                prefixIcon: const Icon(Icons.currency_rupee),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),

            const SizedBox(height: 14),

            Row(
              children: [
                Expanded(
                  child: ChoiceChip(
                    label: const Text('Inbound'),
                    selected: isInbound,
                    selectedColor: Colors.greenAccent,
                    onSelected: (_) => setState(() => isInbound = true),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: ChoiceChip(
                    label: const Text('Outbound'),
                    selected: !isInbound,
                    selectedColor: Colors.redAccent,
                    onSelected: (_) => setState(() => isInbound = false),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 18),

            SizedBox(
              width: double.infinity,
              height: 48,
              child: ElevatedButton.icon(
                icon: const Icon(Icons.add),
                label: const Text(
                  'Add Transaction',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.cyanAccent,
                  foregroundColor: Colors.black,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                onPressed: addTransaction,
              ),
            )
          ],
        ),
      ),
    );
  }

  /// ---------- TRANSACTION LIST ----------
  Widget _transactionList() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('accounts')
          .doc(widget.accountId)
          .collection('transactions')
          .orderBy('createdAt', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const Center(child: CircularProgressIndicator());
        }

        final docs = snapshot.data!.docs;

        if (docs.isEmpty) {
          return const Center(
            child: Text(
              'No transactions yet',
              style: TextStyle(color: Colors.grey),
            ),
          );
        }

        return ListView.builder(
          padding: const EdgeInsets.symmetric(horizontal: 12),
          itemCount: docs.length,
          itemBuilder: (context, index) {
            final tx = docs[index];
            final isIn = tx['type'] == 'IN';

            return Card(
              elevation: 4,
              margin: const EdgeInsets.symmetric(vertical: 6),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              child: ListTile(
                leading: CircleAvatar(
                  backgroundColor:
                      isIn ? Colors.greenAccent : Colors.redAccent,
                  child: Icon(
                    isIn ? Icons.arrow_downward : Icons.arrow_upward,
                    color: Colors.black,
                  ),
                ),
                title: Text(
                  '₹ ${tx['amount']}',
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: isIn ? Colors.green : Colors.red,
                  ),
                ),
                subtitle: Text(isIn ? 'Inbound' : 'Outbound'),
              ),
            );
          },
        );
      },
    );
  }
}
