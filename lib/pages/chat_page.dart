import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../core/services/api/api_client.dart';
import '../core/services/socket/socket_service.dart';

class ChatPage extends StatefulWidget {
  final int bookingId;
  final String workerName;
  final String serviceType;

  const ChatPage({
    super.key,
    required this.bookingId,
    required this.workerName,
    required this.serviceType,
  });

  @override
  State<ChatPage> createState() => _ChatPageState();
}

class _ChatPageState extends State<ChatPage> {
  final _controller = TextEditingController();
  final _scrollController = ScrollController();
  final List<Map<String, dynamic>> _messages = [];
  bool _loadingHistory = true;
  bool _sending = false;
  Function? _cleanupListener;

  late final String? _myUid;
  int? _myUserId;

  @override
  void initState() {
    super.initState();
    _myUid = FirebaseAuth.instance.currentUser?.uid;
    _init();
  }

  Future<void> _init() async {
    // Load history first
    try {
      final res = await ApiClient.instance.get('/bookings/${widget.bookingId}/messages');
      final history = (res['data'] as List).cast<Map<String, dynamic>>();
      setState(() {
        _messages.addAll(history);
        _loadingHistory = false;
      });
      _scrollToBottom();
    } catch (_) {
      setState(() => _loadingHistory = false);
    }

    // Get my internal user id from the first message I sent, or from /auth/me
    try {
      final me = await ApiClient.instance.get('/auth/me');
      _myUserId = (me['data'] as Map<String, dynamic>?)?['id'] as int?;
    } catch (_) {}

    // Connect socket and join room
    await SocketService.instance.connect();
    SocketService.instance.joinBooking(widget.bookingId);

    // Listen for new messages
    _cleanupListener = SocketService.instance.onMessage((msg) {
      setState(() => _messages.add(msg));
      _scrollToBottom();
    });
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _send() async {
    final text = _controller.text.trim();
    if (text.isEmpty || _sending) return;

    _controller.clear();
    setState(() => _sending = true);

    SocketService.instance.sendMessage(widget.bookingId, text);

    setState(() => _sending = false);
  }

  bool _isMe(Map<String, dynamic> msg) {
    return msg['senderId'] == _myUserId;
  }

  String _formatTime(String iso) {
    final dt = DateTime.parse(iso).toLocal();
    final h = dt.hour % 12 == 0 ? 12 : dt.hour % 12;
    final m = dt.minute.toString().padLeft(2, '0');
    final period = dt.hour >= 12 ? 'PM' : 'AM';
    return '$h:$m $period';
  }

  @override
  void dispose() {
    _cleanupListener?.call();
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final service = widget.serviceType.isNotEmpty
        ? widget.serviceType[0].toUpperCase() + widget.serviceType.substring(1)
        : 'Booking';

    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back, color: Color(0xFF2C2C2A)),
          onPressed: () => Navigator.of(context).pop(),
        ),
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.workerName,
                style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600,
                    color: Color(0xFF1A1A1A))),
            Text(service,
                style: const TextStyle(fontSize: 12, color: Color(0xFF888780))),
          ],
        ),
      ),
      body: Column(
        children: [
          // Messages list
          Expanded(
            child: _loadingHistory
                ? const Center(child: CircularProgressIndicator(
                color: Color(0xFF185FA5), strokeWidth: 2))
                : _messages.isEmpty
                ? const Center(
                child: Text('No messages yet.\nSay hello!',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 13, color: Color(0xFF9B9A92), height: 1.6)))
                : ListView.builder(
              controller: _scrollController,
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
              itemCount: _messages.length,
              itemBuilder: (_, i) {
                final msg = _messages[i];
                final isMe = _isMe(msg);
                final createdAt = msg['createdAt'] as String?;

                return Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    mainAxisAlignment: isMe
                        ? MainAxisAlignment.end
                        : MainAxisAlignment.start,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      if (!isMe) ...[
                        Container(
                          width: 28, height: 28,
                          decoration: BoxDecoration(
                            color: const Color(0xFFE1F5EE),
                            borderRadius: BorderRadius.circular(14),
                          ),
                          alignment: Alignment.center,
                          child: Text(
                            widget.workerName.isNotEmpty
                                ? widget.workerName[0].toUpperCase()
                                : 'W',
                            style: const TextStyle(fontSize: 11,
                                fontWeight: FontWeight.w600,
                                color: Color(0xFF0F6E56)),
                          ),
                        ),
                        const SizedBox(width: 6),
                      ],
                      Flexible(
                        child: Column(
                          crossAxisAlignment: isMe
                              ? CrossAxisAlignment.end
                              : CrossAxisAlignment.start,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 14, vertical: 10),
                              decoration: BoxDecoration(
                                color: isMe
                                    ? const Color(0xFF185FA5)
                                    : const Color(0xFFF1EFE8),
                                borderRadius: BorderRadius.only(
                                  topLeft: const Radius.circular(16),
                                  topRight: const Radius.circular(16),
                                  bottomLeft: Radius.circular(isMe ? 16 : 4),
                                  bottomRight: Radius.circular(isMe ? 4 : 16),
                                ),
                              ),
                              child: Text(
                                msg['text'] as String? ?? '',
                                style: TextStyle(
                                  fontSize: 14,
                                  color: isMe ? Colors.white : const Color(0xFF2C2C2A),
                                  height: 1.4,
                                ),
                              ),
                            ),
                            if (createdAt != null)
                              Padding(
                                padding: const EdgeInsets.only(top: 3),
                                child: Text(_formatTime(createdAt),
                                    style: const TextStyle(fontSize: 10.5,
                                        color: Color(0xFFB4B2A9))),
                              ),
                          ],
                        ),
                      ),
                    ],
                  ),
                );
              },
            ),
          ),

          // Input bar
          Container(
            padding: EdgeInsets.fromLTRB(
                16, 10, 16, MediaQuery.of(context).viewInsets.bottom + 12),
            decoration: const BoxDecoration(
              color: Colors.white,
              border: Border(top: BorderSide(color: Color(0xFFEDEBE3))),
            ),
            child: Row(
              children: [
                Expanded(
                  child: Container(
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1EFE8),
                      borderRadius: BorderRadius.circular(22),
                    ),
                    child: TextField(
                      controller: _controller,
                      textCapitalization: TextCapitalization.sentences,
                      maxLines: null,
                      keyboardType: TextInputType.multiline,
                      style: const TextStyle(fontSize: 14, color: Color(0xFF1A1A1A)),
                      decoration: const InputDecoration(
                        hintText: 'Type a message...',
                        hintStyle: TextStyle(color: Color(0xFF9B9A92), fontSize: 14),
                        border: InputBorder.none,
                        contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      ),
                      onSubmitted: (_) => _send(),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: _send,
                  child: Container(
                    width: 40, height: 40,
                    decoration: const BoxDecoration(
                      color: Color(0xFF185FA5),
                      shape: BoxShape.circle,
                    ),
                    child: _sending
                        ? const Padding(
                        padding: EdgeInsets.all(10),
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white))
                        : const Icon(Icons.send_rounded, size: 18, color: Colors.white),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}