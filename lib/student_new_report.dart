import 'package:flutter/material.dart';
import 'package:tarcare/app_ui.dart';
import 'package:tarcare/supabase_config.dart';
import 'package:tarcare/report_utils.dart';
import 'package:tarcare/student_report_location.dart';
import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'package:tarcare/local_db.dart';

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
  List<XFile> photos = [];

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
      await LocalDb.saveCache('categories', rows);
      if (!mounted) return;
      setState(() {
        categories = rows;
        loading = false;
      });
    } catch (e) {
      final cached = await LocalDb.readCache('categories');
      if (!mounted) return;
      setState(() {
        if (cached != null) {
          categories = LocalDb.asRows(cached.data);
        } else {
          errorText = 'Cannot load categories. Check your internet.';
        }
        loading = false;
      });
    }
  }

  Future<void> addPhoto() async {
    final source = await showModalBottomSheet<ImageSource>(
        context: context,
        builder: (context) => SafeArea(
            child: Column(
              mainAxisSize: .min,
              children: [
                ListTile(
                  leading: const Icon(Icons.photo_camera),
                  title: const Text('Take photo'),
                  onTap: () => Navigator.pop(context, ImageSource.camera),
                ),
                ListTile(
                  leading: const Icon(Icons.photo_library),
                  title: const Text('Choose from gallery'),
                  onTap: () => Navigator.pop(context, ImageSource.gallery),
                ),
              ],
            )
        )
    );
    if(source == null) return;

    final file = await ImagePicker().pickImage(
      source: source,
      maxWidth: 1600,
      imageQuality: 80
    );
    if(file == null) return;

    setState(() {
      photos.add(file);
    });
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
            photos: photos,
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
            Text('Step 1 of 2', style: TextStyle(fontSize: 12, color: AppColors.muted))
          ],
        ),
        bottom: const StepBar(step: 1, total: 2),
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
                    'Photos (up to 3, earns +5 pts)',
                    style: TextStyle(fontWeight: .bold),
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for(var i = 0; i < photos.length; i ++)
                        Stack(
                          children: [
                            ClipRRect(
                              borderRadius: .circular(8),
                              child: Image.file(
                                File(photos[i].path),
                                width: 90,
                                height: 90,
                                fit: BoxFit.cover,
                              ),
                            ),
                            Positioned(
                              top: 4,
                              right: 4,
                              child: GestureDetector(
                                onTap: () => setState(() => photos.removeAt(i)),
                                child: const CircleAvatar(
                                  radius: 12,
                                  backgroundColor: Colors.black54,
                                  child: Icon(Icons.close, size: 14, color: Colors.white),
                                ),
                              ),
                            )
                          ],
                        ),
                      if(photos.length < 3)
                        InkWell(
                          onTap: addPhoto,
                          borderRadius: .circular(8),
                          child: Container(
                            width: 90,
                            height: 90,
                            decoration: BoxDecoration(
                              color: AppColors.primarySoft,
                              border: .all(color: AppColors.primary.withValues(alpha: 0.4)),
                              borderRadius: .circular(12)
                            ),
                            child: const Column(
                              mainAxisAlignment: .center,
                              children: [
                                Icon(Icons.add_a_photo_outlined, color: AppColors.primary),
                                SizedBox(height: 4),
                                Text('Add photo', style: TextStyle(fontSize: 12, color: AppColors.primary, fontWeight: .bold))
                              ],
                            ),
                          ),
                        )
                    ],
                  ),
                  const SizedBox(height: 20),
                  const Text(
                      'Category',
                      style: TextStyle(fontWeight: .bold)
                  ),
                  const SizedBox(height: 8),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: categories.map((category) {
                      final selected = selectedCategory?['id'] == category['id'];
                      return ChoiceChip(
                          avatar: Icon(
                            categoryLook(category['icon']).icon,
                            size: 16,
                            color: selected ? Colors.white : AppColors.primary,
                          ),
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
                    const SizedBox(height: 8),
                    Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: severityColor(selectedCategory!['severity']).withValues(alpha: 0.1),
                        border: .all(color: severityColor(selectedCategory!['severity']).withValues(alpha: 0.5)),
                        borderRadius: .circular(14),
                      ),
                      child: Column(
                        crossAxisAlignment: .start,
                        children: [
                          Row(
                            children: [
                              SeverityPill(severity: selectedCategory!['severity']),
                              const Spacer(),
                              Text(
                                'Auto',
                                style: TextStyle(
                                  fontSize: 12,
                                  fontWeight: .bold,
                                  color: severityColor(selectedCategory!['severity']),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 6),
                          const Text(
                            'Set by category. Admin can change it after review.',
                            style: TextStyle(fontSize: 12, color: AppColors.muted),
                          ),
                        ],
                      ),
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
                      alignLabelWithHint: true
                    ),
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
