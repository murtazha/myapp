
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:go_router/go_router.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../main.dart'; // Import ThemeProvider

class ConversationsPage extends StatefulWidget {
  const ConversationsPage({super.key});

  @override
  State<ConversationsPage> createState() => _ConversationsPageState();
}

class _ConversationsPageState extends State<ConversationsPage> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  Future<void> _createNewConversation() async {
    final currentUser = _auth.currentUser;
    if (currentUser == null) return;

    // In a real app, you'd have a user selection UI
    // For simplicity, let's show a dialog to pick a user
    final usersSnapshot = await _firestore
        .collection('users')
        .where('uid', isNotEqualTo: currentUser.uid)
        .get();

    if (usersSnapshot.docs.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('No other users found to start a chat.')),
      );
      return;
    }

    // Check for existing chats to prevent duplicates
    final existingChatsSnapshot = await _firestore
        .collection('chats')
        .where('users', arrayContains: currentUser.uid)
        .get();
    
    final existingChatPartners = existingChatsSnapshot.docs.map((doc) {
      final users = List<String>.from(doc['users']);
      return users.firstWhere((uid) => uid != currentUser.uid);
    }).toSet();

    final availableUsers = usersSnapshot.docs
        .where((doc) => !existingChatPartners.contains(doc.id))
        .toList();

    if (availableUsers.isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('You are already chatting with all available users.')),
        );
        return;
    }

    // Show a dialog to select a user
    showDialog(
        context: context,
        builder: (context) {
            return AlertDialog(
                title: const Text('Start a new chat'),
                content: SizedBox(
                    width: double.maxFinite,
                    child: ListView.builder(
                        shrinkWrap: true,
                        itemCount: availableUsers.length,
                        itemBuilder: (context, index) {
                            final user = availableUsers[index];
                            return ListTile(
                                title: Text(user['email'] ?? 'Unknown'),
                                onTap: () async {
                                    Navigator.of(context).pop();
                                    final otherUserId = user.id;
                                    final chat = await _firestore.collection('chats').add({
                                        'users': [currentUser.uid, otherUserId],
                                        'lastMessage': 'Chat started!',
                                        'lastTimestamp': FieldValue.serverTimestamp(),
                                    });
                                    context.go('/chat/${chat.id}');
                                },
                            );
                        },
                    ),
                ),
                actions: [
                    TextButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: const Text('Cancel'),
                    ),
                ],
            );
        },
    );
}

  @override
  Widget build(BuildContext context) {
    final currentUser = _auth.currentUser;
    final theme = Theme.of(context);
    final themeProvider = Provider.of<ThemeProvider>(context);

    return Scaffold(
      appBar: AppBar(
        title: Text('Conversations', style: theme.textTheme.headlineMedium),
        actions: [
          IconButton(
            icon: Icon(
              themeProvider.themeMode == ThemeMode.dark
                  ? Icons.light_mode
                  : Icons.dark_mode,
            ),
            onPressed: () => themeProvider.toggleTheme(),
            tooltip: 'Toggle Theme',
          ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await _auth.signOut();
              context.go('/login');
            },
            tooltip: 'Logout',
          ),
        ],
      ),
      body: StreamBuilder<QuerySnapshot>(
        stream: _firestore
            .collection('chats')
            .where('users', arrayContains: currentUser?.uid)
            .orderBy('lastTimestamp', descending: true)
            .snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return Center(
              child: Text('Error: ${snapshot.error}', style: theme.textTheme.bodyLarge),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final chats = snapshot.data!.docs;

          if (chats.isEmpty) {
            return Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(Icons.message_rounded, size: 80, color: theme.colorScheme.secondary),
                  const SizedBox(height: 20),
                  Text('No conversations yet.', style: theme.textTheme.headlineSmall),
                  const SizedBox(height: 8),
                  Text(
                    'Tap the + button to start a new chat.',
                    style: theme.textTheme.bodyLarge?.copyWith(color: theme.colorScheme.onSurface.withOpacity(0.7)),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            );
          }

          return ListView.builder(
            padding: const EdgeInsets.all(8.0),
            itemCount: chats.length,
            itemBuilder: (context, index) {
              final chat = chats[index];
              final otherUserId = (chat['users'] as List<dynamic>)
                  .firstWhere((uid) => uid != currentUser!.uid, orElse: () => null);

              if (otherUserId == null) return const SizedBox.shrink();

              return FutureBuilder<DocumentSnapshot>(
                future: _firestore.collection('users').doc(otherUserId).get(),
                builder: (context, userSnapshot) {
                  if (!userSnapshot.hasData || !userSnapshot.data!.exists) {
                    return Card(
                      child: ListTile(
                        leading: CircleAvatar(backgroundColor: theme.colorScheme.secondaryContainer),
                        title: const Text('Loading User...'),
                      ),
                    );
                  }

                  final userData = userSnapshot.data!;
                  final email = userData['email'] ?? 'Unknown User';
                  final lastMessage = chat['lastMessage'] as String? ?? '';
                  final timestamp = chat['lastTimestamp'] as Timestamp?;

                  return Card(
                    elevation: 2,
                    margin: const EdgeInsets.symmetric(vertical: 6, horizontal: 8),
                    child: ListTile(
                      leading: CircleAvatar(
                        backgroundColor: theme.colorScheme.primary,
                        foregroundColor: theme.colorScheme.onPrimary,
                        child: Text(email[0].toUpperCase(), style: const TextStyle(fontWeight: FontWeight.bold)),
                      ),
                      title: Text(email, style: theme.textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
                      subtitle: Text(
                        lastMessage,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyMedium?.copyWith(color: theme.colorScheme.onSurface.withOpacity(0.8)),
                      ),
                      trailing: timestamp != null
                          ? Text(
                              DateFormat.jm().format(timestamp.toDate()), // Example: 5:30 PM
                              style: theme.textTheme.bodySmall?.copyWith(color: theme.colorScheme.onSurface.withOpacity(0.6)),
                            )
                          : null,
                      onTap: () {
                        context.go('/chat/${chat.id}');
                      },
                    ),
                  );
                },
              );
            },
          );
        },
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _createNewConversation,
        tooltip: 'New Chat',
        child: const Icon(Icons.add_comment_rounded),
      ),
    );
  }
}
