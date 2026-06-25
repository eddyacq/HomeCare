import 'package:flutter/material.dart';
import '../core/services/api/api_client.dart';

/// Full list of a worker's reviews. Reached by tapping "See all reviews"
/// from a worker's card in the discovery/booking flow.
class WorkerReviewsPage extends StatefulWidget {
  final int workerId;
  final String workerName;
  final double ratingAverage;
  final int ratingCount;

  const WorkerReviewsPage({
    super.key,
    required this.workerId,
    required this.workerName,
    required this.ratingAverage,
    required this.ratingCount,
  });

  @override
  State<WorkerReviewsPage> createState() => _WorkerReviewsPageState();
}

class _WorkerReviewsPageState extends State<WorkerReviewsPage> {
  bool _isLoading = true;
  String? _error;
  List<Map<String, dynamic>> _reviews = [];

  @override
  void initState() {
    super.initState();
    _loadReviews();
  }

  Future<void> _loadReviews() async {
    setState(() {
      _isLoading = true;
      _error = null;
    });

    try {
      final response = await ApiClient.instance.get('/reviews/worker/${widget.workerId}');
      final data = (response['data'] as List).map((r) => r as Map<String, dynamic>).toList();
      setState(() {
        _reviews = data;
        _isLoading = false;
      });
    } on ApiException catch (e) {
      setState(() {
        _error = e.message;
        _isLoading = false;
      });
    } catch (_) {
      setState(() {
        _error = 'Couldn\'t load reviews. Please try again.';
        _isLoading = false;
      });
    }
  }

  // Distribution of star counts (5 down to 1) -- gives a quick visual
  // sense of consistency beyond just the average number.
  Map<int, int> get _starBreakdown {
    final counts = {5: 0, 4: 0, 3: 0, 2: 0, 1: 0};
    for (final review in _reviews) {
      final rating = review['rating'] as int? ?? 0;
      if (counts.containsKey(rating)) counts[rating] = counts[rating]! + 1;
    }
    return counts;
  }

  String _formatDate(String iso) {
    final dt = DateTime.parse(iso).toLocal();
    final months = ['Jan','Feb','Mar','Apr','May','Jun','Jul','Aug','Sep','Oct','Nov','Dec'];
    return '${months[dt.month - 1]} ${dt.day}, ${dt.year}';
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
          '${widget.workerName}\'s reviews',
          style: const TextStyle(color: Color(0xFF1A1A1A), fontWeight: FontWeight.w600, fontSize: 16),
        ),
      ),
      body: _buildBody(),
    );
  }

  Widget _buildBody() {
    if (_isLoading) {
      return const Center(child: CircularProgressIndicator(color: Color(0xFF185FA5)));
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
              Text(_error!, textAlign: TextAlign.center, style: const TextStyle(fontSize: 14, color: Color(0xFF888780))),
              const SizedBox(height: 16),
              TextButton(onPressed: _loadReviews, child: const Text('Try again')),
            ],
          ),
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _loadReviews,
      color: const Color(0xFF185FA5),
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 24),
        children: [
          _SummaryCard(
            average: widget.ratingAverage,
            count: widget.ratingCount,
            breakdown: _starBreakdown,
          ),
          const SizedBox(height: 24),
          if (_reviews.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 40),
              child: Center(
                child: Column(
                  children: [
                    const Icon(Icons.rate_review_outlined, size: 32, color: Color(0xFFCAC8BE)),
                    const SizedBox(height: 12),
                    const Text(
                      'No reviews yet',
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: Color(0xFF888780)),
                    ),
                  ],
                ),
              ),
            )
          else
            ..._reviews.map((review) => Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: _ReviewCard(
                review: review,
                formattedDate: _formatDate(review['createdAt']),
              ),
            )),
        ],
      ),
    );
  }
}

class _SummaryCard extends StatelessWidget {
  final double average;
  final int count;
  final Map<int, int> breakdown;

  const _SummaryCard({required this.average, required this.count, required this.breakdown});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: const Color(0xFFF8F7F2),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Column(
            children: [
              Text(
                average > 0 ? average.toStringAsFixed(1) : '\u2014',
                style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w600, color: Color(0xFF1A1A1A)),
              ),
              const SizedBox(height: 4),
              Row(
                children: List.generate(5, (i) {
                  final filled = i < average.round();
                  return Icon(
                    filled ? Icons.star_rounded : Icons.star_outline_rounded,
                    size: 14,
                    color: filled ? const Color(0xFFEF9F27) : const Color(0xFFCAC8BE),
                  );
                }),
              ),
              const SizedBox(height: 4),
              Text(
                '$count ${count == 1 ? 'review' : 'reviews'}',
                style: const TextStyle(fontSize: 11.5, color: Color(0xFF888780)),
              ),
            ],
          ),
          const SizedBox(width: 24),
          Expanded(
            child: Column(
              children: [5, 4, 3, 2, 1].map((star) {
                final starCount = breakdown[star] ?? 0;
                final fraction = count > 0 ? starCount / count : 0.0;
                return Padding(
                  padding: const EdgeInsets.symmetric(vertical: 3),
                  child: Row(
                    children: [
                      Text('$star', style: const TextStyle(fontSize: 11, color: Color(0xFF888780))),
                      const SizedBox(width: 6),
                      Expanded(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: fraction,
                            minHeight: 6,
                            backgroundColor: const Color(0xFFE5E3D9),
                            valueColor: const AlwaysStoppedAnimation(Color(0xFFEF9F27)),
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      SizedBox(
                        width: 20,
                        child: Text('$starCount', style: const TextStyle(fontSize: 11, color: Color(0xFF888780))),
                      ),
                    ],
                  ),
                );
              }).toList(),
            ),
          ),
        ],
      ),
    );
  }
}

class _ReviewCard extends StatelessWidget {
  final Map<String, dynamic> review;
  final String formattedDate;

  const _ReviewCard({required this.review, required this.formattedDate});

  @override
  Widget build(BuildContext context) {
    final rating = review['rating'] as int? ?? 0;
    final comment = review['comment'] as String?;
    final clientName = review['clientName'] as String? ?? 'Anonymous';

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        border: Border.all(color: const Color(0xFFEDEBE3)),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: BoxDecoration(color: const Color(0xFFE6F1FB), borderRadius: BorderRadius.circular(16)),
                alignment: Alignment.center,
                child: Text(
                  clientName.isNotEmpty ? clientName[0].toUpperCase() : 'A',
                  style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: Color(0xFF185FA5)),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(clientName, style: const TextStyle(fontSize: 13.5, fontWeight: FontWeight.w600)),
                    Text(formattedDate, style: const TextStyle(fontSize: 11.5, color: Color(0xFF888780))),
                  ],
                ),
              ),
              Row(
                children: List.generate(5, (i) {
                  final filled = i < rating;
                  return Icon(
                    filled ? Icons.star_rounded : Icons.star_outline_rounded,
                    size: 14,
                    color: filled ? const Color(0xFFEF9F27) : const Color(0xFFCAC8BE),
                  );
                }),
              ),
            ],
          ),
          if (comment != null && comment.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              comment,
              style: const TextStyle(fontSize: 13.5, color: Color(0xFF2C2C2A), height: 1.5),
            ),
          ],
        ],
      ),
    );
  }
}