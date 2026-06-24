import 'package:flutter/material.dart';
import '../../core/services/api/api_client.dart';
import '../../pages/chat_page.dart';

class MessagesTab extends StatefulWidget {
  const MessagesTab({super.key});

  @override
  State<MessagesTab> createState() => _MessagesTabState();
}

class _MessagesTabState extends State<MessagesTab> {
  List<Map<String, dynamic>> _activeBookings = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final res = await ApiClient.instance.get('/bookings/me');
      final all = (res['data'] as List).cast<Map<String, dynamic>>();
      // Only show bookings where a worker is assigned and job is active
      final active = all.where((b) =>
      ['confirmed', 'on_the_way', 'in_progress'].contains(b['status']) &&
          b['workerName'] != null
      ).toList();
      setState(() { _activeBookings = active; _loading = false; });
    } catch (_) {
      setState(() => _loading = false);
    }
  }

  String _formatDate(String iso) {
    final dt = DateTime.parse(iso).toLocal();
    const months = ['Jan','Feb','Mar','Apr','May','Jun',
      'Jul','Aug','Sep','Oct','Nov','Dec'];
    return '${months[dt.month - 1]} ${dt.day}';
  }

  String _statusLabel(String status) {
    const labels = {
      'confirmed': 'Confirmed',
      'on_the_way': 'On the way',
      'in_progress': 'In progress',
    };
    return labels[status] ?? status;
  }

  Color _statusColor(String status) {
    if (status == 'in_progress') return const Color(0xFF854F0B);
    return const Color(0xFF185FA5);
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        children: [
          const Padding(
            padding: EdgeInsets.fromLTRB(20, 16, 20, 8),
            child: Row(
              children: [
                Text('Messages',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.w600,
                        color: Color(0xFF1A1A1A))),
              ],
            ),
          ),
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator(color: Color(0xFF185FA5), strokeWidth: 2))
                : _activeBookings.isEmpty
                ? _emptyState()
                : RefreshIndicator(
              onRefresh: _load,
              child: ListView.separated(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
                itemCount: _activeBookings.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (_, i) {
                  final b = _activeBookings[i];
                  final status = b['status'] as String;
                  final service = b['serviceType'] as String? ?? '';
                  final workerName = b['workerName'] as String? ?? '';
                  final scheduledAt = b['scheduledAt'] as String?;

                  return GestureDetector(
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (_) => ChatPage(
                        bookingId: b['id'] as int,
                        workerName: workerName,
                        serviceType: service,
                      )),
                    ),
                    child: Container(
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: const Color(0xFFEDEBE3)),
                        boxShadow: [BoxShadow(
                          color: Colors.black.withOpacity(0.03),
                          blurRadius: 6, offset: const Offset(0, 2),
                        )],
                      ),
                      child: Row(
                        children: [
                          Container(
                            width: 44, height: 44,
                            decoration: BoxDecoration(
                              color: const Color(0xFFE1F5EE),
                              borderRadius: BorderRadius.circular(22),
                            ),
                            alignment: Alignment.center,
                            child: Text(
                              workerName.isNotEmpty ? workerName[0].toUpperCase() : 'W',
                              style: const TextStyle(fontWeight: FontWeight.w600,
                                  color: Color(0xFF0F6E56), fontSize: 16),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(workerName,
                                    style: const TextStyle(fontSize: 14,
                                        fontWeight: FontWeight.w600, color: Color(0xFF1A1A1A))),
                                const SizedBox(height: 2),
                                Text(
                                  service.isNotEmpty
                                      ? service[0].toUpperCase() + service.substring(1)
                                      : '',
                                  style: const TextStyle(fontSize: 12.5, color: Color(0xFF888780)),
                                ),
                              ],
                            ),
                          ),
                          Column(
                            crossAxisAlignment: CrossAxisAlignment.end,
                            children: [
                              if (scheduledAt != null)
                                Text(_formatDate(scheduledAt),
                                    style: const TextStyle(fontSize: 11.5,
                                        color: Color(0xFFB4B2A9))),
                              const SizedBox(height: 4),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                                decoration: BoxDecoration(
                                  color: _statusColor(status).withOpacity(0.1),
                                  borderRadius: BorderRadius.circular(10),
                                ),
                                child: Text(_statusLabel(status),
                                    style: TextStyle(fontSize: 10.5,
                                        fontWeight: FontWeight.w500,
                                        color: _statusColor(status))),
                              ),
                            ],
                          ),
                          const SizedBox(width: 4),
                          const Icon(Icons.chevron_right_rounded,
                              size: 18, color: Color(0xFFB4B2A9)),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _emptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 40),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 64, height: 64,
              decoration: BoxDecoration(
                color: const Color(0xFFF1EFE8),
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Icon(Icons.chat_bubble_outline_rounded,
                  size: 28, color: Color(0xFFB4B2A9)),
            ),
            const SizedBox(height: 16),
            const Text('No active chats',
                style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600,
                    color: Color(0xFF1A1A1A))),
            const SizedBox(height: 6),
            const Text(
              'Once a worker is confirmed for your booking, you\'ll be able to chat with them here.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 13, color: Color(0xFF888780), height: 1.5),
            ),
          ],
        ),
      ),
    );
  }
}