import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:cloud_functions/cloud_functions.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ChatService {
  final _fn = FirebaseFunctions.instanceFor(region: 'asia-south1');
  final _db = FirebaseFirestore.instance;

  String get uid => FirebaseAuth.instance.currentUser!.uid;

  Stream<QuerySnapshot<Map<String, dynamic>>> messages(String characterId) {
    return _db
        .collection('users/$uid/chats/$characterId/messages')
        .orderBy('createdAt', descending: true)
        .limit(100)
        .snapshots();
  }

  /// Returns null on success, or an error message to show the user.
  Future<String?> send(String characterId, String text) async {
    try {
      await _fn.httpsCallable('chat').call({
        'characterId': characterId,
        'text': text,
      });
      return null;
    } on FirebaseFunctionsException catch (e) {
      return e.message ?? 'Something went wrong.';
    } catch (_) {
      return 'Network error. Please try again.';
    }
  }

  Future<void> report(String characterId, String messageText, String reason) {
    return _db.collection('reports').add({
      'uid': uid,
      'characterId': characterId,
      'messageText': messageText,
      'reason': reason,
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<void> deleteAccount() => _fn.httpsCallable('deleteAccount').call();
}
