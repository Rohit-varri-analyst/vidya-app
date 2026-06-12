import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/constants/constants.dart';

class SundayQuizScreen extends StatefulWidget {
  final VoidCallback onTestCompleted;
  const SundayQuizScreen({super.key, required this.onTestCompleted});

  @override
  State<SundayQuizScreen> createState() => _SundayQuizScreenState();
}

class _SundayQuizScreenState extends State<SundayQuizScreen> {
  static const int totalDurationSeconds = 40 * 60; // 40 minutes
  late int _secondsRemaining;
  Timer? _timer;
  int _currentQuestionIndex = 0;
  final Map<int, int> _userAnswers = {}; // Map of question index -> selected option index
  bool _isSubmitted = false;
  int _score = 0;

  // 40 mock child-friendly educational questions
  final List<QuizQuestion> _questions = _generateQuizQuestions();

  @override
  void initState() {
    super.initState();
    _secondsRemaining = totalDurationSeconds;
    _startTimer();
  }

  void _startTimer() {
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_secondsRemaining <= 1) {
        _timer?.cancel();
        _autoSubmit();
      } else {
        setState(() {
          _secondsRemaining--;
        });
      }
    });
  }

  String _formatTime(int totalSeconds) {
    final int minutes = totalSeconds ~/ 60;
    final int seconds = totalSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  void _autoSubmit() {
    _submitQuiz(isAuto: true);
  }

  Future<void> _submitQuiz({bool isAuto = false}) async {
    _timer?.cancel();
    int correctAnswers = 0;
    for (int i = 0; i < _questions.length; i++) {
      if (_userAnswers[i] == _questions[i].correctOptionIndex) {
        correctAnswers++;
      }
    }

    // Mark today's test as completed in local storage
    final prefs = await SharedPreferences.getInstance();
    final todayStr = _getTodayKey();
    await prefs.setBool('sunday_test_completed_$todayStr', true);

    setState(() {
      _score = correctAnswers;
      _isSubmitted = true;
    });

    if (isAuto && mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Time is up! Your quiz has been automatically submitted.'),
          backgroundColor: VidyaColors.error,
          duration: Duration(seconds: 5),
        ),
      );
    }
  }

  String _getTodayKey() {
    final now = DateTime.now();
    return '${now.year}-${now.month}-${now.day}';
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final double timeProgress = _secondsRemaining / totalDurationSeconds;

    return WillPopScope(
      onWillPop: () async => false, // Prevent physical back navigation to bypass lockdown
      child: Scaffold(
        backgroundColor: VidyaColors.chalkboardBacking, // Organic Green blackboard base
        body: SafeArea(
          child: Column(
            children: [
              // Lockdown Notice / Warning header
              Container(
                color: VidyaColors.error.withOpacity(0.15),
                padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 16.0),
                width: double.infinity,
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.lock_clock, color: VidyaColors.error, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _isSubmitted 
                            ? 'Sunday Evaluation Completed!' 
                            : 'SUNDAY EVALUATION LOCKDOWN ACTIVE (No menu access)',
                        style: const TextStyle(
                          color: VidyaColors.error, 
                          fontWeight: FontWeight.bold, 
                          fontSize: 11,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ],
                ),
              ),

              // Timer / Progress card
              if (!_isSubmitted) _buildTimerHeader(timeProgress),

              Expanded(
                child: _isSubmitted ? _buildResultsView() : _buildQuizView(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildTimerHeader(double progress) {
    final bool isLowTime = _secondsRemaining < 5 * 60; // 5 minutes
    final Color progressColor = isLowTime ? VidyaColors.error : VidyaColors.accent;

    return Container(
      padding: const EdgeInsets.all(16.0),
      decoration: BoxDecoration(
        color: Colors.black26,
        border: Border(bottom: BorderSide(color: Colors.white.withOpacity(0.08))),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'Evaluation Progress: ${_userAnswers.length} / ${_questions.length} Answered',
                      style: const TextStyle(color: VidyaColors.textMuted, fontSize: 12, fontWeight: FontWeight.bold),
                    ),
                    Text(
                      'Timer: ${_formatTime(_secondsRemaining)}',
                      style: TextStyle(
                        color: progressColor,
                        fontWeight: FontWeight.w900,
                        fontSize: 15,
                        letterSpacing: 0.5,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(4),
                  child: LinearProgressIndicator(
                    value: progress,
                    minHeight: 6,
                    backgroundColor: Colors.white12,
                    valueColor: AlwaysStoppedAnimation<Color>(progressColor),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQuizView() {
    final question = _questions[_currentQuestionIndex];

    return Padding(
      padding: const EdgeInsets.all(20.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Question category tag & number
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: _getCategoryColor(question.category).withOpacity(0.15),
                  border: Border.all(color: _getCategoryColor(question.category).withOpacity(0.4)),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  question.category.toUpperCase(),
                  style: TextStyle(
                    fontSize: 10,
                    fontWeight: FontWeight.bold,
                    color: _getCategoryColor(question.category),
                  ),
                ),
              ),
              Text(
                'Question ${_currentQuestionIndex + 1} of ${_questions.length}',
                style: const TextStyle(color: VidyaColors.textMuted, fontSize: 13, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Question Card with Chalkboard Matte Styling
          Expanded(
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.03),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: Colors.white.withOpacity(0.06)),
                    ),
                    child: Text(
                      question.text,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 18,
                        fontWeight: FontWeight.w600,
                        height: 1.4,
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),

                  // Option rows
                  ...List.generate(question.options.length, (index) {
                    final optionText = question.options[index];
                    final bool isSelected = _userAnswers[_currentQuestionIndex] == index;

                    return Padding(
                      padding: const EdgeInsets.only(bottom: 12.0),
                      child: InkWell(
                        onTap: () {
                          setState(() {
                            _userAnswers[_currentQuestionIndex] = index;
                          });
                        },
                        borderRadius: BorderRadius.circular(12),
                        child: Container(
                          padding: const EdgeInsets.all(16),
                          decoration: BoxDecoration(
                            color: isSelected 
                                ? _getCategoryColor(question.category).withOpacity(0.12)
                                : Colors.white.withOpacity(0.01),
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isSelected 
                                  ? _getCategoryColor(question.category) 
                                  : Colors.white.withOpacity(0.08),
                              width: isSelected ? 2.0 : 1.0,
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                width: 28,
                                height: 28,
                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: isSelected 
                                      ? _getCategoryColor(question.category) 
                                      : Colors.transparent,
                                  border: Border.all(
                                    color: isSelected 
                                        ? _getCategoryColor(question.category) 
                                        : Colors.white54,
                                    width: 1.5,
                                  ),
                                ),
                                child: Center(
                                  child: Text(
                                    String.fromCharCode(65 + index), // A, B, C, D
                                    style: TextStyle(
                                      color: isSelected ? Colors.black : Colors.white70,
                                      fontWeight: FontWeight.bold,
                                      fontSize: 12,
                                    ),
                                  ),
                                ),
                              ),
                              const SizedBox(width: 16),
                              Expanded(
                                child: Text(
                                  optionText,
                                  style: TextStyle(
                                    color: isSelected ? Colors.white : Colors.white70,
                                    fontSize: 15,
                                    fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ),
          ),

          // Bottom navigation row
          Container(
            padding: const EdgeInsets.only(top: 16.0),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                // Previous button
                ElevatedButton(
                  onPressed: _currentQuestionIndex > 0 
                      ? () {
                          setState(() {
                            _currentQuestionIndex--;
                          });
                        }
                      : null,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white10,
                    foregroundColor: Colors.white70,
                    disabledBackgroundColor: Colors.transparent,
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  ),
                  child: const Row(
                    children: [
                      Icon(Icons.arrow_back, size: 16),
                      SizedBox(width: 8),
                      Text('Prev', style: TextStyle(fontWeight: FontWeight.bold)),
                    ],
                  ),
                ),

                // Question index bubbles/selector trigger
                TextButton(
                  onPressed: () => _showQuestionGrid(context),
                  child: Text(
                    'All Questions',
                    style: TextStyle(color: _getCategoryColor(question.category), fontWeight: FontWeight.bold),
                  ),
                ),

                // Next or Submit button
                if (_currentQuestionIndex == _questions.length - 1)
                  ElevatedButton(
                    onPressed: () => _confirmSubmit(),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: VidyaColors.success,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                    ),
                    child: const Text('Submit Test', style: TextStyle(fontWeight: FontWeight.bold)),
                  )
                else
                  ElevatedButton(
                    onPressed: () {
                      setState(() {
                        _currentQuestionIndex++;
                      });
                    },
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.white10,
                      foregroundColor: Colors.white70,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    ),
                    child: const Row(
                      children: [
                        Text('Next', style: TextStyle(fontWeight: FontWeight.bold)),
                        SizedBox(width: 8),
                        Icon(Icons.arrow_forward, size: 16),
                      ],
                    ),
                  ),
              ],
            ),
          )
        ],
      ),
    );
  }

  Widget _buildResultsView() {
    final double percentage = (_score / _questions.length) * 100;
    final bool isPassed = percentage >= 40.0; // 40% passing standard

    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(28.0),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(24),
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.03),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: Colors.white.withOpacity(0.08)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: (isPassed ? VidyaColors.success : VidyaColors.error).withOpacity(0.15),
                ),
                child: Icon(
                  isPassed ? Icons.emoji_events : Icons.refresh,
                  color: isPassed ? VidyaColors.success : VidyaColors.error,
                  size: 64,
                ),
              ),
              const SizedBox(height: 24),
              const Text(
                'Sunday Test Results',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Colors.white),
              ),
              const SizedBox(height: 12),
              Text(
                isPassed ? 'Awesome! You unlocked the menu!' : 'Test Completed! Good attempt!',
                style: TextStyle(
                  fontSize: 16, 
                  color: isPassed ? VidyaColors.success : VidyaColors.textMuted,
                  fontWeight: FontWeight.w500,
                ),
                textAlign: TextAlign.center,
              ),
              const Divider(color: Colors.white12, height: 32),

              Row(
                mainAxisAlignment: MainAxisAlignment.spaceAround,
                children: [
                  _buildStatColumn('Score', '$_score / ${_questions.length}'),
                  _buildStatColumn('Percentage', '${percentage.toStringAsFixed(1)}%'),
                ],
              ),
              const SizedBox(height: 32),

              ElevatedButton(
                onPressed: () {
                  widget.onTestCompleted();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: VidyaColors.primary,
                  foregroundColor: Colors.white,
                  minimumSize: const Size(double.infinity, 50),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text('Unblock Main Dashboard', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              )
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatColumn(String label, String value) {
    return Column(
      children: [
        Text(label, style: const TextStyle(color: VidyaColors.textMuted, fontSize: 13)),
        const SizedBox(height: 8),
        Text(value, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w900)),
      ],
    );
  }

  Color _getCategoryColor(String category) {
    switch (category.toLowerCase()) {
      case 'mathematics':
      case 'maths':
        return VidyaColors.chalkMath;
      case 'science':
        return VidyaColors.chalkScience;
      default:
        return VidyaColors.chalkEnglish;
    }
  }

  void _showQuestionGrid(BuildContext context) {
    showModalBottomSheet(
      context: context,
      backgroundColor: VidyaColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setModalState) {
            return Container(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Jump to Question',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Colors.white),
                  ),
                  const SizedBox(height: 16),
                  Flexible(
                    child: GridView.builder(
                      shrinkWrap: true,
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 6,
                        crossAxisSpacing: 8,
                        mainAxisSpacing: 8,
                      ),
                      itemCount: _questions.length,
                      itemBuilder: (context, index) {
                        final bool isAnswered = _userAnswers.containsKey(index);
                        final bool isCurrent = _currentQuestionIndex == index;
                        final q = _questions[index];

                        return InkWell(
                          onTap: () {
                            setState(() {
                              _currentQuestionIndex = index;
                            });
                            Navigator.pop(context);
                          },
                          child: Container(
                            decoration: BoxDecoration(
                              color: isCurrent 
                                  ? _getCategoryColor(q.category)
                                  : (isAnswered ? _getCategoryColor(q.category).withOpacity(0.25) : Colors.white10),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: isCurrent ? Colors.white : Colors.transparent,
                                width: 1.5,
                              ),
                            ),
                            child: Center(
                              child: Text(
                                '${index + 1}',
                                style: TextStyle(
                                  color: isCurrent ? Colors.black : Colors.white,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ),
                ],
              ),
            );
          }
        );
      },
    );
  }

  void _confirmSubmit() {
    final unanswered = _questions.length - _userAnswers.length;
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          backgroundColor: VidyaColors.surface,
          title: const Text('Submit Evaluation', style: TextStyle(color: Colors.white)),
          content: Text(
            unanswered > 0
                ? 'You have $unanswered unanswered questions. Are you sure you want to submit?'
                : 'Are you ready to submit your Sunday Evaluation?',
            style: const TextStyle(color: VidyaColors.textMuted),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel', style: TextStyle(color: VidyaColors.textMuted)),
            ),
            ElevatedButton(
              onPressed: () {
                Navigator.pop(context);
                _submitQuiz();
              },
              style: ElevatedButton.styleFrom(backgroundColor: VidyaColors.success),
              child: const Text('Submit', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            ),
          ],
        );
      },
    );
  }

  // Generates 40 realistic mock questions covering Mathematics, Science, and English
  static List<QuizQuestion> _generateQuizQuestions() {
    final List<QuizQuestion> qList = [];
    
    // 15 Math Questions
    for (int i = 1; i <= 15; i++) {
      final operand1 = 5 + i * 2;
      final operand2 = 3 + i;
      final ans = operand1 + operand2;
      qList.add(
        QuizQuestion(
          category: 'Mathematics',
          text: 'Math Q$i: In a right triangle, if the legs measure ${operand1}cm and ${operand2}cm, what is the sum of these legs? Or compute basic sum: $operand1 + $operand2 = ?',
          options: [
            '${ans - 2}',
            '$ans',
            '${ans + 3}',
            '${ans * 2}',
          ],
          correctOptionIndex: 1,
        ),
      );
    }

    // 15 Science Questions
    final List<String> scTopics = [
      'What gas do plants absorb from the atmosphere?',
      'Which celestial body is at the center of our Solar System?',
      'What is the boiling point of pure water at sea level?',
      'Which organ is responsible for pumping blood in human body?',
      'How long does it take for Earth to revolve around the Sun?',
      'Which force keeps us anchored to the Earth\'s surface?',
      'What is the chemical symbol for water?',
      'What process do plants use to convert sunlight into food?',
      'Which component of air is most abundant?',
      'What is the state of matter of a rock?',
      'What type of energy is generated by wind turbines?',
      'Which planet is closest to the Sun?',
      'What is the primary source of natural light on Earth?',
      'Which metal is liquid at room temperature?',
      'Which part of the plant absorbs water from soil?'
    ];
    final List<List<String>> scOptions = [
      ['Oxygen', 'Carbon Dioxide', 'Nitrogen', 'Helium'],
      ['Moon', 'Jupiter', 'Sun', 'Mars'],
      ['50°C', '100°C', '150°C', '200°C'],
      ['Lungs', 'Liver', 'Heart', 'Brain'],
      ['24 hours', '30 days', '365 days', '12 months'],
      ['Magnetism', 'Friction', 'Gravity', 'Electricity'],
      ['CO2', 'O2', 'H2O', 'NaCl'],
      ['Respiration', 'Photosynthesis', 'Transpiration', 'Osmosis'],
      ['Oxygen', 'Carbon Dioxide', 'Hydrogen', 'Nitrogen'],
      ['Solid', 'Liquid', 'Gas', 'Plasma'],
      ['Solar', 'Wind / Kinetic', 'Geothermal', 'Nuclear'],
      ['Venus', 'Mercury', 'Earth', 'Mars'],
      ['The Moon', 'The Stars', 'Lightning', 'The Sun'],
      ['Gold', 'Iron', 'Mercury', 'Copper'],
      ['Leaves', 'Stem', 'Roots', 'Flowers']
    ];
    final List<int> scCorrect = [1, 2, 1, 2, 2, 2, 2, 1, 3, 0, 1, 1, 3, 2, 2];

    for (int i = 0; i < 15; i++) {
      qList.add(
        QuizQuestion(
          category: 'Science',
          text: 'Science Q${i + 1}: ${scTopics[i]}',
          options: scOptions[i],
          correctOptionIndex: scCorrect[i],
        ),
      );
    }

    // 10 English Questions
    final List<String> engTopics = [
      'Choose the synonym for "Vibrant":',
      'What is the plural form of "Child"?',
      'Select the verb in the sentence: "The smart child reads books."',
      'Complete: "She ___ to school every day."',
      'Which word is an adjective?',
      'Identify the opposite of "Huge":',
      'What is the past tense of "Go"?',
      'Choose the correct spelling:',
      'What is the conjunction in: "I like math and science."',
      'Which word is a pronoun?'
    ];
    final List<List<String>> engOptions = [
      ['Dull', 'Bright & Lively', 'Dark', 'Heavy'],
      ['Childs', 'Childrens', 'Children', 'Childes'],
      ['Smart', 'Reads', 'Books', 'The'],
      ['go', 'goes', 'going', 'gone'],
      ['Quickly', 'Run', 'Beautiful', 'Desk'],
      ['Gigantic', 'Tiny', 'Large', 'Heavy'],
      ['Went', 'Gone', 'Going', 'Goes'],
      ['Sience', 'Scence', 'Science', 'Sciense'],
      ['like', 'and', 'math', 'science'],
      ['Book', 'Write', 'He', 'Teacher']
    ];
    final List<int> engCorrect = [1, 2, 1, 1, 2, 1, 0, 2, 1, 2];

    for (int i = 0; i < 10; i++) {
      qList.add(
        QuizQuestion(
          category: 'English',
          text: 'English Q${i + 1}: ${engTopics[i]}',
          options: engOptions[i],
          correctOptionIndex: engCorrect[i],
        ),
      );
    }

    return qList;
  }
}

class QuizQuestion {
  final String category;
  final String text;
  final List<String> options;
  final int correctOptionIndex;

  QuizQuestion({
    required this.category,
    required this.text,
    required this.options,
    required this.correctOptionIndex,
  });
}
