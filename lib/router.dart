
// lib/router.dart
import 'package:go_router/go_router.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'screens/login_page.dart';
import 'screens/conversations_page.dart';
import 'screens/chat_page.dart';

// GoRouter configuration
final router = GoRouter(
  redirect: (context, state) {
    final loggedIn = FirebaseAuth.instance.currentUser != null;
    final loggingIn = state.matchedLocation == '/login';

    // if the user is not logged in and not on the login page, redirect to login
    if (!loggedIn && !loggingIn) {
      return '/login';
    }

    // if the user is logged in and on the login page, redirect to home
    if (loggedIn && loggingIn) {
      return '/';
    }

    // no redirect
    return null;
  },
  routes: [
    GoRoute(
      path: '/',
      builder: (context, state) => const ConversationsPage(),
    ),
    GoRoute(
      path: '/login',
      builder: (context, state) => const LoginPage(),
    ),
    GoRoute(
      path: '/chat/:chatId',
      builder: (context, state) {
        final chatId = state.pathParameters['chatId']!;
        return ChatPage(chatId: chatId);
      },
    ),
  ],
);
