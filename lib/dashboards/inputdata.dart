import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:autitrustapp/core/bloc/assessment_cubit.dart';
import 'package:autitrustapp/core/themes/app_colors.dart';
import 'package:go_router/go_router.dart';
import 'package:autitrustapp/core/bloc/AssessmentState.dart';

class InputDataScreen extends StatefulWidget {
  const InputDataScreen({super.key});

  @override
  State<InputDataScreen> createState() => _InputDataScreenState();
}

class _InputDataScreenState extends State<InputDataScreen> {
  final List<int> _aScores = List.filled(10, 0);
  final List<String?> _answers = List.filled(10, null);
  final TextEditingController _notesController = TextEditingController();

  int _currentIndex = 0;
  bool _showNlpStep = false;

  bool _submittedWithNotes = false;

  final List<String> _questions = [
    "When you call your child’s name, do they usually look at you or respond?",
    "During play or while talking, does your child make eye contact with you?",
    "Does your child point at things they want, like milk, food, or a toy?",
    "Does your child point at something just to show it to you, not because they want it?",
    "Does your child do pretend play, such as feeding a doll or talking on a toy phone?",
    "Does your child look where you are looking or follow your gaze?",
    "If you seem upset or hurt, does your child try to comfort you?",
    "Does your child use single words in a meaningful way, such as saying 'mama', 'water', or 'ball' correctly?",
    "Does your child use simple gestures, such as waving goodbye or nodding for yes and no?",
    "Does your child sometimes stare into space or look at nothing for no clear reason?"
  ];

  final List<String> _options = const [
    "Always",
    "Usually",
    "Sometimes",
    "Rarely",
    "Never",
  ];

  bool get _isLast => _currentIndex == _questions.length - 1;

  bool get _canGoBack {
    if (_showNlpStep) return true;
    return _currentIndex > 0;
  }

  @override
  void initState() {
    super.initState();

    _notesController.addListener(() {
      if (mounted) {
        setState(() {});
      }
    });
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  int _scoreA1toA9(String answer) {
    final a = answer.trim().toLowerCase();

    if (a == "sometimes" || a == "rarely" || a == "never") {
      return 1;
    }

    return 0;
  }

  int _scoreA10(String answer) {
    final a = answer.trim().toLowerCase();

    if (a == "always" || a == "usually" || a == "sometimes") {
      return 1;
    }

    return 0;
  }

  void _applyScoreForIndex(int index, String answer) {
    final score = (index <= 8) ? _scoreA1toA9(answer) : _scoreA10(answer);
    _aScores[index] = score;
  }

  void _selectAnswer(String val) {
    setState(() {
      _answers[_currentIndex] = val;
      _applyScoreForIndex(_currentIndex, val);
    });

    Future.delayed(const Duration(milliseconds: 220), () {
      if (!mounted) return;

      if (_isLast) {
        setState(() {
          _showNlpStep = true;
        });
      } else {
        setState(() {
          _currentIndex++;
        });
      }
    });
  }

  void _back() {
    if (_showNlpStep) {
      setState(() {
        _showNlpStep = false;
      });
      return;
    }

    if (_currentIndex == 0) {
      context.pop();
      return;
    }

    setState(() {
      _currentIndex--;
    });
  }

  Future<bool> _runAssessment({required bool withNotes}) async {
    final notes = withNotes ? _notesController.text.trim() : "";

    await context.read<AssessmentCubit>().runAssessment(
      _aScores,
      notes,
    );

    final st = context.read<AssessmentCubit>().state;

    if (!mounted) return false;

    if (st.error != null) {
      _showErrorSnackBar(st.error!);
      return false;
    }

    if (st.result != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text("Risk level updated"),
          backgroundColor: AppColors.medicalTeal,
          behavior: SnackBarBehavior.floating,
        ),
      );
      return true;
    }

    return false;
  }

  void _showErrorSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.redAccent,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<bool> _onWillPop() async {
    if (_showNlpStep) {
      setState(() {
        _showNlpStep = false;
      });
      return false;
    }

    if (_currentIndex > 0) {
      setState(() {
        _currentIndex--;
      });
      return false;
    }

    return true;
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final navyText = isDark ? Colors.white : AppColors.navyPrimary;

    return WillPopScope(
      onWillPop: _onWillPop,
      child: Scaffold(
        backgroundColor:
        isDark ? Theme.of(context).scaffoldBackgroundColor : const Color(0xFFF5F8FC),
        appBar: AppBar(
          elevation: 0,
          backgroundColor:
          isDark ? Theme.of(context).appBarTheme.backgroundColor : const Color(0xFFF5F8FC),
          centerTitle: true,
          leading: IconButton(
            icon: Icon(
              Icons.arrow_back_ios_new_rounded,
              color: navyText,
              size: 20,
            ),
            onPressed: _back,
          ),
          title: Text(
            _showNlpStep ? "Observation Notes" : "Assessment",
            style: TextStyle(
              color: navyText,
              fontWeight: FontWeight.w900,
              fontSize: 20,
            ),
          ),
        ),
        body: AnimatedSwitcher(
          duration: const Duration(milliseconds: 320),
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          child: _showNlpStep
              ? _buildNlpStep(context, isDark, navyText)
              : _buildQuestionStep(context, isDark, navyText),
        ),
      ),
    );
  }

  Widget _buildQuestionStep(BuildContext context, bool isDark, Color navyText) {
    final currentQuestion = _questions[_currentIndex];
    final currentAnswer = _answers[_currentIndex];
    final progress = (_currentIndex + 1) / _questions.length;

    return SafeArea(
      key: ValueKey("question_$_currentIndex"),
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 26),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildProgressHeader(
              isDark: isDark,
              navyText: navyText,
              progress: progress,
            ),
            const SizedBox(height: 22),
            _buildQuestionCard(
              isDark: isDark,
              navyText: navyText,
              currentQuestion: currentQuestion,
              currentAnswer: currentAnswer,
            ),
            const SizedBox(height: 22),
            _buildBottomBackButton(),
          ],
        ),
      ),
    );
  }

  Widget _buildProgressHeader({
    required bool isDark,
    required Color navyText,
    required double progress,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: isDark
            ? null
            : const LinearGradient(
          colors: [
            Color(0xFF007CC2),
            Color(0xFF00AFC1),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        color: isDark ? AppColors.darkSurface : null,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(
          color: isDark ? AppColors.darkBorder : Colors.transparent,
        ),
        boxShadow: isDark
            ? []
            : [
          BoxShadow(
            color: const Color(0xFF007CC2).withOpacity(0.18),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                height: 48,
                width: 48,
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(isDark ? 0.08 : 0.18),
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(
                    color: Colors.white.withOpacity(isDark ? 0.10 : 0.20),
                  ),
                ),
                child: const Icon(
                  Icons.psychology_alt_rounded,
                  color: Colors.white,
                  size: 25,
                ),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Autism Screening",
                      style: TextStyle(
                        color: isDark ? Colors.white : Colors.white,
                        fontWeight: FontWeight.w900,
                        fontSize: 18,
                        height: 1.1,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      "Answer carefully based on your child’s behavior",
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.78),
                        fontWeight: FontWeight.w500,
                        fontSize: 12.5,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Row(
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(999),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 10,
                    backgroundColor: Colors.white.withOpacity(0.22),
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      Colors.white,
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.18),
                  borderRadius: BorderRadius.circular(999),
                ),
                child: Text(
                  "${_currentIndex + 1}/${_questions.length}",
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 12.5,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildQuestionCard({
    required bool isDark,
    required Color navyText,
    required String currentQuestion,
    required String? currentAnswer,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : Colors.white,
        borderRadius: BorderRadius.circular(26),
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
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 11,
                  vertical: 7,
                ),
                decoration: BoxDecoration(
                  color: AppColors.medicalTeal.withOpacity(isDark ? 0.16 : 0.09),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: AppColors.medicalTeal.withOpacity(0.18),
                  ),
                ),
                child: Text(
                  "Question A${_currentIndex + 1}",
                  style: const TextStyle(
                    color: AppColors.medicalTeal,
                    fontWeight: FontWeight.w900,
                    fontSize: 12,
                  ),
                ),
              ),
              const Spacer(),
              Icon(
                currentAnswer == null
                    ? Icons.radio_button_unchecked_rounded
                    : Icons.check_circle_rounded,
                color: currentAnswer == null
                    ? (isDark ? Colors.white30 : Colors.black26)
                    : AppColors.medicalTeal,
              ),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            currentQuestion,
            style: TextStyle(
              color: navyText,
              fontSize: 20,
              fontWeight: FontWeight.w900,
              height: 1.35,
              letterSpacing: -0.2,
            ),
          ),
          const SizedBox(height: 22),
          _AnswerButtons(
            options: _options,
            selected: currentAnswer,
            onSelect: _selectAnswer,
          ),
          const SizedBox(height: 6),
          Container(
            padding: const EdgeInsets.all(13),
            decoration: BoxDecoration(
              color: AppColors.medicalTeal.withOpacity(isDark ? 0.13 : 0.07),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: AppColors.medicalTeal.withOpacity(0.12),
              ),
            ),
            child: Row(
              children: [
                const Icon(
                  Icons.info_outline_rounded,
                  size: 18,
                  color: AppColors.medicalTeal,
                ),
                const SizedBox(width: 9),
                Expanded(
                  child: Text(
                    "Select one option. The next question will open automatically.",
                    style: TextStyle(
                      color: isDark ? Colors.white70 : Colors.blueGrey,
                      fontWeight: FontWeight.w600,
                      fontSize: 12.5,
                      height: 1.35,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBottomBackButton() {
    return SizedBox(
      width: double.infinity,
      height: 54,
      child: OutlinedButton.icon(
        onPressed: _canGoBack ? _back : null,
        icon: const Icon(Icons.arrow_back_rounded),
        label: Text(
          _currentIndex == 0 ? "Back to Dashboard" : "Previous Question",
        ),
        style: OutlinedButton.styleFrom(
          side: BorderSide(
            color: _canGoBack
                ? AppColors.medicalTeal
                : AppColors.medicalTeal.withOpacity(0.35),
            width: 1.3,
          ),
          foregroundColor: _canGoBack
              ? AppColors.medicalTeal
              : AppColors.medicalTeal.withOpacity(0.45),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(17),
          ),
        ),
      ),
    );
  }

  Widget _buildNlpStep(BuildContext context, bool isDark, Color navyText) {
    final hasNotes = _notesController.text.trim().isNotEmpty;

    return SafeArea(
      key: const ValueKey("nlp_step"),
      child: SingleChildScrollView(
        physics: const BouncingScrollPhysics(),
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 26),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildNlpHeader(isDark: isDark),
            const SizedBox(height: 22),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkSurface : Colors.white,
                borderRadius: BorderRadius.circular(26),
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
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        height: 46,
                        width: 46,
                        decoration: BoxDecoration(
                          color: AppColors.medicalTeal.withOpacity(
                            isDark ? 0.16 : 0.10,
                          ),
                          borderRadius: BorderRadius.circular(17),
                        ),
                        child: const Icon(
                          Icons.edit_note_rounded,
                          color: AppColors.medicalTeal,
                          size: 25,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          "Optional Observation",
                          style: TextStyle(
                            color: navyText,
                            fontWeight: FontWeight.w900,
                            fontSize: 17,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Text(
                    "You completed all 10 questions. You can add extra notes , or skip this step if you do not want to add details.",
                    style: TextStyle(
                      color: isDark ? Colors.white70 : Colors.blueGrey,
                      fontSize: 13.5,
                      height: 1.45,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(height: 18),
                  TextField(
                    controller: _notesController,
                    maxLines: 6,
                    style: TextStyle(
                      color: isDark ? Colors.white : Colors.black87,
                      fontWeight: FontWeight.w600,
                    ),
                    decoration: InputDecoration(
                      hintText:
                      "Example: Child avoids eye contact, prefers playing alone, does not respond to name...",
                      hintStyle: TextStyle(
                        color: isDark ? Colors.white38 : Colors.grey.shade500,
                        fontSize: 13,
                      ),
                      filled: true,
                      fillColor:
                      isDark ? AppColors.darkSurface2 : const Color(0xFFF7FAFD),
                      contentPadding: const EdgeInsets.all(16),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(18),
                        borderSide: BorderSide(
                          color: isDark
                              ? AppColors.darkBorder
                              : AppColors.lightCardBorder,
                        ),
                      ),
                      enabledBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(18),
                        borderSide: BorderSide(
                          color: isDark
                              ? AppColors.darkBorder
                              : AppColors.lightCardBorder,
                        ),
                      ),
                      focusedBorder: const OutlineInputBorder(
                        borderRadius: BorderRadius.all(Radius.circular(18)),
                        borderSide: BorderSide(
                          color: AppColors.medicalTeal,
                          width: 1.4,
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Icon(
                        hasNotes
                            ? Icons.check_circle_rounded
                            : Icons.info_outline_rounded,
                        color: hasNotes ? AppColors.accentGreen : AppColors.medicalTeal,
                        size: 18,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          hasNotes
                              ? "Notes added."
                              : "No notes added. You can skip this step.",
                          style: TextStyle(
                            color: isDark ? Colors.white60 : Colors.blueGrey,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),
            BlocBuilder<AssessmentCubit, AssessmentState>(
              builder: (context, state) {
                final skipLoading = state.loading && !_submittedWithNotes;
                final submitLoading = state.loading && _submittedWithNotes;

                return Column(
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: ElevatedButton(
                            onPressed: (state.loading || hasNotes)
                                ? null
                                : () async {
                              setState(() {
                                _submittedWithNotes = false;
                              });

                              final success =
                              await _runAssessment(withNotes: false);

                              if (mounted && success) {
                                context.go('/parent-shell');
                              }
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.medicalTeal,
                              disabledBackgroundColor:
                              AppColors.medicalTeal.withOpacity(0.35),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(17),
                              ),
                              padding: const EdgeInsets.symmetric(vertical: 15),
                            ),
                            child: skipLoading
                                ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.4,
                                color: Colors.white,
                              ),
                            )
                                : const Text(
                              "SKIP",
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w900,
                                fontSize: 15,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: OutlinedButton(
                            onPressed: (state.loading || !hasNotes)
                                ? null
                                : () async {
                              setState(() {
                                _submittedWithNotes = true;
                              });

                              final success =
                              await _runAssessment(withNotes: true);

                              if (mounted && success) {
                                context.go('/parent-shell');
                              }
                            },
                            style: OutlinedButton.styleFrom(
                              side: BorderSide(
                                color: (state.loading || !hasNotes)
                                    ? AppColors.medicalTeal.withOpacity(0.35)
                                    : AppColors.medicalTeal,
                                width: 1.5,
                              ),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(17),
                              ),
                              padding: const EdgeInsets.symmetric(vertical: 15),
                            ),
                            child: submitLoading
                                ? const SizedBox(
                              width: 22,
                              height: 22,
                              child: CircularProgressIndicator(
                                strokeWidth: 2.4,
                                color: AppColors.medicalTeal,
                              ),
                            )
                                : Text(
                              "SUBMIT",
                              style: TextStyle(
                                color: (state.loading || !hasNotes)
                                    ? AppColors.medicalTeal.withOpacity(0.45)
                                    : AppColors.medicalTeal,
                                fontWeight: FontWeight.w900,
                                fontSize: 15,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    SizedBox(
                      width: double.infinity,
                      height: 54,
                      child: OutlinedButton.icon(
                        onPressed: state.loading ? null : _back,
                        icon: const Icon(Icons.arrow_back_rounded),
                        label: const Text("Back to Last Question"),
                        style: OutlinedButton.styleFrom(
                          side: const BorderSide(
                            color: AppColors.medicalTeal,
                            width: 1.3,
                          ),
                          foregroundColor: AppColors.medicalTeal,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(17),
                          ),
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildNlpHeader({
    required bool isDark,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        gradient: isDark
            ? null
            : const LinearGradient(
          colors: [
            Color(0xFF007CC2),
            Color(0xFF00AFC1),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        color: isDark ? AppColors.darkSurface : null,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(
          color: isDark ? AppColors.darkBorder : Colors.transparent,
        ),
        boxShadow: isDark
            ? []
            : [
          BoxShadow(
            color: const Color(0xFF007CC2).withOpacity(0.18),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            height: 48,
            width: 48,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.18),
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Icon(
              Icons.psychology_alt_rounded,
              color: Colors.white,
              size: 25,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "Almost Done",
                  style: TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.w900,
                    fontSize: 18,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  "Add optional notes or continue without them",
                  style: TextStyle(
                    color: Colors.white.withOpacity(0.78),
                    fontWeight: FontWeight.w500,
                    fontSize: 12.5,
                    height: 1.3,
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

class _AnswerButtons extends StatelessWidget {
  final List<String> options;
  final String? selected;
  final ValueChanged<String> onSelect;

  const _AnswerButtons({
    required this.options,
    required this.selected,
    required this.onSelect,
  });

  IconData _optionIcon(String option) {
    switch (option.toLowerCase()) {
      case "always":
        return Icons.sentiment_very_satisfied_rounded;
      case "usually":
        return Icons.sentiment_satisfied_alt_rounded;
      case "sometimes":
        return Icons.sentiment_neutral_rounded;
      case "rarely":
        return Icons.sentiment_dissatisfied_rounded;
      case "never":
        return Icons.sentiment_very_dissatisfied_rounded;
      default:
        return Icons.circle_outlined;
    }
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Column(
      children: options.map((opt) {
        final bool isSelected = selected == opt;

        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: InkWell(
            onTap: () => onSelect(opt),
            borderRadius: BorderRadius.circular(18),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 190),
              curve: Curves.easeOutCubic,
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 15),
              decoration: BoxDecoration(
                color: isSelected
                    ? AppColors.medicalTeal.withOpacity(isDark ? 0.18 : 0.11)
                    : (isDark ? AppColors.darkSurface2 : const Color(0xFFF7FAFD)),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: isSelected
                      ? AppColors.medicalTeal
                      : (isDark ? AppColors.darkBorder : AppColors.lightCardBorder),
                  width: isSelected ? 1.5 : 1,
                ),
                boxShadow: isSelected && !isDark
                    ? [
                  BoxShadow(
                    color: AppColors.medicalTeal.withOpacity(0.10),
                    blurRadius: 14,
                    offset: const Offset(0, 6),
                  ),
                ]
                    : [],
              ),
              child: Row(
                children: [
                  Container(
                    height: 38,
                    width: 38,
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppColors.medicalTeal.withOpacity(0.13)
                          : (isDark ? Colors.white.withOpacity(0.05) : Colors.white),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      _optionIcon(opt),
                      color: isSelected
                          ? AppColors.medicalTeal
                          : (isDark ? Colors.white54 : Colors.black45),
                      size: 21,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      opt,
                      style: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 15,
                        color: isSelected
                            ? AppColors.medicalTeal
                            : (isDark ? Colors.white : Colors.black87),
                      ),
                    ),
                  ),
                  AnimatedSwitcher(
                    duration: const Duration(milliseconds: 180),
                    child: isSelected
                        ? const Icon(
                      Icons.check_circle_rounded,
                      key: ValueKey("selected"),
                      color: AppColors.medicalTeal,
                    )
                        : Icon(
                      Icons.circle_outlined,
                      key: const ValueKey("unselected"),
                      color: isDark ? Colors.white24 : Colors.black26,
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}