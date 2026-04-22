import 'package:flutter/material.dart';

enum TimelineKind { booking, buffer, freeTime }

class TimelineEntry {
  const TimelineEntry({
    required this.kind,
    required this.start,
    required this.end,
    required this.title,
    this.subtitle,
    this.icon,
    this.badge,
    this.highlight = false,
  });

  final TimelineKind kind;
  final TimeOfDay start;
  final TimeOfDay end;
  final String title;
  final String? subtitle;
  final IconData? icon;
  final String? badge;
  final bool highlight;
}

