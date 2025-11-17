# Blueprint: Flutter Chat App

## Overview

This document outlines the architecture, features, and design of a real-time chat application built with Flutter and Firebase. The app provides a modern, responsive, and user-friendly interface for messaging.

## Core Features

- **User Authentication**: Secure login and registration using Firebase Authentication (email and password).
- **Real-time Messaging**: Instant message delivery and updates powered by Cloud Firestore.
- **Conversation Management**: Users can view all their conversations, sorted by the most recent message.
- **Start New Chats**: Ability to initiate new conversations with other registered users through a user selection dialog.
- **Modern Theming**: A sophisticated theme system with support for both light and dark modes, easily switchable by the user.
- **Responsive UI**: The user interface is designed to be clean, intuitive, and responsive across different screen sizes.

## Architecture & Tech Stack

- **Framework**: Flutter
- **Backend & Database**: Firebase (Authentication, Cloud Firestore)
- **State Management**: `provider` (for theme management)
- **Routing**: `go_router` (for declarative, URL-based navigation)
- **Styling**: `google_fonts` and Material Design 3 components.
- **Date/Time Formatting**: `intl`

### Project Structure

```
lib/
|-- main.dart           # App entry point, theme definition, provider setup
|-- router.dart         # Route configuration using go_router
|-- firebase_options.dart # Firebase configuration
|-- screens/
|   |-- login_page.dart         # User login and registration UI and logic
|   |-- conversations_page.dart # Displays list of user conversations
|   +-- chat_page.dart          # The main chat interface for sending/receiving messages
```

## Design and UI/UX

The application follows modern design principles to ensure a visually appealing and intuitive experience.

- **Typography**: The `lato` font from `google_fonts` is used to create a clean and readable text hierarchy.
- **Color Scheme**: `ColorScheme.fromSeed` generates harmonious color palettes for both light and dark themes from a single seed color (blue).
- **Components**:
  - **Cards**: Used in the conversations list for a clean, elevated look.
  - **Message Bubbles**: Custom-styled with rounded corners to clearly distinguish between sent and received messages.
  - **Input Fields**: Modern, rounded-corner text fields for a friendly user experience.
  - **Animations**: Subtle fade-in animations on the login screen enhance the user experience.
- **Theme Management**:
  - A `ThemeProvider` class (using `ChangeNotifier`) manages the application's `ThemeMode`.
  - A `Consumer<ThemeProvider>` widget in `MyApp` rebuilds the `MaterialApp` when the theme changes, ensuring a seamless transition.

## Firebase Data Model

- **`users` collection**:
  - Each document is identified by the user's `uid`.
  - Stores user information like `email`, `uid`, and `createdAt`.

- **`chats` collection**:
  - Each document represents a conversation.
  - Contains an array `users` with the `uid`s of the participants.
  - `lastMessage`: The text of the last message sent in the chat.
  - `lastTimestamp`: The timestamp of the last message for sorting.
  - **`messages` subcollection**:
    - Contains all messages for a specific chat.
    - Each message document has `text`, `senderId`, and a `timestamp`.
