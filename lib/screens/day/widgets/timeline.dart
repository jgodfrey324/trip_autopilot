import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import '../models.dart';

class Timeline extends StatelessWidget {
  const Timeline({super.key, required this.entries});

  final List<TimelineEntry> entries;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (final entry in entries) ...[
          _TimelineRow(entry: entry),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}

class _TimelineRow extends StatelessWidget {
  const _TimelineRow({required this.entry});

  final TimelineEntry entry;

  String _format(TimeOfDay t) {
    final now = DateTime.now();
    final dt = DateTime(now.year, now.month, now.day, t.hour, t.minute);
    return DateFormat('HH:mm').format(dt);
  }

  @override
  Widget build(BuildContext context) {
    final border = Theme.of(context).dividerTheme.color ?? Colors.black12;
    final time = '${_format(entry.start)}\n${_format(entry.end)}';

    final dotColor = entry.kind == TimelineKind.freeTime ? const Color(0xFFF06A4E) : const Color(0xFF121212);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 54,
          child: Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(
              time,
              textAlign: TextAlign.right,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(
                    color: Colors.black54,
                    height: 1.2,
                  ),
            ),
          ),
        ),
        const SizedBox(width: 12),
        Column(
          children: [
            Container(
              width: 10,
              height: 10,
              decoration: BoxDecoration(color: dotColor, borderRadius: BorderRadius.circular(99)),
            ),
            Container(
              width: 2,
              height: 62,
              color: border.withValues(alpha: 0.8),
            ),
          ],
        ),
        const SizedBox(width: 12),
        Expanded(
          child: _EntryCard(entry: entry),
        )
      ],
    );
  }
}

class _EntryCard extends StatelessWidget {
  const _EntryCard({required this.entry});

  final TimelineEntry entry;

  @override
  Widget build(BuildContext context) {
    final border = Theme.of(context).dividerTheme.color ?? Colors.black12;
    final bg = entry.highlight ? const Color(0xFFF7E4DD) : Theme.of(context).cardTheme.color ?? Colors.white;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (entry.icon != null) ...[
            Container(
              width: 34,
              height: 34,
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.04),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Icon(entry.icon, size: 18, color: Colors.black54),
            ),
            const SizedBox(width: 10),
          ],
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  entry.title,
                  style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        fontWeight: FontWeight.w600,
                        height: 1.15,
                      ),
                ),
                if (entry.subtitle != null) ...[
                  const SizedBox(height: 4),
                  Text(
                    entry.subtitle!,
                    style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Colors.black54),
                  ),
                ],
              ],
            ),
          ),
          if (entry.badge != null) ...[
            const SizedBox(width: 10),
            Text(
              entry.badge!,
              style: Theme.of(context).textTheme.labelMedium?.copyWith(color: Colors.black45),
            )
          ],
        ],
      ),
    );
  }
}

