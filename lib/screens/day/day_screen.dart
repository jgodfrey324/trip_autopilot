import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'models.dart';
import 'add_booking_sheet.dart';
import 'widgets/hero_card.dart';
import 'widgets/pill_chip.dart';
import 'widgets/timeline.dart';
import '../map/map_screen.dart';
import '../../api/api_client.dart';

class DayScreen extends StatefulWidget {
  const DayScreen({super.key, required this.tripId, required this.tripName});

  final String tripId;
  final String tripName;

  @override
  State<DayScreen> createState() => _DayScreenState();
}

class _DayScreenState extends State<DayScreen> {
  final _supabase = Supabase.instance.client;
  final _api = ApiClient();

  List<Map<String, dynamic>> _items = const [];
  bool _isLoading = true;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final res = await _supabase
          .from('itinerary_items')
          .select('id,kind,start_time,end_time,title,subtitle,lat,lng,sort_key,metadata')
          .eq('trip_id', widget.tripId)
          .order('start_time', ascending: true);
      _items = (res as List).cast<Map<String, dynamic>>();
    } catch (e) {
      _error = e.toString();
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  TimeOfDay _tod(DateTime? dt) => TimeOfDay(hour: dt?.hour ?? 0, minute: dt?.minute ?? 0);

  DateTime? _parseTs(dynamic v) {
    if (v is String) return DateTime.tryParse(v);
    return null;
  }

  List<Map<String, dynamic>> _itemsForDay(DateTime dayKey) {
    final out = <Map<String, dynamic>>[];
    for (final item in _items) {
      final start = _parseTs(item['start_time']);
      final key = _dayKey(start);
      if (key != null && DateUtils.isSameDay(key, dayKey)) out.add(item);
    }
    out.sort((a, b) {
      final at = _parseTs(a['start_time']) ?? DateTime.fromMillisecondsSinceEpoch(0);
      final bt = _parseTs(b['start_time']) ?? DateTime.fromMillisecondsSinceEpoch(0);
      return at.compareTo(bt);
    });
    return out;
  }

  List<TimelineEntry> _toTimeline(List<Map<String, dynamic>> items) {
    return items.map((m) {
      final kindStr = (m['kind'] as String?) ?? 'booking';
      final kind = kindStr == 'buffer'
          ? TimelineKind.buffer
          : (kindStr == 'gap_suggestion' ? TimelineKind.freeTime : TimelineKind.booking);

      final start = _parseTs(m['start_time']);
      final end = _parseTs(m['end_time']);

      IconData? icon;
      final title = (m['title'] as String?) ?? '';
      if (kind == TimelineKind.freeTime) {
        icon = Icons.place_outlined;
      } else if (title.toLowerCase().contains('lunch') || title.toLowerCase().contains('dinner')) {
        icon = Icons.restaurant_outlined;
      } else if (title.toLowerCase().contains('tour')) {
        icon = Icons.photo_camera_outlined;
      }

      return TimelineEntry(
        kind: kind,
        start: _tod(start),
        end: _tod(end),
        title: title,
        subtitle: m['subtitle'] as String?,
        icon: icon,
        highlight: kind == TimelineKind.booking && title.toLowerCase().contains('jerónimos'),
      );
    }).toList(growable: false);
  }

  DateTime? _dayKey(DateTime? ts) {
    if (ts == null) return null;
    final local = ts.toLocal();
    return DateTime(local.year, local.month, local.day);
  }

  List<_UpcomingDay> _upcomingDays() {
    final now = DateTime.now();
    final todayKey = DateTime(now.year, now.month, now.day);

    final byDay = <DateTime, List<Map<String, dynamic>>>{};
    for (final item in _items) {
      final kind = item['kind'] as String?;
      if (kind == 'buffer') continue;
      final start = _parseTs(item['start_time']);
      final key = _dayKey(start);
      if (key == null) continue;
      if (!key.isAfter(todayKey)) continue; // upcoming only
      (byDay[key] ??= []).add(item);
    }

    final keys = byDay.keys.toList()..sort();
    return keys.take(3).map((k) {
      final items = byDay[k]!..sort((a, b) {
        final at = _parseTs(a['start_time']) ?? DateTime.fromMillisecondsSinceEpoch(0);
        final bt = _parseTs(b['start_time']) ?? DateTime.fromMillisecondsSinceEpoch(0);
        return at.compareTo(bt);
      });
      return _UpcomingDay(date: k, items: items);
    }).toList(growable: false);
  }

  Map<String, dynamic>? get _firstFreeTime {
    for (final item in _items) {
      if (item['kind'] == 'gap_suggestion') return item;
    }
    return null;
  }

  Future<void> _openAddBooking() async {
    final ok = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => AddBookingSheet(tripId: widget.tripId),
    );
    if (ok == true) await _load();
  }

  Future<void> _fillGap() async {
    final gap = _firstFreeTime;
    if (gap == null) return;
    final lat = (gap['lat'] as num?)?.toDouble();
    final lng = (gap['lng'] as num?)?.toDouble();
    if (lat == null || lng == null) return;

    try {
      final places = await _api.nearbyPlaces(lat: lat, lng: lng, type: 'cafe');
      if (!mounted) return;
      await showModalBottomSheet<void>(
        context: context,
        showDragHandle: true,
        builder: (_) => _PlacesSheet(places: places),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  @override
  Widget build(BuildContext context) {
    final now = DateTime.now();
    final todayKey = DateTime(now.year, now.month, now.day);
    final dateLine = DateFormat('EEEE,\nMMMM d').format(now);
    final timeLine = DateFormat('hh:mm a').format(now);
    final todayItems = _itemsForDay(todayKey);
    final todayTimeline = _toTimeline(todayItems);
    final remainingCount = todayItems.where((e) => (e['kind'] as String?) != 'buffer').length;

    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(18, 18, 18, 28),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'DAY 2 OF 5 · ${widget.tripName} · 5 DAYS',
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      letterSpacing: 1.1,
                      color: Colors.black45,
                      fontWeight: FontWeight.w700,
                    ),
              ),
              const SizedBox(height: 12),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Text(
                      dateLine,
                      style: Theme.of(context).textTheme.displayMedium?.copyWith(fontSize: 44),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Row(
                        children: [
                          PillChip(
                            label: 'Map',
                            icon: Icons.map_outlined,
                            onPressed: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => MapScreen(
                                    items: _items,
                                    title: widget.tripName,
                                  ),
                                ),
                              );
                            },
                          ),
                          const SizedBox(width: 10),
                          PillChip(
                            label: 'Inbox',
                            icon: Icons.inbox_outlined,
                            badgeText: '2',
                            onPressed: () {},
                          ),
                        ],
                      ),
                      const SizedBox(height: 10),
                      PillChip(
                        label: 'Add booking',
                        icon: Icons.auto_awesome_outlined,
                        backgroundColor: const Color(0xFF1A1411),
                        foregroundColor: Colors.white,
                        borderColor: Colors.transparent,
                        onPressed: _openAddBooking,
                      ),
                    ],
                  ),
                ],
              ),
              const SizedBox(height: 6),
              Text(
                '$timeLine · Lisbon',
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Colors.black54),
              ),
              const SizedBox(height: 18),
              if (_isLoading)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 40),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (_error != null)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 20),
                  child: Text(_error!, style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Colors.red.shade700)),
                )
              else ...[
              HeroCard(
                badge: 'Happening now',
                title: 'Jerónimos Monastery\ntour',
                subtitle: 'Skip-the-line · Guided',
                timeRange: '10:30 — 12:00',
                locationLine: 'Praça do Império, Belém',
                distanceLine: '22 min away',
                leadingIcon: Icons.photo_camera_outlined,
                onDirections: () {},
                onDetails: () {},
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: Card(
                      child: Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              'TODAY\'S PACE',
                              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                                    letterSpacing: 1.2,
                                    fontWeight: FontWeight.w700,
                                    color: Colors.black38,
                                  ),
                            ),
                            const SizedBox(height: 10),
                            Text('5 stops', style: Theme.of(context).textTheme.headlineSmall),
                            const SizedBox(height: 4),
                            Text('Clear · 24° / 17°', style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Colors.black54)),
                            const SizedBox(height: 14),
                            ClipRRect(
                              borderRadius: BorderRadius.circular(99),
                              child: Row(
                                children: [
                                  Expanded(
                                    flex: 3,
                                    child: Container(height: 6, color: Colors.black12),
                                  ),
                                  Expanded(
                                    flex: 2,
                                    child: Container(height: 6, color: const Color(0xFFF06A4E)),
                                  ),
                                  Expanded(
                                    flex: 5,
                                    child: Container(height: 6, color: Colors.black12),
                                  ),
                                ],
                              ),
                            )
                          ],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text('Later today', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w600)),
                  Text('$remainingCount remaining', style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Colors.black45)),
                ],
              ),
              const SizedBox(height: 14),
              Timeline(entries: todayTimeline),
              const SizedBox(height: 18),
              if (_firstFreeTime != null)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            PillChip(
                              label: 'Free time',
                              icon: Icons.auto_awesome_outlined,
                              onPressed: () {},
                            ),
                            const Spacer(),
                            PillChip(
                              label: 'Fill the gap',
                              backgroundColor: const Color(0xFF1A1411),
                              foregroundColor: Colors.white,
                              borderColor: Colors.transparent,
                              onPressed: _fillGap,
                            ),
                          ],
                        ),
                        const SizedBox(height: 10),
                        Text(
                          (_firstFreeTime!['title'] as String?) ?? 'Free time',
                          style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          (_firstFreeTime!['subtitle'] as String?) ?? '',
                          style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Colors.black54),
                        ),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 22),
              _UpcomingSection(days: _upcomingDays()),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _UpcomingDay {
  const _UpcomingDay({required this.date, required this.items});
  final DateTime date;
  final List<Map<String, dynamic>> items;
}

class _UpcomingSection extends StatelessWidget {
  const _UpcomingSection({required this.days});

  final List<_UpcomingDay> days;

  @override
  Widget build(BuildContext context) {
    if (days.isEmpty) return const SizedBox.shrink();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text('Coming up', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w700)),
            Text('NEXT 3 DAYS', style: Theme.of(context).textTheme.labelSmall?.copyWith(letterSpacing: 1.2, color: Colors.black38)),
          ],
        ),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, constraints) {
            final isTwoCol = constraints.maxWidth >= 520;
            final crossAxisCount = isTwoCol ? 2 : 1;
            return GridView.builder(
              physics: const NeverScrollableScrollPhysics(),
              shrinkWrap: true,
              itemCount: days.length,
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: crossAxisCount,
                crossAxisSpacing: 12,
                mainAxisSpacing: 12,
                childAspectRatio: isTwoCol ? 1.25 : 1.9,
              ),
              itemBuilder: (context, i) => _UpcomingDayCard(day: days[i]),
            );
          },
        ),
      ],
    );
  }
}

class _UpcomingDayCard extends StatelessWidget {
  const _UpcomingDayCard({required this.day});

  final _UpcomingDay day;

  DateTime? _parseTs(dynamic v) => v is String ? DateTime.tryParse(v) : null;

  @override
  Widget build(BuildContext context) {
    final df = DateFormat('EEE');
    final monthDay = DateFormat('MMM d');
    final isTomorrow = DateUtils.isSameDay(day.date, DateTime.now().add(const Duration(days: 1)));

    final title = isTomorrow ? 'Tomorrow' : df.format(day.date);
    final subtitle = monthDay.format(day.date);
    final stops = day.items.where((e) => (e['kind'] as String?) != 'buffer').toList();

    return Card(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 14, 16, 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700)),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: Theme.of(context).textTheme.bodySmall?.copyWith(color: Colors.black45),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Icon(Icons.wb_sunny_outlined, color: Colors.black38, size: 18), // v1 stub icon
              ],
            ),
            const SizedBox(height: 10),
            Expanded(
              child: Column(
                children: [
                  for (final it in stops.take(4)) ...[
                    _UpcomingStopRow(
                      time: _parseTs(it['start_time']),
                      title: it['title'] as String? ?? '',
                    ),
                    const SizedBox(height: 8),
                  ],
                ],
              ),
            ),
            Text(
              '${stops.length} STOPS',
              style: Theme.of(context).textTheme.labelSmall?.copyWith(
                    letterSpacing: 1.2,
                    color: Colors.black38,
                    fontWeight: FontWeight.w700,
                  ),
            )
          ],
        ),
      ),
    );
  }
}

class _UpcomingStopRow extends StatelessWidget {
  const _UpcomingStopRow({required this.time, required this.title});

  final DateTime? time;
  final String title;

  @override
  Widget build(BuildContext context) {
    final t = time == null ? '' : DateFormat('HH:mm').format(time!.toLocal());
    IconData icon = Icons.place_outlined;
    final lower = title.toLowerCase();
    if (lower.contains('train') || lower.contains('flight')) icon = Icons.train_outlined;
    if (lower.contains('check in') || lower.contains('hotel')) icon = Icons.hotel_outlined;
    if (lower.contains('lunch') || lower.contains('dinner')) icon = Icons.restaurant_outlined;

    return Row(
      children: [
        SizedBox(
          width: 44,
          child: Text(t, style: Theme.of(context).textTheme.labelMedium?.copyWith(color: Colors.black45)),
        ),
        const SizedBox(width: 6),
        Icon(icon, size: 18, color: Colors.black45),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Theme.of(context).textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
          ),
        ),
      ],
    );
  }
}

class _PlacesSheet extends StatelessWidget {
  const _PlacesSheet({required this.places});

  final List<Map<String, dynamic>> places;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 14, 18, 18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Ideas nearby', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 10),
            if (places.isEmpty)
              Text('No results.', style: Theme.of(context).textTheme.bodyMedium?.copyWith(color: Colors.black54))
            else
              ...places.take(6).map((p) {
                final name = p['name'] as String? ?? 'Place';
                final vicinity = p['vicinity'] as String? ?? '';
                final rating = p['rating']?.toString();
                return ListTile(
                  contentPadding: EdgeInsets.zero,
                  title: Text(name),
                  subtitle: Text([if (rating != null) '★ $rating', if (vicinity.isNotEmpty) vicinity].join(' · ')),
                  trailing: IconButton.filledTonal(onPressed: () {}, icon: const Icon(Icons.add)),
                );
              }),
          ],
        ),
      ),
    );
  }
}

