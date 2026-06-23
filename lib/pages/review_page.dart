import 'package:flutter/material.dart';
import '../core/services/api/api_client.dart';

/// Shown when a client taps a completed booking that hasn't been
/// reviewed yet. Submits to POST /reviews, which also recalculates the
/// worker's aggregate rating server-side.
class ReviewPage extends StatefulWidget {
  final int bookingId;
  final String workerName;

  const ReviewPage({super.key, required this.bookingId, required this.workerName});

  @override
  State<ReviewPage> createState() => _ReviewPageState();
}

class _ReviewPageState extends State<ReviewPage> {
  int _rating = 0;
  final _commentController = TextEditingController();
  bool _isSubmitting = false;

  @override
  void dispose() {
    _commentController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_rating == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a rating'), backgroundColor: Color(0xFFA32D2D)),
      );
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      await ApiClient.instance.post('/reviews', body: {
        'bookingId': widget.bookingId,
        'rating': _rating,
        'comment': _commentController.text.trim(),
      });

      if (!mounted) return;
      Navigator.of(context).pop(true); // signal success so the caller can refresh
    } on ApiException catch (e) {
      setState(() => _isSubmitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.message), backgroundColor: const Color(0xFFA32D2D)),
      );
    } catch (_) {
      setState(() => _isSubmitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Something went wrong. Please try again.'), backgroundColor: Color(0xFFA32D2D)),
      );
    }
  }

  static const _ratingLabels = {
    1: 'Poor',
    2: 'Fair',
    3: 'Good',
    4: 'Great',
    5: 'Excellent',
  };

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF2C2C2A)),
          onPressed: () => Navigator.of(context).pop(false),
        ),
        title: const Text('Rate your experience', style: TextStyle(color: Color(0xFF1A1A1A), fontWeight: FontWeight.w600, fontSize: 16)),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'How was your service with ${widget.workerName}?',
                style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: Color(0xFF1A1A1A), height: 1.3),
              ),
              const SizedBox(height: 28),

              Center(
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(5, (index) {
                    final starValue = index + 1;
                    return IconButton(
                      onPressed: () => setState(() => _rating = starValue),
                      icon: Icon(
                        starValue <= _rating ? Icons.star_rounded : Icons.star_outline_rounded,
                        size: 40,
                        color: starValue <= _rating ? const Color(0xFFEF9F27) : const Color(0xFFCAC8BE),
                      ),
                    );
                  }),
                ),
              ),

              if (_rating > 0)
                Center(
                  child: Text(
                    _ratingLabels[_rating]!,
                    style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500, color: Color(0xFF888780)),
                  ),
                ),

              const SizedBox(height: 32),

              const Text(
                'Add a comment (optional)',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: Color(0xFF444441)),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _commentController,
                maxLines: 4,
                decoration: InputDecoration(
                  hintText: 'Tell us about your experience...',
                  hintStyle: const TextStyle(color: Color(0xFFB4B2A9)),
                  filled: true,
                  fillColor: const Color(0xFFF1EFE8),
                  border: OutlineInputBorder(borderRadius: BorderRadius.circular(12), borderSide: BorderSide.none),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: const BorderSide(color: Color(0xFF185FA5), width: 1.5),
                  ),
                  contentPadding: const EdgeInsets.all(14),
                ),
              ),

              const Spacer(),

              SizedBox(
                width: double.infinity,
                height: 52,
                child: ElevatedButton(
                  onPressed: _isSubmitting ? null : _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF185FA5),
                    foregroundColor: Colors.white,
                    disabledBackgroundColor: const Color(0xFF185FA5).withOpacity(0.5),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    elevation: 0,
                  ),
                  child: _isSubmitting
                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                      : const Text('Submit review', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}