
import 'dart:convert';
import 'dart:ui'; // 👈 Ye import zaroori hai BackdropFilter ke liye
import 'package:carousel_slider/carousel_slider.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';

// Aapke Imports
import '../../ChatPage.dart';
import '../../Notification_Page.dart';
import '../../SearchBarPage.dart';
import '../Drawer Page/Campus_Community.dart' show CamppusCommunity;
import '../Drawer Page/Help&Support_Page.dart' show HelpSupportPage;
import '../Drawer Page/MyHostedEvent.dart' show MyHostedEvent;
import '../Drawer Page/SettingPage.dart' show SettingPage;
import '../LoginPage/LoginPage.dart' show LogInPage;
import '../contsant.dart' show baseUrl;
import '../Modals/community_thought_model.dart';
import '../Widget/UserProfilePage.dart' show UserProfilePage;
import '../Widget/thought_input.dart';

class HomeScreen extends StatefulWidget {
  final String token;
  const HomeScreen({super.key, required this.token});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

List<dynamic> _newsArticles = []; // ✨ News store karne ke liye list
bool _isLoadingNews = true;

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;
  final TextEditingController _thoughtController = TextEditingController();
  List<CommunityThought> communityThoughts = [];

  bool showAllThoughts = false; // 👈 Isse track karenge ki kitne thoughts dikhane hain

  ImageProvider _getLoginUserImage() {
    if (userData['profilePic'] != null && userData['profilePic'].isNotEmpty) {
      try {
        return MemoryImage(base64Decode(userData['profilePic']));
      } catch (e) {
        return const NetworkImage("https://img.freepik.com/premium-vector/cute-book-herbarium-journal-literature-world-book-day-vector-illustration-flat-style_254685-2882.jpg?semt=ais_user_personalization&w=740&q=80");
      }
    }
    return const NetworkImage("https://img.freepik.com/premium-vector/cute-book-herbarium-journal-literature-world-book-day-vector-illustration-flat-style_254685-2882.jpg?semt=ais_user_personalization&w=740&q=80");
  }


  Map<String, dynamic> userData = {
    "fullName": "Loading...",
    "username": "...",
    "email": "...",
    "profilePic": ""
  };

  @override
  void initState() {
    super.initState();
    _fetchMyProfile();
    _fetchThoughts();
    _fetchNews(); // ✨ News fetch call
  }

  Future<void> _fetchMyProfile() async {
    try {
      SharedPreferences prefs = await SharedPreferences.getInstance();
      String? myUsername = prefs.getString('my_username');

      final response = await http.get(Uri.parse("$baseUrl/users"));
      if (response.statusCode == 200) {
        List data = jsonDecode(response.body);
        final myData = data.firstWhere(
              (user) => user['username'] == myUsername,
          orElse: () => null,
        );

        if (myData != null) {
          setState(() {
            userData = myData;
          });
          // ✅ FIX: Profile milne ke turant BAAD token bhejo
          saveFCMTokenToBackend();
        }
      }
    } catch (e) {
      debugPrint("Error fetching profile: $e");
    }
  }

  Future<void> saveFCMTokenToBackend() async {
    try {
      FirebaseMessaging messaging = FirebaseMessaging.instance;

      // 1. Current Token lein
      String? fcmToken = await messaging.getToken();
      print("🔥 Sending FCM Token to Backend: $fcmToken");

      // 2. Token refresh hone par bhi update karein (Listening for refresh)
      messaging.onTokenRefresh.listen((newToken) {
        _sendTokenToServer(newToken);
      });

      if (fcmToken != null) {
        await _sendTokenToServer(fcmToken);
      }
    } catch (e) {
      debugPrint("FCM Token Error: $e");
    }
  }

// Separate function for clean code
  Future<void> _sendTokenToServer(String fcmToken) async {
    if (userData['username'] == "...") return;
    final response = await http.post(
      Uri.parse("$baseUrl/update-fcm-token"), // baseline URL use karein
      headers: {"Content-Type": "application/json"}, // Header zaroori hai
      body: jsonEncode({
        "username": userData['username'], // Auth token ki jagah username ya ID bhejna behtar hai
        "fcmToken": fcmToken,
      }),
    );

    if (response.statusCode == 200) {
      print("✅ FCM Token Updated in MongoDB");
    }
  }

  // Future<void> saveFCMTokenToBackend() async {
  //   String? fcmToken = await FirebaseMessaging.instance.getToken();
  //   // Apne Go Backend ki API ko hit karein
  //   await http.post(
  //     Uri.parse("https://your-api.com/update-fcm-token"),
  //     body: jsonEncode({
  //       "token": widget.token, // User ka auth token
  //       "fcmToken": fcmToken,  // Naya FCM token
  //     }),
  //   );
  // }



  void _showNewsDetails(Map<String, dynamic> article) {
    showDialog(
      context: context,
      builder: (context) => Dialog.fullscreen(
        child: Scaffold(
          extendBody: true, // 👈 Isse content bar ke niche tak jayega
          appBar: AppBar(
            title: Text(article['source']['name'] ?? "Unity News", style: const TextStyle(fontSize: 16)),
            leading: IconButton(
              icon: const Icon(Icons.close),
              onPressed: () => Navigator.pop(context),
            ),
          ),
          body: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // 🖼️ Image Logic with Fallback
                article['urlToImage'] != null && article['urlToImage'].toString().isNotEmpty
                    ? Image.network(
                  article['urlToImage'],
                  width: double.infinity,
                  height: 250,
                  fit: BoxFit.cover,
                  errorBuilder: (context, error, stackTrace) => _buildImagePlaceholder(), // ✨ Error aane par placeholder
                )
                    : _buildImagePlaceholder(), // ✨ Image na hone par placeholder

                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        article['title'] ?? "No Title",
                        style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        "Published at: ${article['publishedAt']}",
                        style: const TextStyle(color: Colors.grey, fontSize: 12),
                      ),
                      const Divider(height: 30),

                      // 📖 News content (Description + Content snippet)
                      Text(
                        article['description'] ?? "",
                        style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w500, color: Colors.black87),
                      ),
                      const SizedBox(height: 15),

                      // Snippet text (Jitna API allow karega)
                      Text(
                        article['content']?.toString().split('[+')[0] ?? "", // ✨ "+chars" wala part hide kiya
                        style: const TextStyle(fontSize: 16, height: 1.5, color: Colors.black54),
                      ),

                      const SizedBox(height: 40),
                      // 🚫 Read More on Official Website button removed as requested
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

// ✨ Custom Placeholder Widget
  Widget _buildImagePlaceholder() {
    return Container(
      width: double.infinity,
      height: 250,
      decoration: BoxDecoration(
        // ✨ Plain color ki jagah Gradient use kiya hai professional look ke liye
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            const Color(0xFF7B2FF7), // Unity Purple
            const Color(0xFF7B2FF7).withOpacity(0.8),
            const Color(0xFF9F44D3), // Thoda violet touch
          ],
        ),
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // ✨ Background mein halka sa icon pattern (Optional decoration)
          Positioned(
            right: -20,
            bottom: -20,
            child: Icon(
              Icons.school_rounded,
              size: 150,
              color: Colors.white.withOpacity(0.1),
            ),
          ),
          // ✨ Main Logo Text
          Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.auto_awesome, // Ek chamakta hua icon
                color: Colors.white70,
                size: 30,
              ),
              const SizedBox(height: 10),
              Text(
                "UNITY STUDENT",
                style: TextStyle(
                  color: Colors.white.withOpacity(0.9),
                  fontSize: 26,
                  fontWeight: FontWeight.w900,
                  letterSpacing: 2, // Thoda gap professional lagta hai
                  shadows: [
                    Shadow(
                      color: Colors.black.withOpacity(0.2),
                      offset: const Offset(2, 2),
                      blurRadius: 4,
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 5),
              Container(
                height: 2,
                width: 40,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.5),
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }


  Future<void> _fetchNews() async {
    try {
      // India ki latest technology news fetch kar rahe hain
      const url = "https://newsapi.org/v2/everything?q=technology&language=en&sortBy=publishedAt&apiKey=b923cb8ee18641f18f96132e5058556a";
      final response = await http.get(Uri.parse(url));
      print("News Response: ${response.body}"); // 👈 Ye debug console mein check karein
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        setState(() {
          _newsArticles = data['articles'];
          _isLoadingNews = false;
        });
      }
    } catch (e) {
      debugPrint("News Fetch Error: $e");
      setState(() => _isLoadingNews = false);
    }
  }



  // 2. Sabke thoughts backend se lane ka function
  Future<void> _fetchThoughts() async {
    try {
      final response = await http.get(Uri.parse("$baseUrl/get-thoughts"));
      if (response.statusCode == 200) {
        List data = jsonDecode(response.body);
        setState(() {
          communityThoughts = data.map((item) => CommunityThought(
            userName: item['username'],
            thought: item['text'],
            time: "Just now", // Aap time logic add kar sakte hain
            profilePic: item['profilePic'] ?? "",
          )).toList();
          // Reverse taaki naya thought top par rahe
          communityThoughts = communityThoughts.reversed.toList();
        });
      }
    } catch (e) {
      debugPrint("Fetch Thoughts Error: $e");
    }
  }

  // 3. Thought ko backend par bhejane ka function
  Future<void> _postThought() async {
    if (_thoughtController.text.trim().isEmpty) return;

    final String text = _thoughtController.text.trim();

    try {
      final response = await http.post(
        Uri.parse("$baseUrl/post-thought"),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "username": userData['username'],
          "text": text,
          "profilePic": userData['profilePic'], // User ki profile pic save hogi
        }),
      );

      if (response.statusCode == 200) {
        _thoughtController.clear();
        _fetchThoughts(); // 👈 Post karne ke baad list refresh karo
        FocusScope.of(context).unfocus();
      }
    } catch (e) {
      debugPrint("Post Thought Error: $e");
    }
  }

  // ✨ 4. Thought delete karne ka function
  Future<void> _deleteThought(String thoughtText) async {
    try {
      final response = await http.post(
        Uri.parse("$baseUrl/delete-thought"),
        headers: {"Content-Type": "application/json"},
        body: jsonEncode({
          "username": userData['username'],
          "text": thoughtText, // Hum text aur username match karke delete karenge
        }),
      );

      if (response.statusCode == 200) {
        _fetchThoughts(); // List refresh karo
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text("Thought deleted successfully")),
          );
        }
      }
    } catch (e) {
      debugPrint("Delete Thought Error: $e");
    }
  }

  // ✨ 5. Refresh logic: Thoughts reset karne aur naya data lane ke liye
  Future<void> _handleRefresh() async {
    setState(() {
      showAllThoughts = false; // "View More" ko reset karke wapis sirf 5 thoughts dikhayenge
    });
    await _fetchThoughts();
  }


  @override
  Widget build(BuildContext context) {
    final pages = [
      _buildHomeFeed(),
      SearchBarPage(token: widget.token),
      NotificationPage(token: widget.token),
      ChatListPage(token: widget.token),
    ];

    return Scaffold(
      backgroundColor: const Color(0xFFF0F2F5),
      extendBody: true,
      resizeToAvoidBottomInset: false,
      drawer: _selectedIndex == 0 ? _buildSidebar() : null,
      appBar: _selectedIndex == 1 ? null : AppBar(
        automaticallyImplyLeading: false,
        elevation: 0,
        backgroundColor: Colors.white,
        leading: _selectedIndex == 0 ? Builder(
          builder: (context) => Padding(
            padding: const EdgeInsets.all(8.0),
            child: Container(
              decoration: BoxDecoration(
                color: const Color(0xFF7B2FF7).withOpacity(0.1),
                borderRadius: BorderRadius.circular(12),
              ),
              child: IconButton(
                icon: const Icon(Icons.menu_rounded, color: Color(0xFF7B2FF7)),
                onPressed: () => Scaffold.of(context).openDrawer(),
              ),
            ),
          ),
        ) : null,
        title: Text(
            _getAppBarTitle(),
            style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 22, color: Color(0xFF1A1A1A))
        ),
      ),
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 300),
        child: pages[_selectedIndex],
      ),
      bottomNavigationBar: _buildBottomBar(),
      // BottomNavigationBar: null, // Yahan se hata diya kyunki ab body ke Stack mein hai
    );
  }

  String _getAppBarTitle() {
    switch (_selectedIndex) {
      case 2: return "Notifications";
      case 3: return "Chat";
      default: return "Unity Student";
    }
  }

  // --- MODERN DRAWER ---
  Widget _buildSidebar() {
    ImageProvider drawerProfileImg;
    if (userData['profilePic'] != null && userData['profilePic'].isNotEmpty) {
      try {
        drawerProfileImg = MemoryImage(base64Decode(userData['profilePic']));
      } catch (e) {
        drawerProfileImg = const NetworkImage("https://i.pravatar.cc/150?img=3");
      }
    } else {
      drawerProfileImg = const NetworkImage("https://i.pravatar.cc/150?img=3");
    }

    return Drawer(
      backgroundColor: const Color(0xFFF8F9FD),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.only(topRight: Radius.circular(30), bottomRight: Radius.circular(30)),
      ),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.only(top: 60, left: 20, right: 20, bottom: 30),
            width: double.infinity,
            decoration: const BoxDecoration(
              gradient: LinearGradient(colors: [Color(0xFF7B2FF7), Color(0xFF9F44D3)]),
              borderRadius: BorderRadius.only(bottomRight: Radius.circular(50)),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CircleAvatar(radius: 40, backgroundColor: Colors.white, backgroundImage: drawerProfileImg),
                const SizedBox(height: 15),
                Text(userData['fullName'] ?? "Name", style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 20)),
                Text("@${userData['username'] ?? 'username'}", style: const TextStyle(color: Colors.white70, fontSize: 14)),
                Text(userData['email'] ?? '', style: TextStyle(color: Colors.white.withOpacity(0.6), fontSize: 12)),
              ],
            ),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.all(12),
              children: [
                _buildModernDrawerItem(
                  icon: Icons.person_outline_rounded,
                  title: "My Profile",
                  color: const Color(0xFF7B2FF7),
                  onTap: () async {
                    final result = await Navigator.of(context).push(MaterialPageRoute(builder: (context) => UserProfilePage(userData: userData)));
                    if (result == true) _fetchMyProfile();
                  },
                ),
                _buildModernDrawerItem(
                  icon: Icons.event_available_rounded,
                  title: "Event Host",
                  color: Colors.blueGrey,
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const MyHostedEvent())),
                ),
                _buildModernDrawerItem(
                  icon: Icons.hub_rounded,
                  title: "Campus Community",
                  color: Colors.blueGrey,
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const CamppusCommunity())),
                ),
                _buildModernDrawerItem(
                  icon: Icons.settings_outlined,
                  title: "Settings",
                  color: Colors.blueGrey,
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const SettingPage())),
                ),
                _buildModernDrawerItem(
                  icon: Icons.support_agent_rounded,
                  title: "Help & Support",
                  color: Colors.blueGrey,
                  onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const HelpSupportPage())),
                ),

              ],
            ),
          ),
          _buildLogoutBtn(),
        ],
      ),
    );
  }

  // --- HOME FEED ---
  Widget _buildHomeFeed() {
    return RefreshIndicator(
      onRefresh: _handleRefresh, // 👈 Yahan pehle _fetchThoughts tha, ab _handleRefresh kar dijiye
      // onRefresh: _fetchThoughts,
      color: const Color(0xFF7B2FF7),
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics()),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Container(
                // ✨ Pure box ko design kiya
                decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(25),
                    boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 20)]
                ),
                // ✨ Sirf ThoughtInput call kiya, bahar ka CircleAvatar hata diya
                child: ThoughtInput(
                  controller: _thoughtController,
                  onSend: _postThought,
                  userProfilePic: userData['profilePic'], // 👈 Data ander bhej rahe hain
                ),
              ),
            ),

            // ... Featured Events ...
            const Padding(
                padding: EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                child: Text("Latest Updates", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold))
            ),
            const SizedBox(height: 10),
            _isLoadingNews
                ? const SizedBox(height: 200, child: Center(child: CircularProgressIndicator()))
                : _newsArticles.isEmpty
                ? const Center(child: Text("No news available"))
                : CarouselSlider.builder(
              itemCount: _newsArticles.length,
              itemBuilder: (context, index, realIndex) {
                final article = _newsArticles[index];
                // ✨ YAHA CHANGE KIYA HAI: GestureDetector add kiya click ke liye
                return GestureDetector(
                  onTap: () => _showNewsDetails(article), // 👈 Dialog open karne ke liye
                  child: _buildNewsCard(article),
                );
              },
              options: CarouselOptions(
                height: 220,
                autoPlay: true,
                enlargeCenterPage: true,
                viewportFraction: 0.9,
                autoPlayInterval: const Duration(seconds: 5),
              ),
            ),

            const Padding(padding: EdgeInsets.all(20), child: Text("Community Activity", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),

            // ✨ Logic: Agar showAllFalse hai to sirf 5 thoughts dikhao, varna saari
            ...(showAllThoughts
                ? communityThoughts
                : communityThoughts.take(5)
            ).map((thought) => _buildThoughtCard(thought)).toList(),

            // ✨ "More Thoughts +" Button
            if (!showAllThoughts && communityThoughts.length > 5)
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                child: InkWell(
                  onTap: () {
                    setState(() {
                      showAllThoughts = true; // 👈 Button dabate hi saari load ho jayengi
                    });
                  },
                  child: Container(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    decoration: BoxDecoration(
                      color: const Color(0xFF7B2FF7).withOpacity(0.1),
                      borderRadius: BorderRadius.circular(15),
                      border: Border.all(color: const Color(0xFF7B2FF7).withOpacity(0.2)),
                    ),
                    child: const Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.add_circle_outline, color: Color(0xFF7B2FF7), size: 20),
                        SizedBox(width: 8),
                        Text(
                            "View More Thoughts +",
                            style: TextStyle(color: Color(0xFF7B2FF7), fontWeight: FontWeight.bold)
                        ),
                      ],
                    ),
                  ),
                ),
              ),

            //...communityThoughts.map((thought) => _buildThoughtCard(thought)).toList(),
            const SizedBox(height: 100),
          ],
        ),
      ),
    );
  }

  // ✨ NEWS CARD UI: Professional News Look
  Widget _buildNewsCard(Map<String, dynamic> article) {
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(25),
        image: DecorationImage(
          image: NetworkImage(article['urlToImage'] ?? "https://via.placeholder.com/400x200?text=Unity+Student+News"),
          fit: BoxFit.cover,
        ),
      ),
      child: Container(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(25),
          gradient: LinearGradient(
            begin: Alignment.bottomCenter,
            end: Alignment.topCenter,
            colors: [Colors.black.withOpacity(0.9), Colors.transparent],
          ),
        ),
        padding: const EdgeInsets.all(15),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.end,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(color: const Color(0xFF7B2FF7), borderRadius: BorderRadius.circular(8)),
              child: Text(
                article['source']['name'] ?? "News",
                style: const TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              article['title'] ?? "No Title",
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 15),
            ),
          ],
        ),
      ),
    );
  }


  Widget _buildThoughtCard(CommunityThought thought) {
    ImageProvider thoughtImg;
    if (thought.profilePic.isNotEmpty) {
      try {
        thoughtImg = MemoryImage(base64Decode(thought.profilePic));
      } catch (e) {
        thoughtImg = const NetworkImage("https://i.pravatar.cc/150?img=3");
      }
    } else {
      thoughtImg = const NetworkImage("https://i.pravatar.cc/150?img=3");
    }

    // ✨ Check karein ki kya ye thought login user ka hi hai
    bool isMyThought = thought.userName == userData['username'];

    return GestureDetector(
      onLongPress: () {
        if (isMyThought) {
          _showDeleteThoughtDialog(thought.thought);
        }
      },
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(15),
            border: Border.all(color: Colors.grey.shade100)
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 18,
                  backgroundImage: thoughtImg,
                ),
                const SizedBox(width: 10),
                Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(thought.userName, style: const TextStyle(fontWeight: FontWeight.bold)),
                    ]
                ),
                const Spacer(),
              ],
            ),
            const SizedBox(height: 12),
            Text(thought.thought, style: const TextStyle(fontSize: 14, color: Colors.black87, height: 1.4)),
          ],
        ),
      ),
    );
  }



  Widget _buildBottomBar() {
    return Container(
      // Bottom navigation ko Floating look dene ke liye padding
      padding: const EdgeInsets.only(bottom: 25, left: 20, right: 20),
      color: Colors.transparent, // Bahar ka container transparent rakha
      child: ClipRRect(
        borderRadius: BorderRadius.circular(30),
        child: BackdropFilter(
          // ✨ Glassy effect: Blur intensity yahan se control hoti hai
          filter: ImageFilter.blur(sigmaX: 12, sigmaY: 12),
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 10),
            decoration: BoxDecoration(
              // ✨ Glassy Background: Kaala rang lekin thoda transparent
              color: const Color(0xFF1A1A1A).withOpacity(0.75),
              borderRadius: BorderRadius.circular(30),
              border: Border.all(
                color: Colors.white.withOpacity(0.12), // Subtle light border
                width: 1.5,
              ),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                _navItem(Icons.dashboard_rounded, 0),
                _navItem(Icons.search_rounded, 1),
                _navItem(Icons.notifications_none_rounded, 2),
                _navItem(Icons.chat_bubble_outline_rounded, 3),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _navItem(IconData icon, int index) {
    bool isSel = _selectedIndex == index;
    return GestureDetector(
      onTap: () => setState(() => _selectedIndex = index),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(color: isSel ? const Color(0xFF7B2FF7) : Colors.transparent, shape: BoxShape.circle),
        child: Icon(icon, color: isSel ? Colors.white : Colors.white60, size: 24),
      ),
    );
  }

  Widget _buildModernDrawerItem({required IconData icon, required String title, required Color color, required VoidCallback onTap}) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      child: ListTile(
        onTap: onTap,
        leading: Container(padding: const EdgeInsets.all(8), decoration: BoxDecoration(color: color.withOpacity(0.1), borderRadius: BorderRadius.circular(10)), child: Icon(icon, color: color, size: 22)),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w500, fontSize: 15)),
        trailing: const Icon(Icons.arrow_forward_ios_rounded, size: 12, color: Colors.grey),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
      ),
    );
  }

  Widget _buildLogoutBtn() {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: InkWell(
        onTap: () async {
          SharedPreferences prefs = await SharedPreferences.getInstance();
          await prefs.clear();
          if (mounted) Navigator.of(context).pushAndRemoveUntil(MaterialPageRoute(builder: (context) => const LogInPage()), (r) => false);
        },
        child: Container  (
          padding: const EdgeInsets.symmetric(vertical: 14),
          decoration: BoxDecoration(color: Colors.red.withOpacity(0.08), borderRadius: BorderRadius.circular(15)),
          child: const Row(mainAxisAlignment: MainAxisAlignment.center, children: [Icon(Icons.logout_rounded, color: Colors.redAccent, size: 20), SizedBox(width: 10), Text("Logout", style: TextStyle(color: Colors.redAccent, fontWeight: FontWeight.bold))]),
        ),
      ),
    );
  }

  // ✨ Delete Confirmation Dialog
  void _showDeleteThoughtDialog(String text) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Delete Thought?"),
        content: const Text("Are you sure you want to delete this thought globally?"),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              _deleteThought(text);
            },
            child: const Text("Delete", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

}