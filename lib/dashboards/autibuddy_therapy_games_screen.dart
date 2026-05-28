import 'dart:async';
import 'dart:math';

import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:speech_to_text/speech_to_text.dart' as stt;

import 'package:autitrustapp/core/themes/app_colors.dart';
import 'package:autitrustapp/storage/game_history_entry.dart';
import 'package:autitrustapp/storage/game_history_firestore.dart';

typedef GameProgressSaver = Future<void> Function({
required String gameName,
required String skillType,
required double scorePercent,
required int stars,
required int correctAnswers,
required int totalQuestions,
required String note,
});

double _scorePercentFromAttempts({
  required int correct,
  required int mistakes,
}) {
  final totalAttempts = correct + mistakes;
  if (totalAttempts <= 0) return 0;

  return ((correct / totalAttempts) * 100).clamp(0, 100).toDouble();
}

int _totalAttempts({
  required int correct,
  required int mistakes,
}) {
  final attempts = correct + mistakes;
  return attempts <= 0 ? 1 : attempts;
}

String _performanceNote({
  required String activity,
  required int mistakes,
  required String successNote,
}) {
  if (mistakes <= 0) return successNote;
  return '$activity needs more practice because $mistakes mistake${mistakes == 1 ? '' : 's'} happened during the activity.';
}

class AutiBuddyTherapyGamesScreen extends StatefulWidget {
  const AutiBuddyTherapyGamesScreen({super.key});

  @override
  State<AutiBuddyTherapyGamesScreen> createState() =>
      _AutiBuddyTherapyGamesScreenState();
}

class _AutiBuddyTherapyGamesScreenState
    extends State<AutiBuddyTherapyGamesScreen> with TickerProviderStateMixin {
  final FlutterTts flutterTts = FlutterTts();

  late final AnimationController breathingController;
  late final Animation<double> breathingScale;

  int selectedGame = 0;
  int totalStars = 0;

  bool showCelebration = false;
  int celebrationKey = 0;
  Timer? celebrationTimer;

  final games = const [
    _GameInfo('Routine', Icons.view_timeline_rounded),
    _GameInfo('Pattern', Icons.memory_rounded),
    _GameInfo('Sort', Icons.front_hand_rounded),
    _GameInfo('Feelings', Icons.volunteer_activism_rounded),
    _GameInfo('Bubbles', Icons.bubble_chart_rounded),
    _GameInfo('Calm', Icons.self_improvement_rounded),
    _GameInfo('Speak', Icons.record_voice_over_rounded),
    _GameInfo('Sounds', Icons.hearing_rounded),
    _GameInfo('Choices', Icons.psychology_alt_rounded),
  ];

  @override
  void initState() {
    super.initState();
    setupVoice();

    breathingController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 4),
    )..repeat(reverse: true);

    breathingScale = Tween<double>(begin: 0.75, end: 1.25).animate(
      CurvedAnimation(parent: breathingController, curve: Curves.easeInOut),
    );
  }

  Future<void> setupVoice() async {
    await flutterTts.setLanguage('en-US');
    await flutterTts.setSpeechRate(0.42);
    await flutterTts.setVolume(1.0);
    await flutterTts.setPitch(1.12);
    await flutterTts.awaitSpeakCompletion(true);
  }

  Future<void> speak(String text) async {
    await flutterTts.stop();
    await flutterTts.setSpeechRate(0.42);
    await flutterTts.setPitch(1.12);
    await flutterTts.speak(text);
  }

  Future<void> speakWithFeeling(String feeling, String text) async {
    await flutterTts.stop();

    switch (feeling.toLowerCase()) {
      case 'happy':
        await flutterTts.setSpeechRate(0.50);
        await flutterTts.setPitch(1.35);
        break;
      case 'sad':
        await flutterTts.setSpeechRate(0.30);
        await flutterTts.setPitch(0.82);
        break;
      case 'angry':
        await flutterTts.setSpeechRate(0.52);
        await flutterTts.setPitch(0.95);
        break;
      case 'scared':
        await flutterTts.setSpeechRate(0.56);
        await flutterTts.setPitch(1.45);
        break;
      default:
        await flutterTts.setSpeechRate(0.42);
        await flutterTts.setPitch(1.12);
    }

    await flutterTts.speak(text);

    await flutterTts.setSpeechRate(0.42);
    await flutterTts.setPitch(1.12);
  }

  void addStars(int stars) {
    setState(() => totalStars += stars);
  }


  Future<void> saveGameProgress({
    required String gameName,
    required String skillType,
    required double scorePercent,
    required int stars,
    required int correctAnswers,
    required int totalQuestions,
    required String note,
  }) async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;

    try {
      await GameHistoryFirestore.add(
        uid,
        GameHistoryEntry(
          createdAt: DateTime.now(),
          gameName: gameName,
          skillType: skillType,
          scorePercent: scorePercent.clamp(0, 100).toDouble(),
          stars: stars,
          correctAnswers: correctAnswers,
          totalQuestions: totalQuestions,
          note: note,
        ),
      );
    } catch (e) {
      debugPrint('Failed to save game progress: $e');
    }
  }

  void celebrate() {
    celebrationTimer?.cancel();
    setState(() {
      celebrationKey++;
      showCelebration = true;
    });

    celebrationTimer = Timer(const Duration(milliseconds: 1200), () {
      if (!mounted) return;
      setState(() => showCelebration = false);
    });
  }

  @override
  void dispose() {
    celebrationTimer?.cancel();
    flutterTts.stop();
    breathingController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final gameScreens = [
      RoutineSequencingGame(
        speak: speak,
        onStarsEarned: addStars,
        onCelebrate: celebrate,
        onSaveProgress: saveGameProgress,
      ),
      CopyPatternGame(
        speak: speak,
        onStarsEarned: addStars,
        onCelebrate: celebrate,
        onSaveProgress: saveGameProgress,
      ),
      DragAndSortGame(
        speak: speak,
        onStarsEarned: addStars,
        onCelebrate: celebrate,
        onSaveProgress: saveGameProgress,
      ),
      EmotionHelperGame(
        speak: speak,
        speakWithFeeling: speakWithFeeling,
        onStarsEarned: addStars,
        onCelebrate: celebrate,
        onSaveProgress: saveGameProgress,
      ),
      BubblePopFocusGame(
        speak: speak,
        onStarsEarned: addStars,
        onCelebrate: celebrate,
        onSaveProgress: saveGameProgress,
      ),
      CalmBreathingGame(
        speak: speak,
        controller: breathingController,
        scale: breathingScale,
        onStarsEarned: addStars,
        onCelebrate: celebrate,
        onSaveProgress: saveGameProgress,
      ),
      AutoSpeechGame(
        speak: speak,
        onStarsEarned: addStars,
        onCelebrate: celebrate,
        onSaveProgress: saveGameProgress,
      ),
      SoundMatchGame(
        speak: speak,
        onStarsEarned: addStars,
        onCelebrate: celebrate,
        onSaveProgress: saveGameProgress,
      ),
      SocialChoiceGame(
        speak: speak,
        onStarsEarned: addStars,
        onCelebrate: celebrate,
        onSaveProgress: saveGameProgress,
      ),
    ];

    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final titleColor = isDark ? Colors.white : AppColors.navyPrimary;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: theme.appBarTheme.backgroundColor,
        elevation: 0,
        centerTitle: false,
        leading: IconButton(
          icon: Icon(
            Icons.arrow_back_ios_new_rounded,
            color: titleColor,
          ),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              Navigator.of(context).maybePop();
            }
          },
        ),
        title: Text(
          'AutiBuddy Games',
          style: TextStyle(
            color: titleColor,
            fontWeight: FontWeight.w900,
            fontSize: 20,
          ),
        ),
      ),
      body: SafeArea(
        child: Stack(
          children: [
            Column(
              children: [
                _MainHeader(totalStars: totalStars),
                const SizedBox(height: 12),
                SizedBox(
                  height: 82,
                  child: ListView.separated(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    scrollDirection: Axis.horizontal,
                    itemCount: games.length,
                    separatorBuilder: (_, __) => const SizedBox(width: 10),
                    itemBuilder: (context, index) {
                      final game = games[index];
                      return _GameTab(
                        title: game.title,
                        icon: game.icon,
                        selected: selectedGame == index,
                        onTap: () => setState(() => selectedGame = index),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 10),
                Expanded(
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 250),
                    child: gameScreens[selectedGame],
                  ),
                ),
              ],
            ),
            if (showCelebration)
              Positioned.fill(
                child: IgnorePointer(
                  child: CelebrationBurst(key: ValueKey(celebrationKey)),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _GameInfo {
  final String title;
  final IconData icon;
  const _GameInfo(this.title, this.icon);
}

class _MainHeader extends StatelessWidget {
  final int totalStars;
  const _MainHeader({required this.totalStars});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Container(
      margin: const EdgeInsets.fromLTRB(16, 14, 16, 0),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF007CC2), Color(0xFF00AFC1)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(24),
        boxShadow: isDark
            ? []
            : [
          BoxShadow(
            color: Colors.black.withOpacity(0.055),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            height: 58,
            width: 58,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.95),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Icon(
              Icons.smart_toy_rounded,
              color: AppColors.medicalTeal,
              size: 36,
            ),
          ),
          const SizedBox(width: 14),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'AutiBuddy',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 25,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  'Playful autism support games for daily skills',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 13.5,
                    height: 1.3,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.18),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: Colors.white.withOpacity(0.20)),
            ),
            child: Text(
              '⭐ $totalStars',
              style: const TextStyle(
                color: Colors.white,
                fontSize: 17,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _GameTab extends StatelessWidget {
  final String title;
  final IconData icon;
  final bool selected;
  final VoidCallback onTap;

  const _GameTab({
    required this.title,
    required this.icon,
    required this.selected,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final idleBg = isDark ? AppColors.darkSurface : Colors.white;
    final idleBorder = isDark ? AppColors.darkBorder : AppColors.lightCardBorder;
    final idleText = isDark ? Colors.white70 : AppColors.textMuted;

    return InkWell(
      borderRadius: BorderRadius.circular(18),
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 200),
        width: 90,
        padding: const EdgeInsets.symmetric(vertical: 11),
        decoration: BoxDecoration(
          color: selected ? AppColors.medicalTeal : idleBg,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(
            color: selected ? AppColors.medicalTeal : idleBorder,
          ),
          boxShadow: isDark || !selected
              ? []
              : [
            BoxShadow(
              color: AppColors.medicalTeal.withOpacity(0.18),
              blurRadius: 16,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              icon,
              color: selected ? Colors.white : idleText,
              size: 25,
            ),
            const SizedBox(height: 6),
            Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: selected ? Colors.white : idleText,
                fontSize: 12,
                fontWeight: FontWeight.w900,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GameTitleCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final IconData icon;
  final VoidCallback? onRepeatVoice;

  const _GameTitleCard({
    required this.title,
    required this.subtitle,
    required this.icon,
    this.onRepeatVoice,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final titleColor = isDark ? Colors.white : AppColors.navyPrimary;
    final subtitleColor = isDark ? Colors.white60 : AppColors.textMuted;

    return Container(
      padding: const EdgeInsets.all(17),
      decoration: _cardDecoration(context, radius: 24),
      child: Row(
        children: [
          Container(
            height: 54,
            width: 54,
            decoration: BoxDecoration(
              color: AppColors.medicalTeal.withOpacity(isDark ? 0.16 : 0.10),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.medicalTeal.withOpacity(0.16)),
            ),
            child: Icon(icon, color: AppColors.medicalTeal, size: 31),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    color: titleColor,
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 5),
                Text(
                  subtitle,
                  style: TextStyle(
                    color: subtitleColor,
                    fontSize: 13,
                    height: 1.3,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
          if (onRepeatVoice != null)
            IconButton(
              onPressed: onRepeatVoice,
              icon: const Icon(
                Icons.volume_up_rounded,
                color: AppColors.medicalTeal,
              ),
            ),
        ],
      ),
    );
  }
}

class _ProgressBar extends StatelessWidget {
  final double value;
  const _ProgressBar({required this.value});

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return ClipRRect(
      borderRadius: BorderRadius.circular(20),
      child: LinearProgressIndicator(
        value: value.clamp(0.0, 1.0),
        backgroundColor: isDark ? Colors.white12 : AppColors.medicalTeal.withOpacity(0.12),
        color: AppColors.medicalTeal,
        minHeight: 10,
      ),
    );
  }
}

class _PrimaryButton extends StatelessWidget {
  final String text;
  final VoidCallback onTap;
  final IconData? icon;

  const _PrimaryButton({required this.text, required this.onTap, this.icon});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: onTap,
        icon: Icon(icon ?? Icons.play_arrow_rounded),
        label: Text(text),
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.medicalTeal,
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 15),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
          ),
          textStyle: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w900,
          ),
        ),
      ),
    );
  }
}

class _ResultDialog extends StatelessWidget {
  final String title;
  final String scoreText;
  final int stars;
  final VoidCallback onRestart;

  const _ResultDialog({
    required this.title,
    required this.scoreText,
    required this.stars,
    required this.onRestart,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final titleColor = isDark ? Colors.white : AppColors.navyPrimary;
    final mutedColor = isDark ? Colors.white60 : AppColors.textMuted;

    return AlertDialog(
      backgroundColor: isDark ? AppColors.darkSurface : Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: Text(
        title,
        textAlign: TextAlign.center,
        style: TextStyle(color: titleColor, fontWeight: FontWeight.w900),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            List.generate(stars, (_) => '⭐').join(' '),
            style: const TextStyle(fontSize: 36),
          ),
          const SizedBox(height: 14),
          Text(
            scoreText,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: titleColor.withOpacity(isDark ? 0.72 : 0.86),
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'AutiBuddy is proud of you!',
            textAlign: TextAlign.center,
            style: TextStyle(color: mutedColor, fontSize: 14),
          ),
        ],
      ),
      actionsAlignment: MainAxisAlignment.center,
      actions: [
        ElevatedButton(
          onPressed: () {
            Navigator.pop(context);
            onRestart();
          },
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.medicalTeal,
            foregroundColor: Colors.white,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
          ),
          child: const Text(
            'Play Again',
            style: TextStyle(fontWeight: FontWeight.w900),
          ),
        ),
      ],
    );
  }
}

class CelebrationBurst extends StatefulWidget {
  const CelebrationBurst({super.key});

  @override
  State<CelebrationBurst> createState() => _CelebrationBurstState();
}

class _CelebrationBurstState extends State<CelebrationBurst>
    with SingleTickerProviderStateMixin {
  late final AnimationController controller;
  final emojis = const ['🎉', '🎊', '⭐', '🌟', '👏', '💫', '🥳', '🏆'];

  @override
  void initState() {
    super.initState();
    controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1100),
    )..forward();
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final size = MediaQuery.of(context).size;
        final t = Curves.easeOutBack.transform(controller.value.clamp(0, 1));
        final opacity = (1 - controller.value).clamp(0.0, 1.0);

        return Stack(
          children: List.generate(24, (index) {
            final angle = (pi * 2 / 24) * index;
            final distance = 45 + (index % 6) * 28;
            final x = size.width / 2 + cos(angle) * distance * t;
            final y = size.height / 2.25 + sin(angle) * distance * t;
            return Positioned(
              left: x,
              top: y,
              child: Opacity(
                opacity: opacity,
                child: Transform.scale(
                  scale: 0.8 + t,
                  child: Text(
                    emojis[index % emojis.length],
                    style: const TextStyle(fontSize: 34),
                  ),
                ),
              ),
            );
          }),
        );
      },
    );
  }
}

Color _screenTitleColor(BuildContext context) {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  return isDark ? Colors.white : AppColors.navyPrimary;
}

Color _mutedTextColor(BuildContext context) {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  return isDark ? Colors.white60 : AppColors.textMuted;
}

Color _innerCardColor(BuildContext context) {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  return isDark ? AppColors.darkSurface2 : AppColors.navyPrimary.withOpacity(0.92);
}

Color _innerBorderColor(BuildContext context) {
  final isDark = Theme.of(context).brightness == Brightness.dark;
  return isDark ? Colors.white12 : AppColors.medicalTeal.withOpacity(0.18);
}

BoxDecoration _cardDecoration(BuildContext context, {double radius = 28}) {
  final isDark = Theme.of(context).brightness == Brightness.dark;

  return BoxDecoration(
    color: isDark ? AppColors.darkSurface : Colors.white,
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(
      color: isDark ? AppColors.darkBorder : AppColors.lightCardBorder,
    ),
    boxShadow: isDark
        ? []
        : [
      BoxShadow(
        color: Colors.black.withOpacity(0.045),
        blurRadius: 18,
        offset: const Offset(0, 8),
      ),
    ],
  );
}


BoxDecoration _gameBoardDecoration(BuildContext context, {double radius = 28}) {
  final isDark = Theme.of(context).brightness == Brightness.dark;

  return BoxDecoration(
    color: isDark ? AppColors.darkSurface : AppColors.navyPrimary,
    borderRadius: BorderRadius.circular(radius),
    border: Border.all(
      color: isDark ? AppColors.darkBorder : AppColors.medicalTeal.withOpacity(0.18),
    ),
    boxShadow: isDark
        ? []
        : [
      BoxShadow(
        color: AppColors.navyPrimary.withOpacity(0.10),
        blurRadius: 18,
        offset: const Offset(0, 8),
      ),
    ],
  );
}

/* =========================================================
   GAME 1: ROUTINE SEQUENCING
========================================================= */

class RoutineSequencingGame extends StatefulWidget {
  final Future<void> Function(String text) speak;
  final Function(int stars) onStarsEarned;
  final VoidCallback onCelebrate;
  final GameProgressSaver onSaveProgress;

  const RoutineSequencingGame({
    super.key,
    required this.speak,
    required this.onStarsEarned,
    required this.onCelebrate,
    required this.onSaveProgress,
  });

  @override
  State<RoutineSequencingGame> createState() => _RoutineSequencingGameState();
}

class _RoutineSequencingGameState extends State<RoutineSequencingGame> {
  int roundIndex = 0;
  int nextStep = 0;
  int score = 0;
  int wrong = 0;
  bool locked = false;
  bool completed = false;
  late List<Map<String, String>> pool;
  final random = Random();

  final rounds = const [
    {
      'title': 'Morning routine',
      'speak': 'Put the morning routine in order. Wake up, brush teeth, eat breakfast, then go to school.',
      'steps': [
        {'name': 'Wake up', 'emoji': '🛏️'},
        {'name': 'Brush teeth', 'emoji': '🪥'},
        {'name': 'Eat breakfast', 'emoji': '🥣'},
        {'name': 'Go to school', 'emoji': '🎒'},
      ],
    },
    {
      'title': 'Hand washing',
      'speak': 'Put hand washing in order. Water, soap, rub hands, then towel.',
      'steps': [
        {'name': 'Water', 'emoji': '🚰'},
        {'name': 'Soap', 'emoji': '🧼'},
        {'name': 'Rub hands', 'emoji': '👏'},
        {'name': 'Towel', 'emoji': '🧻'},
      ],
    },
    {
      'title': 'Bedtime routine',
      'speak': 'Put bedtime routine in order. Pajamas, story, lights off, then sleep.',
      'steps': [
        {'name': 'Pajamas', 'emoji': '🧸'},
        {'name': 'Story', 'emoji': '📖'},
        {'name': 'Lights off', 'emoji': '💡'},
        {'name': 'Sleep', 'emoji': '😴'},
      ],
    },
  ];

  List<Map<String, String>> get steps =>
      List<Map<String, String>>.from(rounds[roundIndex]['steps'] as List);

  @override
  void initState() {
    super.initState();
    setupRound();
    Future.delayed(const Duration(milliseconds: 650), speakRound);
  }

  void setupRound() {
    pool = List<Map<String, String>>.from(steps)..shuffle(random);
  }

  Future<void> speakRound() async {
    await widget.speak(rounds[roundIndex]['speak'] as String);
  }

  Future<void> tapStep(Map<String, String> item) async {
    if (locked || completed) return;
    final correctItem = steps[nextStep];

    if (item['name'] == correctItem['name']) {
      widget.onCelebrate();
      setState(() {
        score++;
        nextStep++;
        pool.removeWhere((e) => e['name'] == item['name']);
      });
      await widget.speak('Good job. ${item['name']}.');

      if (nextStep >= steps.length) {
        await Future.delayed(const Duration(milliseconds: 500));
        goNextRound();
      }
    } else {
      setState(() {
        wrong++;
        locked = true;
      });
      await widget.speak('Good try. First choose ${correctItem['name']}.');
      await Future.delayed(const Duration(milliseconds: 500));
      if (mounted) setState(() => locked = false);
    }
  }

  void goNextRound() {
    if (roundIndex == rounds.length - 1) {
      finishGame();
      return;
    }
    setState(() {
      roundIndex++;
      nextStep = 0;
      setupRound();
    });
    Future.delayed(const Duration(milliseconds: 500), speakRound);
  }

  Future<void> finishGame() async {
    if (completed) return;
    completed = true;

    final stars = wrong == 0
        ? 3
        : wrong <= 3
        ? 2
        : 1;

    widget.onStarsEarned(stars);
    await widget.onSaveProgress(
      gameName: 'Routine Builder',
      skillType: 'Daily Routine Skills',
      scorePercent: _scorePercentFromAttempts(
        correct: score,
        mistakes: wrong,
      ),
      stars: stars,
      correctAnswers: score,
      totalQuestions: _totalAttempts(
        correct: score,
        mistakes: wrong,
      ),
      note: _performanceNote(
        activity: 'Routine Builder',
        mistakes: wrong,
        successNote: 'Child completed routine sequencing activity without mistakes.',
      ),
    );
    await widget.speak('Routine game complete. You earned $stars stars.');
    if (!mounted) return;
    showDialog(
      context: context,
      builder: (_) => _ResultDialog(
        title: 'Routine Complete',
        scoreText: 'Steps completed: $score',
        stars: stars,
        onRestart: restart,
      ),
    );
  }

  void restart() {
    setState(() {
      roundIndex = 0;
      nextStep = 0;
      score = 0;
      wrong = 0;
      locked = false;
      completed = false;
      setupRound();
    });
    Future.delayed(const Duration(milliseconds: 500), speakRound);
  }

  @override
  Widget build(BuildContext context) {
    final currentSteps = steps;

    return ListView(
      key: const ValueKey('routine_game'),
      padding: const EdgeInsets.all(16),
      children: [
        _GameTitleCard(
          title: 'Routine Builder',
          subtitle: 'Child taps routine cards in the correct order.',
          icon: Icons.view_timeline_rounded,
          onRepeatVoice: speakRound,
        ),
        const SizedBox(height: 14),
        _ProgressBar(value: (roundIndex + 1) / rounds.length),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: _gameBoardDecoration(context),
          child: Column(
            children: [
              Text(
                rounds[roundIndex]['title'] as String,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 25,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(currentSteps.length, (index) {
                  final done = index < nextStep;
                  return Container(
                    margin: const EdgeInsets.symmetric(horizontal: 5),
                    height: 52,
                    width: 52,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: done
                          ? Colors.green.withOpacity(0.25)
                          : Colors.white.withOpacity(0.06),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: done ? Colors.greenAccent : Colors.white12,
                      ),
                    ),
                    child: Text(
                      done ? currentSteps[index]['emoji']! : '${index + 1}',
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: done ? 27 : 18,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  );
                }),
              ),
              const SizedBox(height: 18),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                alignment: WrapAlignment.center,
                children: pool.map((item) {
                  return InkWell(
                    borderRadius: BorderRadius.circular(22),
                    onTap: () => tapStep(item),
                    child: Container(
                      width: 138,
                      padding: const EdgeInsets.all(14),
                      decoration: BoxDecoration(
                        color: const Color(0xFF071A2F),
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(color: Colors.white12),
                      ),
                      child: Column(
                        children: [
                          Text(item['emoji']!, style: const TextStyle(fontSize: 45)),
                          const SizedBox(height: 8),
                          Text(
                            item['name']!,
                            textAlign: TextAlign.center,
                            style: const TextStyle(
                              color: Colors.white,
                              fontWeight: FontWeight.w900,
                              fontSize: 14,
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/* =========================================================
   GAME 2: COPY PATTERN
========================================================= */

class CopyPatternGame extends StatefulWidget {
  final Future<void> Function(String text) speak;
  final Function(int stars) onStarsEarned;
  final VoidCallback onCelebrate;
  final GameProgressSaver onSaveProgress;

  const CopyPatternGame({
    super.key,
    required this.speak,
    required this.onStarsEarned,
    required this.onCelebrate,
    required this.onSaveProgress,
  });

  @override
  State<CopyPatternGame> createState() => _CopyPatternGameState();
}

class _CopyPatternGameState extends State<CopyPatternGame> {
  final random = Random();
  final tiles = const [
    {'name': 'red', 'emoji': '🔴'},
    {'name': 'blue', 'emoji': '🔵'},
    {'name': 'green', 'emoji': '🟢'},
    {'name': 'yellow', 'emoji': '🟡'},
  ];

  List<int> pattern = [];
  List<int> childInput = [];
  int round = 1;
  int mistakes = 0;
  int activeTile = -1;
  bool showingPattern = false;
  bool acceptingInput = false;

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 650), startRound);
  }

  Future<void> startRound() async {
    setState(() {
      pattern.add(random.nextInt(tiles.length));
      childInput.clear();
      acceptingInput = false;
      showingPattern = true;
      activeTile = -1;
    });

    await widget.speak('Watch the pattern. Then copy it.');

    for (final tileIndex in pattern) {
      if (!mounted) return;
      setState(() => activeTile = tileIndex);
      await Future.delayed(const Duration(milliseconds: 650));
      if (!mounted) return;
      setState(() => activeTile = -1);
      await Future.delayed(const Duration(milliseconds: 220));
    }

    if (!mounted) return;
    setState(() {
      showingPattern = false;
      acceptingInput = true;
    });

    await widget.speak('Your turn. Copy the pattern.');
  }

  Future<void> tapTile(int index) async {
    if (!acceptingInput) return;

    final expected = pattern[childInput.length];
    setState(() {
      childInput.add(index);
      activeTile = index;
    });

    await Future.delayed(const Duration(milliseconds: 220));
    if (mounted) setState(() => activeTile = -1);

    if (index != expected) {
      setState(() {
        mistakes++;
        acceptingInput = false;
      });
      await widget.speak('Good try. Watch again.');
      await Future.delayed(const Duration(milliseconds: 650));
      startRound();
      return;
    }

    if (childInput.length == pattern.length) {
      widget.onCelebrate();
      await widget.speak('Excellent memory.');

      if (round >= 5) {
        finishGame();
        return;
      }

      setState(() {
        round++;
        acceptingInput = false;
      });
      await Future.delayed(const Duration(milliseconds: 700));
      startRound();
    }
  }

  Future<void> finishGame() async {
    final stars = mistakes == 0
        ? 3
        : mistakes <= 2
        ? 2
        : 1;

    widget.onStarsEarned(stars);
    await widget.onSaveProgress(
      gameName: 'Copy the Pattern',
      skillType: 'Memory and Focus',
      scorePercent: _scorePercentFromAttempts(
        correct: 5,
        mistakes: mistakes,
      ),
      stars: stars,
      correctAnswers: 5,
      totalQuestions: _totalAttempts(
        correct: 5,
        mistakes: mistakes,
      ),
      note: _performanceNote(
        activity: 'Copy the Pattern',
        mistakes: mistakes,
        successNote: 'Child copied five visual patterns successfully without mistakes.',
      ),
    );
    await widget.speak('Pattern game complete. You earned $stars stars.');
    if (!mounted) return;
    showDialog(
      context: context,
      builder: (_) => _ResultDialog(
        title: 'Pattern Complete',
        scoreText: 'You copied 5 patterns',
        stars: stars,
        onRestart: restart,
      ),
    );
  }

  void restart() {
    setState(() {
      pattern.clear();
      childInput.clear();
      round = 1;
      mistakes = 0;
      activeTile = -1;
      showingPattern = false;
      acceptingInput = false;
    });
    Future.delayed(const Duration(milliseconds: 500), startRound);
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      key: const ValueKey('pattern_game'),
      padding: const EdgeInsets.all(16),
      children: [
        _GameTitleCard(
          title: 'Copy the Pattern',
          subtitle: 'Watch the light sequence and repeat it.',
          icon: Icons.memory_rounded,
          onRepeatVoice: startRound,
        ),
        const SizedBox(height: 14),
        _ProgressBar(value: round / 5),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: _gameBoardDecoration(context),
          child: Column(
            children: [
              Text(
                showingPattern ? 'Watch...' : acceptingInput ? 'Your turn' : 'Get ready',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                'Round $round / 5',
                style: const TextStyle(color: Colors.white60, fontSize: 16),
              ),
              const SizedBox(height: 24),
              GridView.builder(
                itemCount: tiles.length,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 2,
                  crossAxisSpacing: 18,
                  mainAxisSpacing: 18,
                  childAspectRatio: 1.2,
                ),
                itemBuilder: (context, index) {
                  final isActive = activeTile == index;
                  return GestureDetector(
                    onTap: () => tapTile(index),
                    child: AnimatedScale(
                      scale: isActive ? 1.12 : 1.0,
                      duration: const Duration(milliseconds: 180),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 180),
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: isActive
                              ? Colors.cyanAccent.withOpacity(0.3)
                              : const Color(0xFF071A2F),
                          borderRadius: BorderRadius.circular(28),
                          border: Border.all(
                            color: isActive ? Colors.cyanAccent : Colors.white12,
                            width: 2,
                          ),
                        ),
                        child: Text(
                          tiles[index]['emoji']!,
                          style: const TextStyle(fontSize: 58),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/* =========================================================
   GAME 3: DRAG AND SORT
========================================================= */

class DragAndSortGame extends StatefulWidget {
  final Future<void> Function(String text) speak;
  final Function(int stars) onStarsEarned;
  final VoidCallback onCelebrate;
  final GameProgressSaver onSaveProgress;

  const DragAndSortGame({
    super.key,
    required this.speak,
    required this.onStarsEarned,
    required this.onCelebrate,
    required this.onSaveProgress,
  });

  @override
  State<DragAndSortGame> createState() => _DragAndSortGameState();
}

class _DragAndSortGameState extends State<DragAndSortGame> {
  int roundIndex = 0;
  int sorted = 0;
  int totalSorted = 0;
  int wrong = 0;

  late List<_SortItem> currentItems;

  final List<_SortRound> rounds = [
    _SortRound(
      title: 'Food and Toys',
      instruction: 'Drag food to the plate. Drag toys to the toy box.',
      leftType: 'food',
      leftTitle: 'Plate',
      leftEmoji: '🍽️',
      rightType: 'toy',
      rightTitle: 'Toy Box',
      rightEmoji: '🧺',
      items: [
        _SortItem('Apple', '🍎', 'food'),
        _SortItem('Banana', '🍌', 'food'),
        _SortItem('Cookie', '🍪', 'food'),
        _SortItem('Car', '🚗', 'toy'),
        _SortItem('Ball', '⚽', 'toy'),
        _SortItem('Teddy', '🧸', 'toy'),
      ],
    ),
    _SortRound(
      title: 'Clothes and Animals',
      instruction: 'Drag clothes to the wardrobe. Drag animals to the farm.',
      leftType: 'clothes',
      leftTitle: 'Wardrobe',
      leftEmoji: '👕',
      rightType: 'animal',
      rightTitle: 'Farm',
      rightEmoji: '🏡',
      items: [
        _SortItem('Shirt', '👕', 'clothes'),
        _SortItem('Socks', '🧦', 'clothes'),
        _SortItem('Shoes', '👟', 'clothes'),
        _SortItem('Dog', '🐶', 'animal'),
        _SortItem('Cat', '🐱', 'animal'),
        _SortItem('Cow', '🐮', 'animal'),
      ],
    ),
    _SortRound(
      title: 'School and Bathroom',
      instruction: 'Drag school things to the school bag. Drag bathroom things to the sink.',
      leftType: 'school',
      leftTitle: 'School Bag',
      leftEmoji: '🎒',
      rightType: 'bathroom',
      rightTitle: 'Sink',
      rightEmoji: '🚰',
      items: [
        _SortItem('Book', '📘', 'school'),
        _SortItem('Pencil', '✏️', 'school'),
        _SortItem('Notebook', '📓', 'school'),
        _SortItem('Soap', '🧼', 'bathroom'),
        _SortItem('Toothbrush', '🪥', 'bathroom'),
        _SortItem('Towel', '🧻', 'bathroom'),
      ],
    ),
  ];

  _SortRound get currentRound => rounds[roundIndex];

  @override
  void initState() {
    super.initState();
    setupRound();
    Future.delayed(const Duration(milliseconds: 650), speakRound);
  }

  void setupRound() {
    currentItems = currentRound.items
        .map((item) => _SortItem(item.name, item.emoji, item.type))
        .toList()
      ..shuffle(Random());
    sorted = 0;
  }

  Future<void> speakRound() async {
    await widget.speak(currentRound.instruction);
  }

  Future<void> handleDrop(_SortItem item, String box) async {
    if (item.done) return;

    if (item.type == box) {
      setState(() {
        item.done = true;
        sorted++;
        totalSorted++;
      });

      widget.onCelebrate();
      await widget.speak('Great sorting.');

      if (sorted == currentItems.length) {
        await Future.delayed(const Duration(milliseconds: 600));
        goNextRound();
      }
    } else {
      setState(() => wrong++);
      await widget.speak('Good try. Look carefully.');
    }
  }

  void goNextRound() {
    if (roundIndex == rounds.length - 1) {
      finishGame();
      return;
    }

    setState(() {
      roundIndex++;
      setupRound();
    });

    Future.delayed(const Duration(milliseconds: 500), speakRound);
  }

  Future<void> finishGame() async {
    final stars = wrong == 0
        ? 3
        : wrong <= 3
        ? 2
        : 1;

    widget.onStarsEarned(stars);
    await widget.onSaveProgress(
      gameName: 'Drag and Sort',
      skillType: 'Categorization Skills',
      scorePercent: _scorePercentFromAttempts(
        correct: totalSorted,
        mistakes: wrong,
      ),
      stars: stars,
      correctAnswers: totalSorted,
      totalQuestions: _totalAttempts(
        correct: totalSorted,
        mistakes: wrong,
      ),
      note: _performanceNote(
        activity: 'Drag and Sort',
        mistakes: wrong,
        successNote: 'Child sorted daily objects into correct groups without mistakes.',
      ),
    );
    await widget.speak('Sorting game complete. You earned $stars stars.');

    if (!mounted) return;
    showDialog(
      context: context,
      builder: (_) => _ResultDialog(
        title: 'Sorting Complete',
        scoreText: 'Sorted items: $totalSorted / ${rounds.length * 6}',
        stars: stars,
        onRestart: restart,
      ),
    );
  }

  void restart() {
    setState(() {
      roundIndex = 0;
      sorted = 0;
      totalSorted = 0;
      wrong = 0;
      setupRound();
    });
    Future.delayed(const Duration(milliseconds: 500), speakRound);
  }

  @override
  Widget build(BuildContext context) {
    final remaining = currentItems.where((e) => !e.done).toList();

    return ListView(
      key: const ValueKey('sort_game'),
      padding: const EdgeInsets.all(16),
      children: [
        _GameTitleCard(
          title: 'Drag and Sort',
          subtitle: 'Sort different items across 3 rounds.',
          icon: Icons.front_hand_rounded,
          onRepeatVoice: speakRound,
        ),
        const SizedBox(height: 14),
        _ProgressBar(
          value: (roundIndex + (sorted / currentItems.length)) / rounds.length,
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(16),
          decoration: _gameBoardDecoration(context),
          child: Column(
            children: [
              Text(
                currentRound.title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 26,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Round ${roundIndex + 1} / ${rounds.length}',
                style: const TextStyle(
                  color: Colors.white60,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 18),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                alignment: WrapAlignment.center,
                children: remaining.map((item) {
                  return Draggable<_SortItem>(
                    data: item,
                    feedback: Material(
                      color: Colors.transparent,
                      child: _DraggableItem(item: item, large: true),
                    ),
                    childWhenDragging: Opacity(
                      opacity: 0.25,
                      child: _DraggableItem(item: item),
                    ),
                    child: _DraggableItem(item: item),
                  );
                }).toList(),
              ),
              const SizedBox(height: 24),
              Row(
                children: [
                  Expanded(
                    child: _DropBox(
                      title: currentRound.leftTitle,
                      emoji: currentRound.leftEmoji,
                      type: currentRound.leftType,
                      onAccept: handleDrop,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: _DropBox(
                      title: currentRound.rightTitle,
                      emoji: currentRound.rightEmoji,
                      type: currentRound.rightType,
                      onAccept: handleDrop,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Text(
                'Sorted: $sorted / ${currentItems.length}   Mistakes: $wrong',
                style: const TextStyle(
                  color: Colors.white54,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SortRound {
  final String title;
  final String instruction;
  final String leftType;
  final String leftTitle;
  final String leftEmoji;
  final String rightType;
  final String rightTitle;
  final String rightEmoji;
  final List<_SortItem> items;

  const _SortRound({
    required this.title,
    required this.instruction,
    required this.leftType,
    required this.leftTitle,
    required this.leftEmoji,
    required this.rightType,
    required this.rightTitle,
    required this.rightEmoji,
    required this.items,
  });
}

class _SortItem {
  final String name;
  final String emoji;
  final String type;
  bool done;

  _SortItem(this.name, this.emoji, this.type, {this.done = false});
}

class _DraggableItem extends StatelessWidget {
  final _SortItem item;
  final bool large;

  const _DraggableItem({required this.item, this.large = false});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: large ? 105 : 92,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFF071A2F),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white12),
        boxShadow: large
            ? [BoxShadow(color: Colors.black.withOpacity(0.25), blurRadius: 14)]
            : null,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(item.emoji, style: TextStyle(fontSize: large ? 45 : 36)),
          const SizedBox(height: 6),
          Text(
            item.name,
            textAlign: TextAlign.center,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

class _DropBox extends StatelessWidget {
  final String title;
  final String emoji;
  final String type;
  final Future<void> Function(_SortItem item, String type) onAccept;

  const _DropBox({
    required this.title,
    required this.emoji,
    required this.type,
    required this.onAccept,
  });

  @override
  Widget build(BuildContext context) {
    return DragTarget<_SortItem>(
      onAcceptWithDetails: (details) => onAccept(details.data, type),
      builder: (context, candidate, rejected) {
        final active = candidate.isNotEmpty;
        return AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          height: 150,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: active
                ? Colors.cyanAccent.withOpacity(0.18)
                : const Color(0xFF071A2F),
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: active ? Colors.cyanAccent : Colors.white12,
              width: 2,
            ),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(emoji, style: const TextStyle(fontSize: 48)),
              const SizedBox(height: 8),
              Text(
                title,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/* =========================================================
   GAME 4: FEELING MIMIC
========================================================= */

class EmotionHelperGame extends StatefulWidget {
  final Future<void> Function(String text) speak;
  final Future<void> Function(String feeling, String text) speakWithFeeling;
  final Function(int stars) onStarsEarned;
  final VoidCallback onCelebrate;
  final GameProgressSaver onSaveProgress;

  const EmotionHelperGame({
    super.key,
    required this.speak,
    required this.speakWithFeeling,
    required this.onStarsEarned,
    required this.onCelebrate,
    required this.onSaveProgress,
  });

  @override
  State<EmotionHelperGame> createState() => _EmotionHelperGameState();
}

class _EmotionHelperGameState extends State<EmotionHelperGame> {
  int index = 0;
  int score = 0;
  int wrong = 0;
  bool locked = false;
  String? selectedFeeling;

  final rounds = const [
    {
      'feeling': 'happy',
      'emoji': '😊',
      'mimic': 'Ha ha ha! Yay! I am smiling. I feel so good today!',
      'hint': 'Listen to AutiBuddy’s happy voice.',
    },
    {
      'feeling': 'sad',
      'emoji': '😢',
      'mimic': 'Oh no... my toy is gone. I feel like crying...',
      'hint': 'Listen to AutiBuddy’s sad voice.',
    },
    {
      'feeling': 'angry',
      'emoji': '😡',
      'mimic': 'Hmm! No! I do not like this. I feel upset!',
      'hint': 'Listen to AutiBuddy’s angry voice.',
    },
    {
      'feeling': 'scared',
      'emoji': '😨',
      'mimic': 'Oh! Ah! That loud sound scared me. I want to feel safe.',
      'hint': 'Listen to AutiBuddy’s scared voice.',
    },
  ];

  final options = const [
    {'name': 'happy', 'emoji': '😊'},
    {'name': 'sad', 'emoji': '😢'},
    {'name': 'angry', 'emoji': '😡'},
    {'name': 'scared', 'emoji': '😨'},
  ];

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 650), speakMimic);
  }

  Future<void> speakMimic() async {
    final round = rounds[index];
    await widget.speakWithFeeling(
      round['feeling']!,
      '${round['mimic']} Which face matches my feeling?',
    );
  }

  Future<void> chooseFeeling(String feeling) async {
    if (locked) return;

    final correct = rounds[index]['feeling'];

    setState(() {
      locked = true;
      selectedFeeling = feeling;
    });

    if (feeling == correct) {
      setState(() => score++);
      widget.onCelebrate();
      await widget.speak('Yes! This is $correct. Great job.');
    } else {
      setState(() => wrong++);
      await widget.speak('Good try. This feeling was $correct.');
    }

    await Future.delayed(const Duration(milliseconds: 700));
    goNext();
  }

  void goNext() {
    if (index == rounds.length - 1) {
      finishGame();
      return;
    }

    setState(() {
      index++;
      locked = false;
      selectedFeeling = null;
    });

    Future.delayed(const Duration(milliseconds: 500), speakMimic);
  }

  Future<void> finishGame() async {
    final stars = score == rounds.length
        ? 3
        : score >= 2
        ? 2
        : 1;

    widget.onStarsEarned(stars);
    await widget.onSaveProgress(
      gameName: 'Feelings',
      skillType: 'Emotion Recognition',
      scorePercent: ((score / rounds.length) * 100).clamp(0, 100).toDouble(),
      stars: stars,
      correctAnswers: score,
      totalQuestions: rounds.length,
      note: _performanceNote(
        activity: 'Feelings',
        mistakes: wrong,
        successNote: 'Child practiced matching emotion sounds with emoji feelings without mistakes.',
      ),
    );
    await widget.speak('Feeling mimic game complete. You earned $stars stars.');

    if (!mounted) return;
    showDialog(
      context: context,
      builder: (_) => _ResultDialog(
        title: 'Feelings Complete',
        scoreText: 'Correct feelings: $score / ${rounds.length}',
        stars: stars,
        onRestart: restart,
      ),
    );
  }

  void restart() {
    setState(() {
      index = 0;
      score = 0;
      wrong = 0;
      locked = false;
      selectedFeeling = null;
    });
    Future.delayed(const Duration(milliseconds: 500), speakMimic);
  }

  @override
  Widget build(BuildContext context) {
    final round = rounds[index];
    final correctFeeling = round['feeling'];

    return ListView(
      key: const ValueKey('feeling_mimic_game'),
      padding: const EdgeInsets.all(16),
      children: [
        _GameTitleCard(
          title: 'Feeling Mimic',
          subtitle: 'AutiBuddy acts a feeling. Child chooses the matching face.',
          icon: Icons.volunteer_activism_rounded,
          onRepeatVoice: speakMimic,
        ),
        const SizedBox(height: 14),
        _ProgressBar(value: (index + 1) / rounds.length),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(20),
          decoration: _gameBoardDecoration(context),
          child: Column(
            children: [
              AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                height: 135,
                width: 135,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.cyanAccent.withOpacity(0.14),
                  border: Border.all(color: Colors.cyanAccent, width: 2),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.cyanAccent.withOpacity(0.22),
                      blurRadius: 26,
                      spreadRadius: 5,
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.smart_toy_rounded,
                  color: Colors.cyanAccent,
                  size: 72,
                ),
              ),
              const SizedBox(height: 18),
              const Text(
                'Listen to AutiBuddy',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 26,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 8),
              Text(
                round['hint']!,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white60,
                  fontSize: 15,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const SizedBox(height: 16),
              _PrimaryButton(
                text: 'Play Voice Again',
                icon: Icons.volume_up_rounded,
                onTap: speakMimic,
              ),
              const SizedBox(height: 24),
              const Text(
                'Which face matches?',
                style: TextStyle(
                  color: Colors.cyanAccent,
                  fontSize: 19,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 16),
              GridView.builder(
                itemCount: options.length,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 4,
                  crossAxisSpacing: 12,
                  mainAxisSpacing: 12,
                ),
                itemBuilder: (context, i) {
                  final option = options[i];
                  final name = option['name'];

                  Color bg = const Color(0xFF071A2F);
                  Color border = Colors.white12;

                  if (locked) {
                    if (name == correctFeeling) {
                      bg = Colors.green.withOpacity(0.24);
                      border = Colors.greenAccent;
                    } else if (name == selectedFeeling) {
                      bg = Colors.red.withOpacity(0.24);
                      border = Colors.redAccent;
                    }
                  }

                  return InkWell(
                    borderRadius: BorderRadius.circular(22),
                    onTap: () => chooseFeeling(name!),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 220),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: bg,
                        borderRadius: BorderRadius.circular(22),
                        border: Border.all(color: border, width: 1.5),
                      ),
                      child: Text(option['emoji']!, style: const TextStyle(fontSize: 38)),
                    ),
                  );
                },
              ),
              const SizedBox(height: 14),
              Text(
                'Score: $score / ${rounds.length}   Mistakes: $wrong',
                style: const TextStyle(
                  color: Colors.white54,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/* =========================================================
   GAME 5: MOVING BUBBLE POP FOCUS
========================================================= */

class BubblePopFocusGame extends StatefulWidget {
  final Future<void> Function(String text) speak;
  final Function(int stars) onStarsEarned;
  final VoidCallback onCelebrate;
  final GameProgressSaver onSaveProgress;

  const BubblePopFocusGame({
    super.key,
    required this.speak,
    required this.onStarsEarned,
    required this.onCelebrate,
    required this.onSaveProgress,
  });

  @override
  State<BubblePopFocusGame> createState() => _BubblePopFocusGameState();
}

class _BubblePopFocusGameState extends State<BubblePopFocusGame>
    with SingleTickerProviderStateMixin {
  final Random random = Random();
  late final AnimationController moveController;

  int score = 0;
  int wrong = 0;
  bool completed = false;
  String targetColor = 'blue';
  late List<_BubbleItem> bubbles;

  final List<Map<String, String>> colorOptions = const [
    {'name': 'blue', 'emoji': '🔵'},
    {'name': 'red', 'emoji': '🔴'},
    {'name': 'green', 'emoji': '🟢'},
    {'name': 'yellow', 'emoji': '🟡'},
  ];

  @override
  void initState() {
    super.initState();
    moveController = AnimationController(
      vsync: this,
      duration: const Duration(seconds: 5),
    )..repeat();
    makeBubbles();
    Future.delayed(const Duration(milliseconds: 650), speakInstruction);
  }

  void makeBubbles() {
    targetColor = colorOptions[random.nextInt(colorOptions.length)]['name']!;
    final targetEmoji =
    colorOptions.firstWhere((e) => e['name'] == targetColor)['emoji']!;

    final otherColors = colorOptions.where((e) => e['name'] != targetColor).toList();
    final List<Map<String, String>> bubbleColors = [];

    for (int i = 0; i < 5; i++) {
      bubbleColors.add({'name': targetColor, 'emoji': targetEmoji});
    }

    for (int i = 0; i < 8; i++) {
      final item = otherColors[random.nextInt(otherColors.length)];
      bubbleColors.add({'name': item['name']!, 'emoji': item['emoji']!});
    }

    bubbleColors.shuffle(random);

    bubbles = List.generate(bubbleColors.length, (index) {
      final item = bubbleColors[index];
      return _BubbleItem(
        colorName: item['name']!,
        emoji: item['emoji']!,
        leftFactor: random.nextDouble() * 0.82,
        topFactor: random.nextDouble() * 0.78,
        size: 52 + random.nextDouble() * 24,
        phase: random.nextDouble() * pi * 2,
        speed: 0.7 + random.nextDouble() * 1.1,
        moveX: 12 + random.nextDouble() * 28,
        moveY: 10 + random.nextDouble() * 24,
      );
    });
  }

  Future<void> speakInstruction() async {
    await widget.speak(
      'Pop only the $targetColor bubbles. The bubbles are moving. Look carefully.',
    );
  }

  Future<void> popBubble(_BubbleItem bubble) async {
    if (completed || bubble.popped) return;

    if (bubble.colorName == targetColor) {
      setState(() {
        bubble.popped = true;
        score++;
      });

      widget.onCelebrate();
      await widget.speak('Pop! Good job.');

      if (score >= 5) finishGame();
    } else {
      setState(() {
        wrong++;
        bubble.shakeKey++;
      });
      await widget.speak('Good try. Pop only $targetColor bubbles.');
    }
  }

  Future<void> finishGame() async {
    if (completed) return;
    completed = true;

    final stars = wrong == 0
        ? 3
        : wrong <= 2
        ? 2
        : 1;

    widget.onStarsEarned(stars);
    await widget.onSaveProgress(
      gameName: 'Bubble Pop Focus',
      skillType: 'Attention and Motor Control',
      scorePercent: _scorePercentFromAttempts(
        correct: score,
        mistakes: wrong,
      ),
      stars: stars,
      correctAnswers: score,
      totalQuestions: _totalAttempts(
        correct: score,
        mistakes: wrong,
      ),
      note: _performanceNote(
        activity: 'Bubble Pop Focus',
        mistakes: wrong,
        successNote: 'Child practiced focus by popping only the requested bubble color without mistakes.',
      ),
    );
    await widget.speak('Bubble game complete. You earned $stars stars.');

    if (!mounted) return;
    showDialog(
      context: context,
      builder: (_) => _ResultDialog(
        title: 'Bubbles Complete',
        scoreText: 'Correct bubbles: $score / 5',
        stars: stars,
        onRestart: restart,
      ),
    );
  }

  void restart() {
    setState(() {
      score = 0;
      wrong = 0;
      completed = false;
      makeBubbles();
    });
    Future.delayed(const Duration(milliseconds: 500), speakInstruction);
  }

  @override
  void dispose() {
    moveController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      key: const ValueKey('moving_bubble_game'),
      padding: const EdgeInsets.all(16),
      children: [
        _GameTitleCard(
          title: 'Moving Bubble Pop',
          subtitle: 'Pop only the color the bot says. Helps focus and impulse control.',
          icon: Icons.bubble_chart_rounded,
          onRepeatVoice: speakInstruction,
        ),
        const SizedBox(height: 14),
        _ProgressBar(value: score / 5),
        const SizedBox(height: 16),
        Container(
          height: 520,
          padding: const EdgeInsets.all(16),
          decoration: _gameBoardDecoration(context),
          child: LayoutBuilder(
            builder: (context, constraints) {
              return AnimatedBuilder(
                animation: moveController,
                builder: (context, _) {
                  final t = moveController.value * pi * 2;

                  return Stack(
                    children: [
                      Positioned(
                        top: 0,
                        left: 0,
                        right: 0,
                        child: Column(
                          children: [
                            Text(
                              'Pop $targetColor bubbles',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 25,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const SizedBox(height: 5),
                            Text(
                              'Score: $score / 5   Mistakes: $wrong',
                              style: const TextStyle(
                                color: Colors.white60,
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ),
                      ),
                      ...bubbles.map((bubble) {
                        if (bubble.popped) return const SizedBox.shrink();

                        final baseLeft =
                            bubble.leftFactor * (constraints.maxWidth - 90);
                        final baseTop =
                            85 + bubble.topFactor * (constraints.maxHeight - 175);

                        final movingLeft = baseLeft +
                            sin(t * bubble.speed + bubble.phase) * bubble.moveX;
                        final movingTop = baseTop +
                            cos(t * bubble.speed + bubble.phase) * bubble.moveY;

                        final safeLeft = movingLeft.clamp(
                          0.0,
                          constraints.maxWidth - bubble.size,
                        );

                        final safeTop = movingTop.clamp(
                          72.0,
                          constraints.maxHeight - bubble.size,
                        );

                        return Positioned(
                          left: safeLeft,
                          top: safeTop,
                          child: TweenAnimationBuilder<double>(
                            key: ValueKey(
                              '${bubble.colorName}_${bubble.phase}_${bubble.shakeKey}',
                            ),
                            tween: Tween(
                              begin: 0,
                              end: bubble.shakeKey > 0 ? 1 : 0,
                            ),
                            duration: const Duration(milliseconds: 250),
                            builder: (context, value, child) {
                              final shake = sin(value * pi * 6) * 7;
                              return Transform.translate(
                                offset: Offset(shake, 0),
                                child: child,
                              );
                            },
                            child: GestureDetector(
                              onTap: () => popBubble(bubble),
                              child: Container(
                                height: bubble.size,
                                width: bubble.size,
                                alignment: Alignment.center,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Colors.white.withOpacity(0.08),
                                  border: Border.all(
                                    color: Colors.white.withOpacity(0.20),
                                    width: 2,
                                  ),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.cyanAccent.withOpacity(0.14),
                                      blurRadius: 18,
                                      spreadRadius: 2,
                                    ),
                                  ],
                                ),
                                child: Text(
                                  bubble.emoji,
                                  style: TextStyle(fontSize: bubble.size * 0.55),
                                ),
                              ),
                            ),
                          ),
                        );
                      }),
                    ],
                  );
                },
              );
            },
          ),
        ),
      ],
    );
  }
}

class _BubbleItem {
  String colorName;
  String emoji;
  final double leftFactor;
  final double topFactor;
  final double size;
  final double phase;
  final double speed;
  final double moveX;
  final double moveY;
  bool popped;
  int shakeKey;

  _BubbleItem({
    required this.colorName,
    required this.emoji,
    required this.leftFactor,
    required this.topFactor,
    required this.size,
    required this.phase,
    required this.speed,
    required this.moveX,
    required this.moveY,
    this.popped = false,
    this.shakeKey = 0,
  });
}

/* =========================================================
   GAME 6: CALM BREATHING
========================================================= */

class CalmBreathingGame extends StatefulWidget {
  final Future<void> Function(String text) speak;
  final AnimationController controller;
  final Animation<double> scale;
  final Function(int stars) onStarsEarned;
  final VoidCallback onCelebrate;
  final GameProgressSaver onSaveProgress;

  const CalmBreathingGame({
    super.key,
    required this.speak,
    required this.controller,
    required this.scale,
    required this.onStarsEarned,
    required this.onCelebrate,
    required this.onSaveProgress,
  });

  @override
  State<CalmBreathingGame> createState() => _CalmBreathingGameState();
}

class _CalmBreathingGameState extends State<CalmBreathingGame> {
  int breathCount = 0;
  int mistakes = 0;
  bool completed = false;
  bool isHolding = false;
  bool hasStartedHoldInThisCycle = false;
  bool hasReleasedInThisCycle = false;
  String feedbackText = 'Hold the circle when it says Breathe In';

  @override
  void initState() {
    super.initState();
    widget.controller.addStatusListener(_cycleStatusListener);

    Future.delayed(
      const Duration(milliseconds: 650),
          () => widget.speak(
        'When the circle grows, press and hold. When the circle becomes small, release your finger.',
      ),
    );
  }

  void _cycleStatusListener(AnimationStatus status) {
    if (!mounted || completed) return;

    if (status == AnimationStatus.forward) {
      setState(() {
        hasStartedHoldInThisCycle = false;
        hasReleasedInThisCycle = false;
        feedbackText = 'Breathe In. Hold the circle.';
      });
    }

    if (status == AnimationStatus.reverse) {
      setState(() {
        feedbackText = 'Breathe Out. Release now.';
      });
    }
  }

  bool get isInhalePhase => widget.controller.status == AnimationStatus.forward;
  bool get isExhalePhase => widget.controller.status == AnimationStatus.reverse;

  String get breathingText {
    if (isInhalePhase) return 'Breathe In';
    if (isExhalePhase) return 'Breathe Out';
    return widget.controller.value < 0.5 ? 'Breathe In' : 'Breathe Out';
  }

  Future<void> onHoldStart() async {
    if (completed) return;

    setState(() => isHolding = true);

    if (isInhalePhase && widget.controller.value <= 0.65) {
      setState(() {
        hasStartedHoldInThisCycle = true;
        feedbackText = 'Good. Keep holding and breathe in.';
      });
    } else {
      setState(() {
        mistakes++;
        feedbackText = 'Wait for Breathe In, then hold.';
      });
      await widget.speak('Wait for breathe in, then hold.');
    }
  }

  Future<void> onHoldEnd() async {
    if (completed) return;

    setState(() => isHolding = false);

    if (isExhalePhase &&
        hasStartedHoldInThisCycle &&
        !hasReleasedInThisCycle &&
        widget.controller.value >= 0.25) {
      setState(() {
        breathCount++;
        hasReleasedInThisCycle = true;
        feedbackText = 'Great breathing!';
      });

      widget.onCelebrate();
      await widget.speak('Great breathing.');

      if (breathCount >= 5) {
        finishGame();
      }
    } else {
      setState(() {
        mistakes++;
        feedbackText = 'Release when it says Breathe Out.';
      });
      await widget.speak('Release when it says breathe out.');
    }
  }

  Future<void> finishGame() async {
    if (completed) return;

    completed = true;

    final stars = mistakes == 0
        ? 3
        : mistakes <= 2
        ? 2
        : 1;

    widget.onStarsEarned(stars);
    await widget.onSaveProgress(
      gameName: 'Calm Breathing',
      skillType: 'Self-Regulation',
      scorePercent: _scorePercentFromAttempts(
        correct: breathCount,
        mistakes: mistakes,
      ),
      stars: stars,
      correctAnswers: breathCount,
      totalQuestions: _totalAttempts(
        correct: breathCount,
        mistakes: mistakes,
      ),
      note: _performanceNote(
        activity: 'Calm Breathing',
        mistakes: mistakes,
        successNote: 'Child practiced holding and releasing during guided breathing without mistakes.',
      ),
    );
    await widget.speak('Calm breathing complete. You earned $stars stars.');

    if (!mounted) return;
    showDialog(
      context: context,
      builder: (_) => _ResultDialog(
        title: 'Calm Complete',
        scoreText: 'Correct breaths: $breathCount / 5',
        stars: stars,
        onRestart: restart,
      ),
    );
  }

  void restart() {
    setState(() {
      breathCount = 0;
      mistakes = 0;
      completed = false;
      isHolding = false;
      hasStartedHoldInThisCycle = false;
      hasReleasedInThisCycle = false;
      feedbackText = 'Hold the circle when it says Breathe In';
    });

    widget.speak(
      'When the circle grows, press and hold. When the circle becomes small, release your finger.',
    );
  }

  @override
  void dispose() {
    widget.controller.removeStatusListener(_cycleStatusListener);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      key: const ValueKey('calm_game'),
      animation: widget.controller,
      builder: (context, _) {
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            _GameTitleCard(
              title: 'Hold & Release Breathing',
              subtitle: 'Hold while breathing in. Release while breathing out.',
              icon: Icons.self_improvement_rounded,
              onRepeatVoice: () => widget.speak(
                'When the circle grows, press and hold. When the circle becomes small, release your finger.',
              ),
            ),
            const SizedBox(height: 18),
            Container(
              padding: const EdgeInsets.all(24),
              decoration: _gameBoardDecoration(context),
              child: Column(
                children: [
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 250),
                    child: Text(
                      breathingText,
                      key: ValueKey(breathingText),
                      style: TextStyle(
                        color: isInhalePhase ? Colors.greenAccent : Colors.cyanAccent,
                        fontSize: 32,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    feedbackText,
                    textAlign: TextAlign.center,
                    style: const TextStyle(
                      color: Colors.white70,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 34),
                  GestureDetector(
                    onTapDown: (_) => onHoldStart(),
                    onTapUp: (_) => onHoldEnd(),
                    onTapCancel: onHoldEnd,
                    child: Transform.scale(
                      scale: widget.scale.value,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        height: 180,
                        width: 180,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          gradient: LinearGradient(
                            colors: isHolding
                                ? const [Color(0xFF9CFFCB), Color(0xFF00A6A6)]
                                : const [Color(0xFF00D4FF), Color(0xFF00A6A6)],
                          ),
                          border: Border.all(
                            color: isHolding
                                ? Colors.greenAccent
                                : Colors.white.withOpacity(0.35),
                            width: isHolding ? 5 : 2,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: (isHolding ? Colors.greenAccent : Colors.cyanAccent)
                                  .withOpacity(0.35),
                              blurRadius: isHolding ? 50 : 35,
                              spreadRadius: isHolding ? 12 : 7,
                            ),
                          ],
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(
                              isHolding
                                  ? Icons.touch_app_rounded
                                  : Icons.pan_tool_alt_rounded,
                              color: Colors.white,
                              size: 54,
                            ),
                            const SizedBox(height: 8),
                            Text(
                              isHolding ? 'Holding' : 'Hold Here',
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 17,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 44),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(20),
                    child: LinearProgressIndicator(
                      value: breathCount / 5,
                      minHeight: 12,
                      color: Colors.greenAccent,
                      backgroundColor: Colors.white12,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Text(
                    'Correct breaths: $breathCount / 5',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Mistakes: $mistakes',
                    style: const TextStyle(
                      color: Colors.white54,
                      fontSize: 14,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }
}

/* =========================================================
   GAME 7: AUTO SPEECH PRACTICE
========================================================= */

class AutoSpeechGame extends StatefulWidget {
  final Future<void> Function(String text) speak;
  final Function(int stars) onStarsEarned;
  final VoidCallback onCelebrate;
  final GameProgressSaver onSaveProgress;

  const AutoSpeechGame({
    super.key,
    required this.speak,
    required this.onStarsEarned,
    required this.onCelebrate,
    required this.onSaveProgress,
  });

  @override
  State<AutoSpeechGame> createState() => _AutoSpeechGameState();
}

class _AutoSpeechGameState extends State<AutoSpeechGame> {
  final stt.SpeechToText speech = stt.SpeechToText();
  final words = const ['Mama', 'Water', 'Hello', 'Ball', 'Apple'];

  int index = 0;
  int correct = 0;
  int attempts = 0;
  int totalMistakes = 0;
  bool speechAvailable = false;
  bool isListening = false;
  bool checking = false;
  bool completed = false;
  String recognizedText = 'Get ready...';
  Timer? timeout;

  @override
  void initState() {
    super.initState();
    initSpeech();
  }

  Future<void> initSpeech() async {
    final available = await speech.initialize(
      onStatus: (status) {
        if ((status == 'done' || status == 'notListening') && mounted) {
          setState(() => isListening = false);
        }
      },
      onError: (error) {
        if (!mounted || completed || checking) return;
        setState(() {
          isListening = false;
          recognizedText = 'Could not hear clearly';
        });
        Future.delayed(const Duration(milliseconds: 250), handleNoAnswer);
      },
    );

    if (!mounted) return;
    setState(() => speechAvailable = available);
    Future.delayed(const Duration(milliseconds: 650), speakThenListen);
  }

  Future<void> speakThenListen() async {
    if (completed || checking) return;

    final word = words[index];
    setState(() => recognizedText = 'AutiBuddy will listen automatically...');
    await widget.speak('Can you say $word?');

    if (!mounted || completed) return;

    if (!speechAvailable) {
      setState(() => recognizedText = 'Mic not ready. Parent can mark it.');
      return;
    }

    await Future.delayed(const Duration(milliseconds: 350));
    startListening();
  }

  Future<void> startListening() async {
    if (completed || checking || isListening) return;

    setState(() {
      isListening = true;
      recognizedText = 'Listening now...';
    });

    timeout?.cancel();
    timeout = Timer(const Duration(seconds: 7), () {
      if (!mounted || completed || checking) return;
      if (isListening) {
        speech.stop();
        handleNoAnswer();
      }
    });

    await speech.listen(
      listenFor: const Duration(seconds: 6),
      pauseFor: const Duration(seconds: 2),
      partialResults: true,
      onResult: (result) {
        if (!mounted || completed || checking) return;

        setState(() {
          recognizedText = result.recognizedWords.isEmpty
              ? 'Listening now...'
              : result.recognizedWords;
        });

        final spoken = result.recognizedWords.toLowerCase().trim();
        final target = words[index].toLowerCase().trim();

        if (spoken.contains(target)) {
          timeout?.cancel();
          speech.stop();
          handleCorrect();
        } else if (result.finalResult && spoken.isNotEmpty) {
          timeout?.cancel();
          speech.stop();
          handleWrong();
        }
      },
    );
  }

  Future<void> handleCorrect() async {
    if (checking || completed) return;

    setState(() {
      checking = true;
      isListening = false;
      correct++;
      attempts = 0;
    });

    widget.onCelebrate();
    await widget.speak('Wonderful speaking. That was correct.');
    await Future.delayed(const Duration(milliseconds: 650));
    moveNext();
  }

  Future<void> handleWrong() async {
    if (checking || completed) return;

    timeout?.cancel();
    await speech.stop();

    setState(() {
      checking = true;
      isListening = false;
      attempts++;
      totalMistakes++;
      recognizedText = 'Try the same word again';
    });

    final word = words[index];
    await widget.speak('Good try. Please say again. Say $word.');

    if (!mounted || completed) return;
    setState(() => checking = false);
    await Future.delayed(const Duration(milliseconds: 450));
    if (!mounted || completed) return;
    startListening();
  }

  Future<void> handleNoAnswer() async {
    if (checking || completed) return;

    timeout?.cancel();
    await speech.stop();

    setState(() {
      checking = true;
      isListening = false;
      attempts++;
      totalMistakes++;
      recognizedText = 'No clear answer heard. Please say again.';
    });

    final word = words[index];
    await widget.speak('I could not hear clearly. Please say again. Say $word.');

    if (!mounted || completed) return;
    setState(() => checking = false);
    await Future.delayed(const Duration(milliseconds: 450));
    if (!mounted || completed) return;
    startListening();
  }

  void moveNext() {
    if (index == words.length - 1) {
      finishGame();
      return;
    }

    setState(() {
      index++;
      recognizedText = 'Get ready...';
      isListening = false;
      checking = false;
    });
    Future.delayed(const Duration(milliseconds: 500), speakThenListen);
  }

  Future<void> finishGame() async {
    if (completed) return;
    completed = true;
    timeout?.cancel();
    await speech.stop();

    final stars = totalMistakes == 0
        ? 3
        : totalMistakes <= 3
        ? 2
        : 1;

    widget.onStarsEarned(stars);
    await widget.onSaveProgress(
      gameName: 'Speak',
      skillType: 'Communication Practice',
      scorePercent: _scorePercentFromAttempts(
        correct: correct,
        mistakes: totalMistakes,
      ),
      stars: stars,
      correctAnswers: correct,
      totalQuestions: _totalAttempts(
        correct: correct,
        mistakes: totalMistakes,
      ),
      note: _performanceNote(
        activity: 'Speak',
        mistakes: totalMistakes,
        successNote: 'Child practiced speaking simple functional words without mistakes.',
      ),
    );
    await widget.speak('Speech practice complete. You earned $stars stars.');
    if (!mounted) return;
    showDialog(
      context: context,
      builder: (_) => _ResultDialog(
        title: 'Speech Complete',
        scoreText: 'Correct words: $correct / ${words.length}',
        stars: stars,
        onRestart: restart,
      ),
    );
  }

  void restart() {
    setState(() {
      index = 0;
      correct = 0;
      attempts = 0;
      totalMistakes = 0;
      completed = false;
      isListening = false;
      checking = false;
      recognizedText = 'Get ready...';
    });
    Future.delayed(const Duration(milliseconds: 500), speakThenListen);
  }

  @override
  void dispose() {
    timeout?.cancel();
    speech.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      key: const ValueKey('speech_game'),
      padding: const EdgeInsets.all(16),
      children: [
        _GameTitleCard(
          title: 'Speak With AutiBuddy',
          subtitle: 'Bot speaks. Mic starts listening automatically.',
          icon: Icons.record_voice_over_rounded,
          onRepeatVoice: speakThenListen,
        ),
        const SizedBox(height: 14),
        _ProgressBar(value: (index + 1) / words.length),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(22),
          decoration: _gameBoardDecoration(context),
          child: Column(
            children: [
              Text(
                words[index],
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 42,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 14),
              AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                height: 130,
                width: 130,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: isListening
                      ? Colors.greenAccent.withOpacity(0.18)
                      : Colors.cyanAccent.withOpacity(0.13),
                  border: Border.all(
                    color: isListening ? Colors.greenAccent : Colors.cyanAccent,
                    width: 3,
                  ),
                ),
                child: Icon(
                  isListening ? Icons.mic_rounded : Icons.smart_toy_rounded,
                  color: isListening ? Colors.greenAccent : Colors.cyanAccent,
                  size: 70,
                ),
              ),
              const SizedBox(height: 18),
              Text(
                recognizedText,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white70,
                  fontSize: 17,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 18),
              if (!speechAvailable)
                _PrimaryButton(
                  text: 'Parent Mark Correct',
                  icon: Icons.check_circle_rounded,
                  onTap: handleCorrect,
                ),
              const SizedBox(height: 12),
              Text(
                'Correct: $correct / ${words.length}',
                style: const TextStyle(
                  color: Colors.white54,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/* =========================================================
   GAME 8: SOUND MATCH
========================================================= */

class SoundMatchGame extends StatefulWidget {
  final Future<void> Function(String text) speak;
  final Function(int stars) onStarsEarned;
  final VoidCallback onCelebrate;
  final GameProgressSaver onSaveProgress;

  const SoundMatchGame({
    super.key,
    required this.speak,
    required this.onStarsEarned,
    required this.onCelebrate,
    required this.onSaveProgress,
  });

  @override
  State<SoundMatchGame> createState() => _SoundMatchGameState();
}

class _SoundMatchGameState extends State<SoundMatchGame> {
  int index = 0;
  int score = 0;
  int mistakes = 0;
  bool locked = false;
  String? selected;

  final rounds = const [
    {
      'answer': 'dog',
      'voice': 'Woof woof! Which animal makes this sound?',
      'emoji': '🐶',
    },
    {
      'answer': 'cat',
      'voice': 'Meow meow! Which animal makes this sound?',
      'emoji': '🐱',
    },
    {
      'answer': 'cow',
      'voice': 'Moo moo! Which animal makes this sound?',
      'emoji': '🐮',
    },
    {
      'answer': 'duck',
      'voice': 'Quack quack! Which animal makes this sound?',
      'emoji': '🦆',
    },
    {
      'answer': 'sheep',
      'voice': 'Baa baa! Which animal makes this sound?',
      'emoji': '🐑',
    },
  ];

  final options = const [
    {'name': 'dog', 'emoji': '🐶'},
    {'name': 'cat', 'emoji': '🐱'},
    {'name': 'cow', 'emoji': '🐮'},
    {'name': 'duck', 'emoji': '🦆'},
    {'name': 'sheep', 'emoji': '🐑'},
    {'name': 'lion', 'emoji': '🦁'},
  ];

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 650), speakRound);
  }

  Future<void> speakRound() async {
    await widget.speak(rounds[index]['voice']!);
  }

  Future<void> choose(String name) async {
    if (locked) return;

    final answer = rounds[index]['answer']!;

    setState(() {
      locked = true;
      selected = name;
    });

    if (name == answer) {
      setState(() => score++);
      widget.onCelebrate();
      await widget.speak('Yes. Great listening.');
    } else {
      setState(() => mistakes++);
      await widget.speak('Good try. The answer was $answer.');
    }

    await Future.delayed(const Duration(milliseconds: 750));
    nextRound();
  }

  void nextRound() {
    if (index == rounds.length - 1) {
      finishGame();
      return;
    }

    setState(() {
      index++;
      locked = false;
      selected = null;
    });

    Future.delayed(const Duration(milliseconds: 500), speakRound);
  }

  Future<void> finishGame() async {
    final stars = score == rounds.length
        ? 3
        : score >= 3
        ? 2
        : 1;

    widget.onStarsEarned(stars);
    await widget.onSaveProgress(
      gameName: 'Sounds',
      skillType: 'Listening and Sound Matching',
      scorePercent: ((score / rounds.length) * 100).clamp(0, 100).toDouble(),
      stars: stars,
      correctAnswers: score,
      totalQuestions: rounds.length,
      note: _performanceNote(
        activity: 'Sounds',
        mistakes: mistakes,
        successNote: 'Child practiced listening and matching sounds with animals without mistakes.',
      ),
    );
    await widget.speak('Sound match game complete. You earned $stars stars.');

    if (!mounted) return;
    showDialog(
      context: context,
      builder: (_) => _ResultDialog(
        title: 'Sounds Complete',
        scoreText: 'Correct sounds: $score / ${rounds.length}',
        stars: stars,
        onRestart: restart,
      ),
    );
  }

  void restart() {
    setState(() {
      index = 0;
      score = 0;
      mistakes = 0;
      locked = false;
      selected = null;
    });

    Future.delayed(const Duration(milliseconds: 500), speakRound);
  }

  @override
  Widget build(BuildContext context) {
    final answer = rounds[index]['answer']!;

    return ListView(
      key: const ValueKey('sound_match_game'),
      padding: const EdgeInsets.all(16),
      children: [
        _GameTitleCard(
          title: 'Sound Match',
          subtitle: 'AutiBuddy makes a sound. Child picks the matching animal.',
          icon: Icons.hearing_rounded,
          onRepeatVoice: speakRound,
        ),
        const SizedBox(height: 14),
        _ProgressBar(value: (index + 1) / rounds.length),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: _gameBoardDecoration(context),
          child: Column(
            children: [
              const Text(
                'Listen carefully',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 27,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 10),
              _PrimaryButton(
                text: 'Play Sound Again',
                icon: Icons.volume_up_rounded,
                onTap: speakRound,
              ),
              const SizedBox(height: 22),
              GridView.builder(
                itemCount: options.length,
                shrinkWrap: true,
                physics: const NeverScrollableScrollPhysics(),
                gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                  crossAxisCount: 3,
                  crossAxisSpacing: 13,
                  mainAxisSpacing: 13,
                  childAspectRatio: 1,
                ),
                itemBuilder: (context, i) {
                  final option = options[i];
                  final name = option['name']!;

                  Color bg = const Color(0xFF071A2F);
                  Color border = Colors.white12;

                  if (locked) {
                    if (name == answer) {
                      bg = Colors.green.withOpacity(0.25);
                      border = Colors.greenAccent;
                    } else if (name == selected) {
                      bg = Colors.red.withOpacity(0.25);
                      border = Colors.redAccent;
                    }
                  }

                  return InkWell(
                    borderRadius: BorderRadius.circular(24),
                    onTap: () => choose(name),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 200),
                      alignment: Alignment.center,
                      decoration: BoxDecoration(
                        color: bg,
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(color: border, width: 1.5),
                      ),
                      child: Text(
                        option['emoji']!,
                        style: const TextStyle(fontSize: 45),
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 16),
              Text(
                'Correct: $score / ${rounds.length}   Mistakes: $mistakes',
                style: const TextStyle(
                  color: Colors.white54,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/* =========================================================
   GAME 10: SOCIAL CHOICES
========================================================= */

class SocialChoiceGame extends StatefulWidget {
  final Future<void> Function(String text) speak;
  final Function(int stars) onStarsEarned;
  final VoidCallback onCelebrate;
  final GameProgressSaver onSaveProgress;

  const SocialChoiceGame({
    super.key,
    required this.speak,
    required this.onStarsEarned,
    required this.onCelebrate,
    required this.onSaveProgress,
  });

  @override
  State<SocialChoiceGame> createState() => _SocialChoiceGameState();
}

class _SocialChoiceGameState extends State<SocialChoiceGame> {
  int index = 0;
  int score = 0;
  int mistakes = 0;
  bool locked = false;
  String? selected;

  final rounds = const [
    {
      'situation': 'You want a toy your friend is holding.',
      'voice': 'You want a toy your friend is holding. What should you do?',
      'correct': 'ask',
      'correctText': 'Ask nicely',
      'explain': 'Ask nicely because sharing is kind and it keeps your friend safe.',
      'options': [
        {'key': 'grab', 'text': 'Grab it', 'emoji': '✊'},
        {'key': 'ask', 'text': 'Ask nicely', 'emoji': '🙋'},
        {'key': 'cry', 'text': 'Cry loudly', 'emoji': '😭'},
      ],
    },
    {
      'situation': 'The room is too loud.',
      'voice': 'The room is too loud. What can you do?',
      'correct': 'help',
      'correctText': 'Ask for help',
      'explain': 'Ask for help because a grown-up can take you to a quiet and safe place.',
      'options': [
        {'key': 'help', 'text': 'Ask for help', 'emoji': '🤝'},
        {'key': 'hit', 'text': 'Hit someone', 'emoji': '👊'},
        {'key': 'run', 'text': 'Run outside alone', 'emoji': '🏃'},
      ],
    },
    {
      'situation': 'You feel angry.',
      'voice': 'You feel angry. What is a calm choice?',
      'correct': 'breathe',
      'correctText': 'Take deep breaths',
      'explain': 'Take deep breaths because it helps your body calm down before you act.',
      'options': [
        {'key': 'throw', 'text': 'Throw things', 'emoji': '🧱'},
        {'key': 'breathe', 'text': 'Take deep breaths', 'emoji': '🌬️'},
        {'key': 'push', 'text': 'Push friend', 'emoji': '🙅'},
      ],
    },
    {
      'situation': 'You are thirsty.',
      'voice': 'You are thirsty. What should you do?',
      'correct': 'water',
      'correctText': 'Ask for water',
      'explain': 'Ask for water because words help others understand what you need.',
      'options': [
        {'key': 'water', 'text': 'Ask for water', 'emoji': '🥤'},
        {'key': 'shout', 'text': 'Shout', 'emoji': '📢'},
        {'key': 'hide', 'text': 'Hide', 'emoji': '🫣'},
      ],
    },
  ];

  @override
  void initState() {
    super.initState();
    Future.delayed(const Duration(milliseconds: 650), speakRound);
  }

  Future<void> speakRound() async {
    await widget.speak(rounds[index]['voice'] as String);
  }

  Future<void> choose(String key) async {
    if (locked) return;

    final correct = rounds[index]['correct'] as String;

    setState(() {
      locked = true;
      selected = key;
    });

    if (key == correct) {
      setState(() => score++);
      widget.onCelebrate();
      await widget.speak('Yes. That is a good choice.');
    } else {
      setState(() => mistakes++);
      final correctText = rounds[index]['correctText'] as String;
      final explain = rounds[index]['explain'] as String;
      await widget.speak('Good try. The right answer is $correctText. $explain');
    }

    await Future.delayed(const Duration(milliseconds: 1400));
    nextRound();
  }

  void nextRound() {
    if (index == rounds.length - 1) {
      finishGame();
      return;
    }

    setState(() {
      index++;
      locked = false;
      selected = null;
    });

    Future.delayed(const Duration(milliseconds: 500), speakRound);
  }

  Future<void> finishGame() async {
    final stars = score == rounds.length
        ? 3
        : score >= 2
        ? 2
        : 1;

    widget.onStarsEarned(stars);
    await widget.onSaveProgress(
      gameName: 'Choices',
      skillType: 'Social Decision Making',
      scorePercent: ((score / rounds.length) * 100).clamp(0, 100).toDouble(),
      stars: stars,
      correctAnswers: score,
      totalQuestions: rounds.length,
      note: _performanceNote(
        activity: 'Choices',
        mistakes: mistakes,
        successNote: 'Child practiced safe and kind choices in social situations without mistakes.',
      ),
    );
    await widget.speak('Social choices game complete. You earned $stars stars.');

    if (!mounted) return;
    showDialog(
      context: context,
      builder: (_) => _ResultDialog(
        title: 'Choices Complete',
        scoreText: 'Good choices: $score / ${rounds.length}',
        stars: stars,
        onRestart: restart,
      ),
    );
  }

  void restart() {
    setState(() {
      index = 0;
      score = 0;
      mistakes = 0;
      locked = false;
      selected = null;
    });

    Future.delayed(const Duration(milliseconds: 500), speakRound);
  }

  @override
  Widget build(BuildContext context) {
    final round = rounds[index];
    final correct = round['correct'] as String;
    final options = List<Map<String, String>>.from(round['options'] as List);

    return ListView(
      key: const ValueKey('social_choice_game'),
      padding: const EdgeInsets.all(16),
      children: [
        _GameTitleCard(
          title: 'Good Choices',
          subtitle: 'Child listens to a situation and chooses a safe/kind action.',
          icon: Icons.psychology_alt_rounded,
          onRepeatVoice: speakRound,
        ),
        const SizedBox(height: 14),
        _ProgressBar(value: (index + 1) / rounds.length),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: _gameBoardDecoration(context),
          child: Column(
            children: [
              Text(
                round['situation'] as String,
                textAlign: TextAlign.center,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 23,
                  height: 1.25,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 18),
              _PrimaryButton(
                text: 'Hear Situation Again',
                icon: Icons.volume_up_rounded,
                onTap: speakRound,
              ),
              const SizedBox(height: 22),
              Column(
                children: options.map((option) {
                  final key = option['key']!;

                  Color bg = const Color(0xFF071A2F);
                  Color border = Colors.white12;

                  if (locked) {
                    if (key == correct) {
                      bg = Colors.green.withOpacity(0.25);
                      border = Colors.greenAccent;
                    } else if (key == selected) {
                      bg = Colors.red.withOpacity(0.25);
                      border = Colors.redAccent;
                    }
                  }

                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(22),
                      onTap: () => choose(key),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 220),
                        padding: const EdgeInsets.all(16),
                        decoration: BoxDecoration(
                          color: bg,
                          borderRadius: BorderRadius.circular(22),
                          border: Border.all(color: border, width: 1.5),
                        ),
                        child: Row(
                          children: [
                            Text(option['emoji']!, style: const TextStyle(fontSize: 40)),
                            const SizedBox(width: 16),
                            Expanded(
                              child: Text(
                                option['text']!,
                                style: const TextStyle(
                                  color: Colors.white,
                                  fontSize: 18,
                                  fontWeight: FontWeight.w900,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
              const SizedBox(height: 8),
              Text(
                'Good choices: $score / ${rounds.length}   Mistakes: $mistakes',
                style: const TextStyle(
                  color: Colors.white54,
                  fontSize: 14,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
