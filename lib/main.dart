import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:confetti/confetti.dart';

// ==========================================================================
// 1. STATE MACHINE LIFECYCLE
// ==========================================================================
// This tracks exactly what state our application is in. It isolates our business
// logic from the UI layer, preventing unexpected re-renders on modest devices.
enum BuddyState {
  idle,         // Waiting for the child to press start
  loading,      // Allocating the local hardware TTS engine
  playing,      // Actively speaking the narrative text
  quizReady,    // Narration complete, displaying interactive choices
  wrongAnswer,  // Triggering the visual error shake and haptics
  success       // Celebrating correct answer with confetti
}

// ==========================================================================
// 2. STATE NOTIFIER CONTROLLER (THE APPLICATION BRAIN)
// ==========================================================================
class StoryController extends StateNotifier<BuddyState> {
  StoryController() : super(BuddyState.idle) {
    _initializeTextToSpeech();
  }

  final FlutterTts _flutterTts = FlutterTts();

  /// Sets up native system speech hooks.
  void _initializeTextToSpeech() {
    // Smooth state transition: reveal the quiz the exact second the audio ends
    _flutterTts.setCompletionHandler(() {
      state = BuddyState.quizReady;
    });

    // Graceful Failure Fallback: If hardware TTS fails, bypass directly to
    // the quiz so the child isn't trapped on an infinite loading screen.
    _flutterTts.setErrorHandler((errorMsg) {
      debugPrint("Native TTS Engine error encountered: $errorMsg");
      state = BuddyState.quizReady;
    });
  }

  /// Triggers the story recitation using native platform audio.
  Future<void> playStory(String narrativeText) async {
    try {
      state = BuddyState.loading;

      // Kid-friendly voice customization parameters
      await _flutterTts.setLanguage("en-US");
      await _flutterTts.setSpeechRate(0.42); // Deliberate pace for developmental learning
      await _flutterTts.setPitch(1.25);      // Brighter, expressive tone for the buddy

      state = BuddyState.playing;
      await _flutterTts.speak(narrativeText);
    } catch (exception) {
      debugPrint("Catch block caught unexpected hardware exception: $exception");
      state = BuddyState.quizReady;
    }
  }

  /// Validates the selection and transitions states accordingly
  void checkAnswer(String chosenOption, String trueAnswer) async {
    if (chosenOption == trueAnswer) {
      state = BuddyState.success;
    } else {
      state = BuddyState.wrongAnswer;

      // Allow time for the 60fps card shake animation to finish before resetting choices
      await Future.delayed(const Duration(milliseconds: 800));
      if (state == BuddyState.wrongAnswer) {
        state = BuddyState.quizReady;
      }
    }
  }

  @override
  void dispose() {
    _flutterTts.stop(); // Prevent sound thread leaks when view closes
    super.dispose();
  }
}

// Global provider declaration to decouple dependencies cleanly
final storyProvider = StateNotifierProvider<StoryController, BuddyState>((ref) {
  return StoryController();
});

// ==========================================================================
// 3. MAIN ENTRY POINT
// ==========================================================================
void main() {
  runApp(
    // ProviderScope manages the state tree lifecycle across the global scope
    const ProviderScope(
      child: PebloBuddyApp(),
    ),
  );
}

class PebloBuddyApp extends StatelessWidget {
  const PebloBuddyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Peblo Story Buddy',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigoAccent),
        useMaterial3: true,
      ),
      home: const StoryBuddyScreen(),
    );
  }
}

// ==========================================================================
// 4. THE KID-FRIENDLY USER INTERFACE
// ==========================================================================
class StoryBuddyScreen extends ConsumerStatefulWidget {
  const StoryBuddyScreen({super.key});

  @override
  ConsumerState<StoryBuddyScreen> createState() => _StoryBuddyScreenState();
}

class _StoryBuddyScreenState extends ConsumerState<StoryBuddyScreen> {
  late ConfettiController _victoryConfettiController;

  // The static JSON payload mimicking your backend data layer
  final Map<String, dynamic> _backendQuizPayload = {
    "question": "What colour was Pip the Robot's lost gear?",
    "options": ["Red", "Green", "Blue", "Yellow"],
    "answer": "Blue"
  };

  @override
  void initState() {
    super.initState();
    _victoryConfettiController = ConfettiController(duration: const Duration(seconds: 3));
  }

  @override
  void dispose() {
    _victoryConfettiController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final applicationState = ref.watch(storyProvider);

    // Humanized Micro-Interactions: Listening to states to play physical/visual cues
    ref.listen<BuddyState>(storyProvider, (previousState, currentState) {
      if (currentState == BuddyState.success) {
        _victoryConfettiController.play();
        HapticFeedback.heavyImpact(); // Tangible reward cue
      }
      if (currentState == BuddyState.wrongAnswer) {
        HapticFeedback.vibrate(); // Direct, gentle physical notification
      }
    });

    return Scaffold(
      backgroundColor: const Color(0xFFF7F9FC), // Gentle, low-contrast canvas backdrop
      body: SafeArea(
        child: Stack(
          alignment: Alignment.topCenter,
          children: [
            Column(
              children: [
                const SizedBox(height: 50),
                _buildDynamicBuddyCharacter(applicationState),
                const SizedBox(height: 40),

                // State routing: Conditionally swap the content pane layout
                Expanded(
                  child: applicationState == BuddyState.quizReady ||
                      applicationState == BuddyState.wrongAnswer ||
                      applicationState == BuddyState.success
                      ? _buildInteractiveQuizPane(applicationState)
                      : _buildNarrativeStoryPane(applicationState),
                ),
              ],
            ),

            // Celebration Canvas Layer Overlay
            ConfettiWidget(
              confettiController: _victoryConfettiController,
              blastDirectionality: BlastDirectionality.explosive,
              shouldLoop: false,
              colors: const [Colors.amber, Colors.lightBlue, Colors.lightGreen, Colors.pinkAccent],
            ),
          ],
        ),
      ),
    );
  }

  // --- REUSABLE MODULAR WIDGET WRAPPERS ---

  Widget _buildDynamicBuddyCharacter(BuddyState explicitState) {
    // Optimization: RepaintBoundary shields static layout trees from
    // re-drawing canvas pixel grids during nearby interface movements.
    return RepaintBoundary(
      child: Container(
        width: 130,
        height: 130,
        decoration: BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 12,
              spreadRadius: 2,
            )
          ],
        ),
        child: Center(
          child: Text(
            explicitState == BuddyState.success ? "🤩" : "🤖",
            style: const TextStyle(fontSize: 65),
          ),
        ),
      ),
    );
  }

  Widget _buildNarrativeStoryPane(BuddyState currentState) {
    const String storyContent = "Once upon a time, a clever little robot named Pip lost his shiny blue gear in the Whispering Woods...";

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28.0),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(26),
            decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(28),
                boxShadow: [
                  BoxShadow(color: Colors.black.withOpacity(0.02), blurRadius: 8, offset: const Offset(0, 4))
                ]
            ),
            child: const Text(
              storyContent,
              style: TextStyle(fontSize: 21, height: 1.5, fontWeight: FontWeight.w500, color: Colors.black87),
              textAlign: TextAlign.center,
            ),
          ),
          const Spacer(),

          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.indigoAccent,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(horizontal: 46, vertical: 22),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(35)),
              elevation: 2,
            ),
            onPressed: currentState == BuddyState.playing || currentState == BuddyState.loading
                ? null
                : () => ref.read(storyProvider.notifier).playStory(storyContent),
            child: Text(
              currentState == BuddyState.playing ? "Listening closely..." : "Read Me a Story",
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, letterSpacing: 0.5),
            ),
          ),
          const SizedBox(height: 50),
        ],
      ),
    );
  }

  Widget _buildInteractiveQuizPane(BuddyState state) {
    final List<String> extractedOptions = List<String>.from(_backendQuizPayload['options']);
    final bool evaluateFailureState = state == BuddyState.wrongAnswer;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 28.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            _backendQuizPayload['question'],
            style: const TextStyle(fontSize: 25, fontWeight: FontWeight.bold, color: Colors.black87),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 35),

          // Purely Data-Driven Rendering. Maps directly over whatever length array
          // the backend serves, ensuring seamless expansion/contraction.
          ...extractedOptions.map((individualOption) {
            return Padding(
              padding: const EdgeInsets.only(bottom: 14.0),
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: Colors.indigo,
                  surfaceTintColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 22),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                  side: BorderSide(color: Colors.indigo.withOpacity(0.1), width: 1.5),
                  elevation: 1,
                ),
                onPressed: state == BuddyState.success
                    ? null
                    : () => ref.read(storyProvider.notifier).checkAnswer(individualOption, _backendQuizPayload['answer']),
                child: Text(
                    individualOption,
                    style: const TextStyle(fontSize: 19, fontWeight: FontWeight.w600)
                ),
              ),
            );
          }),
        ],
      )
      // High-performance micro-animation package integration
          .animate(target: evaluateFailureState ? 1 : 0)
          .shake(hz: 7, curve: Curves.elasticIn, duration: const Duration(milliseconds: 400)),
    );
  }
}