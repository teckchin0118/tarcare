import 'package:flutter/material.dart';
import 'package:tarcare/app_ui.dart';

Color severityColor(String severity) {
  switch (severity) {
    case 'critical':
      return AppColors.critical;
    case 'high':
      return AppColors.high;
    case 'medium':
      return AppColors.medium;
    default:
      return AppColors.low;
  }
}

String severityLabel(String severity) {
  return severity[0].toUpperCase() + severity.substring(1);
}

String statusLabel(String status) {
  switch (status) {
    case 'submitted':
      return 'Under review';
    case 'reviewed':
      return 'Reviewed';
    case 'assigned':
      return 'Technician assigned';
    case 'repairing':
      return 'Repairing';
    case 'fixed':
      return 'Fixed';
    case 'rejected':
      return 'Not accepted';
    default:
      return status;
  }
}

Color statusColor(String status) {
  switch (status) {
    case 'submitted':
      return AppColors.medium;
    case 'reviewed':
      return const Color(0xFF3E6FA8);
    case 'assigned':
      return AppColors.primary;
    case 'repairing':
      return AppColors.primary;
    case 'fixed':
      return AppColors.low;
    case 'rejected':
      return AppColors.critical;
    default:
      return AppColors.muted;
  }
}

String formatLocation(Map<String,dynamic> room) {
  return [room['block'], room['level'], room['room']]
      .where((part) => part != null && part.toString().trim().isNotEmpty)
      .join(', ');
}

const statusSteps = ['submitted', 'reviewed', 'assigned', 'fixed'];

String formatTime(String iso) {
  final d = DateTime.parse(iso).toLocal();
  final hh = d.hour.toString().padLeft(2, '0');
  final mm = d.minute.toString().padLeft(2, '0');
  return '${d.day}/${d.month}/${d.year} $hh:$mm';
}

String timeAgo(String iso) {
  final diff = DateTime.now().difference(DateTime.parse(iso).toLocal());
  if (diff.inMinutes < 1) return 'just now';
  if (diff.inMinutes < 60) return '${diff.inMinutes}m';
  if (diff.inHours < 24) return '${diff.inHours}h';
  return '${diff.inDays}d';
}

List<String> nameParts(String name) {
  return name.trim().split(' ').where((p) => p.isNotEmpty).toList();
}

String shortName(String name) {
  final parts = nameParts(name);
  if (parts.length == 3) return parts.skip(1).join(' ');
  return parts.join(' ');
}

String initials(String name) {
  final parts = nameParts(name);
  final picked = parts.length == 3 ? parts.skip(1) : parts.take(2);
  return picked.map((p) => p[0].toUpperCase()).join();
}

String formatClock(String iso) {
  final d = DateTime.parse(iso).toLocal();
  final hh = d.hour.toString().padLeft(2, '0');
  final mm = d.minute.toString().padLeft(2, '0');
  return '$hh:$mm';
}

bool isOpenStatus(String status) {
  return status != 'fixed' && status != 'rejected';
}

int severityRank(String severity) {
  switch (severity) {
    case 'critical':
      return 0;
    case 'high':
      return 1;
    case 'medium':
      return 2;
    default:
      return 3;
  }
}

bool sameDay(String a, String b) {
  final x = DateTime.parse(a).toLocal();
  final y = DateTime.parse(b).toLocal();
  return x.year == y.year && x.month == y.month && x.day == y.day;
}

String formatDay(String iso) {
  final d = DateTime.parse(iso).toLocal();
  final now = DateTime.now();
  final today = DateTime(now.year, now.month, now.day);
  final day = DateTime(d.year, d.month, d.day);
  final diff = today.difference(day).inDays;
  if (diff == 0) return 'Today';
  if (diff == 1) return 'Yesterday';
  return '${d.day}/${d.month}/${d.year}';
}

String chatListTime(String iso) {
  final label = formatDay(iso);
  if (label == 'Today') return formatClock(iso);
  return label;
}

String formatPoints(int points) {
  final text = points.abs().toString();
  final out = StringBuffer();
  for (var i = 0; i < text.length; i++) {
    if (i > 0 && (text.length - i) % 3 == 0) out.write(',');
    out.write(text[i]);
  }
  return points < 0 ? '-$out' : out.toString();
}

String shortPoints(int points) {
  if (points < 1000) return '$points';
  return '${(points / 1000).toStringAsFixed(1)}k';
}

const levelNames = ['Bronze', 'Silver', 'Gold', 'Platinum'];
const levelStarts = [0, 500, 1500, 3000];

int levelIndex(int earned) {
  var index = 0;
  for (var i = 0; i < levelStarts.length; i++) {
    if (earned >= levelStarts[i]) index = i;
  }
  return index;
}