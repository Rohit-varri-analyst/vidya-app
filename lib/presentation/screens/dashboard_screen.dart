import 'dart:async';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../../core/constants/constants.dart';
import '../../domain/models/token_wallet.dart';
import '../../data/repositories/token_wallet_repository.dart';
import '../../domain/models/lesson.dart';
import '../../data/repositories/lesson_repository.dart';
import 'login_screen.dart';
import 'session_screen.dart';
import 'sunday_quiz_screen.dart';

class DashboardScreen extends StatefulWidget {
  const DashboardScreen({super.key});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> with TickerProviderStateMixin {
  final TokenWalletRepository _walletRepository = TokenWalletRepository();
  final LessonRepository _lessonRepository = LessonRepository();
  
  TokenWallet _wallet = TokenWallet.fresh();
  List<Lesson> _lessons = [];
  bool _isSyncing = false;
  String _syncStatus = 'Offline cache active';
  
  // Weekly Quiz streak tracking params
  int _quizStreakDays = 5;
  String _schoolName = "GOVT PRIMARY SCHOOL";

  // Sunday Test States
  bool _isSundayLockdown = false;
  bool _sundayTestCompleted = false;
  bool _simulateSundayOverride = false; // Dev override toggle for testing

  // Pulsating animation controller for "Real talk" button
  late AnimationController _pulsateController;
  late Animation<double> _pulsateAnimation;

  @override
  void initState() {
    super.initState();
    _loadState();
    _checkSundayLockdown();

    _pulsateController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1200),
    )..repeat(reverse: true);
    
    _pulsateAnimation = Tween<double>(begin: 3.0, end: 12.0).animate(
      CurvedAnimation(parent: _pulsateController, curve: Curves.easeInOut),
    );
  }

  @override
  void dispose() {
    _pulsateController.dispose();
    super.dispose();
  }

  Future<void> _loadState() async {
    final wallet = await _walletRepository.getLocalWallet();
    final lessons = await _lessonRepository.getOfflineLessons();
    
    final prefs = await SharedPreferences.getInstance();
    final todayStr = _getTodayKey();
    final completed = prefs.getBool('sunday_test_completed_$todayStr') ?? false;

    setState(() {
      _wallet = wallet;
      _lessons = lessons;
      _sundayTestCompleted = completed;
    });

    _checkSundayLockdown();
  }

  String _getTodayKey() {
    final now = DateTime.now();
    return '${now.year}-${now.month}-${now.day}';
  }

  void _checkSundayLockdown() {
    final now = DateTime.now();
    final isSunday = now.weekday == DateTime.sunday;
    
    setState(() {
      _isSundayLockdown = (isSunday || _simulateSundayOverride) && !_sundayTestCompleted;
    });
  }

  Future<void> _handleTestCompleted() async {
    final prefs = await SharedPreferences.getInstance();
    final todayStr = _getTodayKey();
    await prefs.setBool('sunday_test_completed_$todayStr', true);
    
    setState(() {
      _sundayTestCompleted = true;
      _isSundayLockdown = false;
    });
    
    _loadState();
  }

  Future<void> _triggerCloudSync() async {
    setState(() {
      _isSyncing = true;
      _syncStatus = 'Syncing token wallet credits...';
    });

    try {
      final updated = await _walletRepository.syncWithFirestore('auth_student_sandbox');
      setState(() {
        _wallet = updated;
        _syncStatus = 'Cloud Sync completed. Quotas secured.';
      });
    } catch (_) {
      setState(() {
        _syncStatus = 'Sync offline fallback - cache secured';
      });
    } finally {
      setState(() {
        _isSyncing = false;
      });
    }
  }

  void _handleLogout() {
    Navigator.pushReplacement(
      context,
      MaterialPageRoute(builder: (context) => const LoginScreen()),
    );
  }

  // Navigates to first lesson matching selected category
  void _startSubjectLesson(String category) {
    final matching = _lessons.where((l) => l.category.toLowerCase().contains(category.toLowerCase())).toList();
    if (matching.isNotEmpty) {
      Navigator.push(
        context,
        MaterialPageRoute(builder: (context) => SessionScreen(preloadedLesson: matching.first)),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('No preloaded lessons for $category found offline.'),
          backgroundColor: VidyaColors.primary,
        ),
      );
    }
  }

  void _showTokenProfileSheet() {
    showModalBottomSheet(
      context: context,
      backgroundColor: VidyaColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setSheetState) {
            final int totalInput = _wallet.inputTokensUsed + _wallet.pendingOfflineInput;
            final int totalOutput = _wallet.outputTokensUsed + _wallet.pendingOfflineOutput;
            final double inputPercent = (totalInput / VidyaLimits.maxInputTokensPerMonth).clamp(0.0, 1.0);
            final double outputPercent = (totalOutput / VidyaLimits.maxOutputTokensPerMonth).clamp(0.0, 1.0);

            return Container(
              padding: const EdgeInsets.all(24.0),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Student Profile Info',
                            style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: VidyaColors.textLight),
                          ),
                          Text('Offline Learning Quota Wallet', style: TextStyle(color: VidyaColors.textMuted, fontSize: 12)),
                        ],
                      ),
                      IconButton(
                        icon: const Icon(Icons.logout, color: VidyaColors.error),
                        onPressed: () {
                          Navigator.pop(context);
                          _handleLogout();
                        },
                      ),
                    ],
                  ),
                  const Divider(color: Colors.white12, height: 24),

                  // Input tokens indicator
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Input Tokens (1.5L Cap)', style: TextStyle(color: VidyaColors.textMuted, fontSize: 13)),
                      Text('$totalInput / ${VidyaLimits.maxInputTokensPerMonth}',
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: inputPercent,
                      minHeight: 8,
                      backgroundColor: VidyaColors.background,
                      valueColor: const AlwaysStoppedAnimation<Color>(VidyaColors.primary),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Output tokens indicator
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Text('Output Tokens (3.0L Cap)', style: TextStyle(color: VidyaColors.textMuted, fontSize: 13)),
                      Text('$totalOutput / ${VidyaLimits.maxOutputTokensPerMonth}',
                          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)),
                    ],
                  ),
                  const SizedBox(height: 8),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: outputPercent,
                      minHeight: 8,
                      backgroundColor: VidyaColors.background,
                      valueColor: const AlwaysStoppedAnimation<Color>(VidyaColors.accent),
                    ),
                  ),
                  const SizedBox(height: 20),

                  // Sync Status / Cloud actions
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          _syncStatus,
                          style: const TextStyle(color: VidyaColors.textMuted, fontSize: 11),
                        ),
                      ),
                      ElevatedButton.icon(
                        onPressed: _isSyncing 
                            ? null 
                            : () async {
                                setSheetState(() => _isSyncing = true);
                                await _triggerCloudSync();
                                setSheetState(() => _isSyncing = false);
                                setState(() {});
                              },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: VidyaColors.primary,
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                        ),
                        icon: _isSyncing
                            ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 1.5, color: Colors.white))
                            : const Icon(Icons.sync, size: 16),
                        label: const Text('Sync Quota'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),

                  // Debug simulation controls
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.04),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        const Text('Simulate Sunday Test Lock', style: TextStyle(color: Colors.white, fontSize: 12)),
                        Switch(
                          value: _simulateSundayOverride,
                          activeColor: VidyaColors.error,
                          onChanged: (val) {
                            setSheetState(() {
                              _simulateSundayOverride = val;
                            });
                            setState(() {
                              _simulateSundayOverride = val;
                              _checkSundayLockdown();
                            });
                          },
                        ),
                      ],
                    ),
                  )
                ],
              ),
            );
          },
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    // 1. Enforce Sunday Test navigation lockdown masking
    if (_isSundayLockdown) {
      return SundayQuizScreen(
        onTestCompleted: _handleTestCompleted,
      );
    }

    return Scaffold(
      backgroundColor: VidyaColors.globalBaseBackground, // Soft Pastel White to prevent cognitive overload
      body: SafeArea(
        child: Stack(
          children: [
            // Scrollable central Notebook canvas content
            Positioned.fill(
              bottom: 90, // Leave padding for locked bottom footer bar
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // TOP BAR CONTEXT CARD
                    _buildTopBarContextCard(),
                    const SizedBox(height: 16),

                    // AD ADVERTISEMENT/NOTIFICATION BANNER (Weekly Streak)
                    _buildWeeklyStreakBanner(),
                    const SizedBox(height: 24),

                    // Title header for the subject board
                    const Text(
                      'Subjects & Reading Portals',
                      style: TextStyle(
                        fontSize: 18, 
                        fontWeight: FontWeight.w900, 
                        color: VidyaColors.surface, // Charcoal color for light base readability
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 12),

                    // THE 2-COLUMN SYNCED VIEW GRID (Flex columns matching Rohit's sketches)
                    _buildTwoColumnSyncedGrid(),
                    const SizedBox(height: 24),

                    // Inline list of lessons for the student to select
                    _buildLessonsList(),
                  ],
                ),
              ),
            ),

            // PERSISTENT STICKY FLOATING CONTROL PANEL (96 points from bottom edge, right side)
            Positioned(
              bottom: 96,
              right: 16,
              child: _buildStickyFloatingControlPanel(),
            ),

            // FOOTER INPUT UNIT (Locked across bottom viewport)
            Positioned(
              left: 16,
              right: 16,
              bottom: 12,
              child: _buildFooterInputUnit(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTopBarContextCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: Colors.black.withOpacity(0.08), width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.02),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Container(
                width: 12,
                height: 12,
                decoration: const BoxDecoration(
                  shape: BoxShape.circle,
                  color: VidyaColors.primary,
                ),
              ),
              const SizedBox(width: 12),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    _schoolName,
                    style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                      color: VidyaColors.surface,
                      letterSpacing: 0.5,
                    ),
                  ),
                  const Text(
                    'Classroom Notebook Active',
                    style: TextStyle(fontSize: 10, color: VidyaColors.textMuted, fontWeight: FontWeight.bold),
                  ),
                ],
              ),
            ],
          ),
          
          // Absolute far-right Coordinate profile badge "P"
          GestureDetector(
            onTap: _showTokenProfileSheet,
            child: Container(
              width: 38,
              height: 38,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: VidyaColors.profileBg, // Soft Cyan
                border: Border.all(color: VidyaColors.profileBorder, width: 2.0), // Teal Border
                boxShadow: [
                  BoxShadow(
                    color: VidyaColors.profileBorder.withOpacity(0.15),
                    blurRadius: 4,
                    offset: const Offset(0, 2),
                  )
                ],
              ),
              child: const Center(
                child: Text(
                  'P',
                  style: TextStyle(
                    color: VidyaColors.profileBorder,
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
              ),
            ),
          )
        ],
      ),
    );
  }

  Widget _buildWeeklyStreakBanner() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: VidyaColors.mathPortalGradient, // Sunset Orange linear gradient
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFFF3D00).withOpacity(0.3),
            blurRadius: 8,
            offset: const Offset(0, 4),
          )
        ],
      ),
      child: Row(
        children: [
          // Circular Gold Token Badge Graphic
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: const Color(0xFFFFD700), // Gold
              border: Border.all(color: Colors.white, width: 2.0),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.15),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
                )
              ],
            ),
            child: const Center(
              child: Icon(Icons.star_rounded, color: Colors.white, size: 28),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'WEEKLY QUIZ STREAK',
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                    color: Colors.white70,
                    letterSpacing: 1.0,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  '$_quizStreakDays Days Active Learning Streak!',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: Colors.white,
                  ),
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(8),
            ),
            child: const Text(
              'Join Test',
              style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 11),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTwoColumnSyncedGrid() {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Left Flex Column (Flex 5): Explicitly bounded Subject Row ListView
        Expanded(
          flex: 5,
          child: Container(
            height: 180, // Explicit bounds to prevent infinite height exception in columns
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.black.withOpacity(0.06), width: 1.5),
            ),
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: ListView(
              physics: const NeverScrollableScrollPhysics(), // Fits exactly in container
              shrinkWrap: true,
              children: [
                _buildSubjectRow('1) English / Stories', VidyaColors.chalkEnglish, Icons.menu_book),
                const Divider(height: 1, color: Colors.black12),
                _buildSubjectRow('2) Mathematics', VidyaColors.chalkMath, Icons.calculate),
                const Divider(height: 1, color: Colors.black12),
                _buildSubjectRow('3) Science', VidyaColors.chalkScience, Icons.biotech),
              ],
            ),
          ),
        ),
        const SizedBox(width: 12),

        // Right Flex Column (Flex 4): Deep-padded Cultural Stories tile
        Expanded(
          flex: 4,
          child: GestureDetector(
            onTap: () => _startSubjectLesson('English / Stories'),
            child: Container(
              height: 180,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                gradient: VidyaColors.storyPortalGradient, // Traditional Maroon to Saffron
                borderRadius: BorderRadius.circular(16),
                boxShadow: [
                  BoxShadow(
                    color: const Color(0xFF880E4F).withOpacity(0.2),
                    blurRadius: 8,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.white.withOpacity(0.15),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.auto_stories, color: Colors.white, size: 24),
                  ),
                  const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'CULTURAL\nSTORIES',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 14,
                          fontWeight: FontWeight.w900,
                          height: 1.2,
                          letterSpacing: 0.5,
                        ),
                      ),
                      SizedBox(height: 4),
                      Text(
                        'Traditional tales',
                        style: TextStyle(color: Colors.white70, fontSize: 10, fontWeight: FontWeight.w500),
                      ),
                    ],
                  )
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSubjectRow(String subjectName, Color indicatorColor, IconData icon) {
    // Match simple subject query strings
    final categoryQuery = subjectName.contains('Math') 
        ? 'Mathematics' 
        : (subjectName.contains('Science') ? 'Science' : 'English / Stories');

    return ListTile(
      dense: true,
      visualDensity: VisualDensity.compact,
      onTap: () => _startSubjectLesson(categoryQuery),
      leading: Container(
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          color: indicatorColor.withOpacity(0.1),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: indicatorColor, size: 18),
      ),
      title: Text(
        subjectName,
        style: const TextStyle(
          color: VidyaColors.surface,
          fontWeight: FontWeight.bold,
          fontSize: 13,
        ),
      ),
      trailing: const Icon(Icons.chevron_right, size: 16, color: Colors.black26),
    );
  }

  Widget _buildLessonsList() {
    if (_lessons.isEmpty) {
      return const SizedBox.shrink();
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Offline Study Modules',
          style: TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: Color(0xFF334155)),
        ),
        const SizedBox(height: 8),
        ..._lessons.map((lesson) {
          Color chalkColor = VidyaColors.chalkMath;
          if (lesson.category.contains('Science')) {
            chalkColor = VidyaColors.chalkScience;
          } else if (lesson.category.contains('English') || lesson.category.contains('Stories')) {
            chalkColor = VidyaColors.chalkEnglish;
          }

          return Container(
            margin: const EdgeInsets.only(bottom: 8),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.black.withOpacity(0.04)),
            ),
            child: ListTile(
              dense: true,
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => SessionScreen(preloadedLesson: lesson)),
                );
              },
              leading: Container(
                width: 6,
                height: 32,
                decoration: BoxDecoration(
                  color: chalkColor,
                  borderRadius: BorderRadius.circular(3),
                ),
              ),
              title: Text(
                lesson.title,
                style: const TextStyle(color: VidyaColors.surface, fontWeight: FontWeight.bold, fontSize: 13),
              ),
              subtitle: Text(
                lesson.category,
                style: const TextStyle(color: VidyaColors.textMuted, fontSize: 11),
              ),
              trailing: const Icon(Icons.arrow_forward, size: 16, color: Colors.black26),
            ),
          );
        }).toList(),
      ],
    );
  }

  Widget _buildStickyFloatingControlPanel() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // "Real talk" Action Button: Forced Bright Neon Green (#39FF14) with pulsating shadow
        AnimatedBuilder(
          animation: _pulsateAnimation,
          builder: (context, child) {
            return Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: VidyaColors.neonGreen.withOpacity(0.55),
                    blurRadius: _pulsateAnimation.value,
                    spreadRadius: _pulsateAnimation.value / 2,
                  ),
                ],
              ),
              child: FloatingActionButton(
                heroTag: 'realtalk_fab',
                onPressed: () {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(
                      content: Text(
                        'Real Talk Activated! Starting standard voice query...',
                        style: TextStyle(color: Colors.black),
                      ),
                      backgroundColor: VidyaColors.neonGreen,
                    ),
                  );
                  // Launch session screen with empty lesson or first lesson
                  if (_lessons.isNotEmpty) {
                    Navigator.push(
                      context,
                      MaterialPageRoute(builder: (context) => SessionScreen(preloadedLesson: _lessons.first)),
                    );
                  }
                },
                backgroundColor: VidyaColors.neonGreen,
                mini: true,
                child: const Icon(Icons.chat_bubble_outline, color: Colors.black, size: 18),
              ),
            );
          },
        ),
        const SizedBox(height: 12),

        // "Reverse Tutor" Action Button: Sky Blue Background (#03A9F4)
        FloatingActionButton(
          heroTag: 'reversetutor_fab',
          onPressed: () {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(
                content: Text('Reverse Tutor Mode: Quiz Vidya on your sketch drawings!'),
                backgroundColor: VidyaColors.skyBlue,
              ),
            );
            if (_lessons.isNotEmpty) {
              Navigator.push(
                context,
                MaterialPageRoute(builder: (context) => SessionScreen(preloadedLesson: _lessons.last)),
              );
            }
          },
          backgroundColor: VidyaColors.skyBlue,
          mini: true,
          child: const Icon(Icons.psychology_alt_outlined, color: Colors.white, size: 18),
        ),
      ],
    );
  }

  Widget _buildFooterInputUnit() {
    return Container(
      width: double.infinity,
      height: 52,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(color: VidyaColors.brandPurple, width: 2.5), // 2.5-point Deep Purple Frame
        boxShadow: [
          BoxShadow(
            color: VidyaColors.brandPurple.withOpacity(0.08),
            blurRadius: 8,
            offset: const Offset(0, 3),
          )
        ],
      ),
      child: Row(
        children: [
          const Expanded(
            child: TextField(
              readOnly: true, // Placeholder locked style
              decoration: InputDecoration(
                hintText: 'Ask Vidya anything...',
                hintStyle: TextStyle(
                  color: VidyaColors.textMuted,
                  fontSize: 13,
                  fontWeight: FontWeight.w500,
                ),
                border: InputBorder.none,
                isDense: true,
                contentPadding: EdgeInsets.zero,
              ),
            ),
          ),
          
          // Trailing search magnifying glass glyph
          GestureDetector(
            onTap: () {
              if (_lessons.isNotEmpty) {
                Navigator.push(
                  context,
                  MaterialPageRoute(builder: (context) => SessionScreen(preloadedLesson: _lessons.first)),
                );
              }
            },
            child: const Icon(
              Icons.search_rounded, 
              color: VidyaColors.brandPurple,
              size: 20,
            ),
          ),
        ],
      ),
    );
  }
}
