import 'package:flutter/material.dart';
import '../../core/services/auth/auth_service.dart';
import '../../core/services/api/api_client.dart';
import '../../pages/worker_discovery_page.dart';
import '../../pages/booking_status_page.dart';
import 'package:firebase_auth/firebase_auth.dart';

class HomeTab extends StatefulWidget {
  const HomeTab({super.key});

  @override
  State<HomeTab> createState() => _HomeTabState();
}

class _HomeTabState extends State<HomeTab> {
  Map<String, dynamic>? _recentBooking;
  bool _loadingBooking = true;

  static const _services = [
    (icon: Icons.cleaning_services_rounded, label: 'Cleaning',     color: Color(0xFF185FA5)),
    (icon: Icons.local_laundry_service_rounded, label: 'Laundry',  color: Color(0xFF0F6E56)),
    (icon: Icons.home_rounded, label: 'Housekeeping',              color: Color(0xFF854F0B)),
    (icon: Icons.child_care_rounded, label: 'Nanny',               color: Color(0xFF534AB7)),
    (icon: Icons.favorite_rounded, label: 'Babysitter',            color: Color(0xFF993C1D)),
  ];

  @override
  void initState() {
    super.initState();
    _loadRecentBooking();
    _waitForAuthThenLoad();
  }

  Future<void> _waitForAuthThenLoad() async {
    // Wait for Firebase to restore the auth session on web before calling the API.
    // On mobile this resolves instantly; on web it can take a moment.
    await FirebaseAuth.instance.authStateChanges().first;
    _loadRecentBooking();
  }
  Future<void> _loadRecentBooking() async {
    try {
      final res = await ApiClient.instance.get('/bookings/me');
      final list = (res['data'] as List?) ?? [];
      print('[HOME_TAB] bookings count: ${list.length}');  // add this
      setState(() {
        _recentBooking = list.isNotEmpty ? list.first as Map<String, dynamic> : null;
        _loadingBooking = false;
      });
    } catch (e) {
      print('[HOME_TAB] error: $e');  // and this
      setState(() => _loadingBooking = false);
    }
  }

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
            // ── Greeting ────────────────────────────────────────
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text('Good day,',
                          style: TextStyle(fontSize: 14, color: Color(0xFF888780))),
                      Text(firstName,
                          style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w600,
                              color: Color(0xFF1A1A1A))),
                    ],
                  ),
                ),
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                      color: const Color(0xFFE6F1FB),
                      borderRadius: BorderRadius.circular(20)),
                  alignment: Alignment.center,
                  child: Text(
                    firstName.isNotEmpty ? firstName[0].toUpperCase() : 'U',
                    style: const TextStyle(
                        fontWeight: FontWeight.w600, color: Color(0xFF185FA5)),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 24),

            // ── Search bar ───────────────────────────────────────
            Container(
              height: 46,
              padding: const EdgeInsets.symmetric(horizontal: 14),
              decoration: BoxDecoration(
                  color: const Color(0xFFF1EFE8),
                  borderRadius: BorderRadius.circular(10)),
              child: const Row(
                children: [
                  Icon(Icons.search, size: 19, color: Color(0xFF9B9A92)),
                  SizedBox(width: 8),
                  Text('Search for a service...',
                      style: TextStyle(fontSize: 14, color: Color(0xFF9B9A92))),
                ],
              ),
            ),

            const SizedBox(height: 28),

            const Text('What do you need?',
                style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF1A1A1A))),

            const SizedBox(height: 14),

            // ── Service grid ─────────────────────────────────────
            GridView.count(
              crossAxisCount: 3,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 0.95,
              children: _services.map((s) {
                return _ServiceCard(
                  icon: s.icon,
                  label: s.label,
                  color: s.color,
                  onTap: () => Navigator.of(context).push(MaterialPageRoute(
                    builder: (_) => WorkerDiscoveryPage(
                      serviceType: s.label.toLowerCase(),
                      serviceLabel: s.label,
                    ),
                  )),
                );
              }).toList(),
            ),

            const SizedBox(height: 28),

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Recent booking',
                    style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF1A1A1A))),
                if (_recentBooking != null)
                  GestureDetector(
                    onTap: () => Navigator.of(context)
                        .push(MaterialPageRoute(
                        builder: (_) => BookingStatusPage(
                            bookingId: _recentBooking!['id'] as int)))
                        .then((_) => _loadRecentBooking()),
                    child: const Text('View',
                        style: TextStyle(fontSize: 13, color: Color(0xFF185FA5))),
                  ),
              ],
            ),

            const SizedBox(height: 12),

            // ── Recent booking card / states ─────────────────────
            if (_loadingBooking)
              const Center(
                child: Padding(
                  padding: EdgeInsets.symmetric(vertical: 24),
                  child: CircularProgressIndicator(
                      color: Color(0xFF185FA5), strokeWidth: 2),
                ),
              )
            else if (_recentBooking == null)
              const _EmptyState(
                icon: Icons.calendar_today_outlined,
                message: 'No bookings yet.\nBook a service above to get started.',
              )
            else
              _RecentBookingCard(
                booking: _recentBooking!,
                onTap: () => Navigator.of(context)
                    .push(MaterialPageRoute(
                    builder: (_) => BookingStatusPage(
                        bookingId: _recentBooking!['id'] as int)))
                    .then((_) => _loadRecentBooking()),
              ),
          ],
        ),
      ),
    );
  }
}

// ── Recent booking card ──────────────────────────────────────────────────────

class _RecentBookingCard extends StatelessWidget {
  final Map<String, dynamic> booking;
  final VoidCallback onTap;

  const _RecentBookingCard({required this.booking, required this.onTap});

  static const _statusColors = {
    'pending':     Color(0xFF888780),
    'confirmed':   Color(0xFF185FA5),
    'on_the_way':  Color(0xFF185FA5),
    'in_progress': Color(0xFF854F0B),
    'completed':   Color(0xFF0F6E56),
    'cancelled':   Color(0xFFA32D2D),
  };

  static const _statusBg = {
    'pending':     Color(0xFFF1EFE8),
    'confirmed':   Color(0xFFEBF3FC),
    'on_the_way':  Color(0xFFEBF3FC),
    'in_progress': Color(0xFFFDF3E7),
    'completed':   Color(0xFFE1F5EE),
    'cancelled':   Color(0xFFFDECEA),
  };

  static const _statusLabels = {
    'pending':     'Pending',
    'confirmed':   'Confirmed',
    'on_the_way':  'On the way',
    'in_progress': 'In progress',
    'completed':   'Completed',
    'cancelled':   'Cancelled',
  };

  String _formatDate(String iso) {
    final dt = DateTime.parse(iso).toLocal();
    const months = ['Jan','Feb','Mar','Apr','May','Jun',
      'Jul','Aug','Sep','Oct','Nov','Dec'];
    final h = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final m = dt.minute.toString().padLeft(2, '0');
    final period = dt.hour >= 12 ? 'PM' : 'AM';
    return '${months[dt.month - 1]} ${dt.day} · $h:$m $period';
  }

  @override
  Widget build(BuildContext context) {
    final status = booking['status'] as String? ?? 'pending';
    final service = booking['serviceType'] as String? ?? '';
    final workerName = booking['workerName'] as String?;
    final scheduledAt = booking['scheduledAt'] as String?;
    final address = booking['address'] as String?;

    final statusColor = _statusColors[status] ?? const Color(0xFF888780);
    final statusBg    = _statusBg[status]    ?? const Color(0xFFF1EFE8);
    final statusLabel = _statusLabels[status] ?? status;

    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFEDEBE3)),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(
                  service.isNotEmpty
                      ? service[0].toUpperCase() + service.substring(1)
                      : 'Service',
                  style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF1A1A1A)),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(
                      color: statusBg,
                      borderRadius: BorderRadius.circular(20)),
                  child: Text(statusLabel,
                      style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w500,
                          color: statusColor)),
                ),
              ],
            ),

            if (workerName != null) ...[
              const SizedBox(height: 10),
              Row(
                children: [
                  const Icon(Icons.person_outline_rounded,
                      size: 14, color: Color(0xFF9B9A92)),
                  const SizedBox(width: 5),
                  Text(workerName,
                      style: const TextStyle(
                          fontSize: 13, color: Color(0xFF888780))),
                ],
              ),
            ],

            if (scheduledAt != null) ...[
              const SizedBox(height: 6),
              Row(
                children: [
                  const Icon(Icons.access_time_rounded,
                      size: 14, color: Color(0xFF9B9A92)),
                  const SizedBox(width: 5),
                  Text(_formatDate(scheduledAt),
                      style: const TextStyle(
                          fontSize: 13, color: Color(0xFF888780))),
                ],
              ),
            ],

            if (address != null) ...[
              const SizedBox(height: 6),
              Row(
                children: [
                  const Icon(Icons.location_on_outlined,
                      size: 14, color: Color(0xFF9B9A92)),
                  const SizedBox(width: 5),
                  Expanded(
                    child: Text(address,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                            fontSize: 13, color: Color(0xFF888780))),
                  ),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ── Service card ─────────────────────────────────────────────────────────────

class _ServiceCard extends StatelessWidget {
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  const _ServiceCard(
      {required this.icon,
        required this.label,
        required this.color,
        required this.onTap});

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
            Text(label,
                textAlign: TextAlign.center,
                style: const TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF444441))),
          ],
        ),
      ),
    );
  }
}

// ── Empty state ──────────────────────────────────────────────────────────────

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
          borderRadius: BorderRadius.circular(14)),
      child: Column(
        children: [
          Icon(icon, size: 30, color: const Color(0xFFB4B2A9)),
          const SizedBox(height: 10),
          Text(message,
              textAlign: TextAlign.center,
              style: const TextStyle(
                  fontSize: 13, color: Color(0xFF9B9A92), height: 1.5)),
        ],
      ),
    );
  }
}