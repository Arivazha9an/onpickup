import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:onpick/services/chat/chat_model.dart';
import 'package:onpick/services/chat/templates.dart';

// ─── Reuse the same design tokens from RideTrackingScreen ────────────────────
const kBg = Color(0xFF0D0D0D);
const kSurface = Color(0xFF161616);
const kSurface2 = Color(0xFF1E1E1E);
const kSurface3 = Color(0xFF252525);
const kBorder = Color(0x12FFFFFF);
const kBorderLt = Color(0x1FFFFFFF);
const kText = Color(0xFFF5F5F5);
const kText2 = Color(0xFF9E9E9E);
const kText3 = Color(0xFF616161);
const kGreen = Color(0xFF00C853);
const kGreenGlow = Color(0x3300C853);
const kBlue = Color(0xFF2979FF);
const kAmber = Color(0xFFFFB300);

/// Call this from [RideTrackingScreen] → floating chat FAB
///
/// ```dart
/// MapFab(
///   icon: Icons.chat_bubble_outline_rounded,
///   onTap: () => RideChatScreen.show(context, ...),
/// )
/// ```
class RideChatScreen extends StatefulWidget {
  final String rideId;

  /// The ID of whichever party is using this device right now
  final String myId;

  /// 'driver' | 'user'
  final String myRole;

  /// Display name of the OTHER party (shown in app-bar)
  final String otherName;

  /// Avatar URL of the OTHER party (nullable)
  final String? otherAvatarUrl;

  const RideChatScreen({
    super.key,
    required this.rideId,
    required this.myId,
    required this.myRole,
    required this.otherName,
    this.otherAvatarUrl,
  });

  /// Convenience bottom-sheet launcher (used from tracking screen)
  static Future<void> show(
    BuildContext context, {
    required String rideId,
    required String myId,
    required String myRole,
    required String otherName,
    String? otherAvatarUrl,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => RideChatScreen(
        rideId: rideId,
        myId: myId,
        myRole: myRole,
        otherName: otherName,
        otherAvatarUrl: otherAvatarUrl,
      ),
    );
  }

  @override
  State<RideChatScreen> createState() => _RideChatScreenState();
}

class _RideChatScreenState extends State<RideChatScreen>
    with SingleTickerProviderStateMixin {
  final _service = RideChatService();
  final _textCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();
  final _focusNode = FocusNode();

  bool _sending = false;
  bool _showTemplates = true;

  late final AnimationController _slideCtrl;
  late final Animation<Offset> _slideAnim;

  List<String> get _myTemplates => widget.myRole == 'driver'
      ? ChatTemplates.driverTemplates
      : ChatTemplates.userTemplates;

  @override
  void initState() {
    super.initState();
    _slideCtrl = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 420),
    );
    _slideAnim = Tween<Offset>(
      begin: const Offset(0, 1),
      end: Offset.zero,
    ).animate(CurvedAnimation(parent: _slideCtrl, curve: Curves.easeOutCubic));
    _slideCtrl.forward();

    // Mark messages as read when chat opens
    _service.markRead(widget.rideId, widget.myRole);

    _textCtrl.addListener(() => setState(() {}));
  }

  @override
  void dispose() {
    _slideCtrl.dispose();
    _textCtrl.dispose();
    _scrollCtrl.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollCtrl.hasClients) {
        _scrollCtrl.animateTo(
          _scrollCtrl.position.maxScrollExtent,
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Future<void> _send(String text, {bool isTemplate = false}) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty || _sending) return;
    HapticFeedback.selectionClick();
    setState(() => _sending = true);
    _textCtrl.clear();
    await _service.sendMessage(
      rideId: widget.rideId,
      senderId: widget.myId,
      senderRole: widget.myRole,
      text: trimmed,
      isTemplate: isTemplate,
    );
    setState(() {
      _sending = false;
      _showTemplates = false; // hide templates after first message
    });
    _scrollToBottom();
  }

  // ─────────────────────────────────────────────────────────────────────────
  @override
  Widget build(BuildContext context) {
    final mq = MediaQuery.of(context);
    final sheetHeight = mq.size.height * 0.82;

    return SlideTransition(
      position: _slideAnim,
      child: Container(
        height: sheetHeight,
        decoration: const BoxDecoration(
          color: kBg,
          borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: Column(
          children: [
            _buildHeader(),
            const Divider(color: kBorder, height: 1),
            Expanded(child: _buildMessageList()),
            _buildTemplateRow(),
            _buildInputBar(mq),
          ],
        ),
      ),
    );
  }

  // ── Header ────────────────────────────────────────────────────────────────
  Widget _buildHeader() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
      child: Row(
        children: [
          // Drag handle
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 38,
                    height: 4,
                    margin: const EdgeInsets.only(bottom: 14),
                    decoration: BoxDecoration(
                      color: kSurface3,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
                Row(
                  children: [
                    _avatar(),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.otherName,
                            style: const TextStyle(
                              color: kText,
                              fontWeight: FontWeight.w700,
                              fontSize: 16,
                              letterSpacing: -0.2,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Row(
                            children: [
                              Container(
                                width: 7,
                                height: 7,
                                decoration: const BoxDecoration(
                                  color: kGreen,
                                  shape: BoxShape.circle,
                                ),
                              ),
                              const SizedBox(width: 5),
                              Text(
                                widget.myRole == 'driver'
                                    ? 'Passenger'
                                    : 'Your Driver',
                                style: const TextStyle(
                                  color: kText2,
                                  fontSize: 12,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    // Close
                    GestureDetector(
                      onTap: () => Navigator.of(context).pop(),
                      child: Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: kSurface2,
                          borderRadius: BorderRadius.circular(12),
                          border: Border.all(color: kBorder),
                        ),
                        child: const Icon(
                          Icons.close_rounded,
                          color: kText2,
                          size: 18,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _avatar() {
    return Container(
      width: 44,
      height: 44,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: kGreen, width: 2),
        color: kSurface2,
      ),
      child: ClipOval(
        child: widget.otherAvatarUrl != null
            ? Image.network(
                widget.otherAvatarUrl!,
                fit: BoxFit.cover,
                errorBuilder: (_, __, ___) => _avatarFallback(),
              )
            : _avatarFallback(),
      ),
    );
  }

  Widget _avatarFallback() {
    return Center(
      child: Text(
        widget.otherName.isNotEmpty ? widget.otherName[0].toUpperCase() : '?',
        style: const TextStyle(
          color: kText,
          fontWeight: FontWeight.bold,
          fontSize: 18,
        ),
      ),
    );
  }

  // ── Message list ──────────────────────────────────────────────────────────
  Widget _buildMessageList() {
    return StreamBuilder<List<RideMessage>>(
      stream: _service.messagesStream(widget.rideId),
      builder: (context, snap) {
        if (snap.connectionState == ConnectionState.waiting) {
          return const Center(
            child: CircularProgressIndicator(color: kGreen, strokeWidth: 2),
          );
        }
        final msgs = snap.data ?? [];

        if (msgs.isEmpty) {
          return Center(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  Icons.chat_bubble_outline_rounded,
                  color: kText3,
                  size: 40,
                ),
                const SizedBox(height: 12),
                const Text(
                  'No messages yet',
                  style: TextStyle(color: kText3, fontSize: 14),
                ),
                const SizedBox(height: 6),
                const Text(
                  'Use a quick reply or type a message',
                  style: TextStyle(color: kText3, fontSize: 12),
                ),
              ],
            ),
          );
        }

        WidgetsBinding.instance.addPostFrameCallback((_) => _scrollToBottom());

        return ListView.builder(
          controller: _scrollCtrl,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          itemCount: msgs.length,
        itemBuilder: (_, i) {
            final msg = msgs[i];

            final isMe = msg.senderRole == widget.myRole;

            final showTime =
                i == msgs.length - 1 ||
                msgs[i + 1].createdAt
                        .difference(msg.createdAt)
                        .inMinutes
                        .abs() >
                    3;

            return _MessageBubble(message: msg, isMe: isMe, showTime: showTime);
          }
        );
      },
    );
  }

  // ── Quick template chips ──────────────────────────────────────────────────
  Widget _buildTemplateRow() {
    if (!_showTemplates) {
      return GestureDetector(
        onTap: () => setState(() => _showTemplates = true),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(14, 6, 14, 2),
          child: Row(
            children: [
              const Icon(Icons.flash_on_rounded, color: kAmber, size: 14),
              const SizedBox(width: 4),
              const Text(
                'Quick replies',
                style: TextStyle(color: kAmber, fontSize: 12),
              ),
              const SizedBox(width: 4),
              const Icon(
                Icons.keyboard_arrow_up_rounded,
                color: kAmber,
                size: 16,
              ),
            ],
          ),
        ),
      );
    }

    return Container(
      color: kSurface,
      padding: const EdgeInsets.fromLTRB(10, 10, 10, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(Icons.flash_on_rounded, color: kAmber, size: 14),
              const SizedBox(width: 4),
              const Text(
                'Quick replies',
                style: TextStyle(color: kAmber, fontSize: 12),
              ),
              const Spacer(),
              GestureDetector(
                onTap: () => setState(() => _showTemplates = false),
                child: const Icon(
                  Icons.keyboard_arrow_down_rounded,
                  color: kText3,
                  size: 18,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _myTemplates
                .map(
                  (t) => _TemplateChip(
                    label: t,
                    onTap: () => _send(t, isTemplate: true),
                  ),
                )
                .toList(),
          ),
        ],
      ),
    );
  }

  // ── Input bar ─────────────────────────────────────────────────────────────
  Widget _buildInputBar(MediaQueryData mq) {
    return Container(
      padding: EdgeInsets.fromLTRB(12, 10, 12, mq.padding.bottom + 12),
      decoration: const BoxDecoration(
        color: kSurface,
        border: Border(top: BorderSide(color: kBorder)),
      ),
      child: Row(
        children: [
          Expanded(
            child: Container(
              decoration: BoxDecoration(
                color: kSurface2,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(color: kBorderLt),
              ),
              child: TextField(
                controller: _textCtrl,
                focusNode: _focusNode,
                style: const TextStyle(color: kText, fontSize: 15),
                maxLines: 4,
                minLines: 1,
                textCapitalization: TextCapitalization.sentences,
                decoration: const InputDecoration(
                  hintText: 'Type a message…',
                  hintStyle: TextStyle(color: kText3, fontSize: 15),
                  border: InputBorder.none,
                  contentPadding: EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                ),
                onSubmitted: (v) => _send(v),
              ),
            ),
          ),
          const SizedBox(width: 10),
          _SendButton(
            enabled: _textCtrl.text.trim().isNotEmpty && !_sending,
            sending: _sending,
            onTap: () => _send(_textCtrl.text),
          ),
        ],
      ),
    );
  }
}

// ─── Message Bubble ───────────────────────────────────────────────────────────
class _MessageBubble extends StatelessWidget {
  final RideMessage message;
  final bool isMe;
  final bool showTime;

  const _MessageBubble({
    required this.message,
    required this.isMe,
    required this.showTime,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Column(
        crossAxisAlignment: isMe
            ? CrossAxisAlignment.end
            : CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: isMe
                ? MainAxisAlignment.end
                : MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              if (!isMe) ...[
                _OtherAvatar(role: message.senderRole),
                const SizedBox(width: 8),
              ],
              Flexible(
                child: Container(
                  constraints: BoxConstraints(
                    maxWidth: MediaQuery.of(context).size.width * 0.72,
                  ),
                  padding: message.isTemplate
                      ? const EdgeInsets.symmetric(horizontal: 14, vertical: 9)
                      : const EdgeInsets.symmetric(
                          horizontal: 14,
                          vertical: 10,
                        ),
                  decoration: BoxDecoration(
                    color: isMe ? kBlue : kSurface2,
                    borderRadius: BorderRadius.only(
                      topLeft: const Radius.circular(18),
                      topRight: const Radius.circular(18),
                      bottomLeft: isMe
                          ? const Radius.circular(18)
                          : const Radius.circular(4),
                      bottomRight: isMe
                          ? const Radius.circular(4)
                          : const Radius.circular(18),
                    ),
                    border: message.isTemplate
                        ? Border.all(
                            color: isMe
                                ? Colors.white12
                                : kAmber.withOpacity(0.35),
                          )
                        : null,
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      if (message.isTemplate)
                        Padding(
                          padding: const EdgeInsets.only(right: 6),
                          child: Icon(
                            Icons.flash_on_rounded,
                            size: 12,
                            color: isMe
                                ? Colors.white54
                                : kAmber.withOpacity(0.8),
                          ),
                        ),
                      Flexible(
                        child: Text(
                          message.text,
                          style: TextStyle(
                            color: isMe ? Colors.white : kText,
                            fontSize: 14.5,
                            height: 1.35,
                          ),
                        ),
                      ),
                      const SizedBox(width: 6),
                      // Read tick (only my messages)
                      if (isMe)
                        Icon(
                          message.read
                              ? Icons.done_all_rounded
                              : Icons.done_rounded,
                          size: 13,
                          color: message.read ? kGreen : Colors.white38,
                        ),
                    ],
                  ),
                ),
              ),
              if (isMe) const SizedBox(width: 4),
            ],
          ),
          if (showTime)
            Padding(
              padding: EdgeInsets.only(
                top: 4,
                left: isMe ? 0 : 44,
                right: isMe ? 4 : 0,
              ),
              child: Text(
                _formatTime(message.createdAt),
                style: const TextStyle(color: kText3, fontSize: 11),
              ),
            ),
        ],
      ),
    );
  }

  String _formatTime(DateTime dt) {
    final h = dt.hour.toString().padLeft(2, '0');
    final m = dt.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }
}

class _OtherAvatar extends StatelessWidget {
  final String role;
  const _OtherAvatar({required this.role});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 28,
      height: 28,
      decoration: const BoxDecoration(shape: BoxShape.circle, color: kSurface3),
      child: Icon(
        role == 'driver' ? Icons.drive_eta_rounded : Icons.person_rounded,
        color: kText2,
        size: 16,
      ),
    );
  }
}

// ─── Template chip ────────────────────────────────────────────────────────────
class _TemplateChip extends StatelessWidget {
  final String label;
  final VoidCallback onTap;
  const _TemplateChip({required this.label, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 8),
        decoration: BoxDecoration(
          color: kSurface3,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: kAmber.withOpacity(0.3)),
        ),
        child: Text(
          label,
          style: const TextStyle(
            color: kText,
            fontSize: 13,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }
}

// ─── Send button ──────────────────────────────────────────────────────────────
class _SendButton extends StatelessWidget {
  final bool enabled;
  final bool sending;
  final VoidCallback onTap;
  const _SendButton({
    required this.enabled,
    required this.sending,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: enabled ? onTap : null,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: enabled ? kBlue : kSurface3,
          borderRadius: BorderRadius.circular(16),
          boxShadow: enabled
              ? [
                  BoxShadow(
                    color: kBlue.withOpacity(0.35),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ]
              : null,
        ),
        child: sending
            ? const Padding(
                padding: EdgeInsets.all(13),
                child: CircularProgressIndicator(
                  strokeWidth: 2,
                  color: Colors.white,
                ),
              )
            : Icon(
                Icons.send_rounded,
                color: enabled ? Colors.white : kText3,
                size: 20,
              ),
      ),
    );
  }
}
