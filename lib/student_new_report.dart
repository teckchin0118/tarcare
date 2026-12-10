import 'package:flutter/material.dart';
import 'package:tarcare/supabase_config.dart';
import 'package:tarcare/report_utils.dart';
import 'package:tarcare/student_report_location.dart';

class StudentNewReportPage extends StatefulWidget {
  const StudentNewReportPage({super.key});

  @override
  State<StudentNewReportPage> createState() => _StudentNewReportPageState();
}

class _StudentNewReportPageState extends State<StudentNewReportPage> {

  final formKey = GlobalKey<FormState>();

  final titleCtrl = TextEditingController();
  final descCtrl = TextEditingController();

  List<Map<String,dynamic>> categories = [];
  Map<String,dynamic>? selectedCategory;
  bool loading = true;
  String? errorText;

  @override
  void initState() {
    super.initState();
    loadCategories();
  }

  @override
  void dispose() {
    titleCtrl.dispose();
    descCtrl.dispose();
    super.dispose();
  }

  Future<void> loadCategories() async {
    try {
      final rows = await supabase.from('categories').select().order('id');
      setState(() {
        categories = rows;
        loading = false;
      });
    } catch (e) {
      setState(() {
        errorText = 'Cannot load categories. Check your internet.';
        loading = false;
      });
    }
  }

  void next() {
    final formOk = formKey.currentState!.validate();

    if(selectedCategory == null) {
      setState(() {
        errorText = 'Please choose a category';
      });
      return;
    }
    if(!formOk) {
      return;
    }

    setState(() {
      errorText = null;
    });

    Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => StudentReportLocationPage(
            categoryId: selectedCategory!['id'],
            severity: selectedCategory!['severity'],
            title: titleCtrl.text.trim(),
            description: descCtrl.text.trim()
        ))
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('New report'),
            Text('Step 1 of 2', style: TextStyle(fontSize: 12))
          ],
        ),
      ),
      body: loading ? const Center(
        child: CircularProgressIndicator()
      ) : SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(20.0),
          child: Form(
              key: formKey,
              child: Column(
                crossAxisAlignment: .stretch,
                children: [
                  const Text(
                      'Category',
                      style: TextStyle(fontWeight: .bold)
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: categories.map((category) {
                      return ChoiceChip(
                          label: Text(category['name']),
                          selected: selectedCategory?['id'] == category['id'],
                          onSelected: (selected) {
                            setState(() {
                              selectedCategory = category;
                              errorText = null;
                            });
                          },
                      );
                    }).toList()
                  ),
                  if(selectedCategory != null) ...[
                    const SizedBox(height: 20),
                    const Text(
                        'Severity',
                        style: TextStyle(fontWeight: .bold),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      severityLabel(selectedCategory!['severity']),
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: .bold,
                        color: severityColor(selectedCategory!['severity'])
                      ),
                    ),
                    const Text(
                      'Set by category. Admin can change it after review.',
                      style: TextStyle(fontSize: 12, color: Colors.grey),
                    )
                  ],
                  const SizedBox(height: 20),
                  TextFormField(
                    controller: titleCtrl,
                    maxLength: 80,
                    decoration: const InputDecoration(
                      labelText: 'Title',
                      hintText: 'Air-cond Water Leakage'
                    ),
                    validator: (value) {
                      if(value == null || value.trim().length < 3) {
                        return 'At least 3 characters';
                      }
                      return null;
                    },
                  ),
                  const SizedBox(height: 12),
                  TextFormField(
                    controller: descCtrl,
                    maxLines: 4,
                    decoration: const InputDecoration(
                      labelText: 'Description',
                      hintText: 'Water is dripping onto the desks and wetting my laptop.',
                      alignLabelWithHint: true,
                      border: OutlineInputBorder()
                    ),
                  ),
                  const SizedBox(height: 24),
                  if(errorText != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text(
                        errorText!,
                        style: const TextStyle(color: Colors.red),
                      ),
                    ),
                  FilledButton(
                      onPressed: categories.isEmpty ? null : next,
                      child: const Text('Next: location')
                  )
                ],
              )
          ),
        ),
      )
    );
  }
}
