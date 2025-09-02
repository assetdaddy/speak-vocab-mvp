import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'dart:convert';

void main() {
  runApp(const SpeakVocabApp());
}

class SpeakVocabApp extends StatelessWidget {
  const SpeakVocabApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Speak Vocab',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.indigo),
        useMaterial3: true,
      ),
      home: const HomeScreen(),
    );
  }
}

class WordItem {
  final String word;
  final String meaningKo;
  final String exampleEn;
  final String exampleKo;
  final String pos;
  final int gradeLevel;

  // SRS state (in-memory for MVP)
  int box = 1; // 1..5
  DateTime dueAt = DateTime.now();
  int wrongCount = 0;
  int streak = 0;

  WordItem({
    required this.word,
    required this.meaningKo,
    required this.exampleEn,
    required this.exampleKo,
    required this.pos,
    required this.gradeLevel,
  });

  static WordItem fromCsv(List<String> row) {
    // word,meaning_ko,pos,phonics,example_en,example_ko,image_asset,audio_asset,grade_level
    return WordItem(
      word: row[0],
      meaningKo: row[1],
      pos: row[2],
      exampleEn: row[4],
      exampleKo: row[5],
      gradeLevel: int.tryParse(row[8]) ?? 1,
    );
  }
}

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<WordItem> _all = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final csv = await rootBundle.loadString('assets/words.csv');
    final rows = const LineSplitter().convert(csv).map((l) => l.split(',')).toList();
    // drop header
    final dataRows = rows.skip(1);
    final items = dataRows.map((r) => WordItem.fromCsv(r)).toList();
    setState(() {
      _all = items;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Speak Vocab (MVP)')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Words loaded: ${_all.length}', style: Theme.of(context).textTheme.titleLarge),
            const SizedBox(height: 8),
            Text('Tap Start to practice 15 new + due words (Leitner 1→5).'),
            const Spacer(),
            FilledButton(
              onPressed: () async {
                final practiced = await Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => SessionScreen(all: _all),
                  ),
                );
                if (practiced != null) {
                  setState(() {});
                }
              },
              child: const Text('Start Session'),
            ),
          ],
        ),
      ),
    );
  }
}

class SessionScreen extends StatefulWidget {
  final List<WordItem> all;
  const SessionScreen({super.key, required this.all});
  @override
  State<SessionScreen> createState() => _SessionScreenState();
}

class _SessionScreenState extends State<SessionScreen> {
  late List<WordItem> queue;
  int index = 0;
  String? feedback;

  @override
  void initState() {
    super.initState();
    queue = _buildQueue(widget.all);
  }

  List<WordItem> _buildQueue(List<WordItem> all) {
    final now = DateTime.now();
    final due = all.where((w) => !w.dueAt.isAfter(now)).toList();
    final newOnes = all.where((w) => w.box == 1 && w.streak == 0).take(15).toList();
    return [...due, ...newOnes];
  }

  void _answer(bool meaningCorrect, {int pronScore = 100}) {
    final current = queue[index];
    final nextBox = _evaluateBox(current, meaningCorrect, pronScore);
    current.box = nextBox;
    current.dueAt = DateTime.now().add(_intervalForBox(nextBox));
    if (meaningCorrect) {
      current.streak += 1;
      feedback = 'Great! → Box $nextBox';
    } else {
      current.streak = 0;
      current.wrongCount += 1;
      feedback = 'Let’s try again soon.';
    }

    // Reinsert if wrong (spaced in same session)
    if (!meaningCorrect) {
      final insertAt = (index + 3).clamp(0, queue.length);
      queue.insert(insertAt, current);
    }

    setState(() {
      index += 1;
      if (index >= queue.length) {
        Navigator.pop(context, true);
      }
    });
  }

  int _evaluateBox(WordItem w, bool meaningCorrect, int pronScore) {
    if (!meaningCorrect || pronScore < 60) {
      return (w.box > 1) ? w.box - 1 : 1;
    } else {
      return (w.box < 5) ? w.box + 1 : 5;
    }
  }

  Duration _intervalForBox(int box) {
    switch (box) {
      case 1: return const Duration(hours: 0); // same session
      case 2: return const Duration(days: 1);
      case 3: return const Duration(days: 3);
      case 4: return const Duration(days: 7);
      case 5: return const Duration(days: 14);
      default: return const Duration(days: 1);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (index >= queue.length) {
      return const Scaffold(body: Center(child: Text('Session done!')));
    }
    final item = queue[index];
    return Scaffold(
      appBar: AppBar(title: const Text('Practice')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Card ${index + 1}/${queue.length}', style: Theme.of(context).textTheme.titleMedium),
            const SizedBox(height: 12),
            Card(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(item.word, style: Theme.of(context).textTheme.headlineMedium),
                    const SizedBox(height: 8),
                    Text(item.exampleEn),
                    Text('(${item.exampleKo})', style: const TextStyle(color: Colors.black54)),
                    const SizedBox(height: 16),
                    Wrap(
                      spacing: 12,
                      children: [
                        FilledButton(onPressed: () => _answer(true), child: const Text('I knew it')),
                        OutlinedButton(onPressed: () => _answer(false), child: const Text('I missed it')),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            if (feedback != null) Text(feedback!, style: const TextStyle(color: Colors.green)),
            const Spacer(),
            Text('Hint: ${item.meaningKo}'),
          ],
        ),
      ),
    );
  }
}