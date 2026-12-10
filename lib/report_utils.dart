import 'package:flutter/material.dart';

Color severityColor(String severity) {
  switch (severity) {
    case 'critical':
      return Colors.red;
    case 'high':
      return Colors.orange;
    case 'medium':
      return Colors.amber.shade800;
    default:
      return Colors.green;
  }
}

String severityLabel(String severity) {
  return severity[0].toUpperCase() + severity.substring(1);
}