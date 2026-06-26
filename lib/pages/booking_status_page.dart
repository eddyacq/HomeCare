import 'package:flutter/material.dart';
import '../core/services/api/api_client.dart';
import 'review_page.dart';
import 'file_complaint_page.dart';

/// Detail screen for a single booking. Reached by tapping a booking card
/// on the Bookings tab. Shows status, worker, schedule, address, notes,
/// and lets the client cancel if the booking is still cancellable.
class BookingStatusPage extends StatefulWidget {
  final int bookingId;

  const BookingStatusPage({super.key, required this.bookingId});

  @override
  State<BookingStatusPage> createState() => _BookingStatusPageState();
}

class _BookingStatusPageState extends State<BookingStatusPage> {
  bool _isLoading = true;
  bool _isCancelling = false;
  String? _error;
  Map<String, dynamic>? _booking;

  static const _steps = ['pending', 'confirmed', 'on_the_way', 'in_progress', 'completed'];
  static const _stepLabels = {
    'pending': 'Requested',
    'confirmed': 'Confirmed',
    'on_the_way': 'On the way',
    'in_progress': 'In progress',
    'completed': 'Completed',
  };

  @override
  void initState() {
    super.initState();
    _loadBooking();
  }

  Future<void> _loadBooking() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      // Reuses /bookings/me and finds the one we want — simplest option
      // until a dedicated GET /bookings/:id route exists.
      final response = await ApiClient.instance.get('/bookings/me');
      final all = (response['data'] as List).map((b) => b as Map<String, dynamic>).toList();
      final match = all.firstWhere(
            (b) => b['id'] == widget.bookingId,
        orElse: () => <String, dynamic>{},
      );

      if (match.isEmpty) {
        setState(() {
          _error = 'Booking not found.';
          _isLoading = false;
        });
        return;
      }

      setState(() {
        _booking = match;
        _isLoading = false;
      });
    } on ApiException catch (e) {
      setState(() {
        _error = e.message;
        _isLoading = false;
      });
    } catch (_) {
      setState(() {
        _error = 'Couldn\'t load this booking. Please try again.';
        _isLoading = false;
      });
    }
  }

  Future<void> _cancelBooking() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Cancel booking?'),
        content: const Text('This can\'t be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('No, keep it'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Yes, cancel', style: TextStyle(color: Color(0xFFA32D2D))),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    setState(() => _isCancelling = true);

    try {
      await ApiClient.instance.patch('/bookings/${widget.bookingId}/cancel', body: {});
      if (!mounted) return;
      Navigator.of(context).pop(); // back to Bookings tab, which will refresh
    } on ApiException catch (e) {
      setState(() => _isCancelling = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message), backgroundColor: const Color(0xFFA32D2D)),
      );
    } catch (_) {
      setState(() => _isCancelling = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Failed to cancel. Please try again.'), backgroundColor: Color(0xFFA32D2D)),
      );
    }
  }

  String _formatDateTime(String iso) {
    final dt = DateTime.parse(iso).toLocal();
    final months = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
    final hour = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final period = dt.hour >= 12 ? 'PM' : 'AM';
    final minute = dt.minute.toString().padLeft(2, '0');
    return '${months[dt.month - 1]} ${dt.day}, ${dt.year} · $hour:$minute $period';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF2C2C2A)),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: const Text(
          'Booking details',
          style: TextStyle(color: Color(0xFF1A1A1A), fontWeight: FontWeight.w600, fontSize: 16),
        ),
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator(color: Color(0xFF185FA5)));
    }

    if (_error != null || _booking == null) {
      return Center(
        child: Text(
          _error ?? 'Something went wrong.',
          style: const TextStyle(color: Color(0xFF888780)),
        ),
      );
    }

    final booking = _booking!;
    final status = booking['status'] as String? ?? 'pending';
    final isCancelled = status == 'cancelled';
    final serviceType = booking['serviceType'] as String? ?? 'cleaning';
    final workerName = booking['workerName'] as String?;
    final workerPhone = booking['workerPhone'] as String?;
    final address = booking['address'] as String?;
    final notes = booking['notes'] as String?;
    final scheduledAt = booking['scheduledAt'] as String?;
    final canCancel = !['completed', 'cancelled'].contains(status);
    final hasReview = booking['hasReview'] == true;
    final reviewRating = booking['reviewRating'] as int?;

    final currentStepIndex = _steps.indexOf(status);

    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              serviceType[0].toUpperCase() + serviceType.substring(1),
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: Color(0xFF1A1A1A)),
            ),
            const SizedBox(height: 4),
            if (scheduledAt != null)
              Text(
                _formatDateTime(scheduledAt),
                style: const TextStyle(fontSize: 13.5, color: Color(0xFF888780)),
              ),

            const SizedBox(height: 24),

            // Progress steps — only shown if not cancelled
            if (!isCancelled) ...[
              Row(
                children: List.generate(_steps.length, (i) {
                  final isDone = i <= currentStepIndex;
                  return Expanded(
                    child: Row(
                      children: [
                        Container(
                          width: 22,
                          height: 22,
                          decoration: BoxDecoration(
                            color: isDone ? const Color(0xFF185FA5) : const Color(0xFFE5E3D9),
                            shape: BoxShape.circle,
                          ),
                          alignment: Alignment.center,
                          child: isDone
                              ? const Icon(Icons.check, size: 13, color: Colors.white)
                              : Text('${i + 1}', style: const TextStyle(fontSize: 11, color: Color(0xFF9B9A92))),
                        ),
                        if (i < _steps.length - 1)
                          Expanded(
                            child: Container(
                              height: 2,
                              color: i < currentStepIndex ? const Color(0xFF185FA5) : const Color(0xFFE5E3D9),
                            ),
                          ),
                      ],
                    ),
                  );
                }),
              ),
              const SizedBox(height: 8),
              Row(
                children: _steps.map((s) {
                  final isCurrent = s == status;
                  return Expanded(
                    child: Text(
                      _stepLabels[s] ?? s,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 9.5,
                        fontWeight: isCurrent ? FontWeight.w600 : FontWeight.w400,
                        color: isCurrent ? const Color(0xFF185FA5) : const Color(0xFF9B9A92),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 24),
            ] else
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(14),
                margin: const EdgeInsets.only(bottom: 24),
                decoration: BoxDecoration(
                  color: const Color(0xFFFAECE7),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.cancel_outlined, size: 18, color: Color(0xFFA32D2D)),
                    SizedBox(width: 8),
                    Text(
                      'This booking was cancelled',
                      style: TextStyle(fontSize: 13, color: Color(0xFFA32D2D), fontWeight: FontWeight.w500),
                    ),
                  ],
                ),
              ),

            // Worker card
            if (workerName != null) ...[
              const Text('Worker', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: Color(0xFF444441))),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: const Color(0xFFF8F7F2),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        color: const Color(0xFFE1F5EE),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      alignment: Alignment.center,
                      child: Text(
                        workerName.isNotEmpty ? workerName[0].toUpperCase() : 'W',
                        style: const TextStyle(fontWeight: FontWeight.w600, color: Color(0xFF0F6E56)),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(workerName, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                          if (workerPhone != null)
                            Text(workerPhone, style: const TextStyle(fontSize: 12.5, color: Color(0xFF888780))),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 20),
            ],

            if (address != null) ...[
              const Text('Address', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: Color(0xFF444441))),
              const SizedBox(height: 6),
              Text(address, style: const TextStyle(fontSize: 14, color: Color(0xFF2C2C2A), height: 1.4)),
              const SizedBox(height: 20),
            ],

            if (notes != null && notes.isNotEmpty) ...[
              const Text('Notes', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: Color(0xFF444441))),
              const SizedBox(height: 6),
              Text(notes, style: const TextStyle(fontSize: 14, color: Color(0xFF2C2C2A), height: 1.4)),
              const SizedBox(height: 20),
            ],

            if (canCancel) ...[
              const SizedBox(height: 12),
              SizedBox(
                width: double.infinity,
                height: 48,
                child: OutlinedButton(
                  onPressed: _isCancelling ? null : _cancelBooking,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: const Color(0xFFA32D2D),
                    side: const BorderSide(color: Color(0xFFA32D2D)),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                  ),
                  child: _isCancelling
                      ? const SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFFA32D2D)),
                  )
                      : const Text('Cancel booking', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
                ),
              ),
            ],

            if (status == 'completed') ...[
              const SizedBox(height: 12),
              if (hasReview)
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(color: const Color(0xFFF8F7F2), borderRadius: BorderRadius.circular(12)),
                  child: Row(
                    children: [
                      Row(
                        children: List.generate(5, (i) {
                          final filled = i < (reviewRating ?? 0);
                          return Icon(
                            filled ? Icons.star_rounded : Icons.star_outline_rounded,
                            size: 18,
                            color: filled ? const Color(0xFFEF9F27) : const Color(0xFFCAC8BE),
                          );
                        }),
                      ),
                      const SizedBox(width: 8),
                      const Text('You rated this service', style: TextStyle(fontSize: 13, color: Color(0xFF888780))),
                    ],
                  ),
                )
              else
                SizedBox(
                  width: double.infinity,
                  height: 48,
                  child: ElevatedButton.icon(
                    onPressed: () async {
                      final result = await Navigator.of(context).push<bool>(
                        MaterialPageRoute(
                          builder: (_) => ReviewPage(
                            bookingId: booking['id'],
                            workerName: workerName ?? 'your worker',
                          ),
                        ),
                      );
                      if (result == true) {
                        _loadBooking();
                        if (mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('Thanks for your feedback!'), backgroundColor: Color(0xFF3B6D11)),
                          );
                        }
                      }
                    },
                    icon: const Icon(Icons.star_outline_rounded, size: 18),
                    label: const Text('Rate this service', style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF185FA5),
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                      elevation: 0,
                    ),
                  ),
                ),
            ],

            if (status != 'cancelled') ...[
              const SizedBox(height: 20),
              Center(
                child: TextButton.icon(
                  onPressed: () async {
                    final result = await Navigator.of(context).push<bool>(
                      MaterialPageRoute(
                        builder: (_) => FileComplaintPage(
                          bookingId: booking['id'],
                          workerName: workerName,
                        ),
                      ),
                    );
                    if (result == true && mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Report submitted. Our team will follow up.'),
                          backgroundColor: Color(0xFF3B6D11),
                        ),
                      );
                    }
                  },
                  icon: const Icon(Icons.flag_outlined, size: 16, color: Color(0xFF888780)),
                  label: const Text(
                    'Report an issue with this booking',
                    style: TextStyle(fontSize: 13, color: Color(0xFF888780), fontWeight: FontWeight.w500),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}