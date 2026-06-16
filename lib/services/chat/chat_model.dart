import 'package:cloud_firestore/cloud_firestore.dart';

class RideMessage {
  final String id;
  final String senderId;
  final String senderRole; // 'driver' | 'user'
  final String text;
  final bool isTemplate;
  final DateTime createdAt;
  final bool read;

  const RideMessage({
    required this.id,
    required this.senderId,
    required this.senderRole,
    required this.text,
    required this.isTemplate,
    required this.createdAt,
    required this.read,
  });

  factory RideMessage.fromDoc(DocumentSnapshot doc) {
    final d = doc.data() as Map<String, dynamic>;
    return RideMessage(
      id: doc.id,
      senderId: d['senderId'] as String? ?? '',
      senderRole: d['senderRole'] as String? ?? 'user',
      text: d['text'] as String? ?? '',
      isTemplate: d['isTemplate'] as bool? ?? false,
      createdAt: (d['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      read: d['read'] as bool? ?? false,
    );
  }

  Map<String, dynamic> toMap() => {
    'senderId': senderId,
    'senderRole': senderRole,
    'text': text,
    'isTemplate': isTemplate,
    'createdAt': FieldValue.serverTimestamp(),
    'read': false,
  };
}

class RideChatService {
  final _db = FirebaseFirestore.instance;

  CollectionReference _chatRef(String rideId) =>
      _db.collection('rides').doc(rideId).collection('chat');

  /// Real-time message stream, oldest → newest
  Stream<List<RideMessage>> messagesStream(String rideId) {
    return _chatRef(rideId)
        .orderBy('createdAt', descending: false)
        .snapshots()
        .map((snap) => snap.docs.map(RideMessage.fromDoc).toList());
  }

  /// Send a message
  Future<void> sendMessage({
    required String rideId,
    required String senderId,
    required String senderRole,
    required String text,
    bool isTemplate = false,
  }) async {
    await _chatRef(rideId).add(
      RideMessage(
        id: '',
        senderId: senderId,
        senderRole: senderRole,
        text: text,
        isTemplate: isTemplate,
        createdAt: DateTime.now(),
        read: false,
      ).toMap(),
    );
  }

  /// Mark unread messages from the other party as read
  /// Uses simple equality filter — no composite index needed
  Future<void> markRead(String rideId, String myRole) async {
    final otherRole = myRole == 'user' ? 'driver' : 'user';
    final snap = await _chatRef(rideId)
        .where('senderRole', isEqualTo: otherRole) // ✅ simple == not !=
        .where('read', isEqualTo: false)
        .get();
    if (snap.docs.isEmpty) return;
    final batch = _db.batch();
    for (final doc in snap.docs) {
      batch.update(doc.reference, {'read': true});
    }
    await batch.commit();
  }

  /// Unread count — simple equality filter, no index required
  Stream<int> unreadCountStream(String rideId, String myRole) {
    final otherRole = myRole == 'user' ? 'driver' : 'user';
    return _chatRef(rideId)
        .where('senderRole', isEqualTo: otherRole) // ✅ simple == not !=
        .where('read', isEqualTo: false)
        .snapshots()
        .map((snap) => snap.docs.length);
  }
}
