import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import 'biz_card.dart';
import 'card_screen.dart';
import 'cards_db.dart';

class CardsListScreen extends StatefulWidget {
  const CardsListScreen({super.key});

  @override
  State<CardsListScreen> createState() => _CardsListScreenState();
}

class _CardsListScreenState extends State<CardsListScreen> {
  Future<void> _askDelete(BizCard card) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('מחיקת כרטיס'),
        content: Text('למחוק את הכרטיס של ${card.name}?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('ביטול'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('מחק'),
          ),
        ],
      ),
    );

    if (yes != true) return;

    try {
      final reference = CardsDb.cards.doc(card.id);

      // Keep the original data for Undo.
      final original = await reference.get();
      final originalData = original.data();

      if (originalData == null) {
        if (!mounted) return;
        _showMessage('הכרטיס לא נמצא');
        return;
      }

      // Delete the selected document.
      await reference.delete();

      if (!mounted) return;

      ScaffoldMessenger.of(context).clearSnackBars();

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('נמחק'),
          duration: const Duration(seconds: 6),
          action: SnackBarAction(
            label: 'ביטול',
            onPressed: () async {
              try {
                // Restore the same document and creation date.
                await reference.set(originalData);

                if (!mounted) return;

                _showMessage('הכרטיס שוחזר בהצלחה');
              } on FirebaseException catch (e) {
                if (!mounted) return;

                _showMessage('Firestore: ${e.code}');
              }
            },
          ),
        ),
      );
    } on FirebaseException catch (e) {
      if (!mounted) return;

      _showMessage('Firestore: ${e.code}');
    }
  }

  void _showMessage(String text) {
    ScaffoldMessenger.of(context).clearSnackBars();

    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('הכרטיסים שלי')),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(12),
            child: SizedBox(
              width: double.infinity,
              child: FilledButton.icon(
                icon: const Icon(Icons.add),
                label: const Text('כרטיס חדש'),
                onPressed: () => Navigator.pop(context),
              ),
            ),
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: CardsDb.cards
                  .orderBy('createdAt', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(child: Text('Firestore: ${snapshot.error}'));
                }

                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final cards = [
                  for (final doc in snapshot.data!.docs) BizCard.fromDoc(doc),
                ];

                // Bonus: empty list message.
                if (cards.isEmpty) {
                  return const Center(
                    child: Text(
                      'אין עדיין כרטיסים. צרו את הראשון!',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  );
                }

                final countText = '${cards.length} כרטיסים בענן';

                return Column(
                  children: [
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Text(
                        countText,
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                    Expanded(
                      child: ListView(
                        padding: const EdgeInsets.symmetric(horizontal: 12),
                        children: [
                          for (final card in cards)
                            Card(
                              margin: const EdgeInsets.only(bottom: 10),
                              child: ListTile(
                                leading: const Icon(
                                  Icons.badge_outlined,
                                  color: Colors.deepPurple,
                                  size: 32,
                                ),
                                title: Text(
                                  card.name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                                subtitle: Text(card.job),
                                trailing: const Icon(Icons.chevron_right),
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) =>
                                          CardScreen(card: card),
                                    ),
                                  );
                                },
                                onLongPress: () {
                                  _askDelete(card);
                                },
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
