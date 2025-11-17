
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ChatPage extends StatefulWidget {
  final String chatId;
  const ChatPage({super.key, required this.chatId});

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  final _messageController = TextEditingController();
  final _auth = FirebaseAuth.instance;
  final _firestore = FirebaseFirestore.instance;
  String _otherUserEmail = 'Chat';
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _getOtherUserEmail();
  }

  Future<void> _getOtherUserEmail() async {
    try {
      final chatDoc = await _firestore.collection('chats').doc(widget.chatId).get();
      final List<dynamic> users = chatDoc['users'];
      final otherUserId = users.firstWhere((uid) => uid != _auth.currentUser!.uid, orElse: () => null);

      if (otherUserId != null) {
        final userDoc = await _firestore.collection('users').doc(otherUserId).get();
        if (mounted) {
          setState(() {
            _otherUserEmail = userDoc['email'] ?? 'Chat';
          });
        }
      }
    } catch (e) {
      print("Error getting other user's email: $e");
    }
  }

  Future<void> _sendMessage() async {
    if (_messageController.text.trim().isEmpty) return;

    final messageText = _messageController.text.trim();
    _messageController.clear();

    final user = _auth.currentUser!;
    final chatRef = _firestore.collection('chats').doc(widget.chatId);

    final newMessage = {
      'text': messageText,
      'senderId': user.uid,
      'timestamp': FieldValue.serverTimestamp(),
    };

    final batch = _firestore.batch();
    batch.set(chatRef.collection('messages').doc(), newMessage);
    batch.update(chatRef, {
      'lastMessage': messageText,
      'lastTimestamp': FieldValue.serverTimestamp(),
    });

    await batch.commit();

    // Scroll to the bottom after sending a message
    _scrollController.animateTo(
      0.0,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: Text(_otherUserEmail, style: theme.textTheme.titleLarge),
        elevation: 1,
        backgroundColor: theme.colorScheme.surface,
      ),
      body: Column(
        children: [
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: _firestore
                  .collection('chats')
                  .doc(widget.chatId)
                  .collection('messages')
                  .orderBy('timestamp', descending: true)
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(child: Text('Error: ${snapshot.error}'));
                }

                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }

                final messages = snapshot.data!.docs;

                if (messages.isEmpty) {
                    return Center(
                        child: Text(
                            'Say hello!',
                            style: theme.textTheme.headlineSmall?.copyWith(color: theme.colorScheme.onSurface.withOpacity(0.6)),
                        ),
                    );
                }

                return ListView.builder(
                  reverse: true,
                  controller: _scrollController,
                  padding: const EdgeInsets.all(16.0),
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final message = messages[index];
                    final data = message.data() as Map<String, dynamic>;
                    final isMe = data['senderId'] == _auth.currentUser!.uid;

                    return _buildMessageBubble(isMe, data['text'], theme);
                  },
                );
              },
            ),
          ),
          _buildMessageInput(theme),
        ],
      ),
    );
  }

  Widget _buildMessageBubble(bool isMe, String text, ThemeData theme) {
    final alignment = isMe ? Alignment.centerRight : Alignment.centerLeft;
    final bubbleColor = isMe ? theme.colorScheme.primary : theme.colorScheme.secondaryContainer;
    final textColor = isMe ? theme.colorScheme.onPrimary : theme.colorScheme.onSecondaryContainer;

    return Align(
      alignment: alignment,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 5.0),
        padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 10.0),
        decoration: BoxDecoration(
          color: bubbleColor,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(20),
            topRight: const Radius.circular(20),
            bottomLeft: isMe ? const Radius.circular(20) : const Radius.circular(4),
            bottomRight: isMe ? const Radius.circular(4) : const Radius.circular(20),
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 5,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.75),
        child: Text(text, style: theme.textTheme.bodyLarge?.copyWith(color: textColor)),
      ),
    );
  }

  Widget _buildMessageInput(ThemeData theme) {
    return Container(
      padding: const EdgeInsets.all(8.0),
      decoration: BoxDecoration(
        color: theme.cardColor,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
          ),
        ],
      ),
      child: SafeArea(
        child: Row(
          children: [
            Expanded(
              child: TextField(
                controller: _messageController,
                decoration: InputDecoration(
                  hintText: 'Type a message...',
                  filled: true,
                  fillColor: theme.colorScheme.surface,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(30.0),
                    borderSide: BorderSide.none,
                  ),
                  contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                ),
                onSubmitted: (_) => _sendMessage(),
              ),
            ),
            const SizedBox(width: 8),
            FloatingActionButton(
              mini: true,
              onPressed: _sendMessage,
              elevation: 1,
              child: const Icon(Icons.send),
            ),
          ],
        ),
      ),
    );
  }
}
