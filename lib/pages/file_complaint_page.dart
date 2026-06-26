import 'package:flutter/material.dart';
import '../core/services/api/api_client.dart';

/// Lets a client report an issue with a specific booking. Reached from
/// the booking status page -- a complaint is always tied to one booking,
/// never filed in the abstract.
class FileComplaintPage extends StatefulWidget {
  final int bookingId;
  final String? workerName;

  const FileComplaintPage({super.key, required this.bookingId, this.workerName});

  @override
  State<FileComplaintPage> createState() => _FileComplaintPageState();
}

class _FileComplaintPageState extends State<FileComplaintPage> {
  String? _selectedCategory;
  final _descriptionController = TextEditingController();
  bool _isSubmitting = false;

  static const _categories = [
    (value: 'no_show', label: 'Worker didn\'t show up', icon: Icons.event_busy_rounded),
    (value: 'quality', label: 'Quality of work', icon: Icons.cleaning_services_outlined),
    (value: 'behavior', label: 'Unprofessional behavior', icon: Icons.sentiment_dissatisfied_outlined),
    (value: 'safety', label: 'Safety concern', icon: Icons.shield_outlined),
    (value: 'payment', label: 'Payment issue', icon: Icons.payments_outlined),
    (value: 'other', label: 'Something else', icon: Icons.more_horiz_rounded),
  ];

  @override
  void dispose() {
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_selectedCategory == null) {
      _showError('Please select a category');
      return;
    }
    if (_descriptionController.text.trim().isEmpty) {
      _showError('Please describe what happened');
      return;
    }

    setState(() => _isSubmitting = true);

    try {
      await ApiClient.instance.post('/complaints', body: {
        'bookingId': widget.bookingId,
        'category': _selectedCategory,
        'description': _descriptionController.text.trim(),
      });

      if (!mounted) return;
      Navigator.of(context).pop(true); // signal success to the caller
    } on ApiException catch (e) {
      setState(() => _isSubmitting = false);
      _showError(e.message);
    } catch (_) {
      setState(() => _isSubmitting = false);
      _showError('Something went wrong. Please try again.');
    }
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), backgroundColor: const Color(0xFFA32D2D)),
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
          onPressed: () => Navigator.of(context).pop(false),
        ),
        title: const Text(
          'Report an issue',
          style: TextStyle(color: Color(0xFF1A1A1A), fontWeight: FontWeight.w600, fontSize: 16),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                widget.workerName != null
                    ? 'Tell us what went wrong with your service from ${widget.workerName}'
                    : 'Tell us what went wrong with this booking',
                style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Color(0xFF1A1A1A), height: 1.4),
              ),
              const SizedBox(height: 4),
              const Text(
                'This goes directly to our support team for review.',
                style: TextStyle(fontSize: 13, color: Color(0xFF888780)),
              ),

              const SizedBox(height: 24),

              const Text(
                'What kind of issue is this?',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: Color(0xFF444441)),
              ),
              const SizedBox(height: 10),

              ..._categories.map((category) {
                final isSelected = _selectedCategory == category.value;
                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: InkWell(
                    onTap: () => setState(() => _selectedCategory = category.value),
                    borderRadius: BorderRadius.circular(12),
                    child: Container(
                      padding: const EdgeInsets.all(12),
                      decoration: BoxDecoration(
                        color: isSelected ? const Color(0xFFE6F1FB) : const Color(0xFFF8F7F2),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: isSelected ? const Color(0xFF185FA5) : Colors.transparent,
                          width: 1.5,
                        ),
                      ),
                      child: Row(
                        children: [
                          Icon(
                            category.icon,
                            size: 20,
                            color: isSelected ? const Color(0xFF185FA5) : const Color(0xFF888780),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Text(
                              category.label,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400,
                                color: isSelected ? const Color(0xFF185FA5) : const Color(0xFF2C2C2A),
                              ),
                            ),
                          ),
                          if (isSelected)
                            const Icon(Icons.check_circle_rounded, size: 18, color: Color(0xFF185FA5)),
                        ],
                      ),
                    ),
                  ),
                );
              }),

              const SizedBox(height: 16),

              const Text(
                'Describe what happened',
                style: TextStyle(fontSize: 13, fontWeight: FontWeight.w500, color: Color(0xFF444441)),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _descriptionController,
                maxLines: 5,
                decoration: InputDecoration(
                  hintText: 'Give as much detail as you can\u2026',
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

              const SizedBox(height: 28),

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
                      : const Text('Submit report', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w500)),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}