import 'package:flutter/material.dart';

Color severityColor(String severity) {
  switch (severity) {
    case 'critical':
      return Colors.red;
    case 'high':
      return Colors.amber.shade800;
    case 'medium':
      return Colors.yellow;
    default:
      return Colors.green;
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
    default:
      return status;
  }
}

Color statusColor(String status) {
  switch (status) {
    case 'submitted':
      return Colors.blueGrey;
    case 'reviewed':
      return Colors.indigo;
    case 'assigned':
      return Colors.purple;
    case 'repairing':
      return Colors.orange.shade800;
    case 'fixed':
      return Colors.green;
    default:
      return Colors.grey;
  }
}

String formatLocation(Map<String,dynamic> room) {
  return [room['block'], room['level'], room['room']]
      .where((part) => part != null && part.toString().trim().isNotEmpty)
      .join(', ');
}

const statusSteps = ['submitted', 'reviewed', 'assigned', 'repairing', 'fixed'];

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