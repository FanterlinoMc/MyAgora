import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../../helpers/app_logger.dart';
import 'package:uuid/uuid.dart';

import '../Models/messages_model.dart';
import '../helpers/change_notifiiers.dart';

class MessagesPro extends ChangeNotifier {
  static const _uuid = Uuid();
  final _auth = FirebaseAuth.instance.currentUser;

  // Message State
  String? _roomId;
  String? _message;
  String? _name;
  String? _photoUrl;
  String? _messagephotoUrl;
  String? _senderId;
  String? _userId;
  bool _isMe = false;
  bool _isNotMe = false;
  late Timestamp _newMessage;

  // Getters with null safety
  bool get isMe => _isMe;
  bool get isNotMe => _isNotMe;
  String? get roomId => _roomId;
  String? get message => _message;
  String? get photoUrl => _photoUrl;
  String get messagephotoUrl => _messagephotoUrl ?? '';
  String get senderId => _senderId ?? '';
  String get userId => _userId ?? '';
  String get name => _name ?? '';
  Timestamp get onCreated => _newMessage;

  // Message methods
  Future<void> determineMessageSender(String? value) async {
    if (_auth == null) return;

    _isMe = value == _auth!.uid;
    _isMe = value != _auth!.uid;
    notifyListeners();
  }

  void updateMessageDetails({
    String? name,
    String? photoUrl,
    String? message,
    String? roomId,
  }) {
    if (name != null) _name = name;
    if (photoUrl != null) _photoUrl = photoUrl;
    if (message != null) {
      _message = message;
      notifyListeners();
    }
  }

  void generateNewRoomId() {
    _roomId = _uuid.v4();
    notifyListeners();
  }

  Future<void> saveRoom({
    required String senderId,
    required String roomId,
    required String photoUrl,
    required String userName,
    required String storeName,
  }) async {
    final timestamp = Timestamp.now();

    final userRoom = ChatRoomModel(
      isMe: _isMe,
      senderId: senderId,
      message: _message ?? '',
      photoUrl: _auth?.photoURL,
      name: _auth?.displayName,
      newMassage: timestamp,
      roomId: _roomId,
    );

    final storeRoom = ChatRoomModel(
      isMe: _isMe,
      senderId: senderId,
      name: storeName,
      message: _message ?? '',
      photoUrl: photoUrl,
      newMassage: timestamp,
      roomId: _roomId,
    );
    await Future.wait([
      firestoreService.chatListUid(chatRoomModel: storeRoom),
      firestoreService.chatList(
        chatRoomModel: userRoom,
      ),
    ]);

    // Trigger notification for the recipient
    // try {
    // final notificationService = LocalNotificationService();
    // await notificationService.triggerNewMessageNotification(
    // recipientId: senderId,
    // senderId: _auth?.uid ?? '',
    // senderName: _name ?? 'User',
    // messageId: '${_auth?.uid}_${DateTime.now().millisecondsSinceEpoch}',
    // );
    // } catch (e) {
    // AppLogger.debug('Error sending message notification: $e');
    // }
  }

  Future<void> updateRoom({
    required String senderId,
    required String message,
  }) async {
    final timestamp = Timestamp.now();
    final userRoom = ChatRoomModel(
      senderId: senderId,
      message: message,
      newMassage: timestamp,
    );
    final storeRoom = ChatRoomModel(
      senderId: senderId,
      message: message,
      newMassage: timestamp,
    );

    await Future.wait([
      firestoreService.chatListUid(chatRoomModel: storeRoom),
      firestoreService.chatList(
        chatRoomModel: userRoom,
      ),
    ]);
  }

  // Future<void> updateRoom({
  // required String roomId,
  // required String message,
  // required String userId,
  // required String senderId,
  // }) async {
  // final timestamp = Timestamp.now();
//
  // final updateModel = ChatRoomModel(
  // isMe: _isMe,
  // name: _name ?? '',
  // message: _message ?? '',
  // newMassage: Timestamp.now(),
  // roomId: senderId,
//
//
  // );
//
//
//
//
//
  // }
  Future<void> createChatRoom({
    required String roomId,
    required String message,
    required String name,
  }) async {
    final newMessage = MessagesModel(
      isMe: _isMe,
      name: name,
      message: _message ?? '',
      newMassage: Timestamp.now(),
      roomId: senderId,
    );

    await firestoreService.chatRoom(
      messagesModel: newMessage,
      senderId: roomId,
    );
  }

  void reset() {
    _roomId = null;
    _message = null;
    _name = null;
    _photoUrl = null;
    _messagephotoUrl = null;
    _senderId = null;
    _userId = null;
    _isMe = false;
    _isNotMe = false;
    notifyListeners();
  }
}








