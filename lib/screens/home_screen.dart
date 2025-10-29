import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_icons/lucide_icons.dart';
import 'dart:math' as math;

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> with TickerProviderStateMixin {
  String? userName;
  String? userPhoto;
  late AnimationController _waveController;
  late AnimationController _handController;
  late Animation<double> _handAnimation;

  @override
  void initState() {
    super.initState();
    _waveController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1000),
    )..forward();

    _handController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 1),
    )..repeat(reverse: true);

    _handAnimation = Tween<double>(begin: 0, end: 0.3).animate(
      CurvedAnimation(parent: _handController, curve: Curves.easeInOut),
    );

    _loadUserData();
    _checkAcceptedMatchNotification(context);
  }

  @override
  void dispose() {
    _waveController.dispose();
    _handController.dispose();
    super.dispose();
  }

  Future<void> _loadUserData() async {
    final uid = FirebaseAuth.instance.currentUser!.uid;
    final doc =
        await FirebaseFirestore.instance.collection('users').doc(uid).get();
    setState(() {
      userName = doc['name'] ?? 'utilizator';
      userPhoto = doc['imageUrl'];
    });
  }

  void _checkAcceptedMatchNotification(BuildContext context) async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    final userRef = FirebaseFirestore.instance
        .collection('users')
        .doc(user.uid);
    final snap = await userRef.get();

    if (snap.exists) {
      final data = snap.data()!;
      if (data.containsKey('acceptedMatchNotification')) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Ai fost acceptat la un meci!')),
        );
        await userRef.update({
          'acceptedMatchNotification': FieldValue.delete(),
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: Text("Acasă", style: GoogleFonts.poppins()),
        actions: [
          if (userPhoto != null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: CircleAvatar(
                radius: 28,
                backgroundImage: NetworkImage(userPhoto!),
              ),
            ),
          IconButton(
            icon: const Icon(Icons.logout),
            onPressed: () async {
              await FirebaseAuth.instance.signOut();
              Navigator.pushReplacementNamed(context, '/login');
            },
          ),
        ],
      ),
      body: Stack(
        children: [
          Container(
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
          ),
          ClipPath(
            clipper: WaveClipper(),
            child: Container(
              height: 120,
              decoration: BoxDecoration(color: Colors.white.withOpacity(0.05)),
            ),
          ),
          SafeArea(
            child:
                userName == null
                    ? const Center(child: CircularProgressIndicator())
                    : SingleChildScrollView(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 24.0,
                        vertical: 20,
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              AnimatedBuilder(
                                animation: _handAnimation,
                                builder:
                                    (context, child) => Transform.rotate(
                                      angle: _handAnimation.value,
                                      child: Container(
                                        decoration: const BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: Colors.white24,
                                        ),
                                        padding: const EdgeInsets.all(8),
                                        child: const Icon(
                                          Icons.waving_hand,
                                          color: Colors.white,
                                          size: 30,
                                        ),
                                      ),
                                    ),
                              ),
                              const SizedBox(width: 12),
                              Flexible(
                                child: FittedBox(
                                  fit: BoxFit.scaleDown,
                                  alignment: Alignment.centerLeft,
                                  child: Text(
                                    'Salut, $userName!',
                                    style: GoogleFonts.poppins(
                                      fontSize: 30,
                                      fontWeight: FontWeight.bold,
                                      color: Colors.white,
                                      shadows: const [
                                        Shadow(
                                          offset: Offset(1, 1),
                                          blurRadius: 4,
                                          color: Colors.black45,
                                        ),
                                      ],
                                    ),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              const Icon(
                                LucideIcons.rocket,
                                color: Colors.white,
                                size: 24,
                              ),
                              const SizedBox(width: 10),
                              Flexible(
                                child: Text(
                                  'Organizează, participă, joacă-te cu alți sportivi ca tine!',
                                  style: GoogleFonts.poppins(
                                    fontSize: 18,
                                    color: Colors.white,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 40),
                          GridView.count(
                            shrinkWrap: true,
                            physics: const NeverScrollableScrollPhysics(),
                            crossAxisCount: 2,
                            mainAxisSpacing: 24,
                            crossAxisSpacing: 24,
                            childAspectRatio: 1.2,
                            children: [
                              _buildCard(
                                context,
                                'Activități disponibile',
                                Icons.sports_soccer,
                                '/available-matches',
                                [Colors.blue, Colors.green],
                              ),
                              _buildCard(
                                context,
                                'Profilul meu',
                                Icons.person,
                                '/profile',
                                [Colors.purple, Colors.pink],
                              ),
                              _buildCard(
                                context,
                                'Acordă recenzie',
                                Icons.star,
                                '/feedback',
                                [Colors.orange, Colors.deepOrangeAccent],
                              ),
                              _buildCard(
                                context,
                                'Activități la care particip',
                                Icons.schedule,
                                '/participating-matches',
                                [Colors.teal, Colors.cyan],
                              ),
                              _buildCard(
                                context,
                                'Chaturile mele',
                                Icons.chat,
                                '/my-chats',
                                [Colors.indigo, Colors.lightBlueAccent],
                              ),
                              _buildCard(
                                context,
                                'Meciurile mele',
                                Icons.list_alt,
                                '/my-matches',
                                [Colors.redAccent, Colors.purpleAccent],
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
          ),
        ],
      ),
    );
  }

  Widget _buildCard(
    BuildContext context,
    String label,
    IconData icon,
    String route,
    List<Color> gradientColors,
  ) {
    return InkWell(
      onTap: () => Navigator.pushNamed(context, route),
      borderRadius: BorderRadius.circular(20),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          gradient: LinearGradient(
            colors: gradientColors,
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.25),
              blurRadius: 6,
              offset: const Offset(3, 6),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 40, color: Colors.white),
            const SizedBox(height: 12),
            Text(
              label,
              textAlign: TextAlign.center,
              style: GoogleFonts.poppins(
                fontSize: 17,
                fontWeight: FontWeight.w600,
                color: Colors.white,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class WaveClipper extends CustomClipper<Path> {
  @override
  Path getClip(Size size) {
    var path = Path();
    path.lineTo(0, size.height);
    path.quadraticBezierTo(
      size.width / 4,
      size.height - 40,
      size.width / 2,
      size.height,
    );
    path.quadraticBezierTo(
      size.width * 3 / 4,
      size.height + 40,
      size.width,
      size.height,
    );
    path.lineTo(size.width, 0);
    path.close();
    return path;
  }

  @override
  bool shouldReclip(CustomClipper<Path> oldClipper) => false;
}
