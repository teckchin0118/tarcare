import 'package:flutter/material.dart';
import 'package:tarcare/supabase_config.dart';
import 'package:tarcare/login.dart';
import 'package:tarcare/student.dart';
import 'package:tarcare/admin.dart';

class StartPage extends StatefulWidget {
  const StartPage({super.key});

  @override
  State<StartPage> createState() => _StartPageState();
}

class _StartPageState extends State<StartPage> {
  @override
  void initState() {
    super.initState();
    decide();
  }

  Future<void> decide() async {
    await Future.delayed(Duration.zero);

    Widget next = const LoginPage();

    final user = supabase.auth.currentUser;
    if(user != null) {
      try {
        final profile = await supabase
            .from('profiles')
            .select('role')
            .eq('id',user.id)
            .single();

        if(profile['role'] == 'admin') {
          next = const AdminPage();
        } else {
          next = const StudentPage();
        }
      } catch (e) {
        await supabase.auth.signOut();
      }
    }

    if(!mounted) return;
    Navigator.pushReplacement(
        context,
        MaterialPageRoute(builder: (context) => next)
    );
  }

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      body: Center(child: CircularProgressIndicator())
    );
  }
}
