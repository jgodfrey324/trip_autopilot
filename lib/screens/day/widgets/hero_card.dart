import 'package:flutter/material.dart';
import 'pill_chip.dart';

class HeroCard extends StatelessWidget {
  const HeroCard({
    super.key,
    required this.badge,
    required this.title,
    required this.timeRange,
    required this.subtitle,
    required this.locationLine,
    required this.distanceLine,
    required this.onDirections,
    required this.onDetails,
    this.leadingIcon,
  });

  final String badge;
  final String title;
  final String timeRange;
  final String subtitle;
  final String locationLine;
  final String distanceLine;
  final VoidCallback onDirections;
  final VoidCallback onDetails;
  final IconData? leadingIcon;

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(28);

    return ClipRRect(
      borderRadius: radius,
      child: Container(
        decoration: BoxDecoration(
          borderRadius: radius,
          gradient: const LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color(0xFF1A1411),
              Color(0xFF2A1B15),
              Color(0xFF6A3A2B),
            ],
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              PillChip(
                label: badge,
                backgroundColor: const Color(0xFFF06A4E),
                foregroundColor: const Color(0xFFFFFFFF),
                borderColor: Colors.transparent,
              ),
              const SizedBox(height: 14),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (leadingIcon != null)
                    Container(
                      width: 44,
                      height: 44,
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.10),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: Colors.white.withValues(alpha: 0.12)),
                      ),
                      child: Icon(leadingIcon, color: Colors.white.withValues(alpha: 0.9)),
                    ),
                  if (leadingIcon != null) const SizedBox(width: 14),
                  Expanded(
                    child: Text(
                      title,
                      style: Theme.of(context).textTheme.headlineLarge?.copyWith(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                            height: 1.05,
                          ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                subtitle,
                style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                      color: Colors.white.withValues(alpha: 0.70),
                    ),
              ),
              const SizedBox(height: 14),
              Text(
                timeRange,
                style: Theme.of(context).textTheme.labelLarge?.copyWith(
                      color: Colors.white.withValues(alpha: 0.75),
                      letterSpacing: 0.6,
                    ),
              ),
              const SizedBox(height: 14),
              Row(
                children: [
                  Icon(Icons.place_outlined, size: 18, color: Colors.white.withValues(alpha: 0.75)),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      locationLine,
                      style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                            color: Colors.white.withValues(alpha: 0.75),
                          ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Icon(Icons.schedule, size: 18, color: Colors.white.withValues(alpha: 0.75)),
                  const SizedBox(width: 8),
                  Text(
                    distanceLine,
                    style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Colors.white.withValues(alpha: 0.75),
                        ),
                  ),
                ],
              ),
              const SizedBox(height: 18),
              Row(
                children: [
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: onDirections,
                      icon: const Icon(Icons.near_me_outlined),
                      label: const Text('Directions'),
                      style: FilledButton.styleFrom(
                        backgroundColor: const Color(0xFFF06A4E),
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: const StadiumBorder(),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: OutlinedButton(
                      onPressed: onDetails,
                      style: OutlinedButton.styleFrom(
                        foregroundColor: Colors.white,
                        side: BorderSide(color: Colors.white.withValues(alpha: 0.18)),
                        padding: const EdgeInsets.symmetric(vertical: 14),
                        shape: const StadiumBorder(),
                        backgroundColor: Colors.white.withValues(alpha: 0.08),
                      ),
                      child: const Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Text('Details'),
                          SizedBox(width: 6),
                          Icon(Icons.open_in_new, size: 16),
                        ],
                      ),
                    ),
                  ),
                ],
              )
            ],
          ),
        ),
      ),
    );
  }
}

