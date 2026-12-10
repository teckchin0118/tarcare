import 'package:flutter/material.dart';
import 'package:tarcare/supabase_config.dart';
import 'package:tarcare/login.dart';

class AdminPage extends StatelessWidget {
  const AdminPage({super.key});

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
      appBar: AppBar(
        title: const Text('Admin Home Page'),
        actions: [
          IconButton(
              onPressed: () => logout(context),
              icon: const Icon(Icons.logout)
          )
        ],
      ),
      body: Center(
        child: Text('Logged in as ${supabase.auth.currentUser?.email}'),
      ),
    );
  }
}
