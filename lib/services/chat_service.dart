import 'package:cloud_firestore/cloud_firestore.dart';

class ChatHelper {
  /// Returns an existing chatId between the two users or creates a new one.
  static Future<String> openOrCreateChat(
    String currentUserId,
    String otherUserId,
  ) async {
    // Search for an existing chat that contains both members.
    final query =
        await FirebaseFirestore.instance
            .collection('chats')
            .where('members', arrayContains: currentUserId)
            .get();

    for (var doc in query.docs) {
      final List members = doc['members'];
      if (members.contains(otherUserId)) {
        return doc.id; // already exists
      }
    }

    // Create new chat doc
    final newChatRef = await FirebaseFirestore.instance.collection('chats').add(
      {
        'members': [currentUserId, otherUserId],
        'lastMessage': '',
        'lastMessageType': 'system',
        'lastMessageTime': FieldValue.serverTimestamp(),
        'unread_${currentUserId}': 0,
        'unread_${otherUserId}': 0,
      },
    );

    return newChatRef.id;
  }

  /// Send a message and update chat metadata (lastMessage etc.)
  static Future<void> sendMessage({
    required String chatId,
    required String senderId,
    String? text,
    String? mediaUrl,
    required String type, // "text","image","video","post","car","profile"
    Map<String, dynamic>? extra, // optional fields like postId/carId
  }) async {
    final msgRef =
        FirebaseFirestore.instance
            .collection('chats')
            .doc(chatId)
            .collection('messages')
            .doc();

    final now = FieldValue.serverTimestamp();

    final msgData = {
      'senderId': senderId,
      'type': type,
      'text': text ?? '',
      'mediaUrl': mediaUrl ?? '',
      'timestamp': now,
      ...?extra,
    };

    // Add message
    await msgRef.set(msgData);

    final chatRef = FirebaseFirestore.instance.collection('chats').doc(chatId);

    // Update last message & unread counters (increment for non-sender)
    final chatSnap = await chatRef.get();
    if (!chatSnap.exists) return;

    final members = List<String>.from(chatSnap['members'] ?? []);
    final updates = {
      'lastMessage': (type == 'text') ? (text ?? '') : (type.toUpperCase()),
      'lastMessageType': type,
      'lastMessageTime': now,
    };

    // increment unread for everyone except sender
    for (var m in members) {
      if (m != senderId) {
        updates['unread_$m'] = FieldValue.increment(1);
      }
    }

    await chatRef.update(updates);
  }

  /// Mark messages as read for a user (set unread_<uid> to 0)
  static Future<void> markChatRead(String chatId, String userId) async {
    final chatRef = FirebaseFirestore.instance.collection('chats').doc(chatId);
    await chatRef.update({'unread_$userId': 0});
  }
}
