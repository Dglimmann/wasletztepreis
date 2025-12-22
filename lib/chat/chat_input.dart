import 'dart:io';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_storage/firebase_storage.dart' as firebase_storage;

import '../widgets/media_picker.dart';
import '../services/chat_service.dart';

class ChatInput extends StatefulWidget {
  final String chatId;
  final VoidCallback onSent; // used to scroll
  const ChatInput({super.key, required this.chatId, required this.onSent});

  @override
  State<ChatInput> createState() => _ChatInputState();
}

class _ChatInputState extends State<ChatInput> {
  final TextEditingController _ctrl = TextEditingController();
  bool _sending = false;

  Future<void> _sendText() async {
    final txt = _ctrl.text.trim();
    if (txt.isEmpty) return;
    setState(() => _sending = true);

    final uid = FirebaseAuth.instance.currentUser!.uid;
    await ChatHelper.sendMessage(
      chatId: widget.chatId,
      senderId: uid,
      text: txt,
      type: 'text',
    );

    _ctrl.clear();
    setState(() => _sending = false);
    widget.onSent();
  }

  Future<void> _sendImage(File file) async {
    setState(() => _sending = true);
    final uid = FirebaseAuth.instance.currentUser!.uid;

    final path =
        'chat_media/${widget.chatId}/${DateTime.now().millisecondsSinceEpoch}_${file.hashCode}.jpg';

    final ref = firebase_storage.FirebaseStorage.instance.ref().child(path);

    await ref.putFile(file);
    final url = await ref.getDownloadURL();

    await ChatHelper.sendMessage(
      chatId: widget.chatId,
      senderId: uid,
      mediaUrl: url,
      type: 'image',
    );

    setState(() => _sending = false);
    widget.onSent();
  }

  Future<void> _sendVideo(File file) async {
    setState(() => _sending = true);
    final uid = FirebaseAuth.instance.currentUser!.uid;

    final path =
        'chat_media/${widget.chatId}/${DateTime.now().millisecondsSinceEpoch}_${file.hashCode}.mp4';

    final ref = firebase_storage.FirebaseStorage.instance.ref().child(path);

    await ref.putFile(file);
    final url = await ref.getDownloadURL();

    await ChatHelper.sendMessage(
      chatId: widget.chatId,
      senderId: uid,
      mediaUrl: url,
      type: 'video',
    );

    setState(() => _sending = false);
    widget.onSent();
  }

  Future<void> _onPickImage() async {
    final file = await MediaPicker.pickImageFromGallery();
    if (file != null) await _sendImage(file);
  }

  Future<void> _onCameraImage() async {
    final file = await MediaPicker.pickImageFromCamera();
    if (file != null) await _sendImage(file);
  }

  Future<void> _onPickVideo() async {
    final file = await MediaPicker.pickVideoFromGallery();
    if (file != null) await _sendVideo(file);
  }

  Future<void> _onCameraVideo() async {
    final file = await MediaPicker.pickVideoFromCamera();
    if (file != null) await _sendVideo(file);
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Row(
        children: [
          IconButton(icon: const Icon(Icons.photo), onPressed: _onPickImage),
          IconButton(
            icon: const Icon(Icons.camera_alt),
            onPressed: _onCameraImage,
          ),
          IconButton(icon: const Icon(Icons.videocam), onPressed: _onPickVideo),
          Expanded(
            child: TextField(
              controller: _ctrl,
              decoration: const InputDecoration(
                hintText: 'Nachricht...',
                border: InputBorder.none,
                contentPadding: EdgeInsets.symmetric(
                  vertical: 10,
                  horizontal: 12,
                ),
              ),
            ),
          ),
          IconButton(
            icon:
                _sending
                    ? const CircularProgressIndicator()
                    : const Icon(Icons.send),
            onPressed: _sending ? null : _sendText,
          ),
        ],
      ),
    );
  }
}
