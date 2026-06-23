import 'package:flutter/material.dart';
import '../../core/services/auth/auth_service.dart';
import '../../pages/worker_discovery_page.dart';

class HomeTab extends StatelessWidget {
  const HomeTab({super.key});

  static const _services = [
    (icon: Icons.cleaning_services_rounded, label: 'Cleaning', color: Color(0xFF185FA5)),
    (icon: Icons.local_laundry_service_rounded, label: 'Laundry', color: Color(0xFF0F6E56)),
    (icon: Icons.home_rounded, label: 'Housekeeping', color: Color(0xFF854F0B)),
    (icon: Icons.child_care_rounded, label: 'Nanny', color: Color(0xFF534AB7)),
    (icon: Icons.favorite_rounded, label: 'Babysitter', color: Color(0xFF993C1D)),
  ];

  @override
  Widget build(BuildContext context) {
    final user = AuthService.firebase().currentUser;
    final firstName = (user?.displayName ?? 'there').split(' ').first;

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Greeting row
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'Good day,',
                        style: TextStyle(fontSize: 14, color: Color(0xFF888780)),
                      ),
                      Text(
                        firstName,
                        style: const TextStyle(
                          fontSize: 20,
                          fontWeight: FontWeight.w600,
                          color: Color(0xFF1A1A1A),
                        ),
                      ),
                    ],
                  ),
                ),
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: const Color(0xFFE6F1FB),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  alignment: Alignment.center,
                  child: Text(
                    firstName.isNotEmpty ? firstName[0].toUpperCase() : 'U',
                    style: const TextStyle(
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF185FA5),
                    ),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 24),

            // Search bar (visual only for now — wire up later)
            Container(
              height: 46,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                color: const Color(0xFFF1EFE8),
                borderRadius: BorderRadius.circular(10),
              ),
              child: const Row(
                children: [
                  Icon(Icons.search, size: 19, color: Color(0xFF9B9A92)),
                  SizedBox(width: 8),
                  Text(
                    'Search for a service...',
                    style: TextStyle(fontSize: 14, color: Color(0xFF9B9A92)),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 28),

            const Text(
              'What do you need?',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Color(0xFF1A1A1A),
              ),
            ),

            const SizedBox(height: 14),

            // Service grid
            GridView.count(
              crossAxisCount: 3,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 0.95,
              children: _services.map((service) {
                return _ServiceCard(
                  icon: service.icon,
                  label: service.label,
                  color: service.color,
                  onTap: () {
                    Navigator.of(context).push(
                      MaterialPageRoute(
                        builder: (_) => WorkerDiscoveryPage(
                          serviceType: service.label.toLowerCase(), // 'cleaning', 'laundry', etc.
                          serviceLabel: service.label,
                        ),
                      ),
                    );
                  },
                );
              }).toList(),
            ),

            const SizedBox(height: 28),

            const Text(
              'Recent booking',
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: Color(0xFF1A1A1A),
              ),
            ),

            const SizedBox(height: 12),

            // Empty state — no bookings yet
            const _EmptyState(
              icon: Icons.calendar_today_outlined,
              message: 'No bookings yet.\nBook a service above to get started.',
            ),
          ],
        ),
      ),
    );
  }
}

class _ServiceCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _ServiceCard({
    required this.icon,
    required this.label,
    required this.color,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFFF8F7F2),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFEDEBE3)),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 26, color: color),
            const SizedBox(height: 8),
            Text(
              label,
              textAlign: TextAlign.center,
              style: const TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w500,
                color: Color(0xFF444441),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  final IconData icon;
  final String message;

  const _EmptyState({required this.icon, required this.message});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 32),
      decoration: BoxDecoration(
        color: const Color(0xFFF8F7F2),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          Icon(icon, size: 30, color: const Color(0xFFB4B2A9)),
          const SizedBox(height: 10),
          Text(
            message,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 13, color: Color(0xFF9B9A92), height: 1.5),
          ),
        ],
      ),
    );
  }
}