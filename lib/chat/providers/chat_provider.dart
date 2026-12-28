import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:doctro/chat/constants/firestore_constants.dart';
import 'package:doctro/chat/models/message_chat.dart';
import 'package:doctro/chat/providers/chat_push.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ChatProvider {
  final SharedPreferences prefs;
  final FirebaseFirestore firebaseFirestore;
  final FirebaseStorage firebaseStorage;

  final ChatPush chatPush;

  ChatProvider(
      {required this.firebaseFirestore,
      required this.prefs,
      required this.firebaseStorage,
      ChatPush? chatPush})
      : chatPush = chatPush ?? ChatPush();

  String? getPref(String key) {
    return prefs.getString(key);
  }

  UploadTask uploadFile(File image, String fileName) {
    Reference reference = firebaseStorage.ref().child(fileName);
    UploadTask uploadTask = reference.putFile(image);
    return uploadTask;
  }

  Future<void> updateDataFirestore(String collectionPath, String docPath,
      Map<String, dynamic> dataNeedUpdate) {
    return firebaseFirestore
        .collection(collectionPath)
        .doc(docPath)
        .update(dataNeedUpdate);
  }

  Stream<QuerySnapshot> getChatStream(String groupChatId, int limit) {
    return firebaseFirestore
        .collection(FirestoreConstants.pathMessageCollection)
        .doc(groupChatId)
        .collection(groupChatId)
        .orderBy(FirestoreConstants.timestamp, descending: true)
        .limit(limit)
        .snapshots();
  }

  /// Completes once the message is in Firestore. [timestamp] (ms since
  /// epoch) is the message's id and time: a retry passes the first try's,
  /// so a message whose first write did land is written over, never twice.
  Future<void> sendMessage(String content, int type, String groupChatId,
      String currentUserId, String peerId,
      {String? timestamp}) {
    final ts = timestamp ?? DateTime.now().millisecondsSinceEpoch.toString();
    DocumentReference documentReference = firebaseFirestore
        .collection(FirestoreConstants.pathMessageCollection)
        .doc(groupChatId)
        .collection(groupChatId)
        .doc(ts);

    MessageChat messageChat = MessageChat(
      idFrom: currentUserId,
      idTo: peerId,
      timestamp: ts,
      content: content,
      type: type,
    );

    return firebaseFirestore.runTransaction((transaction) async {
      transaction.set(
        documentReference,
        messageChat.toJson(),
      );
    });
  }

  /// Pushes [peerId] about the message just sent, through astra-notify
  /// ([ChatPush]): the server checks the sign-in and the message, and sends
  /// "New message" / "Photo" with the sender's name, never the text. This
  /// used to POST to Google's legacy FCM API (shut down) with a server key
  /// in the app. Fire-and-forget: never throws.
  Future<bool> sendNotification(String peerId, int type) =>
      chatPush.send(peerId, type);
}

class TypeMessage {
  static const text = 0;
  static const image = 1;
  static const sticker = 2;
}
