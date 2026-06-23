import 'package:flutter/material.dart';
import '../../core/services/api/api_client.dart';
import '../../pages/booking_status_page.dart';

class BookingsTab extends StatefulWidget {
  const BookingsTab({super.key});

  @override
  State<BookingsTab> createState() => _BookingsTabState();
}

class _BookingsTabState extends State<BookingsTab> {
  bool _isLoading = true;
  String? _error;
  List<Map<String, dynamic>> _bookings = [];
  bool _showUpcoming = true;

  static const _activeStatuses = ['pending', 'confirmed', 'on_the_way', 'in_progress'];
  static const _pastStatuses = ['completed', 'cancelled'];

  @override
  void initState() {
    super.initState();
    _loadBookings();
  }

  Future<void> _loadBookings() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final response = await ApiClient.instance.get('/bookings/me');
      final data = (response['data'] as List)
          .map((b) => b as Map<String, dynamic>)
          .toList();

      setState(() {
        _bookings = data;
        _isLoading = false;
      });
    } on ApiException catch (e) {
      setState(() {
        _error = e.message;
        _isLoading = false;
      });
    } catch (_) {
      setState(() {
        _error = 'Couldn\'t load your bookings. Please try again.';
        _isLoading = false;
      });
    }
  }

  List<Map<String, dynamic>> get _filteredBookings {
    final statuses = _showUpcoming ? _activeStatuses : _pastStatuses;
    return _bookings.where((b) => statuses.contains(b['status'])).toList();
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
            child: Row(
              children: [
                const Text(
                  'Bookings',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF1A1A1A),
                  ),
                ),
              ],
            ),
          ),

          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                _FilterChip(
                  label: 'Upcoming',
                  isActive: _showUpcoming,
                  onTap: () => setState(() => _showUpcoming = true),
                ),
                const SizedBox(width: 10),
                _FilterChip(
                  label: 'Past',
                  isActive: !_showUpcoming,
                  onTap: () => setState(() => _showUpcoming = false),
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          Expanded(child: _buildBody()),
        ],
      ),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(
        child: CircularProgressIndicator(color: Color(0xFF185FA5)),
      );
    }

    if (_error != null) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.error_outline_rounded, size: 32, color: Color(0xFFA32D2D)),
              const SizedBox(height: 12),
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 14, color: Color(0xFF888780)),
              ),
              const SizedBox(height: 16),
              TextButton(onPressed: _loadBookings, child: const Text('Try again')),
            ],
          ),
        ),
      );
    }

    final filtered = _filteredBookings;

    if (filtered.isEmpty) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 40),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 64,
                height: 64,
                decoration: BoxDecoration(
                  color: const Color(0xFFF1EFE8),
                  borderRadius: BorderRadius.circular(18),
                ),
                child: const Icon(
                  Icons.calendar_today_outlined,
                  size: 28,
                  color: Color(0xFFB4B2A9),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                _showUpcoming ? 'No upcoming bookings' : 'No past bookings',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF1A1A1A),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                _showUpcoming
                    ? 'When you book a service, it\'ll show up here so you can track its status.'
                    : 'Completed and cancelled bookings will appear here.',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13, color: Color(0xFF888780), height: 1.5),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadBookings,
      color: const Color(0xFF185FA5),
      child: ListView.separated(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 24),
        itemCount: filtered.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, index) => _BookingCard(
          booking: filtered[index],
          onTap: () {
            Navigator.of(context).push(
              MaterialPageRoute(
                builder: (_) => BookingStatusPage(bookingId: filtered[index]['id']),
              ),
            ).then((_) => _loadBookings()); // refresh in case status changed
          },
        ),
      ),
    );
  }
}

class _FilterChip extends StatelessWidget {
  final String label;
  final bool isActive;
  final VoidCallback onTap;

  const _FilterChip({required this.label, required this.isActive, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(20),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: isActive ? const Color(0xFF185FA5) : const Color(0xFFF1EFE8),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          label,
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: isActive ? Colors.white : const Color(0xFF888780),
          ),
        ),
      ),
    );
  }
}

class _BookingCard extends StatelessWidget {
  final Map<String, dynamic> booking;
  final VoidCallback onTap;

  const _BookingCard({required this.booking, required this.onTap});

  static const _statusLabels = {
    'pending': 'Pending',
    'confirmed': 'Confirmed',
    'on_the_way': 'On the way',
    'in_progress': 'In progress',
    'completed': 'Completed',
    'cancelled': 'Cancelled',
  };

  static const _statusColors = {
    'pending': (bg: Color(0xFFFAEEDA), fg: Color(0xFF854F0B)),
    'confirmed': (bg: Color(0xFFEAF3DE), fg: Color(0xFF3B6D11)),
    'on_the_way': (bg: Color(0xFFE6F1FB), fg: Color(0xFF185FA5)),
    'in_progress': (bg: Color(0xFFE6F1FB), fg: Color(0xFF185FA5)),
    'completed': (bg: Color(0xFFEDEBE3), fg: Color(0xFF5F5E5A)),
    'cancelled': (bg: Color(0xFFFAECE7), fg: Color(0xFFA32D2D)),
  };

  static const _serviceIcons = {
    'cleaning': Icons.cleaning_services_rounded,
    'laundry': Icons.local_laundry_service_rounded,
    'housekeeping': Icons.home_rounded,
    'nanny': Icons.child_care_rounded,
    'babysitter': Icons.favorite_rounded,
  };

  String _formatDate(String iso) {
    final dt = DateTime.parse(iso).toLocal();
    final months = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
    final hour = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final period = dt.hour >= 12 ? 'PM' : 'AM';
    final minute = dt.minute.toString().padLeft(2, '0');
    return '${months[dt.month - 1]} ${dt.day}, $hour:$minute $period';
  }

  @override
  Widget build(BuildContext context) {
    final status = booking['status'] as String? ?? 'pending';
    final serviceType = booking['serviceType'] as String? ?? 'cleaning';
    final workerName = booking['workerName'] as String?;
    final scheduledAt = booking['scheduledAt'] as String?;
    final colors = _statusColors[status] ?? _statusColors['pending']!;

    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14),
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: const Color(0xFFF8F7F2),
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: const Color(0xFFEDEBE3)),
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: const Color(0xFFE6F1FB),
                borderRadius: BorderRadius.circular(12),
              ),
              alignment: Alignment.center,
              child: Icon(
                _serviceIcons[serviceType] ?? Icons.cleaning_services_rounded,
                size: 20,
                color: const Color(0xFF185FA5),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    serviceType[0].toUpperCase() + serviceType.substring(1),
                    style: const TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: Color(0xFF1A1A1A),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    [
                      if (workerName != null) workerName,
                      if (scheduledAt != null) _formatDate(scheduledAt),
                    ].join(' · '),
                    style: const TextStyle(fontSize: 12.5, color: Color(0xFF888780)),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
              decoration: BoxDecoration(
                color: colors.bg,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                _statusLabels[status] ?? status,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w500,
                  color: colors.fg,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}