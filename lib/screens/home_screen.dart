import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import '../data/characters.dart';
import '../services/chat_service.dart';
import 'chat_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final _pageController = PageController(viewportFraction: 0.85);

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _confirmDelete(BuildContext context) async {
    final yes = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Delete account?'),
        content: const Text('This permanently deletes your account and all chats.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (yes == true) {
      await ChatService().deleteAccount();
      await FirebaseAuth.instance.signOut();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Choose your match'),
        actions: [
          PopupMenuButton<String>(
            onSelected: (v) {
              if (v == 'logout') FirebaseAuth.instance.signOut();
              if (v == 'delete') _confirmDelete(context);
            },
            itemBuilder: (_) => const [
              PopupMenuItem(value: 'logout', child: Text('Log out')),
              PopupMenuItem(value: 'delete', child: Text('Delete account')),
            ],
          ),
        ],
      ),
      body: PageView.builder(
        controller: _pageController,
        itemCount: characters.length,
        itemBuilder: (context, i) {
          final c = characters[i];
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 24),
            child: Card(
              elevation: 4,
              clipBehavior: Clip.antiAlias,
              child: Column(
                children: [
                  Expanded(
                    child: Container(
                      color: c.color.withValues(alpha: 0.2),
                      child: Center(
                        child: CircleAvatar(
                          radius: 70,
                          backgroundColor: c.color,
                          child: Text(
                            c.name[0],
                            style: const TextStyle(fontSize: 56, color: Colors.white),
                          ),
                        ),
                      ),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        Text(c.name, style: Theme.of(context).textTheme.headlineSmall),
                        Text(c.tagline, style: TextStyle(color: c.color)),
                        const SizedBox(height: 8),
                        Text(c.bio, textAlign: TextAlign.center),
                        const SizedBox(height: 12),
                        FilledButton.icon(
                          onPressed: () => Navigator.push(
                            context,
                            MaterialPageRoute(builder: (_) => ChatScreen(character: c)),
                          ),
                          icon: const Icon(Icons.chat_bubble),
                          label: const Text('Start chatting'),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}
