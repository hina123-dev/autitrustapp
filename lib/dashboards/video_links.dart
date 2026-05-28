import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:autitrustapp/core/themes/app_colors.dart';

class TherapyVideosScreen extends StatefulWidget {
  const TherapyVideosScreen({super.key});

  @override
  State<TherapyVideosScreen> createState() => _TherapyVideosScreenState();
}

class _TherapyVideosScreenState extends State<TherapyVideosScreen> {
  final ScrollController _scrollController = ScrollController();

  /// 🔹 Video list
  final List<Map<String, String>> videos = [
    {
      "title": "Autism Therapy Techniques",
      "url": "https://youtu.be/pSGVb60-BSw?si=UsLEPTKUKJ3TLx7H",
    },
    {
      "title": "Speech Therapy for Kids",
      "url": "https://youtu.be/13DiS7cPgX0?si=P6nGBeVCqRG4wLMB",
    },
    {
      "title": "Behavior Therapy Tips",
      "url": "https://youtu.be/13DiS7cPgX0?si=P6nGBeVCqRG4wLMB",
    },
  ];

  /// 🔹 Scroll left
  void _scrollLeft() {
    _scrollController.animateTo(
      _scrollController.offset - 260,
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeInOut,
    );
  }

  /// 🔹 Scroll right
  void _scrollRight() {
    _scrollController.animateTo(
      _scrollController.offset + 260,
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeInOut,
    );
  }

  /// 🔥 Open video
  Future<void> _openVideo(String url) async {
    final Uri uri = Uri.parse(url);
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  /// 🔹 Extract thumbnail
  String getYoutubeThumbnail(String url) {
    Uri uri = Uri.parse(url);
    String? videoId;

    if (uri.host.contains('youtu.be')) {
      videoId = uri.pathSegments.first;
    } else {
      videoId = uri.queryParameters['v'];
    }

    return "https://img.youtube.com/vi/$videoId/maxresdefault.jpg";
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final titleColor = isDark ? Colors.white : AppColors.navyPrimary;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        title: const Text("Therapy Videos"),
        elevation: 0,
      ),

      /// 🔥 BODY
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: isDark
                ? [Colors.black, Colors.black87]
                : [Colors.white, const Color(0xFFF5F7FA)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [

              /// 🔥 HEADER
              Padding(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Therapy Learning",
                      style: TextStyle(
                        fontSize: 26,
                        fontWeight: FontWeight.bold,
                        color: titleColor,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      "Watch recommended therapy videos",
                      style: TextStyle(
                        fontSize: 14,
                        color: isDark ? Colors.white70 : Colors.black54,
                      ),
                    ),
                  ],
                ),
              ),

              /// 🔥 CATEGORY CHIPS
              SizedBox(
                height: 40,
                child: ListView(
                  scrollDirection: Axis.horizontal,
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  children: [
                    _chip("Autism"),
                    _chip("Speech"),
                    _chip("Behavior"),
                    _chip("Development"),
                  ],
                ),
              ),

              const SizedBox(height: 25),

              /// 🔹 TITLE
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Text(
                  "Recommended Videos",
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w800,
                    color: titleColor,
                  ),
                ),
              ),

              const SizedBox(height: 15),

              /// 🔥 VIDEO LIST WITH ARROWS
              SizedBox(
                height: 250,
                child: Stack(
                  children: [

                    /// 🔹 VIDEO CAROUSEL
                    ListView.builder(
                      controller: _scrollController,
                      scrollDirection: Axis.horizontal,
                      padding: const EdgeInsets.symmetric(horizontal: 50),
                      itemCount: videos.length,
                      itemBuilder: (context, index) {
                        final video = videos[index];
                        return GestureDetector(
                          onTap: () => _openVideo(video["url"]!),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 300),
                            width: 270,
                            margin: const EdgeInsets.only(right: 15),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(20),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withOpacity(0.08),
                                  blurRadius: 10,
                                  offset: const Offset(0, 5),
                                ),
                              ],
                              color: isDark ? AppColors.darkSurface : Colors.white,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [

                                /// 🎬 THUMBNAIL
                                Stack(
                                  children: [
                                    ClipRRect(
                                      borderRadius: const BorderRadius.vertical(
                                          top: Radius.circular(20)),
                                      child: Image.network(
                                        getYoutubeThumbnail(video["url"]!),
                                        height: 140,
                                        width: double.infinity,
                                        fit: BoxFit.cover,
                                      ),
                                    ),
                                    const Positioned.fill(
                                      child: Center(
                                        child: Icon(
                                          Icons.play_circle_fill,
                                          color: Colors.white,
                                          size: 55,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),

                                /// 📝 TITLE
                                Padding(
                                  padding: const EdgeInsets.all(12),
                                  child: Text(
                                    video["title"]!,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 14,
                                      color: titleColor,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    ),

                    /// ⬅️ LEFT BUTTON
                    Positioned(
                      left: 0,
                      top: 0,
                      bottom: 0,
                      child: Center(
                        child: _arrowButton(
                          icon: Icons.arrow_back_ios,
                          onTap: _scrollLeft,
                        ),
                      ),
                    ),

                    /// ➡️ RIGHT BUTTON
                    Positioned(
                      right: 0,
                      top: 0,
                      bottom: 0,
                      child: Center(
                        child: _arrowButton(
                          icon: Icons.arrow_forward_ios,
                          onTap: _scrollRight,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 30),

              /// 🔥 TIP CARD
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 20),
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.medicalTeal.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.lightbulb, color: Colors.teal),
                      const SizedBox(width: 10),
                      Expanded(
                        child: Text(
                          "Tip: Watch videos daily to improve therapy results.",
                          style: TextStyle(
                            fontSize: 13,
                            color: isDark ? Colors.white70 : Colors.black87,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 30),
            ],
          ),
        ),
      ),
    );
  }

  /// 🔥 CHIP WIDGET
  Widget _chip(String text) {
    return Container(
      margin: const EdgeInsets.only(right: 10),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: AppColors.medicalTeal.withOpacity(0.15),
        borderRadius: BorderRadius.circular(20),
      ),
      alignment: Alignment.center,
      child: Text(
        text,
        style: TextStyle(
          color: AppColors.medicalTeal,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  /// 🔹 ARROW BUTTON
  Widget _arrowButton({required IconData icon, required VoidCallback onTap}) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(50),
        child: Container(
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: AppColors.medicalTeal.withOpacity(0.15),
            shape: BoxShape.circle,
          ),
          child: Icon(
            icon,
            size: 20,
            color: AppColors.medicalTeal,
          ),
        ),
      ),
    );
  }
}