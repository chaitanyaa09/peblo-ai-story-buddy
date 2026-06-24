\# Peblo AI Story Buddy 🤖📚



A data-driven, interactive storytelling mini-feature built for the Peblo Intern Challenge. Optimized for smooth performance on mid-range (3GB RAM) Android devices.



\## 🛠 Technical Architecture \& Decisions



\* \*\*Framework Choice:\*\* I chose \*\*Flutter\*\* for this challenge. Its cross-platform capabilities are excellent, but more importantly, Flutter compiles to native ARM code, which allows for highly optimized, 60fps animations even on modest hardware.

\* \*\*State Management:\*\* I implemented \*\*Riverpod\*\*. By isolating the business logic (TTS engine, state machine) from the UI, I ensured that only necessary widgets rebuild during transitions, saving critical CPU cycles on lower-end devices.



\## 🎧 Audio \& Transition Handling

\* \*\*Audio Engine:\*\* I utilized `flutter\_tts` to hook directly into the device's native text-to-speech engine. This means zero network latency and a smaller app footprint.

\* \*\*State Transition:\*\* The transition from audio to the quiz is managed natively. I bound a `setCompletionHandler` to the TTS engine. The exact millisecond the audio finishes, it flips the Riverpod state to `quizReady`, which instantly swaps the UI layout.

\* \*\*Failure States:\*\* The TTS initialization is wrapped in a `try/catch`, and I utilized `setErrorHandler`. If the device's TTS fails, the state machine gracefully bypasses the loading screen and drops the user straight into the quiz so the app never hangs.



\## 🧠 Data-Driven Quiz Engine

The quiz UI is completely dynamic. Instead of hardcoding 4 buttons, the UI uses `.map().toList()` over the `options` array from the JSON payload. If the backend sends 3 options or 5 options tomorrow, the widget tree will seamlessly expand or contract without a single line of code needing to change.



\## ⚡ Performance Optimization (3GB RAM Target)

To ensure the haptic feedback and shake animations run at a buttery 60fps on mid-range devices:

\* I heavily utilized `const` constructors for static elements (padding, text styles) to prevent memory reallocation during frame redraws.

\* I wrapped the AI Buddy avatar in a `RepaintBoundary`. When the quiz card executes its 60fps shake animation on a wrong answer, the CPU does not have to waste power redrawing the static character art above it.



\## 🤖 AI Usage \& Judgment

\* \*\*Assistance Used:\*\* I used AI to help structure the Riverpod state machine boilerplate and to debug an incredibly stubborn Android Studio emulator configuration issue regarding x86 architecture. 

\* \*\*Judgment/Rejection:\*\* \*(Note: Add your own thought here! Example: "The AI initially suggested using a heavy Lottie file for the success animation. I rejected this because Lottie files can be memory-intensive on 3GB RAM devices, opting instead for a lightweight programmatic Confetti package.")\*

