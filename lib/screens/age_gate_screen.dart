import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

class AgeGateScreen extends StatelessWidget {
  final String uid;

  const AgeGateScreen({super.key, required this.uid});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.verified_user, size: 64),
              const SizedBox(height: 16),
              Text('Before we start', style: Theme.of(context).textTheme.headlineSmall),
              const SizedBox(height: 12),
              const Text(
                'This app is for adults (18+). The characters are AI, not real people, '
                'and replies can be inaccurate. Please do not share passwords, OTPs or '
                'financial details.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 24),
              FilledButton(
                onPressed: () => FirebaseFirestore.instance.doc('users/$uid').set({
                  'ageConfirmed': true,
                  'createdAt': FieldValue.serverTimestamp(),
                }),
                child: const Text('I am 18 or older'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
