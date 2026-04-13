# ShuffleUp - Project Plan

## Project Overview

**App Name:** ShuffleUp  
**Tagline:** Your Ultimate Game Night Companion  
**Target Audience:** Casual social gamers aged 25-45 who play board games, card games, tabletop games  
**Platform:** iOS & Android (Flutter)  
**Phase:** Phase 1 MVP (Contract Deliverable)

---

## Brand Identity

**Primary Colors:**
- Dark Teal: `#335c67`
- Rust Orange: `#e09f3e`
- Warm Cream: `#fff3b0`
- Deep Wine: `#540b0e`
- Soft Sage: `#9a8c98`

**Visual Style:**
- Modern, clean utility app aesthetic
- Playful but professional
- High contrast for readability
- Subtle animations (fast, not distracting)
- Mobile-first design

**Typography:**
- Headers: Bold, large (24-32px)
- Body: Regular, readable (16-18px)
- Small text: 12-14px

---

## Phase 1 Features (Contract Scope)

### Module 1: Home Dashboard
- App title with logo
- 5 quick-access cards for tools (Dice, Timer, Score, Cards, Settings)
- Simple stats widget showing recent activity
- Bottom navigation bar (5 tabs: Home, Dice, Timer, Score, Cards)
- Settings gear icon in top right

### Module 2: Dice Roller
- Dice type selector: D4, D6, D8, D10, D12, D20
- Quantity selector: 1-6 dice
- Large "Roll" button
- Results display: individual dice values + sum total
- Visual feedback on roll (animation)
- Sound effect on roll (if enabled in Settings)

### Module 3: Game Timer
- Digital countdown display (MM:SS format)
- Quick presets: 30 seconds, 1 minute, 2 minutes, 5 minutes
- Custom time input (manual MM:SS entry)
- Start / Pause / Reset buttons
- **CRITICAL:** Timer continues running when user navigates to other tabs
- Warning color when timer < 10 seconds remaining
- Alarm sound when timer reaches zero (if enabled in Settings)

### Module 4: Score Tracker
- Player list with current scores (scrollable)
- Each player row shows:
  - Player name with pencil icon (tap pencil → inline editing of name)
  - Current score
  - +1 and -1 buttons
  - Direct score input (tap score → numpad entry)
  - Swipe left on player row → Delete player (with confirmation)
- "Add Player" button below the last player in the list
- Sort toggle: High-to-low / Low-to-high
- "New Game" button (resets all scores with confirmation dialog)
- **CRITICAL:** Scores persist via Firestore (survives app close/reopen)
- Shows winning score target (if set)

### Module 5: Card Deck
- Deck selector dropdown at top (for choosing between all available decks):
  - "Poker Deck" (standard 52 cards)
  - "Prompt Deck 1", "Prompt Deck 2", etc. (custom prompt decks from client)
  - Default selection: Poker Deck
- Card display area (center of screen):
  - Shows current drawn card OR deck back when no card drawn
  - For poker: displays rank + suit (e.g., "A♠", "10♥")
  - For prompts: displays prompt text in readable font
- Control buttons:
  - Shuffle button (randomizes deck order)
  - Draw card button (shows next card, removes from deck)
  - Reset deck button (restores full deck, shuffles)
- Cards remaining counter:
  - "Cards remaining: X / 52" (for poker deck)
  - "Prompts remaining: X / Y" (for prompt decks)
- Prompt decks use content provided by client (stored in Firestore)

### Module 6: Settings
- **Preferences Section:**
  - Sound Effects toggle (ON/OFF)
  - Haptic Feedback toggle (ON/OFF)
- **Legal Section:**
  - Privacy Policy (external link)
  - Terms of Service (external link)
- **App Information Section:**
  - Version number display
- All settings persist via Firestore

---

## Backend: Firebase Integration

**Services Used:**
- **Firestore Database** - Data persistence
- **Firebase Remote Config** - Ad control toggle
- **AdMob** - Banner ads on Home screen only

**Firestore Collections:**

```
/users/{userId}
  settings: {soundEnabled: bool, hapticEnabled: bool}
  stats: {diceRolledToday: int, gamesTimedToday: int, scoresTrackedWeek: int}

/games/{gameId}
  players: [{name: string, score: int}]
  targetScore: int (optional)
  createdAt: timestamp
  updatedAt: timestamp

/decks/{deckId}
  name: string
  type: "poker" | "prompts"
  cards: [string] (for prompts)
```

**Remote Config Parameters:**
- showAds: boolean (default: true)

---

## Technical Architecture

**State Management:** Provider pattern  
**Navigation:** Bottom Tab Bar + Stack Navigation  
**Persistence:** Firestore for all user data  
**Local Storage:** None (everything cloud-based for cross-device sync)  
**Audio:** audioplayers package (dice roll sound, timer alarm)  
**Ads:** google_mobile_ads package (banner on Home screen only)

---

## Phase 1 Exclusions (Out of Scope)

The following features are explicitly NOT included in Phase 1:

- ❌ In-app purchases (IAP)
- ❌ Custom deck creation by users
- ❌ Saved game configurations
- ❌ User profiles or accounts
- ❌ History/activity log screen
- ❌ Detailed statistics dashboard
- ❌ Social features (sharing, multiplayer)
- ❌ Dark mode / theme customization
- ❌ Advanced timer features (intervals, multiple timers)
- ❌ Dice roll animation customization
- ❌ Score tracker history/undo

**These are Phase 2 features and should NOT be built now.**

---

## Design Notes

**Navigation Flow:**
1. User opens app → Home Dashboard (default view)
2. User taps tool card OR bottom nav → Navigate to that tool
3. User can switch between tools via bottom nav at any time
4. Settings accessible via gear icon on Home OR bottom nav

**Data Flow:**
1. User actions (roll dice, start timer, update score) → Firestore write
2. Stats widget on Home → Firestore read (real-time updates)
3. Settings changes → Firestore write + local state update
4. App startup → Firestore read (restore last session)

**Critical Requirements:**
- Timer MUST run in background (use Provider + app lifecycle management)
- Scores MUST persist (close app, reopen, scores still there)
- AdMob banner MUST respect Remote Config showAds parameter
- All Firebase operations MUST handle offline gracefully

---

## Success Criteria for Phase 1

A Phase 1 build is considered complete and ready for Payment 2 when:

✅ All 6 modules are functional in TestFlight/Internal Test  
✅ Timer continues running when navigating between tabs  
✅ Scores persist after closing and reopening app  
✅ AdMob banner displays on Home screen  
✅ Remote Config controls ad visibility  
✅ Sound effects play (dice roll, timer alarm)  
✅ Settings toggle controls sound on/off  
✅ No critical bugs or crashes  
✅ App icon and branding applied  
✅ Both iOS and Android builds deployed  

---

## Timeline & Milestones

**Target Completion:** February 5, 2026  
**Payment 2 Milestone:** Upon delivery of testable build ($6,400)

**Build Schedule:**
- Jan 26: DreamFlow setup + planning docs
- Jan 27-29: Core 6 modules built
- Jan 30-31: AdMob + Audio integration
- Feb 1-3: Testing & polish
- Feb 4: Deploy to TestFlight/Internal Test
- Feb 5: Invoice Payment 2

---

## Contact & Stakeholders

**Developer:** Mark J.  
**Client:** Luis (luis_fc20@yahoo.com)  
**Product Manager:** Claude (Senior TPM)  

**Client's Priorities (from discovery):**
1. App must be "beautiful" (high visual quality)
2. Professional execution
3. Reliable functionality
4. Timeline is secondary to quality

---

## Notes & Assumptions

- Client provided prompt deck content on Jan 13, 2026
- Client approved UX Pilot designs on Jan 25, 2026
- Using DreamFlow AI for rapid scaffolding + FlutterFlow for refinements
- AdMob and audio integration may require manual code (not proven via DreamFlow agent)
- Timeline assumes 100 DreamFlow credits sufficient (Hobby plan)
- Git workflow is manual (download code → upload to GitHub after each module)
