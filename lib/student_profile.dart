import 'package:flutter/material.dart';
import 'package:tarcare/supabase_config.dart';
import 'package:tarcare/login.dart';

class StudentProfileTab extends StatelessWidget {
  const StudentProfileTab({super.key});

  Future<void> logout(BuildContext context) async {
    await supabase.auth.signOut();
    if(!context.mounted) return;
    Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => const LoginPage())
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text('Logged in as ${supabase.auth.currentUser?.email}'),
            const SizedBox(height: 16),
            FilledButton(
                onPressed: () => logout(context),
                child: const Text('Log out'))
          ],
        ),
      ),
    );
  }
}
