import 'package:flutter/material.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:tarcare/supabase_config.dart';
import 'package:tarcare/register.dart';
import 'package:tarcare/start_page.dart';
import 'package:tarcare/app_ui.dart';

class LoginPage extends StatefulWidget {
  const LoginPage({super.key});

  @override
  State<LoginPage> createState() => _LoginPageState();
}

class _LoginPageState extends State<LoginPage> {

  bool loading = false;
  bool hidePassword = true;
  String? errorText;

  final userIdCtrl = TextEditingController();
  final pwdCtrl = TextEditingController();

  final formKey = GlobalKey<FormState>();
  AutovalidateMode autoValidate = AutovalidateMode.disabled;

  @override
  void dispose() {
    userIdCtrl.dispose();
    pwdCtrl.dispose();
    super.dispose();
  }

  Future<void> login() async {
    setState(() {
      errorText = null;
      autoValidate = AutovalidateMode.onUserInteraction;
    });

    if(!formKey.currentState!.validate()) {
      return;
    }

    setState(() {
      loading = true;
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
        errorText = e.message == 'Invalid login credentials'
            ? 'Wrong password. Please try again.'
            : e.message;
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
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Form(
              key: formKey,
              autovalidateMode: autoValidate,
              child: Column(
                crossAxisAlignment: .stretch,
                children: [
                  Container(
                    height: 220,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: .circular(24),
                    ),
                    child: const Stack(
                      children: [
                        Positioned(
                          right: 70,
                          top: 20,
                          child: Icon(Icons.location_on, color: AppColors.critical, size: 40),
                        ),
                        Positioned(
                          left: 40,
                          top: 60,
                          child: Icon(Icons.location_on, color: AppColors.points, size: 36),
                        ),
                        Positioned(
                          right: 20,
                          top: 90,
                          child: Icon(Icons.location_on, color: Color(0xFF4CC38A), size: 36),
                        ),
                        Align(
                          alignment: .bottomLeft,
                          child: Column(
                            mainAxisSize: .min,
                            crossAxisAlignment: .start,
                            children: [
                              Row(
                                children: [
                                  Icon(Icons.shield, color: Colors.white, size: 18),
                                  SizedBox(width: 6),
                                  Text(
                                    'TARCare',
                                    style: TextStyle(color: Colors.white, fontWeight: .bold),
                                  ),
                                ],
                              ),
                              SizedBox(height: 6),
                              Text(
                                'Spot it. Report it.\nGet it fixed.',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 26,
                                  height: 1.15,
                                  fontWeight: .bold,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 28),
                  const Text(
                    'Welcome back',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: .bold
                    ),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    'Log in with your TAR UMT account',
                    style: TextStyle(
                      fontSize: 13,
                      color: context.faint
                    ),
                  ),
                  const SizedBox(height: 20),
                  TextFormField(
                    controller: userIdCtrl,
                    decoration: const InputDecoration(
                        labelText: 'User ID',
                        prefixIcon: Icon(Icons.person_outline)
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
                    obscureText: hidePassword,
                    decoration: InputDecoration(
                      labelText: 'Password',
                      prefixIcon: const Icon(Icons.lock_outline),
                      suffixIcon: IconButton(
                        onPressed: () => setState(() => hidePassword = !hidePassword),
                        icon: Icon(hidePassword ? Icons.visibility_outlined : Icons.visibility_off_outlined),
                      ),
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
                  const SizedBox(height: 28),
                  if(errorText != null)
                    Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: Text(
                          errorText!,
                          style: const TextStyle(color: AppColors.critical),
                        ),
                    ),
                  FilledButton(
                      onPressed: loading ? null : login,
                      child: loading ? const SizedBox(
                        height: 20,
                        width: 20,
                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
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
