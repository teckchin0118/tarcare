import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:tarcare/supabase_config.dart';
import 'package:tarcare/register.dart';
import 'package:tarcare/start_page.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {

  bool loading = false;
  String? errorText;

  final userIdCtrl = TextEditingController();
  final pwdCtrl = TextEditingController();

  final formKey = GlobalKey<FormState>();

  @override
  void dispose() {
    userIdCtrl.dispose();
    pwdCtrl.dispose();
    super.dispose();
  }

  Future<void> login() async {
    if(!formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      loading = true;
      errorText = null;
    });

    try {
      final email = await supabase.rpc(
        'login_email',
        params: {'p_user_id': userIdCtrl.text.trim()}
      );

      if(email == null) {
        setState(() {
          errorText = 'User ID not found. Please create an account first.';
        });
        return;
      }

      await supabase.auth.signInWithPassword(
          email: email,
          password: pwdCtrl.text
      );

      if(!mounted) return;
      Navigator.pushReplacement(
          context, 
          MaterialPageRoute(builder: (context) => const StartPage())
      );
    } on AuthException catch (e) {
      setState(() {
        errorText = e.message;
      });
    } catch (e) {
      setState(() {
        errorText = 'Cannot connect. Check your internet.';
      });
    } finally {
      if(mounted) {
        setState(() {
          loading = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Form(
              key: formKey,
              child: Column(
                crossAxisAlignment: .stretch,
                children: [
                  const Text(
                    'TARCare',
                    style: TextStyle(
                        fontSize: 28,
                        fontWeight: .bold
                    ),
                  ),
                  const Text('Spot it. Report it. Get it fixed.'),
                  const SizedBox(height: 32),
                  const Text(
                    'Welcome Back',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: .bold
                    ),
                  ),
                  const SizedBox(height: 4),
                  const Text(
                    'Login with your TARUMT account',
                    style: TextStyle(
                      fontSize: 13
                    ),
                  ),
                  const SizedBox(height: 20),
                  TextFormField(
                    controller: userIdCtrl,
                    decoration: InputDecoration(
                        labelText: 'User ID'
                    ),
                    validator: (value) {
                      if(value == null || value.trim().isEmpty) {
                        return 'Please enter your User ID';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 16),
                  TextFormField(
                    controller: pwdCtrl,
                    obscureText: true,
                    decoration: InputDecoration(
                      labelText: 'Password'
                    ),
                    validator: (value) {
                      if(value == null || value.trim().isEmpty) {
                        return 'Please enter your password';
                      }
                      if(value.length < 8) {
                        return 'Password must be at least 8 characters';
                      }
                      return null;
                    },
                  ),
                  Align(
                    alignment: Alignment.centerRight,
                    child: TextButton(
                        onPressed: () {
                          ScaffoldMessenger.of(context).showSnackBar(
                              const SnackBar(content: Text('Coming soon'))
                          );
                        },
                        child: const Text('Forgot password?')
                    ),
                  ),
                  const SizedBox(height:40),
                  if(errorText != null)
                    Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Text(
                          errorText!,
                          style: const TextStyle(color: Colors.red),
                        ),
                    ),
                  FilledButton(
                      onPressed: loading ? null : login,
                      child: loading ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      ) : const Text('Log in')
                  ),
                  const SizedBox(height: 12),
                  TextButton(
                      onPressed: () async {
                        await Navigator.push(
                          context,
                          MaterialPageRoute(builder: (context) => const RegisterPage())
                        );

                        if(!mounted) return;
                        userIdCtrl.clear();
                        pwdCtrl.clear();
                        formKey.currentState?.reset();
                        setState(() {
                          errorText = null;
                        });
                      },
                      child: const Text('New to TARCare? Create account')
                  )
                ],
              ),
            ),
          )
      )
    );
  }
}
