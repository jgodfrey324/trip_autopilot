import 'package:flutter/material.dart';

import '../../api/api_client.dart';

class AddBookingSheet extends StatefulWidget {
  const AddBookingSheet({super.key, required this.tripId});

  final String tripId;

  @override
  State<AddBookingSheet> createState() => _AddBookingSheetState();
}

class _AddBookingSheetState extends State<AddBookingSheet> {
  final _controller = TextEditingController();
  bool _isSubmitting = false;
  String? _error;

  Future<void> _submit() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;

    setState(() {
      _isSubmitting = true;
      _error = null;
    });

    try {
      await ApiClient().addInboxItem(tripId: widget.tripId, rawText: text);
      if (mounted) Navigator.of(context).pop(true);
    } catch (e) {
      setState(() => _error = e.toString());
    } finally {
      if (mounted) setState(() => _isSubmitting = false);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: EdgeInsets.only(
          left: 18,
          right: 18,
          top: 14,
          bottom: 18 + MediaQuery.of(context).viewInsets.bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text('Add booking', style: Theme.of(context).textTheme.titleLarge),
                const Spacer(),
                IconButton(onPressed: () => Navigator.of(context).pop(false), icon: const Icon(Icons.close)),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              'Paste a confirmation email or receipt text. v1 will store it in your inbox.',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Colors.black54),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _controller,
              minLines: 7,
              maxLines: 14,
              decoration: const InputDecoration(
                hintText: 'Paste your flight/hotel/event confirmation here…',
                border: OutlineInputBorder(),
              ),
            ),
            const SizedBox(height: 10),
            if (_error != null)
              Text(
                _error!,
                style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Colors.red.shade700),
              ),
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: FilledButton(
                onPressed: _isSubmitting ? null : _submit,
                child: Text(_isSubmitting ? 'Adding…' : 'Add to inbox'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

