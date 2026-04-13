import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shuffleup/models/deck_model.dart';

/// Deck service for managing card decks
class DeckService {
  static final DeckService _instance = DeckService._internal();
  factory DeckService() => _instance;
  DeckService._internal();

  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  static const String _recentCardsKeyPrefix = 'recent_cards_';

  /// Get all decks
  Future<List<DeckModel>> getAllDecks() async {
    try {
      final snapshot = await _firestore
          .collection('decks')
          .orderBy('createdAt', descending: false)
          .get();

      return snapshot.docs
          .map((doc) => DeckModel.fromJson({...doc.data(), 'id': doc.id}))
          .toList();
    } catch (e) {
      debugPrint('Error getting decks: $e');
      return _getDefaultDecks();
    }
  }

  /// Get decks by type
  Future<List<DeckModel>> getDecksByType(DeckType type) async {
    try {
      final snapshot = await _firestore
          .collection('decks')
          .where('type', isEqualTo: type.value)
          .get();

      final decks = snapshot.docs
          .map((doc) => DeckModel.fromJson({...doc.data(), 'id': doc.id}))
          .toList();
      
      if (decks.isEmpty) {
        return _getDefaultDecks().where((d) => d.type == type).toList();
      }
      return decks;
    } catch (e) {
      debugPrint('Error getting decks by type: $e');
      return _getDefaultDecks().where((d) => d.type == type).toList();
    }
  }

  /// Initialize default decks
  Future<void> initializeDefaultDecks() async {
    // Default decks are now hardcoded, no need for Firebase initialization
  }

  /// Get default decks (fallback)
  List<DeckModel> _getDefaultDecks() {
    final now = DateTime.now();
    return [
      // Poker deck
      DeckModel(
        id: 'poker',
        name: 'Standard Deck',
        description: 'Classic 52-card poker deck',
        type: DeckType.poker,
        cards: getPokerDeck(),
        createdAt: now,
        updatedAt: now,
      ),
      // Guessing Categories deck
      DeckModel(
        id: 'guessing_categories',
        name: 'Guessing Categories',
        description: 'Name things in a category',
        type: DeckType.prompts,
        cards: _getGuessingCategoriesCards(),
        createdAt: now,
        updatedAt: now,
      ),
      // Act It Out deck
      DeckModel(
        id: 'act_it_out',
        name: 'Act It Out',
        description: 'Act it out silently — no talking!',
        type: DeckType.prompts,
        cards: _getActItOutCards(),
        createdAt: now,
        updatedAt: now,
      ),
      // Act It Out OR Describe It deck
      DeckModel(
        id: 'act_or_describe',
        name: 'Act It Out OR Describe It',
        description: 'Your choice — act it out or describe it!',
        type: DeckType.prompts,
        cards: _getActOrDescribeCards(),
        createdAt: now,
        updatedAt: now,
      ),
      // Describe the Word deck
      DeckModel(
        id: 'describe_word',
        name: 'Describe the Word',
        description: 'Describe it with words — no acting!',
        type: DeckType.prompts,
        cards: _getDescribeWordCards(),
        createdAt: now,
        updatedAt: now,
      ),
    ];
  }

  /// Standard poker deck
  List<String> getPokerDeck() {
    const suits = ['♠', '♥', '♦', '♣'];
    const ranks = ['A', '2', '3', '4', '5', '6', '7', '8', '9', '10', 'J', 'Q', 'K'];
    
    final cards = <String>[];
    for (var suit in suits) {
      for (var rank in ranks) {
        cards.add('$rank$suit');
      }
    }
    return cards;
  }

  /// Guessing Categories cards (~110 cards)
  List<String> _getGuessingCategoriesCards() {
    return [
      'Top US Cities',
      'Colors',
      'Animals',
      'Pokemon',
      'Song Titles',
      'Musical Instruments',
      'Mythical Creatures',
      'Superheroes',
      'Villains',
      'Cartoons',
      'Professions / Jobs',
      'Hobbies',
      'School Subjects',
      'Vacation Destinations',
      'Vehicles',
      'Body Parts',
      'Slang Words',
      'Things You Find in a House',
      'Things You Find in a Kitchen',
      'Clothing & Accessories',
      'Emotions or Feelings',
      'Holidays & Celebrations',
      'Magic Spells / Powers',
      'Weapons (Real or Fictional)',
      'Travel Items',
      'Things That Are Round',
      'Things That Are Expensive',
      'Things That Are Gross',
      'Things That Make You Happy',
      'Things That Are Scary',
      'Things You\'d Take to a Desert Island',
      'Things That Are Illegal',
      'Emotions',
      'Jobs',
      'Sports',
      'Things You Do at a Party',
      'Things You Do at Work',
      'Things You Do at School',
      'Things You Do at Home',
      'Food & Snacks',
      'Desserts',
      'Drinks',
      'Fast Food',
      'Breakfast Foods',
      'Things in a Grocery Store',
      'Things in a Kitchen',
      'Things You See in Movies',
      'Things That Stress You Out',
      'Things in a Bedroom',
      'Things in a Bathroom',
      'Things at a Hotel',
      'Random everyday purchases',
      'Bills and expenses',
      'Office supplies',
      'Candy',
      'Tools',
      'Dog breeds',
      'First date ideas',
      'Side hustles',
      'Bad Decisions',
      'Signs someone is lying',
      'Crimes',
      'Something gross',
      'Something slow',
      'Something fast',
      'Something loud',
      'Something tiny',
      'Something huge',
      'Something scary',
      'Something funny',
    ];
  }

  /// Act It Out cards (~150 cards)
  List<String> _getActItOutCards() {
    return [
      'Lion',
      'Shakespeare',
      'Running',
      'Enjoying the pool',
      'Baby',
      'Dog',
      'Cat',
      'Car',
      'Tree',
      'Eating',
      'Swimming',
      'Phone',
      'Dancing',
      'Bird',
      'Fish',
      'Cooking',
      'Sleeping',
      'Jumping',
      'Ball',
      'Bicycle',
      'Drinking',
      'Brushing teeth',
      'Waving',
      'Clapping',
      'Sneezing',
      'Laughing',
      'Throwing',
      'Kicking',
      'Elephant',
      'Guitar',
      'Painting',
      'Surfing',
      'Vacuuming',
      'Karate',
      'Hula dancing',
      'Fishing',
      'Driving a bus',
      'Ice skating',
      'Monkey',
      'Cutting hair',
      'Playing piano',
      'Sewing',
      'Juggling',
      'Climbing a ladder',
      'Rowing a boat',
      'Shoveling snow',
      'Taking a selfie',
      'Riding a horse',
      'Tying a shoe',
      'Flipping a pancake',
      'Mopping the floor',
      'Archery',
      'Astronaut',
      'Tightrope walking',
      'Brainstorming',
      'Windmill',
      'Scuba diving',
      'Conducting an orchestra',
      'Mime',
      'Chopping wood',
      'Fencing',
      'Meditating',
      'Robot',
      'Lassoing',
      'Operating a crane',
      'Panning for gold',
      'Tap dancing',
      'Weightlifting',
      'Yawning',
      'Threading a needle',
      'Balancing a checkbook',
      'Changing a tire',
      'Hawk',
      'Gecko',
      'Sprained ankle',
      'Face painting',
      'Solving a puzzle',
      'Cow',
      'Horse',
      'Bus',
      'Boat',
      'Walking',
      'Singing',
      'Reading',
      'Writing',
      'Fork',
      'Spoon',
      'Door',
      'Window',
      'Snake',
      'Butterfly',
      'Hugging',
      'Crying',
      'Pushing',
      'Pulling',
      'Stretching',
      'Sitting',
      'Standing',
      'Bouncing',
      'Twirling',
      'Shaking',
      'Kangaroo',
      'Drummer',
      'Baking',
      'Skateboarding',
      'Sweeping',
      'Boxing',
      'Ballet',
      'Gardening',
      'Flying a kite',
      'Playing soccer',
      'Zebra',
      'Penguin',
      'Washing dishes',
      'Playing violin',
      'Knitting',
      'Spinning a basketball',
      'Climbing a tree',
      'Paddleboarding',
      'Raking leaves',
      'Feeding a pet',
      'Doing laundry',
      'Playing chess',
      'Mixing a drink',
      'Time travel',
      'Magician',
      'Skydiving',
      'Welding',
      'Playing harp',
      'Falcon',
      'Jellyfish',
      'Sleepwalking',
      'Writing a poem',
      'Tuning a radio',
      'Building a sandcastle',
      'Ice fishing',
      'Breakdancing',
      'Training a dog',
      'Counting money',
      'Folding origami',
      'Playing darts',
      'Tightening a bolt',
      'Waxing a car',
      'Applying makeup',
      'Untangling a rope',
      'Watching stars',
      'Sharpening a pencil',
    ];
  }

  /// Act It Out OR Describe It cards (~150 cards)
  List<String> _getActOrDescribeCards() {
    return [
      'Wild animal',
      'Nervous',
      'Dinosaur',
      'Angry',
      'Musical instrument',
      'Dance move',
      'Scared',
      'Teacher',
      'Sneaky cat',
      'Overconfident',
      'Strict teacher',
      'Freezing cold',
      'Trying not to laugh',
      'Jealousy',
      'Hyper puppy',
      'Judgmental barista',
      'Extremely caffeinated',
      'Suspicion',
      'Proud peacock',
      'Embarrassed',
      'Nervous first-day employee',
      'Late and panicking',
      'Walking like you own the place',
      'Regret',
      'Territorial goose',
      'Smug',
      'Cocky athlete',
      'Hungover',
      'Eavesdropping',
      'Triumph',
      'Slow turtle',
      'Desperate',
      'Passive-aggressive roommate',
      'Injured but pretending you\'re fine',
      'Lying badly',
      'Awkwardness',
      'Curious monkey',
      'Suspicious',
      'Overly enthusiastic tour guide',
      'Half asleep',
      'Sneaking around',
      'Pride',
      'Angry bull',
      'Dramatically heartbroken',
      'Drama queen',
      'Exhausted',
      'Celebrating too early',
      'Sleepy sloth',
      'Annoyed but trying to be polite',
      'Know-it-all',
      'Very sick but still social',
      'Trying to impress someone',
      'Confidence',
      'Nervous mouse',
      'Shocked',
      'Conspiracy theorist',
      'Hyped up',
      'Showing off',
      'Impatience',
      'Cycling',
      'Watching TV',
      'Swimming',
      'Running',
      'Flying in a plane',
      'Sleeping',
      'Flipping pancakes',
      'Listening to music',
      'Driving a car',
      'Writing a letter',
      'Skiing',
      'Giving a haircut',
      'Drinking',
      'Typing',
      'Eating',
      'Having a snowball fight',
      'Playing the guitar',
      'Surfing',
      'Yawning',
      'Playing golf',
      'Praying',
      'Brushing teeth',
      'Showering',
      'Meditating',
      'Singing',
      'Scrolling',
      'Smoking',
      'Eating pizza',
      'Riding a horse',
      'Walking a dog',
      'Climbing a ladder',
      'Flying a plane',
      'Reading a book',
      'Typing on a keyboard',
      'Dancing ballet',
      'Throwing a ball',
      'Catching a fish',
      'Washing a car',
      'Shooting an arrow',
      'Playing guitar',
      'Drinking coffee',
      'Sleeping in bed',
      'Building a sandcastle',
      'Jumping rope',
      'Pushing a stroller',
      'Painting a wall',
      'Opening a gift',
      'Running from a monster',
      'Crying in public',
      'Waving hello',
      'Hugging a friend',
      'Cooking spaghetti',
      'Bouncing a basketball',
      'Swinging on a swing',
      'Fishing in a pond',
      'Knitting a scarf',
      'Vacuuming the floor',
      'Chasing a butterfly',
      'Riding a bike',
      'Singing in the shower',
      'Packing a suitcase',
      'Shoveling snow',
      'Walking a tightrope',
      'Playing the piano',
      'Tying shoes',
      'Blowing up a balloon',
      'Feeding a baby',
      'Scooping ice cream',
      'Brushing hair',
      'Playing soccer',
      'Clapping hands',
      'Throwing confetti',
      'Carrying groceries',
      'Juggling balls',
      'Petting a cat',
      'Drinking tea',
      'Pulling a wagon',
      'Flying a kite',
      'Riding a scooter',
      'Throwing a frisbee',
      'Catching a butterfly',
      'Reading a newspaper',
      'Washing dishes',
      'Climbing a tree',
      'Knocking on a door',
      'Hitting a pinata',
      'Sailing a boat',
    ];
  }

  /// Describe the Word cards (~100 cards)
  List<String> _getDescribeWordCards() {
    return [
      'Alarm clock',
      'Awkward silence',
      'Road trip',
      'Coffee addiction',
      'Weekend plans',
      'Group chat',
      'Traffic jam',
      'Late night snack',
      'Vacation mode',
      'Hangry',
      'Morning routine',
      'Long line',
      'Bad haircut',
      'Inside joke',
      'Running late',
      'First impression',
      'Movie night',
      'Phone battery',
      'Small talk',
      'Comfort food',
      'Rainy day',
      'Loud neighbor',
      'Broken remote',
      'Streaming binge',
      'Missed call',
      'Favorite song',
      'Party invite',
      'Morning coffee',
      'Waiting room',
      'Grocery shopping',
      'Fast food',
      'Late reply',
      'Background noise',
      'Busy schedule',
      'Free time',
      'Social media',
      'Parking lot',
      'Sleep schedule',
      'Weekend vibe',
      'Mood swing',
      'Bad connection',
      'Inside voice',
      'Happy hour',
      'Group selfie',
      'Outside voice',
      'Quiet room',
      'Early morning',
      'Long weekend',
      'Road rage',
      'Comfort zone',
      'Takeout order',
      'Wi-Fi password',
      'Phone charger',
      'Missed alarm',
      'Dead battery',
      'Loading screen',
      'Airplane mode',
      'Background music',
      'Frozen screen',
      'Wrong number',
      'Auto-correct',
      'Voice message',
      'Group email',
      'Last minute',
      'Standing ovation',
      'Bad timing',
      'Overthinking',
      'Bored out of your mind',
      'Time flies',
      'Friend zone',
      'Waiting game',
      'Daily routine',
      'Weekend getaway',
      'Quiet place',
      'Busy day',
      'Ironing board',
      'Shopping cart',
      'Rollerblades',
      'Seesaw',
      'Grandfather clock',
      'Shipwreck',
      'Bathroom scale',
      'Home movies',
      'Rocket ship',
      'Apple',
      'Car',
      'Dog',
      'Chair',
      'Book',
      'Sun',
      'Shoe',
      'Ball',
      'Tree',
      'Cup',
      'Pen',
      'Door',
      'Cat',
      'Hat',
      'Clock',
      'Flower',
      'Bike',
      'Spoon',
      'Window',
      'Lamp',
      'Bird',
      'Fish',
      'Table',
      'Phone',
      'Pizza',
      'Umbrella',
      'Compass',
      'Toothbrush',
      'Giraffe',
      'Flashlight',
      'Hammock',
      'Surfboard',
      'Elevator',
      'Telescope',
      'Briefcase',
      'Volcano',
      'Necklace',
      'Typewriter',
      'Wheelbarrow',
      'Trampoline',
      'Stopwatch',
      'Bookshelf',
      'Submarine',
      'Teacup',
      'Microscope',
      'Waterfall',
      'Billboard',
      'Lawn mower',
      'Chameleon',
      'Mirage',
      'Blueprint',
      'Fossil',
      'Corkscrew',
      'Hiccup',
      'Locket',
      'Echo',
      'Knot',
      'Spark',
      'Geyser',
    ];
  }

  // ============ Recent Cards Persistence ============

  /// Get recent cards for a specific deck
  Future<List<String>> getRecentCards(String deckId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = '$_recentCardsKeyPrefix$deckId';
      final jsonString = prefs.getString(key);
      if (jsonString == null) return [];
      final List<dynamic> decoded = jsonDecode(jsonString);
      return decoded.cast<String>();
    } catch (e) {
      debugPrint('Error loading recent cards: $e');
      return [];
    }
  }

  /// Save recent cards for a specific deck
  Future<void> saveRecentCards(String deckId, List<String> cards) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = '$_recentCardsKeyPrefix$deckId';
      await prefs.setString(key, jsonEncode(cards));
    } catch (e) {
      debugPrint('Error saving recent cards: $e');
    }
  }

  /// Clear recent cards for a specific deck
  Future<void> clearRecentCards(String deckId) async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final key = '$_recentCardsKeyPrefix$deckId';
      await prefs.remove(key);
    } catch (e) {
      debugPrint('Error clearing recent cards: $e');
    }
  }
}
