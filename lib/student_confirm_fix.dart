import 'package:flutter/material.dart';
import 'package:tarcare/app_ui.dart';
import 'package:tarcare/supabase_config.dart';
import 'package:tarcare/report_utils.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

const repairTags = ['Fast response', 'Friendly', 'Clean work', 'Kept me updated'];
const starLabels =['Very bad', 'Bad', 'Ok', 'Good', 'Excellent'];

class StudentConfirmFixPage extends StatefulWidget {
  const StudentConfirmFixPage({
    super.key,
    required this.report,
    required this.photos
  });

  final Map<String,dynamic> report;
  final List<Map<String,dynamic>> photos;

  @override
  State<StudentConfirmFixPage> createState() => _StudentConfirmFixPageState();
}

class _StudentConfirmFixPageState extends State<StudentConfirmFixPage> {

  bool? isFixed;
  int stars = 0;
  final Set<String> tags = {};
  final commentCtrl = TextEditingController();
  bool submitting = false;
  String? errorText;

  @override
  void dispose() {
    commentCtrl.dispose();
    super.dispose();
  }

  String? photoUrl(String kind) {
    for(final p in widget.photos) {
      if(p['kind'] == kind) {
        return supabase.storage.from('report-photos').getPublicUrl(p['storage_path']);
      }
    }
    return null;
  }

  Future<void> confirm() async {
    if (stars == 0) {
      setState(() {
        errorText = 'Please rate the service.';
      });
      return;
    }

    setState(() {
      submitting = true;
      errorText = null;
    });

    try {
      final tagText = tags.isEmpty ? '' : '[${tags.join(', ')}] ';
      await supabase.from('ratings').insert({
        'report_id': widget.report['id'],
        'stars': stars,
        'comment': (tagText + commentCtrl.text.trim()).trim(),
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Thanks for confirming! +10 points.')),
      );
      Navigator.pop(context);
    } catch (e) {
      setState(() {
        errorText = 'Failed to process. Check your internet.';
      });
    } finally {
      if (mounted) {
        setState(() {
          submitting = false;
        });
      }
    }
  }

  Future<void> stillBroken() async {
    final detail = commentCtrl.text.trim();

    setState(() {
      submitting = true;
      errorText = null;
    });

    try {
      await supabase.rpc('report_still_broken', params: {
        'p_report_id': widget.report['id'],
        'p_detail': detail,
      });
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Repair reopened. Facilities will fix it again.'),
        ),
      );
      Navigator.pop(context);
    } on PostgrestException catch (e) {
      setState(() {
        errorText = e.message;
      });
    } catch (e) {
      setState(() {
        errorText = 'Cannot send. Check your internet.';
      });
    } finally {
      if (mounted) {
        setState(() {
          submitting = false;
        });
      }
    }
  }

  Widget photoBox(String label, String? url) {
    return Expanded(
      child: Column(
        crossAxisAlignment: .start,
        children: [
          AspectRatio(
            aspectRatio: 1,
            child: ClipRRect(
              borderRadius: .circular(12),
              child: url == null
                  ? Container(
                color: Colors.grey.shade200,
                child: Icon(Icons.image_not_supported, color: context.faint),
              )
                  : Image.network(
                url,
                fit: BoxFit.cover,
                errorBuilder: (context, error, stack) => Container(
                  color: Colors.grey.shade200,
                  child: Icon(Icons.broken_image, color: context.faint),
                ),
              ),
            ),
          ),
          const SizedBox(height: 4),
          Text(label, style: TextStyle(fontSize: 12, color: context.faint)),
        ],
      ),
    );
  }

  Widget choiceButton(bool value, String label, IconData icon, Color color) {
    final selected = isFixed == value;
    return Expanded(
      child: InkWell(
        borderRadius: .circular(14),
        onTap: () {
          setState(() {
            isFixed = selected ? null : value;
            errorText = null;
          });
        },
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(
            color: selected ? color.withValues(alpha: 0.12) : context.surface,
            borderRadius: .circular(14),
            border: .all(
              color: selected ? color : context.line,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Row(
            mainAxisAlignment: .center,
            children: [
              Icon(icon, size: 18, color: selected ? color : context.faint),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontWeight: .bold,
                  color: selected ? color : context.ink,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final r = widget.report;
    final technician = r['technicians'];

    final details = [
      if (r['rooms'] != null) formatLocation(r['rooms']),
      if (technician != null) 'Fixed by ${technician['name']}',
      if (r['fixed_at'] != null) formatTime(r['fixed_at']),
    ].join(', ');

    return Scaffold(
      appBar: AppBar(title: const Text('Confirm fix')),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: .stretch,
          children: [
            Row(
              children: [
                photoBox('Before', photoUrl('report')),
                const SizedBox(width: 12),
                photoBox('After, by technician', photoUrl('proof')),
              ],
            ),
            const SizedBox(height: 16),
            Text(
              '${r['code']} ${r['title']}',
              style: const TextStyle(fontSize: 16, fontWeight: .bold),
            ),
            Text(details, style: TextStyle(color: context.faint)),
            const SizedBox(height: 24),
            const Text(
              'Is it really fixed?',
              style: TextStyle(fontSize: 16, fontWeight: .bold),
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                choiceButton(true, "Yes, it's fixed", Icons.check, AppColors.low),
                const SizedBox(width: 10),
                choiceButton(false, 'Still broken', Icons.close, AppColors.critical),
              ],
            ),
            if (isFixed == true) ...[
              const SizedBox(height: 24),
              const Text(
                'How was the repair?',
                style: TextStyle(fontSize: 16, fontWeight: .bold),
              ),
              Row(
                children: [
                  for (var i = 1; i <= 5; i++)
                    IconButton(
                      onPressed: () => setState(() {
                        stars = i;
                        errorText = null;
                      }),
                      icon: Icon(
                        i <= stars ? Icons.star : Icons.star_border,
                        color: AppColors.points,
                        size: 36,
                      ),
                    ),
                ],
              ),
              if (stars > 0)
                Text(starLabels[stars - 1], style: TextStyle(color: context.faint)),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final tag in repairTags)
                    FilterChip(
                      label: Text(tag),
                      selected: tags.contains(tag),
                      onSelected: (selected) {
                        setState(() {
                          if (selected) {
                            tags.add(tag);
                          } else {
                            tags.remove(tag);
                          }
                        });
                      },
                    ),
                ],
              ),
            ],
            if (isFixed != null) ...[
              const SizedBox(height: 16),
              TextField(
                controller: commentCtrl,
                maxLines: 3,
                decoration: InputDecoration(
                  labelText: isFixed! ? 'Add a comment (optional)' : 'What is still wrong?',
                  alignLabelWithHint: true,
                ),
              ),
              const SizedBox(height: 24),
              if (errorText != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(errorText!, style: const TextStyle(color: AppColors.critical)),
                ),
              FilledButton(
                onPressed: submitting ? null : (isFixed! ? confirm : stillBroken),
                child: submitting
                    ? const SizedBox(
                  height: 20,
                  width: 20,
                  child: CircularProgressIndicator(strokeWidth: 2),
                )
                    : Text(isFixed! ? 'Confirm and collect +10' : 'Tell Facilities'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
