# ShuffleUp - Technical Architecture

## Tech Stack

**Framework:** Flutter 3.x  
**State Management:** Provider pattern  
**Backend:** Firebase (Firestore, Remote Config, AdMob)  
**Navigation:** BottomNavigationBar + Navigator 2.0  
**Audio:** audioplayers package  
**Monetization:** google_mobile_ads package  

---

## Project Structure
```
lib/
├── main.dart                    # App entry point
├── app.dart                     # Root app widget, MaterialApp config
│
├── models/                      # Data models
│   ├── game_model.dart         # Game state (players, scores)
│   ├── deck_model.dart         # Card deck representation
│   ├── settings_model.dart     # User preferences
│   └── stats_model.dart        # Usage statistics
│
├── providers/                   # State management (Provider pattern)
│   ├── game_provider.dart      # Manages score tracker state
│   ├── timer_provider.dart     # Manages timer state (background persistence)
│   ├── deck_provider.dart      # Manages card deck state
│   ├── settings_provider.dart  # Manages user settings
│   └── stats_provider.dart     # Manages usage stats
│
├── services/                    # External service integrations
│   ├── firebase_service.dart   # Firestore CRUD operations
│   ├── audio_service.dart      # Sound effect playback
│   ├── admob_service.dart      # Ad initialization & display
│   └── remote_config_service.dart  # Feature flags (showAds)
│
├── screens/                     # Full-page views
│   ├── home_screen.dart        # Dashboard with tool cards + stats
│   ├── dice_roller_screen.dart # Dice rolling interface
│   ├── timer_screen.dart       # Game timer interface
│   ├── score_tracker_screen.dart  # Score keeper interface
│   ├── card_deck_screen.dart   # Card deck interface
│   └── settings_screen.dart    # Settings & preferences
│
├── widgets/                     # Reusable UI components
│   ├── tool_card.dart          # Quick-access card for Home
│   ├── stats_widget.dart       # Activity summary widget
│   ├── player_row.dart         # Player score row component
│   ├── dice_button.dart        # Individual dice selector button
│   └── custom_button.dart      # Styled button component
│
├── utils/                       # Helper functions & constants
│   ├── constants.dart          # Colors, text styles, dimensions
│   └── validators.dart         # Input validation helpers
│
└── config/                      # Configuration files
    └── firebase_options.dart   # Generated Firebase config
```

---

## Architecture Patterns

### 1. Layered Architecture
```
┌─────────────────────────────────┐
│       Presentation Layer        │  (Screens & Widgets)
│  - User interacts with UI       │
│  - Listens to Provider changes  │
└────────────┬────────────────────┘
             │
             ↓
┌─────────────────────────────────┐
│       Business Logic Layer      │  (Providers)
│  - State management             │
│  - Business rules               │
│  - Calls services               │
└────────────┬────────────────────┘
             │
             ↓
┌─────────────────────────────────┐
│       Service Layer             │  (Services)
│  - Firebase operations          │
│  - Audio playback               │
│  - AdMob integration            │
└────────────┬────────────────────┘
             │
             ↓
┌─────────────────────────────────┐
│       Data Layer                │  (Firestore, Local State)
│  - Persistent storage           │
│  - Remote configuration         │
└─────────────────────────────────┘
```

### 2. Provider Pattern Implementation

**Why Provider?**
- Lightweight and performant
- Built-in to Flutter ecosystem
- Perfect for app-wide state (timer, settings)
- Easy to test
- No boilerplate

**Example Provider Usage:**
```dart
// providers/timer_provider.dart
class TimerProvider extends ChangeNotifier {
  int _remainingSeconds = 60;
  bool _isRunning = false;
  Timer? _timer;

  int get remainingSeconds => _remainingSeconds;
  bool get isRunning => _isRunning;

  void startTimer() {
    _isRunning = true;
    _timer = Timer.periodic(Duration(seconds: 1), (timer) {
      if (_remainingSeconds > 0) {
        _remainingSeconds--;
        notifyListeners();  // UI updates automatically
      } else {
        stopTimer();
        _playAlarm();
      }
    });
  }

  void stopTimer() {
    _isRunning = false;
    _timer?.cancel();
    notifyListeners();
  }

  void resetTimer(int seconds) {
    _remainingSeconds = seconds;
    _isRunning = false;
    _timer?.cancel();
    notifyListeners();
  }

  void _playAlarm() async {
    final settings = context.read<SettingsProvider>();
    if (settings.soundEnabled) {
      await AudioService().playAlarm();
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }
}
```

**Providing to Widget Tree:**
```dart
// main.dart
void main() {
  runApp(
    MultiProvider(
      providers: [
        ChangeNotifierProvider(create: (_) => TimerProvider()),
        ChangeNotifierProvider(create: (_) => GameProvider()),
        ChangeNotifierProvider(create: (_) => DeckProvider()),
        ChangeNotifierProvider(create: (_) => SettingsProvider()),
        ChangeNotifierProvider(create: (_) => StatsProvider()),
      ],
      child: MyApp(),
    ),
  );
}
```

**Consuming in Widgets:**
```dart
// screens/timer_screen.dart
class TimerScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final timer = context.watch<TimerProvider>();  // Rebuilds on changes
    
    return Column(
      children: [
        Text('${timer.remainingSeconds}s'),
        ElevatedButton(
          onPressed: timer.isRunning ? timer.stopTimer : timer.startTimer,
          child: Text(timer.isRunning ? 'Pause' : 'Start'),
        ),
      ],
    );
  }
}
```

---

## Critical Implementation Details

### 1. Timer Background Persistence

**Problem:** Timer must continue running when user navigates to other tabs.

**Solution:** Use Provider + WidgetsBindingObserver for app lifecycle management.
```dart
class TimerProvider extends ChangeNotifier with WidgetsBindingObserver {
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused) {
      // App moved to background - timer continues via isolate
      _saveTimerState();
    } else if (state == AppLifecycleState.resumed) {
      // App returned to foreground - restore timer state
      _restoreTimerState();
    }
  }

  void _saveTimerState() async {
    await FirebaseService().saveTimerState(
      remainingSeconds: _remainingSeconds,
      isRunning: _isRunning,
      startedAt: DateTime.now(),
    );
  }

  void _restoreTimerState() async {
    final state = await FirebaseService().getTimerState();
    if (state != null && state['isRunning']) {
      final elapsed = DateTime.now().difference(state['startedAt']).inSeconds;
      _remainingSeconds = max(0, state['remainingSeconds'] - elapsed);
      if (_remainingSeconds > 0) {
        startTimer();
      }
    }
  }
}
```

### 2. Firestore Persistence for Scores

**Collection Structure:**
```
/games/{gameId}
  ├── players: [{name: "Alice", score: 42}, {name: "Bob", score: 38}]
  ├── targetScore: 100
  ├── createdAt: Timestamp
  └── updatedAt: Timestamp
```

**Provider Implementation:**
```dart
class GameProvider extends ChangeNotifier {
  String? _currentGameId;
  List<Player> _players = [];

  Future<void> loadCurrentGame() async {
    final gameId = await FirebaseService().getCurrentGameId();
    if (gameId != null) {
      _currentGameId = gameId;
      final gameData = await FirebaseService().getGame(gameId);
      _players = gameData['players'].map((p) => Player.fromMap(p)).toList();
      notifyListeners();
    }
  }

  Future<void> updatePlayerScore(String playerName, int newScore) async {
    final player = _players.firstWhere((p) => p.name == playerName);
    player.score = newScore;
    
    await FirebaseService().updateGame(_currentGameId!, {
      'players': _players.map((p) => p.toMap()).toList(),
      'updatedAt': FieldValue.serverTimestamp(),
    });
    
    notifyListeners();
  }

  Future<void> newGame() async {
    final gameId = FirebaseService().createNewGame(_players);
    _currentGameId = gameId;
    _players.forEach((p) => p.score = 0);
    notifyListeners();
  }
}
```

### 3. AdMob + Remote Config Integration

**Remote Config Setup:**
```dart
class RemoteConfigService {
  final FirebaseRemoteConfig _remoteConfig = FirebaseRemoteConfig.instance;

  Future<void> initialize() async {
    await _remoteConfig.setConfigSettings(RemoteConfigSettings(
      fetchTimeout: Duration(seconds: 10),
      minimumFetchInterval: Duration(hours: 1),
    ));
    await _remoteConfig.fetchAndActivate();
  }

  bool get showAds => _remoteConfig.getBool('showAds');
}
```

**AdMob Banner Conditional Display:**
```dart
// home_screen.dart
class HomeScreen extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final remoteConfig = Provider.of<RemoteConfigService>(context);
    
    return Scaffold(
      body: Column(
        children: [
          // Main content here
          Expanded(child: _buildContent()),
          
          // Conditional AdMob banner
          if (remoteConfig.showAds)
            Container(
              height: 50,
              child: AdWidget(ad: _bannerAd),
            ),
        ],
      ),
    );
  }
}
```

### 4. Audio Service

**Simple audio playback wrapper:**
```dart
class AudioService {
  final AudioPlayer _player = AudioPlayer();

  Future<void> playDiceRoll() async {
    await _player.play(AssetSource('sounds/dice_roll.mp3'));
  }

  Future<void> playAlarm() async {
    await _player.play(AssetSource('sounds/timer_alarm.mp3'));
  }

  void dispose() {
    _player.dispose();
  }
}
```

---

## Navigation Architecture

**Bottom Tab Structure:**
```dart
class HomeNavigator extends StatefulWidget {
  @override
  _HomeNavigatorState createState() => _HomeNavigatorState();
}

class _HomeNavigatorState extends State<HomeNavigator> {
  int _currentIndex = 0;

  final List<Widget> _screens = [
    HomeScreen(),
    DiceRollerScreen(),
    TimerScreen(),
    ScoreTrackerScreen(),
    CardDeckScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: _screens[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (index) => setState(() => _currentIndex = index),
        items: [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Home'),
          BottomNavigationBarItem(icon: Icon(Icons.casino), label: 'Dice'),
          BottomNavigationBarItem(icon: Icon(Icons.timer), label: 'Timer'),
          BottomNavigationBarItem(icon: Icon(Icons.scoreboard), label: 'Score'),
          BottomNavigationBarItem(icon: Icon(Icons.style), label: 'Cards'),
        ],
      ),
    );
  }
}
```

---

## Error Handling Strategy

**Firestore Operations:**
- Wrap all Firebase calls in try-catch
- Show user-friendly error messages via SnackBar
- Log errors to console for debugging
- Gracefully handle offline mode (Firestore has built-in offline support)

**Audio Playback:**
- Catch audio errors silently (don't crash app if sound fails)
- Respect settings.soundEnabled flag

**AdMob:**
- Catch ad load failures silently
- Don't block app if ads fail to load
- Log errors for monitoring

---

## Performance Considerations

**Widget Rebuilds:**
- Use `context.watch()` only in widgets that need to rebuild
- Use `context.read()` for one-time reads or button callbacks
- Use `Selector` for fine-grained rebuilds when needed

**Firebase Reads:**
- Use `get()` for one-time reads (settings load)
- Use `snapshots()` for real-time updates (score tracker)
- Minimize Firestore reads (cache locally when possible)

**Asset Loading:**
- Preload sounds at app startup
- Compress images (app icon, card images)
- Use `CachedNetworkImage` for remote assets (if any)

---

## Testing Strategy

**Unit Tests:**
- Test Provider logic (timer countdown, score updates)
- Test model serialization (toMap/fromMap)
- Test validation functions

**Widget Tests:**
- Test button interactions
- Test navigation flows
- Test conditional rendering (ad visibility)

**Integration Tests:**
- Test full user flows (create game → add players → update scores)
- Test timer background persistence
- Test Firestore read/write operations

**Manual Testing Checklist:**
- Test on physical iOS device (timer background, audio)
- Test on physical Android device (timer background, audio)
- Test airplane mode (offline Firestore)
- Test app close → reopen (score persistence)
- Test Remote Config toggle (ad visibility)

---

## Deployment Configuration

**iOS:**
- Bundle Identifier: `com.shuffleupapp.app`
- Deployment Target: iOS 13.0+
- Capabilities: Background Modes (for timer)

**Android:**
- Package Name: `com.shuffleup.app`
- Min SDK: 21 (Android 5.0)
- Permissions: INTERNET, ACCESS_NETWORK_STATE

**Firebase Configuration:**
- iOS: `GoogleService-Info.plist`
- Android: `google-services.json`
- Both provided by Luis or self-generated

---

## Code Style & Standards

**Naming Conventions:**
- Classes: `PascalCase` (e.g., `TimerProvider`)
- Variables: `camelCase` (e.g., `remainingSeconds`)
- Constants: `lowerCamelCase` with `const` (e.g., `const primaryColor`)
- Private members: prefix with `_` (e.g., `_timer`)

**File Organization:**
- One class per file
- File name matches class name in snake_case (e.g., `timer_provider.dart`)
- Group related files in folders (e.g., all providers in `providers/`)

**Comments:**
- Document public APIs
- Explain "why" not "what" in complex logic
- Use `///` for documentation comments

---

## Dependencies (pubspec.yaml)
```yaml
dependencies:
  flutter:
    sdk: flutter
  
  # State Management
  provider: ^6.1.1
  
  # Firebase
  firebase_core: ^2.24.2
  cloud_firestore: ^4.14.0
  firebase_remote_config: ^4.3.8
  
  # Monetization
  google_mobile_ads: ^4.0.0
  
  # Audio
  audioplayers: ^5.2.1
  
  # Utilities
  intl: ^0.18.1  # Date formatting
```

---

## Notes for AI Agent

When building this app:
1. Follow this architecture strictly
2. Use Provider pattern for ALL state management
3. Ensure timer continues in background (critical requirement)
4. Ensure scores persist via Firestore (critical requirement)
5. Wrap all Firebase operations in try-catch
6. Keep UI code separate from business logic
7. Test on physical devices (timer, audio)
8. AdMob and audio may need manual integration (not proven via agent)

---

## Future Enhancements (Phase 2 - Not Now)

- User authentication (Firebase Auth)
- Custom deck creation by users
- Saved game configurations
- History/activity log screen
- Dark mode / theme customization
- Social features (sharing, multiplayer)
- Advanced timer features (intervals, multiple timers)
