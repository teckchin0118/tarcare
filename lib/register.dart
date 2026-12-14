import 'package:flutter/material.dart';
import 'package:tarcare/app_ui.dart';
import 'package:flutter/services.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:tarcare/supabase_config.dart';

const faculties = ['FAFB','FOAS','FOCS','FOBE','FOET','FCCI','FSSH','CPUS','CPSR','CPE'];

class RegisterPage extends StatefulWidget {
  const RegisterPage({super.key});

  @override
  State<RegisterPage> createState() => _RegisterPageState();
}

class _RegisterPageState extends State<RegisterPage> {

  final formKey = GlobalKey<FormState>();
  AutovalidateMode autoValidate = AutovalidateMode.disabled;

  final nameCtrl = TextEditingController();
  final idCtrl = TextEditingController();
  final emailCtrl = TextEditingController();
  final pwdCtrl = TextEditingController();
  final confirmCtrl = TextEditingController();

  String? faculty;
  bool agreed = false;
  bool loading = false;
  String? errorText;

  @override
  void dispose() {
    nameCtrl.dispose();
    idCtrl.dispose();
    emailCtrl.dispose();
    pwdCtrl.dispose();
    confirmCtrl.dispose();
    super.dispose();
  }

  Future<void> register() async {
    setState(() {
      errorText = null;
      autoValidate = AutovalidateMode.onUserInteraction;
    });

    if(!formKey.currentState!.validate()) {
      return;
    }

    if(!agreed) {
      setState(() {
        errorText = 'Please agree to the campus reporting guidelines';
      });
      return;
    }

    setState(() {
      loading = true;
    });

    try {
      final available = await supabase.rpc(
        'student_id_available',
        params: {'p_student_id' : idCtrl.text.trim()}
      );

      if(available == false) {
        setState(() {
          errorText = 'This Student ID is already registered';
        });
        return;
      }

      await supabase.auth.signUp(
          email: emailCtrl.text.trim().toLowerCase(),
          password: pwdCtrl.text,
          data: {
            'full_name': nameCtrl.text.trim(),
            'student_id': idCtrl.text.trim(),
            'faculty': faculty
          }
      );

      await supabase.auth.signOut();

      if(!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Account created. Please log in.'))
      );
      Navigator.pop(context);
    } on AuthException catch (e) {
      setState(() {
        errorText = e.message;
      });
    } catch (e) {
      setState(() {
        errorText = 'Cannot connect. Check your internet';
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
      appBar: AppBar(),
      body: SafeArea(
          child: SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(20.0),
              child: Form(
                  key: formKey,
                  autovalidateMode: autoValidate,
                  child: Column(
                    crossAxisAlignment: .stretch,
                    children: [
                      const Text(
                        'Create your account',
                        style: TextStyle(fontSize: 28, fontWeight: .bold),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'Reports you made are linked to your student ID, so maintenance can follow up with you.',
                        style: TextStyle(color: context.faint),
                      ),
                      const SizedBox(height: 20),
                      TextFormField(
                        controller: nameCtrl,
                        decoration: const InputDecoration(
                          labelText: 'Full Name',
                          prefixIcon: Icon(Icons.person_outline),
                        ),
                        validator: (value) {
                          if(value == null || value.trim().isEmpty) {
                            return 'Please enter your Name';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: idCtrl,
                        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                        keyboardType: TextInputType.number,
                        decoration: const InputDecoration(
                            labelText: 'Student ID',
                            hintText: '24XXXXX',
                            prefixIcon: Icon(Icons.badge_outlined)
                        ),
                        validator: (value) {
                          if(value == null || value.trim().isEmpty) {
                            return 'Please enter your Student ID';
                          }
                          if(!RegExp(r'^[0-9]+$').hasMatch(value.trim())) {
                            return 'Please enter a valid Student ID (numbers only)';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: emailCtrl,
                        keyboardType: TextInputType.emailAddress,
                        decoration: const InputDecoration(
                            labelText: 'Student Email',
                            hintText: '24XXXXX@student.tarc.edu.my',
                            prefixIcon: Icon(Icons.mail_outline)
                        ),
                        validator: (value) {
                          final expected = '${idCtrl.text.trim()}@student.tarc.edu.my';
                          if(value == null || value.trim().isEmpty) {
                            return 'Please enter your Student Email (@student.tarc.edu.my)';
                          }
                          if(value.trim().toLowerCase() != expected) {
                            return 'Please enter your Student Email (@student.tarc.edu.my)';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      DropdownButtonFormField<String>(
                          decoration: const InputDecoration(
                            labelText: 'Faculty',
                            prefixIcon: Icon(Icons.school_outlined),
                          ),
                          items: faculties.map(
                                  (item) => DropdownMenuItem(
                                      value: item,
                                      child: Text(item)
                                  )
                          ).toList(),
                          onChanged: (value) {
                            setState(() {
                              faculty = value;
                            });
                          },
                        validator: (value) {
                            if(value == null) {
                              return 'Please choose your faculty';
                            }
                            return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: pwdCtrl,
                        obscureText: true,
                        decoration: const InputDecoration(
                            labelText: 'Password',
                          prefixIcon: Icon(Icons.lock_outline),
                          helperText: 'At least 8 characters with uppercase, lowercase, number and special character',                          helperMaxLines: 2,
                          errorMaxLines: 2,
                        ),
                        validator: (value) {
                          if(value == null || value.trim().isEmpty) {
                            return 'The Password field is required';
                          }
                          if(value.length < 8) {
                            return 'Password length must be at least 8 characters';
                          }
                          if(!RegExp(r'[A-Z]').hasMatch(value)) {
                            return 'Your password should include at least one uppercase letter';
                          }
                          if(!RegExp(r'[a-z]').hasMatch(value)) {
                            return 'Your password should include at least one lowercase letter';
                          }
                          if(!RegExp(r'[0-9]').hasMatch(value)) {
                            return 'Your password should include at least one number';
                          }
                          if(!RegExp(r'[^A-Za-z0-9]').hasMatch(value)) {
                            return 'Your password should include at least one special character';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 16),
                      TextFormField(
                        controller: confirmCtrl,
                        obscureText: true,
                        decoration: const InputDecoration(
                          labelText: 'Confirm Password',
                          prefixIcon: Icon(Icons.lock_outline),
                        ),
                        validator: (value) {
                          if(value != pwdCtrl.text) {
                            return 'Password does not match';
                          }
                          return null;
                        },
                      ),
                      const SizedBox(height: 24),
                      CheckboxListTile(
                          value: agreed,
                          onChanged: (value) {
                            setState(() {
                              agreed = value ?? false;
                            });
                          },
                          title: const Text('I agree to the campus reporting guidelines', style: TextStyle(fontSize: 15)),
                          controlAffinity: ListTileControlAffinity.leading,
                          contentPadding: EdgeInsets.zero
                      ),
                      const SizedBox(height: 24),
                      if(errorText != null)
                        Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: Text(
                            errorText!,
                            style: const TextStyle(color: AppColors.critical),
                          ),
                        ),
                      FilledButton(
                          onPressed: loading ? null : register,
                          child: loading ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(strokeWidth: 2),
                          ) : const Text('Create account')
                      ),
                      const SizedBox(height: 12),
                      TextButton(
                          onPressed: () {
                            Navigator.pop(context);
                          },
                          child: const Text("Already have an account? Log in")
                      )
                    ],
                  )
              ),
            ),
          )
      )
    );
  }
}
