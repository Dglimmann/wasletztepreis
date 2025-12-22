import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../services/chat_service.dart';
import 'message_bubble.dart';
import 'chat_input.dart';

class ChatScreen extends StatefulWidget {
  final String chatId;
  final String currentUserId;
  final String otherUserId;

  const ChatScreen({
    super.key,
    required this.chatId,
    required this.currentUserId,
    required this.otherUserId,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final ScrollController _scrollController = ScrollController();

  // simple typing indicator (sets a flag in chat doc). Optional improvement later.
  bool _isSending = false;

  @override
  void initState() {
    super.initState();
    // mark read on open
    ChatHelper.markChatRead(widget.chatId, widget.currentUserId);
  }

  void _scrollToBottom() {
    Future.delayed(const Duration(milliseconds: 150), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final chatRef = FirebaseFirestore.instance
        .collection('chats')
        .doc(widget.chatId);
    return StreamBuilder<DocumentSnapshot>(
      stream: chatRef.snapshots(),
      builder: (context, chatSnap) {
        final chatData = chatSnap.data?.data() as Map<String, dynamic>?;

        return Scaffold(
          appBar: AppBar(
            title: _buildAppBarTitle(),
            elevation: 0,
            backgroundColor: Colors.white,
            foregroundColor: Colors.black,
          ),
          body: Column(
            children: [
              Expanded(
                child: StreamBuilder<QuerySnapshot>(
                  stream:
                      chatRef
                          .collection('messages')
                          .orderBy('timestamp', descending: false)
                          .snapshots(),
                  builder: (context, snap) {
                    if (!snap.hasData)
                      return const Center(child: CircularProgressIndicator());
                    final docs = snap.data!.docs;
                    WidgetsBinding.instance.addPostFrameCallback(
                      (_) => _scrollToBottom(),
                    );

                    return ListView.builder(
                      controller: _scrollController,
                      padding: const EdgeInsets.symmetric(
                        vertical: 10,
                        horizontal: 8,
                      ),
                      itemCount: docs.length,
                      itemBuilder: (context, index) {
                        final m = docs[index].data() as Map<String, dynamic>;
                        final isMine = m['senderId'] == widget.currentUserId;
                        return MessageBubble(msg: m, isMine: isMine);
                      },
                    );
                  },
                ),
              ),

              // input
              ChatInput(chatId: widget.chatId, onSent: _scrollToBottom),
            ],
          ),
        );
      },
    );
  }

  Widget _buildAppBarTitle() {
    // load other user's data quickly
    return FutureBuilder<DocumentSnapshot>(
      future:
          FirebaseFirestore.instance
              .collection('users')
              .doc(widget.otherUserId)
              .get(),
      builder: (context, snap) {
        if (!snap.hasData) return const Text("Chat");
        final d = snap.data!.data() as Map<String, dynamic>;
        final image = d['profileImage'] ?? '';
        final username = d['username'] ?? widget.otherUserId;
        return Row(
          children: [
            CircleAvatar(
              backgroundImage:
                  image != '' ? NetworkImage(image) as ImageProvider : null,
              child: image == '' ? const Icon(Icons.person) : null,
            ),
            const SizedBox(width: 10),
            Text(username, style: const TextStyle(color: Colors.black)),
          ],
        );
      },
    );
  }
}
