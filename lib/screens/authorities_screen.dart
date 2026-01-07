import 'package:flutter/material.dart';

class AuthoritiesScreen extends StatelessWidget {
  const AuthoritiesScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Authorities'),
        backgroundColor: const Color.fromARGB(255, 204, 201, 198),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
            child: Center(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.local_police, size: 64),
                    const SizedBox(height: 16),
                    const Text(
                      'Authorities Flow',
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 12),
                    const Text(
                      'This screen was intended to present a flow for officers/authorities to report or receive incidents.',
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Back'),
                    ),
                  ],
                ),
              ),
            ),
      ),
    );
  }
// authorities_screen.dart removed.
// The authorities-specific flow has been removed from the app. This placeholder
// documents that change and prevents accidental re-introduction. If you want
// this file fully deleted, say the word and I'll remove it.
}
