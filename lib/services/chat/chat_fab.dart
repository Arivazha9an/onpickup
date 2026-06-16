import 'package:flutter/material.dart';
import 'package:onpick/services/chat/chat_model.dart';
import 'package:onpick/services/chat/ride_chat.dart';

// Same design tokens
const kBg = Color(0xFF0D0D0D);
const kSurface = Color(0xFF161616);
const kSurface2 = Color(0xFF1E1E1E);
const kSurface3 = Color(0xFF252525);
const kBorder = Color(0x12FFFFFF);
const kText = Color(0xFFF5F5F5);
const kText2 = Color(0xFF9E9E9E);
const kGreen = Color(0xFF00C853);
const kBlue = Color(0xFF2979FF);
const kRed = Color(0xFFFF3B30);

/// A floating chat button with a live unread-count badge.
/// Drop this anywhere in RideTrackingScreen's Stack.
///
/// Example (inside the Stack, above the driver card):
/// ```dart
/// Positioned(
///   bottom: 290,
///   right: 16,
///   child: ChatFab(
///     rideId: widget.rideId,
///     myId: currentUserId,
///     myRole: 'user',          // or 'driver'
///     otherName: widget.driverName,
///     otherAvatarUrl: widget.avatarUrl,
///   ),
/// ),
/// ```
class ChatFab extends StatelessWidget {
  final String rideId;
  final String myId;
  final String myRole;
  final String otherName;
  final String? otherAvatarUrl;

  const ChatFab({
    super.key,
    required this.rideId,
    required this.myId,
    required this.myRole,
    required this.otherName,
    this.otherAvatarUrl,
  });

  @override
  Widget build(BuildContext context) {
    final _service = RideChatService();

    return StreamBuilder<int>(
      stream: _service.unreadCountStream(rideId, myRole),
      builder: (context, snap) {
        final unread = snap.data ?? 0;

        return GestureDetector(
          onTap: () => RideChatScreen.show(
            context,
            rideId: rideId,
            myId: myId,
            myRole: myRole,
            otherName: otherName,
            otherAvatarUrl: otherAvatarUrl,
          ),
          child: Stack(
            clipBehavior: Clip.none,
            children: [
              // Main button
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                  color: kSurface2,
                  borderRadius: BorderRadius.circular(17),
                  border: Border.all(
                    color: unread > 0 ? kGreen.withOpacity(0.5) : kBorder,
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withOpacity(0.45),
                      blurRadius: 14,
                      offset: const Offset(0, 5),
                    ),
                    if (unread > 0)
                      BoxShadow(
                        color: kGreen.withOpacity(0.18),
                        blurRadius: 18,
                        spreadRadius: 2,
                      ),
                  ],
                ),
                child: const Icon(
                  Icons.chat_bubble_rounded,
                  color: kText,
                  size: 22,
                ),
              ),

              // Unread badge
              if (unread > 0)
                Positioned(
                  top: -5,
                  right: -5,
                  child: Container(
                    constraints: const BoxConstraints(
                      minWidth: 20,
                      minHeight: 20,
                    ),
                    padding: const EdgeInsets.symmetric(horizontal: 5),
                    decoration: const BoxDecoration(
                      color: kRed,
                      shape: BoxShape.circle,
                    ),
                    child: Center(
                      child: Text(
                        unread > 9 ? '9+' : '$unread',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}
