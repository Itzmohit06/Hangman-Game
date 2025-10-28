import 'package:flutter/material.dart';
import 'dart:math';
import 'dart:async';



enum GameMode { classic, speed, hintMaster }

class WordDatabase {
  static final Map<String, List<Map<String, String>>> words = {
    'Food': [
      {'word': 'PIZZA', 'hint': 'Italian dish with dough, cheese, and toppings'},
      {'word': 'BURGER', 'hint': 'Meat patty in a bun'},
      {'word': 'PASTA', 'hint': 'Italian noodles with sauce'},
      {'word': 'SANDWICH', 'hint': 'Food between two slices of bread'},
      {'word': 'SALAD', 'hint': 'Fresh vegetables mixed together'},
    ],
    'Fruits': [
      {'word': 'APPLE', 'hint': 'Red or green crunchy fruit'},
      {'word': 'BANANA', 'hint': 'Yellow curved fruit'},
      {'word': 'ORANGE', 'hint': 'Citrus fruit with orange color'},
      {'word': 'GRAPE', 'hint': 'Small round fruit in bunches'},
      {'word': 'STRAWBERRY', 'hint': 'Red berry with seeds on outside'},
    ],
    'Vegetables': [
      {'word': 'CARROT', 'hint': 'Orange root vegetm able'},
      {'word': 'TOMATO', 'hint': 'Red fruit often used as vegetable'},
      {'word': 'POTATO', 'hint': 'Brown root vegetable'},
      {'word': 'ONION', 'hint': 'White vegetable that makes you cry'},
      {'word': 'CABBAGE', 'hint': 'Green leafy vegetable'},
    ],
    'Birds': [
      {'word': 'EAGLE', 'hint': 'Large bird of prey'},
      {'word': 'PENGUIN', 'hint': 'Black and white bird that can\'t fly'},
      {'word': 'PARROT', 'hint': 'Colorful bird that can talk'},
      {'word': 'OWL', 'hint': 'Nocturnal bird with big eyes'},
      {'word': 'PEACOCK', 'hint': 'Bird with beautiful colorful tail'},
    ],
    'Countries': [
      {'word': 'INDIA', 'hint': 'Country with Taj Mahal'},
      {'word': 'JAPAN', 'hint': 'Island country in Asia'},
      {'word': 'FRANCE', 'hint': 'European country with Eiffel Tower'},
      {'word': 'CANADA', 'hint': 'North American country with maple leaf'},
      {'word': 'AUSTRALIA', 'hint': 'Island continent down under'},
    ],
    'Cars': [
      {'word': 'FERRARI', 'hint': 'Italian red sports car'},
      {'word': 'BMW', 'hint': 'German luxury car brand'},
      {'word': 'TOYOTA', 'hint': 'Japanese car manufacturer'},
      {'word': 'FORD', 'hint': 'American car company'},
      {'word': 'HONDA', 'hint': 'Japanese car and motorcycle maker'},
    ],
  };

  static Map<String, String> getRandomWord() {
    final categories = words.keys.toList();
    final category = categories[Random().nextInt(categories.length)];
    final categoryWords = words[category]!;
    final wordData = categoryWords[Random().nextInt(categoryWords.length)];
    return {
      'word': wordData['word']!,
      'category': category,
      'hint': wordData['hint']!,
    };
  }
}

void main() {
  runApp(const HangmanApp());
}

class HangmanApp extends StatelessWidget {
  const HangmanApp({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Hangman with a Twist',
      theme: ThemeData(
        primarySwatch: Colors.deepPurple,
        scaffoldBackgroundColor: const Color(0xFFF5F5F5),
        fontFamily: 'Roboto',
      ),
      home: const HangmanGame(),
      debugShowCheckedModeBanner: false,
    );
  }
}

class HangmanGame extends StatefulWidget {
  const HangmanGame({Key? key}) : super(key: key);

  @override
  State<HangmanGame> createState() => _HangmanGameState();
}

class _HangmanGameState extends State<HangmanGame> with SingleTickerProviderStateMixin {
  // Game state
  String currentWord = "PIZZA";
  String currentCategory = "Food";
  Set<String> guessedLetters = {};
  List<String> wrongGuesses = [];
  List<Map<String, dynamic>> wrongGuessesHistory = []; // Enhanced history with timestamps
  int maxWrongGuesses = 6;
  bool hasUsedUndo = false;
  bool gameOver = false;
  bool won = false;
  
  // Smart hint system with preloaded hints
  int hintsUsed = 0;
  int maxHints = 3;
  String currentHint = "";
  bool hintAvailable = true;
  List<String> preloadedHints = []; // FIFO queue for hints
  List<String> usedHints = []; // Track used hints for reference
  
  // Speed-based scoring
  DateTime? gameStartTime;
  int currentScore = 0;
  int streakCount = 0;
  int totalGamesPlayed = 0;
  int totalScore = 0;
  Timer? gameTimer;
  int gameTimeSeconds = 0;
  
  // Game modes
  GameMode currentMode = GameMode.classic;

  late AnimationController _shakeController;
  late Animation<double> _shakeAnimation;

  @override
  void initState() {
    super.initState();
    _shakeController = AnimationController(
      duration: const Duration(milliseconds: 500),
      vsync: this,
    );
    _shakeAnimation = Tween<double>(begin: 0, end: 10).animate(
      CurvedAnimation(parent: _shakeController, curve: Curves.elasticIn),
    );
    _startNewGame();
  }

  @override
  void dispose() {
    _shakeController.dispose();
    gameTimer?.cancel();
    super.dispose();
  }

  void _startNewGame() {
    final wordData = WordDatabase.getRandomWord();
    setState(() {
      currentWord = wordData['word']!;
      currentCategory = wordData['category']!;
      currentHint = wordData['hint']!;
      guessedLetters.clear();
      wrongGuesses.clear();
      wrongGuessesHistory.clear();
      hasUsedUndo = false;
      gameOver = false;
      won = false;
      hintsUsed = 0;
      hintAvailable = true;
      currentScore = 0;
      gameStartTime = DateTime.now();
      gameTimeSeconds = 0;
      usedHints.clear();
    });
    
    _generatePreloadedHints();
    _startTimer();
  }

  void _generatePreloadedHints() {
    preloadedHints.clear();
    
    // Generate hints based on current game mode and difficulty
    switch (currentMode) {
      case GameMode.classic:
        _generateClassicHints();
        break;
      case GameMode.speed:
        _generateSpeedHints();
        break;
      case GameMode.hintMaster:
        _generateHintMasterHints();
        break;
    }
  }

  void _generateClassicHints() {
    // Classic mode: 3 progressive hints
    preloadedHints.addAll([
      currentHint, // Category-based hint
      _generateLetterFrequencyHint(),
      _generatePatternHint(),
    ]);
  }

  void _generateSpeedHints() {
    // Speed mode: 1 quick hint
    preloadedHints.add(currentHint);
  }

  void _generateHintMasterHints() {
    // Hint Master mode: 5 comprehensive hints
    preloadedHints.addAll([
      currentHint, // Category-based hint
      _generateLetterFrequencyHint(),
      _generatePatternHint(),
      _generateVowelHint(),
      _generateConsonantHint(),
    ]);
  }

  String _generateLetterFrequencyHint() {
    final letterCounts = <String, int>{};
    for (final char in currentWord.split('')) {
      if (char != ' ') {
        letterCounts[char] = (letterCounts[char] ?? 0) + 1;
      }
    }
    final mostCommon = letterCounts.entries
        .where((e) => !guessedLetters.contains(e.key))
        .toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    
    if (mostCommon.isNotEmpty) {
      return 'Most common letter: ${mostCommon.first.key} (${mostCommon.first.value}x)';
    }
    return 'Try common letters like E, A, R, S, T';
  }

  String _generatePatternHint() {
    final revealedLetters = currentWord.split('').map((char) => 
        guessedLetters.contains(char) ? char : '_').join(' ');
    return 'Pattern: $revealedLetters (${currentWord.length} letters)';
  }

  String _generateVowelHint() {
    final vowels = ['A', 'E', 'I', 'O', 'U'];
    final wordVowels = vowels.where((v) => currentWord.contains(v)).toList();
    if (wordVowels.isNotEmpty) {
      return 'Contains vowels: ${wordVowels.join(', ')}';
    }
    return 'No vowels in this word';
  }

  String _generateConsonantHint() {
    final consonants = currentWord.split('').where((c) => 
        !['A', 'E', 'I', 'O', 'U'].contains(c) && c != ' ').toList();
    final uniqueConsonants = consonants.toSet().toList();
    if (uniqueConsonants.length <= 3) {
      return 'Main consonants: ${uniqueConsonants.join(', ')}';
    }
    return 'Try common consonants: R, S, T, L, N';
  }

  void _startTimer() {
    gameTimer?.cancel();
    gameTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (!gameOver) {
        setState(() {
          gameTimeSeconds++;
        });
      }
    });
  }

  void _useHint() {
    if (!hintAvailable || hintsUsed >= maxHints || gameOver || preloadedHints.isEmpty) return;
    
    // Get hint from FIFO queue
    String hintToShow = preloadedHints.removeAt(0); // FIFO: remove first (oldest)
    usedHints.add(hintToShow);
    
    setState(() {
      hintsUsed++;
      hintAvailable = hintsUsed < maxHints && preloadedHints.isNotEmpty;
      // Deduct points for using hint
      currentScore = (currentScore * 0.8).round();
    });
    
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                const Icon(Icons.lightbulb, color: Colors.white),
                const SizedBox(width: 8),
                Text('Hint ${hintsUsed}/$maxHints'),
              ],
            ),
            const SizedBox(height: 4),
            Text(hintToShow),
          ],
        ),
        backgroundColor: Colors.blue,
        duration: const Duration(seconds: 4),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
      ),
    );
  }

  String _getSmartHint() {
    if (hintsUsed == 0) {
      return currentHint;
    } else if (hintsUsed == 1) {
      // Show letter frequency hint
      final letterCounts = <String, int>{};
      for (final char in currentWord.split('')) {
        if (char != ' ') {
          letterCounts[char] = (letterCounts[char] ?? 0) + 1;
        }
      }
      final mostCommon = letterCounts.entries
          .where((e) => !guessedLetters.contains(e.key))
          .toList()
        ..sort((a, b) => b.value.compareTo(a.value));
      
      if (mostCommon.isNotEmpty) {
        return 'Most common letter: ${mostCommon.first.key} (${mostCommon.first.value}x)';
      }
    } else if (hintsUsed == 2) {
      // Show word length and pattern hint
      final revealedLetters = currentWord.split('').where((char) => 
          guessedLetters.contains(char) || char == ' ').join('');
      return 'Pattern: ${revealedLetters.replaceAll(' ', ' ')} (${currentWord.length} letters)';
    }
    return currentHint;
  }

  int _calculateScore() {
    if (!won) return 0;
    
    int baseScore = currentWord.length * 10;
    int timeBonus = max(0, 60 - gameTimeSeconds) * 2;
    int streakBonus = streakCount * 5;
    int hintPenalty = hintsUsed * 20;
    int wrongPenalty = wrongGuesses.length * 5;
    
    return baseScore + timeBonus + streakBonus - hintPenalty - wrongPenalty;
  }

  void _guessLetter(String letter) {
    if (gameOver || guessedLetters.contains(letter)) return;

    setState(() {
      guessedLetters.add(letter);

      if (!currentWord.contains(letter)) {
        wrongGuesses.add(letter);
        wrongGuessesHistory.add({
          'letter': letter,
          'timestamp': DateTime.now(),
          'gameTime': gameTimeSeconds,
          'position': wrongGuesses.length,
        });
        _shakeController.forward(from: 0);
        streakCount = 0; // Reset streak on wrong guess

        if (wrongGuesses.length >= maxWrongGuesses) {
          gameOver = true;
          won = false;
          gameTimer?.cancel();
        }
      } else {
        // Add points for correct guess
        int letterCount = currentWord.split('').where((c) => c == letter).length;
        currentScore += letterCount * 10;
        
        // Check if won
        bool allGuessed = currentWord.split('').every((char) =>
        guessedLetters.contains(char) || char == ' '
        );
        if (allGuessed) {
          gameOver = true;
          won = true;
          streakCount++;
          totalGamesPlayed++;
          currentScore = _calculateScore();
          totalScore += currentScore;
          gameTimer?.cancel();
        }
      }
    });
  }

  void _undoLastGuess() {
    if (wrongGuesses.isEmpty || hasUsedUndo || gameOver) return;

    String lastWrong = wrongGuesses.last; // Get the last wrong guess before removing
    
    setState(() {
      wrongGuesses.removeLast();
      wrongGuessesHistory.removeLast(); // Remove from enhanced history too
      guessedLetters.remove(lastWrong);
      hasUsedUndo = true;
      // Restore some points for undoing
      currentScore += 5;
    });

    // Enhanced visual feedback
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Row(
          children: [
            const Icon(Icons.undo, color: Colors.white),
            const SizedBox(width: 8),
            Text('Undo used! "$lastWrong" taken back.'),
          ],
        ),
        backgroundColor: Colors.orange,
        duration: const Duration(seconds: 3),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(10),
        ),
      ),
    );

    // Trigger shake animation for visual feedback
    _shakeController.forward(from: 0).then((_) {
      _shakeController.reverse();
    });
  }

  void _resetGame() {
    gameTimer?.cancel();
    _startNewGame();
  }

  String _getDisplayWord() {
    return currentWord.split('').map((char) {
      if (char == ' ') return ' ';
      return guessedLetters.contains(char) ? char : '_';
    }).join(' ');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Smart Hangman'),
        centerTitle: true,
        elevation: 0,
        backgroundColor: Colors.deepPurple,
        actions: [
          // Timer Display
          Container(
            margin: const EdgeInsets.only(right: 8),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: Colors.white.withOpacity(0.3)),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.timer,
                  color: Colors.white,
                  size: 18,
                ),
                const SizedBox(width: 6),
                Text(
                  '${gameTimeSeconds}s',
                  style: const TextStyle(
                    color: Colors.white,
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                ),
              ],
            ),
          ),
          // Settings Menu
          PopupMenuButton<GameMode>(
            icon: const Icon(Icons.settings),
            onSelected: (GameMode mode) {
              setState(() {
                currentMode = mode;
                if (mode == GameMode.speed) {
                  maxHints = 1;
                } else if (mode == GameMode.hintMaster) {
                  maxHints = 5;
                } else {
                  maxHints = 3;
                }
                // Regenerate hints for new mode
                _generatePreloadedHints();
                hintsUsed = 0;
                hintAvailable = true;
              });
            },
            itemBuilder: (BuildContext context) => [
              const PopupMenuItem(
                value: GameMode.classic,
                child: Text('Classic Mode'),
              ),
              const PopupMenuItem(
                value: GameMode.speed,
                child: Text('Speed Mode'),
              ),
              const PopupMenuItem(
                value: GameMode.hintMaster,
                child: Text('Hint Master'),
              ),
            ],
          ),
        ],
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12.0),
          child: Column(
            children: [
              // Hangman Canvas - Compact
              Expanded(
                flex: 3,
                child: _buildHangmanCanvas(),
              ),
              
              const SizedBox(height: 12),
              
              // Word Display - Compact
              _buildWordDisplayCompact(),
              
              const SizedBox(height: 12),
              
              // Stats Row - Compact
              _buildStatsRowCompact(),
              
              const SizedBox(height: 12),
              
              // Keyboard - Compact
              Expanded(
                flex: 3,
                child: _buildKeyboardCompact(),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildHangmanCanvas() {
    bool canUseHint = hintAvailable && hintsUsed < maxHints && !gameOver;
    
    return AnimatedBuilder(
      animation: _shakeAnimation,
      builder: (context, child) {
        return Transform.translate(
          offset: Offset(_shakeAnimation.value * sin(wrongGuesses.length * pi), 0),
          child: Container(
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.1),
                  blurRadius: 8,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Stack(
              children: [
                // Hangman drawing
                CustomPaint(
                  painter: HangmanPainter(wrongGuesses.length),
                  size: const Size(double.infinity, double.infinity),
                ),
                // Score and Hint icons in top right corner (vertical)
                Positioned(
                  top: 12,
                  right: 12,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      // Score icon
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: Colors.deepPurple.withOpacity(0.1),
                          borderRadius: BorderRadius.circular(15),
                          border: Border.all(color: Colors.deepPurple.withOpacity(0.3)),
                        ),
                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Icon(
                              Icons.star,
                              color: Colors.deepPurple,
                              size: 16,
                            ),
                            const SizedBox(width: 4),
                            Text(
                              '$currentScore',
                              style: const TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: Colors.deepPurple,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 8),
                      // Hint icon
                      GestureDetector(
                        onTap: canUseHint ? _showHintDialog : null,
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                          decoration: BoxDecoration(
                            color: canUseHint ? Colors.blue.withOpacity(0.1) : Colors.grey.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(15),
                            border: Border.all(
                              color: canUseHint ? Colors.blue.withOpacity(0.3) : Colors.grey.withOpacity(0.3),
                            ),
                          ),
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                Icons.lightbulb,
                                color: canUseHint ? Colors.blue : Colors.grey,
                                size: 16,
                              ),
                              const SizedBox(width: 4),
                              Text(
                                '${maxHints - hintsUsed}',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: canUseHint ? Colors.blue : Colors.grey,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildWordDisplayCompact() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 6,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            currentCategory,
            style: const TextStyle(
              fontSize: 12,
              fontWeight: FontWeight.w500,
              color: Colors.grey,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            _getDisplayWord(),
            style: const TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              letterSpacing: 3,
              color: Colors.deepPurple,
            ),
            textAlign: TextAlign.center,
          ),
          if (gameOver) ...[
            const SizedBox(height: 8),
            Text(
              won ? '🎉 You Won!' : '💀 Game Over!',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: won ? Colors.green : Colors.red,
              ),
            ),
            if (won) ...[
              const SizedBox(height: 4),
              Text(
                'Score: $currentScore',
                style: const TextStyle(fontSize: 14, color: Colors.deepPurple),
              ),
            ],
            if (!won) ...[
              const SizedBox(height: 4),
              Text(
                'Word: $currentWord',
                style: const TextStyle(fontSize: 14, color: Colors.grey),
              ),
            ],
            const SizedBox(height: 8),
            ElevatedButton.icon(
              onPressed: _resetGame,
              icon: const Icon(Icons.refresh, size: 16),
              label: const Text('Play Again'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.deepPurple,
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(20),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildWordDisplay() {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 30),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        children: [
          Text(
            currentCategory,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w500,
              color: Colors.grey,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            _getDisplayWord(),
            style: const TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.bold,
              letterSpacing: 4,
              color: Colors.deepPurple,
            ),
            textAlign: TextAlign.center,
          ),
          if (gameOver) ...[
            const SizedBox(height: 20),
            Text(
              won ? '🎉 You Won!' : '💀 Game Over!',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: won ? Colors.green : Colors.red,
              ),
            ),
            if (won) ...[
              const SizedBox(height: 10),
              Text(
                'Score: $currentScore points',
                style: const TextStyle(fontSize: 18, color: Colors.deepPurple),
              ),
              Text(
                'Time: ${gameTimeSeconds}s',
                style: const TextStyle(fontSize: 16, color: Colors.grey),
              ),
            ],
            if (!won) ...[
              const SizedBox(height: 10),
              Text(
                'Word was: $currentWord',
                style: const TextStyle(fontSize: 18, color: Colors.grey),
              ),
            ],
            const SizedBox(height: 20),
            ElevatedButton.icon(
              onPressed: _resetGame,
              icon: const Icon(Icons.refresh),
              label: const Text('Play Again'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.deepPurple,
                padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 15),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(30),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }



  Widget _buildWrongGuessesHistory() {
    if (wrongGuesses.isEmpty) {
      return const SizedBox.shrink();
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.red.shade50,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: Colors.red.shade200, width: 1),
        boxShadow: [
          BoxShadow(
            color: Colors.red.withOpacity(0.1),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.history, color: Colors.red.shade600, size: 20),
              const SizedBox(width: 8),
              Text(
                'Recent Wrong Guesses',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.red.shade700,
                ),
              ),
              const Spacer(),
              if (wrongGuesses.isNotEmpty && !hasUsedUndo && !gameOver)
                GestureDetector(
                  onTap: _undoLastGuess,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: Colors.orange.shade100,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.orange.shade300),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.undo, color: Colors.orange.shade700, size: 16),
                        const SizedBox(width: 4),
                        Text(
                          'Undo',
                          style: TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.w600,
                            color: Colors.orange.shade700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: wrongGuessesHistory.reversed.take(5).map((guessData) {
              int index = wrongGuessesHistory.length - wrongGuessesHistory.indexOf(guessData) - 1;
              String letter = guessData['letter'];
              int gameTime = guessData['gameTime'];
              return Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: Colors.red.shade100,
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.red.shade300),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      letter,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.red.shade700,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: Colors.red.shade200,
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: Text(
                        '#${index + 1}',
                        style: TextStyle(
                          fontSize: 10,
                          fontWeight: FontWeight.bold,
                          color: Colors.red.shade800,
                        ),
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      '${gameTime}s',
                      style: TextStyle(
                        fontSize: 10,
                        color: Colors.red.shade600,
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
          if (wrongGuessesHistory.length > 5) ...[
            const SizedBox(height: 8),
            Text(
              '${wrongGuessesHistory.length - 5} more wrong guesses...',
              style: TextStyle(
                fontSize: 12,
                fontStyle: FontStyle.italic,
                color: Colors.red.shade600,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildStatsRowCompact() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        _buildStatCardCompact(
          'Wrong',
          '${wrongGuesses.length}/$maxWrongGuesses',
          Colors.red,
          Icons.close,
        ),
        _buildStatCardCompact(
          'Correct',
          '${guessedLetters.where((l) => currentWord.contains(l)).length}',
          Colors.green,
          Icons.check,
        ),
        _buildStatCardCompact(
          'Undo',
          hasUsedUndo ? 'Used' : 'Available',
          hasUsedUndo ? Colors.grey : Colors.orange,
          Icons.undo,
        ),
      ],
    );
  }

  Widget _buildStatsRow() {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [
        _buildStatCard(
          'Wrong',
          '${wrongGuesses.length}/$maxWrongGuesses',
          Colors.red,
          Icons.close,
        ),
        _buildStatCard(
          'Correct',
          '${guessedLetters.where((l) => currentWord.contains(l)).length}',
          Colors.green,
          Icons.check,
        ),
        _buildStatCard(
          'Undo',
          hasUsedUndo ? 'Used' : 'Available',
          hasUsedUndo ? Colors.grey : Colors.orange,
          Icons.undo,
        ),
      ],
    );
  }

  Widget _buildStatCardCompact(String label, String value, Color color, IconData icon) {
    bool isUndo = label == 'Undo';
    bool canUndo = isUndo && !hasUsedUndo && wrongGuesses.isNotEmpty && !gameOver;
    
    return GestureDetector(
      onTap: isUndo && canUndo ? _undoLastGuess : null,
      child: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(10),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 4,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, color: color, size: 16),
            const SizedBox(height: 3),
            Text(
              label,
              style: const TextStyle(fontSize: 9, color: Colors.grey),
            ),
            Text(
              value,
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatCard(String label, String value, Color color, IconData icon) {
    bool isUndo = label == 'Undo';
    bool canUndo = isUndo && !hasUsedUndo && wrongGuesses.isNotEmpty && !gameOver;
    
    return GestureDetector(
      onTap: isUndo && canUndo ? _undoLastGuess : null,
      child: Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(15),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.05),
              blurRadius: 5,
              offset: const Offset(0, 2),
            ),
          ],
        ),
        child: Column(
          children: [
            Icon(icon, color: color, size: 24),
            const SizedBox(height: 5),
            Text(
              label,
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
            Text(
              value,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }



  void _showHintDialog() {
    showDialog(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: Row(
            children: [
              Icon(Icons.lightbulb, color: Colors.blue),
              const SizedBox(width: 8),
              Text('Hints (${currentMode.name.toUpperCase()})'),
            ],
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Used: $hintsUsed/$maxHints',
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              if (preloadedHints.isNotEmpty) ...[
                Text(
                  'Available Hints:',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: Colors.blue.shade700,
                  ),
                ),
                const SizedBox(height: 8),
                ...preloadedHints.asMap().entries.map((entry) {
                  int index = entry.key;
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        Container(
                          width: 24,
                          height: 24,
                          decoration: BoxDecoration(
                            color: Colors.blue.shade100,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Center(
                            child: Text(
                              '${index + 1}',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: Colors.blue.shade700,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            entry.value,
                            style: const TextStyle(fontSize: 14),
                          ),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ],
              if (usedHints.isNotEmpty) ...[
                const SizedBox(height: 16),
                Text(
                  'Used Hints:',
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    color: Colors.grey.shade600,
                  ),
                ),
                const SizedBox(height: 8),
                ...usedHints.asMap().entries.map((entry) {
                  int index = entry.key;
                  return Padding(
                    padding: const EdgeInsets.symmetric(vertical: 4),
                    child: Row(
                      children: [
                        Container(
                          width: 24,
                          height: 24,
                          decoration: BoxDecoration(
                            color: Colors.grey.shade200,
                            borderRadius: BorderRadius.circular(12),
                          ),
                          child: Center(
                            child: Text(
                              '${index + 1}',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.bold,
                                color: Colors.grey.shade600,
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Text(
                            entry.value,
                            style: TextStyle(
                              fontSize: 14,
                              color: Colors.grey.shade600,
                            ),
                          ),
                        ),
                        Icon(
                          Icons.check_circle,
                          size: 16,
                          color: Colors.grey.shade600,
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ],
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('Close'),
            ),
            if (hintAvailable && hintsUsed < maxHints && !gameOver)
              ElevatedButton.icon(
                onPressed: () {
                  Navigator.of(context).pop();
                  _useHint();
                },
                icon: const Icon(Icons.lightbulb),
                label: const Text('Use Hint'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.blue,
                ),
              ),
          ],
        );
      },
    );
  }

  Widget _buildUndoButton() {
    bool canUndo = !hasUsedUndo && wrongGuesses.isNotEmpty && !gameOver;

    return Center(
      child: ElevatedButton.icon(
        onPressed: canUndo ? _undoLastGuess : null,
        icon: const Icon(Icons.undo),
        label: Text(hasUsedUndo ? 'Undo Used' : 'Undo Last Mistake'),
        style: ElevatedButton.styleFrom(
          backgroundColor: canUndo ? Colors.orange : Colors.grey,
          padding: const EdgeInsets.symmetric(horizontal: 30, vertical: 15),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(30),
          ),
        ),
      ),
    );
  }

  Widget _buildKeyboardCompact() {
    const String row1 = 'QWERTYUIOP';
    const String row2 = 'ASDFGHJKL';
    const String row3 = 'ZXCVBNM';

    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        _buildKeyboardRowCompact(row1),
        const SizedBox(height: 4),
        _buildKeyboardRowCompact(row2),
        const SizedBox(height: 4),
        _buildKeyboardRowCompact(row3),
      ],
    );
  }

  Widget _buildKeyboard() {
    const String row1 = 'QWERTYUIOP';
    const String row2 = 'ASDFGHJKL';
    const String row3 = 'ZXCVBNM';

    return Column(
      children: [
        _buildKeyboardRow(row1),
        const SizedBox(height: 8),
        _buildKeyboardRow(row2),
        const SizedBox(height: 8),
        _buildKeyboardRow(row3),
      ],
    );
  }

  Widget _buildKeyboardRowCompact(String letters) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: letters.split('').map((letter) {
        bool isGuessed = guessedLetters.contains(letter);
        bool isWrong = wrongGuesses.contains(letter);
        bool isCorrect = isGuessed && !isWrong;

        return Flexible(
          child: Padding(
            padding: const EdgeInsets.all(1.5),
            child: InkWell(
              onTap: () => _guessLetter(letter),
              child: Container(
                height: 32,
                decoration: BoxDecoration(
                  color: isCorrect
                      ? Colors.green.shade100
                      : isWrong
                      ? Colors.red.shade100
                      : Colors.white,
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(
                    color: isCorrect
                        ? Colors.green
                        : isWrong
                        ? Colors.red
                        : Colors.grey.shade300,
                    width: 1.5,
                  ),
                ),
                child: Center(
                  child: Text(
                    letter,
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: isGuessed ? Colors.grey : Colors.black87,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _buildKeyboardRow(String letters) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: letters.split('').map((letter) {
        bool isGuessed = guessedLetters.contains(letter);
        bool isWrong = wrongGuesses.contains(letter);
        bool isCorrect = isGuessed && !isWrong;

        return Flexible(
          child: Padding(
            padding: const EdgeInsets.all(2.0),
            child: InkWell(
              onTap: () => _guessLetter(letter),
              child: Container(
                width: 30,
                height: 40,
                decoration: BoxDecoration(
                  color: isCorrect
                      ? Colors.green.shade100
                      : isWrong
                      ? Colors.red.shade100
                      : Colors.white,
                  borderRadius: BorderRadius.circular(8),
                  border: Border.all(
                    color: isCorrect
                        ? Colors.green
                        : isWrong
                        ? Colors.red
                        : Colors.grey.shade300,
                    width: 2,
                  ),
                ),
                child: Center(
                  child: Text(
                    letter,
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: isGuessed ? Colors.grey : Colors.black87,
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }
}

class HangmanPainter extends CustomPainter {
  final int wrongCount;

  HangmanPainter(this.wrongCount);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.black87
      ..strokeWidth = 4
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round;

    final double centerX = size.width / 2;
    final double baseY = size.height * 0.85;

    // Base
    canvas.drawLine(
      Offset(centerX - 60, baseY),
      Offset(centerX + 60, baseY),
      paint,
    );

    if (wrongCount >= 1) {
      // Vertical pole
      canvas.drawLine(
        Offset(centerX - 40, baseY),
        Offset(centerX - 40, baseY - 180),
        paint,
      );
    }

    if (wrongCount >= 2) {
      // Top horizontal beam
      canvas.drawLine(
        Offset(centerX - 40, baseY - 180),
        Offset(centerX + 40, baseY - 180),
        paint,
      );
    }

    if (wrongCount >= 3) {
      // Rope
      canvas.drawLine(
        Offset(centerX + 40, baseY - 180),
        Offset(centerX + 40, baseY - 140),
        paint,
      );
    }

    if (wrongCount >= 4) {
      // Head
      canvas.drawCircle(
        Offset(centerX + 40, baseY - 120),
        20,
        paint,
      );
    }

    if (wrongCount >= 5) {
      // Body
      canvas.drawLine(
        Offset(centerX + 40, baseY - 100),
        Offset(centerX + 40, baseY - 40),
        paint,
      );

      // Arms
      canvas.drawLine(
        Offset(centerX + 40, baseY - 80),
        Offset(centerX + 20, baseY - 60),
        paint,
      );
      canvas.drawLine(
        Offset(centerX + 40, baseY - 80),
        Offset(centerX + 60, baseY - 60),
        paint,
      );
    }

    if (wrongCount >= 6) {
      // Legs
      canvas.drawLine(
        Offset(centerX + 40, baseY - 40),
        Offset(centerX + 20, baseY - 10),
        paint,
      );
      canvas.drawLine(
        Offset(centerX + 40, baseY - 40),
        Offset(centerX + 60, baseY - 10),
        paint,
      );
    }
  }

  @override
  bool shouldRepaint(HangmanPainter oldDelegate) {
    return oldDelegate.wrongCount != wrongCount;
  }
}