import 'package:flutter/material.dart';
import '../core/services/api/api_client.dart';
import 'booking_confirm_page.dart';
import 'worker_reviews_page.dart';

/// Shown when a client taps a service card on Home. Lists available
/// workers for that service, pulled from GET /workers?service=...
class WorkerDiscoveryPage extends StatefulWidget {
  final String serviceType; // e.g. 'cleaning', 'laundry'
  final String serviceLabel; // e.g. 'Cleaning' — for display

  const WorkerDiscoveryPage({
    super.key,
    required this.serviceType,
    required this.serviceLabel,
  });

  @override
  State<WorkerDiscoveryPage> createState() => _WorkerDiscoveryPageState();
}

class _WorkerDiscoveryPageState extends State<WorkerDiscoveryPage> {
  bool _isLoading = true;
  String? _error;
  List<Map<String, dynamic>> _workers = [];

  @override
  void initState() {
    super.initState();
    _loadWorkers();
  }

  Future<void> _loadWorkers() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final response = await ApiClient.instance.get(
        '/workers?service=${widget.serviceType}',
      );
      final data = (response['data'] as List)
          .map((w) => w as Map<String, dynamic>)
          .toList();

      setState(() {
        _workers = data;
        _isLoading = false;
      });
    } on ApiException catch (e) {
      setState(() {
        _error = e.message;
        _isLoading = false;
      });
    } catch (_) {
      setState(() {
        _error = 'Something went wrong. Please try again.';
        _isLoading = false;
      });
    }
  }

  void _bookWorker(Map<String, dynamic> worker) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => BookingConfirmPage(
          worker: worker,
          serviceType: widget.serviceType,
          serviceLabel: widget.serviceLabel,
        ),
      ),
    );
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
        title: Text(
          '${widget.serviceLabel} workers',
          style: const TextStyle(
            color: Color(0xFF1A1A1A),
            fontWeight: FontWeight.w600,
            fontSize: 16,
          ),
        ),
      ),
      body: _buildBody(),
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
              const Icon(Icons.error_outline_rounded, size: 36, color: Color(0xFFA32D2D)),
              const SizedBox(height: 12),
              Text(
                _error!,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 14, color: Color(0xFF888780)),
              ),
              const SizedBox(height: 16),
              TextButton(
                onPressed: _loadWorkers,
                child: const Text('Try again'),
              ),
            ],
          ),
        ),
      );
    }

    if (_workers.isEmpty) {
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
                  Icons.person_search_rounded,
                  size: 28,
                  color: Color(0xFFB4B2A9),
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'No ${widget.serviceLabel.toLowerCase()} workers available right now',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFF1A1A1A),
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Please check back shortly or try a different service.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 13, color: Color(0xFF888780)),
              ),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadWorkers,
      color: const Color(0xFF185FA5),
      child: ListView.separated(
        padding: const EdgeInsets.all(20),
        itemCount: _workers.length,
        separatorBuilder: (_, __) => const SizedBox(height: 12),
        itemBuilder: (context, index) => _WorkerCard(
          worker: _workers[index],
          onBook: () => _bookWorker(_workers[index]),
        ),
      ),
    );
  }
}

class _WorkerCard extends StatelessWidget {
  final Map<String, dynamic> worker;
  final VoidCallback onBook;

  const _WorkerCard({required this.worker, required this.onBook});

  @override
  Widget build(BuildContext context) {
    final name = worker['name'] as String? ?? 'Worker';
    final rating = double.tryParse(worker['ratingAverage']?.toString() ?? '0') ?? 0;
    final ratingCount = worker['ratingCount'] ?? 0;
    final languages = (worker['languages'] as String? ?? '').split(',').where((s) => s.isNotEmpty).toList();
    final skills = (worker['skills'] as String? ?? '').split(',').where((s) => s.isNotEmpty).toList();
    final isChildcareVerified = worker['isChildcareVerified'] == true;
    final adminRemark = worker['adminRemark'] as String?;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFF8F7F2),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: const Color(0xFFEDEBE3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: const Color(0xFFE1F5EE),
                  borderRadius: BorderRadius.circular(22),
                ),
                alignment: Alignment.center,
                child: Text(
                  name.isNotEmpty ? name[0].toUpperCase() : 'W',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w600,
                    color: Color(0xFF0F6E56),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      name,
                      style: const TextStyle(
                        fontSize: 14.5,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF1A1A1A),
                      ),
                    ),
                    const SizedBox(height: 2),
                    Row(
                      children: [
                        const Icon(Icons.star_rounded, size: 14, color: Color(0xFFEF9F27)),
                        const SizedBox(width: 2),
                        Text(
                          rating > 0 ? rating.toStringAsFixed(1) : 'New',
                          style: const TextStyle(fontSize: 12.5, color: Color(0xFF888780)),
                        ),
                        if (ratingCount > 0) ...[
                          const SizedBox(width: 3),
                          GestureDetector(
                            onTap: () {
                              Navigator.of(context).push(
                                MaterialPageRoute(
                                  builder: (_) => WorkerReviewsPage(
                                    workerId: worker['id'],
                                    workerName: name,
                                    ratingAverage: rating,
                                    ratingCount: ratingCount,
                                  ),
                                ),
                              );
                            },
                            child: Text(
                              '($ratingCount)',
                              style: const TextStyle(
                                fontSize: 12.5,
                                color: Color(0xFF185FA5),
                                decoration: TextDecoration.underline,
                              ),
                            ),
                          ),
                        ],
                        if (languages.isNotEmpty) ...[
                          const SizedBox(width: 8),
                          Text(
                            '· ${languages.join(', ')}',
                            style: const TextStyle(fontSize: 12.5, color: Color(0xFF888780)),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: const Color(0xFFEAF3DE),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: const Text(
                  'Available',
                  style: TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w500,
                    color: Color(0xFF3B6D11),
                  ),
                ),
              ),
            ],
          ),

          if (skills.isNotEmpty) ...[
            const SizedBox(height: 10),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: [
                ...skills.map((skill) => _SkillChip(label: skill)),
                if (isChildcareVerified)
                  const _SkillChip(label: 'Childcare verified ✓', isVerified: true),
              ],
            ),
          ],

          if (adminRemark != null && adminRemark.isNotEmpty) ...[
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(8),
              ),
              child: Text(
                '"$adminRemark"',
                style: const TextStyle(
                  fontSize: 12,
                  color: Color(0xFF666560),
                  fontStyle: FontStyle.italic,
                  height: 1.4,
                ),
              ),
            ),
          ],

          const SizedBox(height: 12),

          SizedBox(
            width: double.infinity,
            height: 40,
            child: ElevatedButton(
              onPressed: onBook,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF185FA5),
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                elevation: 0,
              ),
              child: Text(
                'Book ${name.split(' ').first}',
                style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w500),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SkillChip extends StatelessWidget {
  final String label;
  final bool isVerified;

  const _SkillChip({required this.label, this.isVerified = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: isVerified ? const Color(0xFFEAF3DE) : const Color(0xFFE6F1FB),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        label[0].toUpperCase() + label.substring(1),
        style: TextStyle(
          fontSize: 10.5,
          fontWeight: FontWeight.w500,
          color: isVerified ? const Color(0xFF3B6D11) : const Color(0xFF185FA5),
        ),
      ),
    );
  }
}