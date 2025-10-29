import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:intl/date_symbol_data_local.dart';
import '../models/chat_message_model.dart';
import '../services/chat_service.dart';
import '../services/user_service.dart';
import '../models/user_model.dart';

class ChatScreen extends StatefulWidget {
  final String matchId;
  const ChatScreen({super.key, required this.matchId});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final TextEditingController _messageController = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final ChatService _chatService = ChatService();
  final UserService _userService = UserService();

  String sport = '';
  String imagePath = '';
  DateTime? matchDate;
  AppUser? currentUserData;

  @override
  void initState() {
    super.initState();
    initializeDateFormatting('ro', null);
    _loadMatchDetails();
    _loadCurrentUser();
  }

  Future<void> _loadMatchDetails() async {
    final doc =
        await FirebaseFirestore.instance
            .collection('Matches')
            .doc(widget.matchId)
            .get();
    final data = doc.data();
    if (data != null) {
      setState(() {
        sport = data['sport'] ?? 'Sport';
        matchDate = (data['date'] as Timestamp).toDate();
        imagePath = _getSportImage(sport);
      });
    }
  }

  Future<void> _loadCurrentUser() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid != null) {
      final user = await _userService.getUser(uid);
      setState(() {
        currentUserData = user;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final String currentUserId = FirebaseAuth.instance.currentUser!.uid;
    final String ziuaSaptamanii =
        matchDate != null ? DateFormat('EEEE', 'ro').format(matchDate!) : '';
    final String dataFormatata =
        matchDate != null
            ? DateFormat('dd/MM/yyyy HH:mm').format(matchDate!)
            : '';

    return Scaffold(
      backgroundColor: Colors.white,
      body: Column(
        children: [
          ClipPath(
            clipper: InvertedCurveClipper(),
            child: Container(
              padding: const EdgeInsets.only(
                top: 60,
                left: 20,
                right: 20,
                bottom: 40,
              ),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Color(0xFF388E3C),
                    Color(0xFF18FFFF),
                    Color(0xFFEA80FC),
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
              ),
              child: Stack(
                children: [
                  Row(
                    children: [
                      CircleAvatar(
                        radius: 50,
                        backgroundImage:
                            imagePath.isNotEmpty ? AssetImage(imagePath) : null,
                        backgroundColor: Colors.white,
                      ),
                      const SizedBox(width: 16),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            sport,
                            style: const TextStyle(
                              fontSize: 26,
                              fontWeight: FontWeight.w600,
                              color: Colors.white,
                            ),
                          ),
                          Text(
                            dataFormatata,
                            style: const TextStyle(
                              fontSize: 20,
                              color: Color.fromARGB(179, 134, 134, 134),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  Positioned(
                    top: 0,
                    left: 0,
                    child: IconButton(
                      icon: Icon(
                        Icons.arrow_back,
                        color: Color.fromARGB(255, 14, 14, 14),
                        shadows: [
                          Shadow(
                            offset: Offset(0, 1),
                            blurRadius: 6,
                            color: Color.fromARGB(
                              255,
                              125,
                              114,
                              114,
                            ).withOpacity(0.7),
                          ),
                        ],
                      ),
                      onPressed: () {
                        Navigator.pop(context); // inapoi în MyChatsScreen
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (ziuaSaptamanii.isNotEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12.0),
              child: Text(
                ziuaSaptamanii[0].toUpperCase() + ziuaSaptamanii.substring(1),
                style: const TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          Expanded(
            child: StreamBuilder<List<ChatMessage>>(
              stream: _chatService.getMessages(widget.matchId),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                }
                final messages = snapshot.data ?? [];
                return ListView.builder(
                  controller: _scrollController,
                  reverse: true,
                  itemCount: messages.length,
                  itemBuilder: (context, index) {
                    final message = messages[messages.length - 1 - index];
                    final isMe = message.senderId == currentUserId;
                    return FutureBuilder<AppUser?>(
                      future: _userService.getUser(message.senderId),
                      builder: (context, userSnapshot) {
                        final sender = userSnapshot.data;
                        return Padding(
                          padding: const EdgeInsets.symmetric(
                            vertical: 6.0,
                            horizontal: 14.0,
                          ),
                          child: Align(
                            alignment:
                                isMe
                                    ? Alignment.centerRight
                                    : Alignment.centerLeft,
                            child: Row(
                              mainAxisAlignment:
                                  isMe
                                      ? MainAxisAlignment.end
                                      : MainAxisAlignment.start,
                              children: [
                                if (!isMe)
                                  Container(
                                    padding: const EdgeInsets.all(2),
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: Colors.greenAccent,
                                        width: 2,
                                      ),
                                    ),
                                    child: CircleAvatar(
                                      radius: 22,
                                      backgroundImage:
                                          sender?.imageUrl != null
                                              ? NetworkImage(sender!.imageUrl!)
                                              : null,
                                      backgroundColor: Colors.white,
                                    ),
                                  ),
                                const SizedBox(width: 8),
                                Flexible(
                                  child: Column(
                                    crossAxisAlignment:
                                        isMe
                                            ? CrossAxisAlignment.end
                                            : CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        sender?.name ?? 'Anonim',
                                        style: const TextStyle(
                                          fontWeight: FontWeight.w500,
                                          fontSize: 17,
                                          color: Colors.black87,
                                          fontStyle: FontStyle.italic,
                                        ),
                                      ),
                                      const SizedBox(height: 4),
                                      Container(
                                        padding: const EdgeInsets.symmetric(
                                          vertical: 16,
                                          horizontal: 20,
                                        ),
                                        decoration: BoxDecoration(
                                          color:
                                              isMe
                                                  ? const Color.fromARGB(
                                                    255,
                                                    109,
                                                    236,
                                                    12,
                                                  )
                                                  : const Color.fromARGB(
                                                    255,
                                                    255,
                                                    120,
                                                    246,
                                                  ),
                                          borderRadius: BorderRadius.circular(
                                            26,
                                          ),
                                          boxShadow: [
                                            BoxShadow(
                                              color: Colors.grey.withOpacity(
                                                0.2,
                                              ),
                                              blurRadius: 5,
                                              offset: const Offset(2, 2),
                                            ),
                                          ],
                                        ),
                                        child: Text(
                                          message.text,
                                          style: const TextStyle(fontSize: 19),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                                if (isMe) const SizedBox(width: 8),
                                if (isMe)
                                  Container(
                                    padding: const EdgeInsets.all(2),
                                    decoration: BoxDecoration(
                                      shape: BoxShape.circle,
                                      border: Border.all(
                                        color: const Color.fromARGB(
                                          255,
                                          232,
                                          100,
                                          255,
                                        ),
                                        width: 2,
                                      ),
                                    ),
                                    child: CircleAvatar(
                                      radius: 22,
                                      backgroundImage:
                                          currentUserData?.imageUrl != null
                                              ? NetworkImage(
                                                currentUserData!.imageUrl!,
                                              )
                                              : null,
                                      backgroundColor: Colors.white,
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        );
                      },
                    );
                  },
                );
              },
            ),
          ),
          Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 12.0,
              vertical: 14.0,
            ),
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0xFFCCCCCC),
                borderRadius: BorderRadius.circular(30),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
              child: Row(
                children: [
                  Expanded(
                    child: TextField(
                      controller: _messageController,
                      style: const TextStyle(fontSize: 18),
                      decoration: const InputDecoration(
                        hintText: 'Scrie un mesaj...',
                        border: InputBorder.none,
                      ),
                      onSubmitted: (_) => _sendMessage(),
                      textInputAction: TextInputAction.send,
                    ),
                  ),
                  IconButton(
                    icon: const Icon(
                      Icons.send,
                      color: Color.fromARGB(255, 123, 21, 141),
                    ),
                    iconSize: 30,
                    onPressed: _sendMessage,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  String _getSportImage(String sport) {
    switch (sport.toLowerCase()) {
      case 'fotbal':
        return 'assets/lottie/sports/fotbal.png';
      case 'baschet':
        return 'assets/lottie/sports/baschet.png';
      case 'tenis':
        return 'assets/lottie/sports/tenis.png';
      case 'înot':
        return 'assets/lottie/sports/inot.png';
      case 'alergare':
        return 'assets/lottie/sports/alergare.png';
      case 'volei':
        return 'assets/lottie/sports/volei.png';
      case 'ciclism':
        return 'assets/lottie/sports/ciclism.png';
      default:
        return 'assets/lottie/sports/default.png';
    }
  }

  Future<void> _sendMessage() async {
    final text = _messageController.text.trim();
    if (text.isEmpty) return;

    final currentUserId = FirebaseAuth.instance.currentUser!.uid;
    final userSnapshot =
        await FirebaseFirestore.instance
            .collection('users')
            .doc(currentUserId)
            .get();
    final senderName = userSnapshot.data()?['name'] ?? 'Anonim';

    await _chatService.sendMessage(
      matchId: widget.matchId,
      senderId: currentUserId,
      senderName: senderName,
      text: text,
    );

    _messageController.clear();
    _scrollController.animateTo(
      0.0,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeOut,
    );
  }
}

class InvertedCurveClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    final double depth = 30;

    Path path = Path();
    path.moveTo(0, 0);
    path.lineTo(0, size.height - depth);
    path.quadraticBezierTo(
      size.width / 2,
      size.height - (depth * 2),
      size.width,
      size.height - depth,
    );
    path.lineTo(size.width, 0);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(CustomClipper<Path> oldClipper) => false;
}
