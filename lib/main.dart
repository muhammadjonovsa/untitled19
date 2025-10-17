// Puzzle Explorer - single-file Flutter game
// Muallif: ChatGPT (Sizning iltimosingizga binoan)
// Izoh: Bu faylni `main.dart` deb saqlang va Flutter loyihasida ishlating.
// Ko'rsatma: pubspec.yaml'da assets bo'limiga rasm/sound qo'shishingiz mumkin, ammo o'yin rasmlar kerak emas - hammasi chizmalar bilan.

import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';

void main() {
  runApp(const PuzzleExplorer());
}

class PuzzleExplorer extends StatelessWidget {
  const PuzzleExplorer({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Puzzle Explorer',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primarySwatch: Colors.indigo,
        scaffoldBackgroundColor: const Color(0xFFF6F7FB),
      ),
      home: const TitlePage(),
    );
  }
}

// -------------------- TITLE / MENU PAGE --------------------
class TitlePage extends StatelessWidget {
  const TitlePage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
            const Spacer(),
        const Icon(Icons.explore, size: 96),
        const SizedBox(height: 16),
        const Text('Puzzle Explorer', style: TextStyle(fontSize: 36, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 24.0),
          child: Text(
            'Kichik sarguzasht va mantiqiy jumboqlar: xaritani kashf eting, jumboqlarni yeching va sirli xazinani toping.',
            textAlign: TextAlign.center,
          ),
        ),
        const Spacer(),
        Padding(
            padding: const EdgeInsets.symmetric(horizontal: 32.0),
            child: Column(children: [
                ElevatedButton(
                onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const GamePage())),
        child: Padding(padding: const EdgeInsets.all(12.0), child: const Text('Yangi oyin boshlash')),
        ),
          const SizedBox(height: 12),
          OutlinedButton(
            onPressed: () => Navigator.of(context).push(MaterialPageRoute(builder: (_) => const HowToPage())),
            child: const Padding(padding: EdgeInsets.all(12.0), child: Text('Qanday oynash kerak')),
            ),
                ]),
          ),
          const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}

class HowToPage extends StatelessWidget {
  const HowToPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Qanday oynash kerak')),
      body: Padding(
      padding: const EdgeInsets.all(16.0),
        child: SingleChildScrollView(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: const [
            Text('Maqsad:', style: TextStyle(fontWeight: FontWeight.bold)),
            SizedBox(height: 8),
            Text('Xaritani kashf eting, jumboqlarni yeching, eshiklarni oching va xazinani toping.'),
            SizedBox(height: 12),
            Text('Kontroller:', style: TextStyle(fontWeight: FontWeight.bold)),
            SizedBox(height: 8),
            Text('Ekrandagi virtual tugmalardan foydalaning yoki ekranni chertib belgilarni boshqaring.'),
            SizedBox(height: 12),
            Text('Jumboqlar:', style: TextStyle(fontWeight: FontWeight.bold)),
            SizedBox(height: 8),
            Text('Har bir zonada sizni turli hal qilinadigan mini-jumboqlar kutadi — kodlarni topish, plata toldirish, slaydlar va boshqalar.'),
            SizedBox(height: 12),
            Text('Maslahat:', style: TextStyle(fontWeight: FontWeight.bold)),
            SizedBox(height: 8),
            Text('Xarita va inventar sizga yordam beradi. Inventarda topgan buyumlar jumboqlarni yechishda ishlatiladi.'),
          ]),
        ),
      ),
    );
  }
}

// -------------------- GAME PAGE --------------------
class GamePage extends StatefulWidget {
  const GamePage({super.key});

  @override
  State<GamePage> createState() => _GamePageState();
}

enum TileType { floor, wall, doorLocked, doorOpen, goal, puzzle }

class MapTile {
  TileType type;
  bool visited;
  MapTile(this.type, {this.visited = false});
}

class _GamePageState extends State<GamePage> with TickerProviderStateMixin {
  static const int rows = 9;
  static const int cols = 9;
  late List<List<MapTile>> map;
  late Player player;
  String message = 'Xush kelibsiz!';
  final Random rng = Random();
  int score = 0;
  List<String> inventory = [];
  Timer? autosaveTimer;
  late AnimationController pulseController;

  @override
  void initState() {
    super.initState();
    pulseController = AnimationController(vsync: this, duration: const Duration(seconds: 1))..repeat(reverse: true);
    resetGame();
    autosaveTimer = Timer.periodic(const Duration(seconds: 30), (_) => _autosave());
  }

  @override
  void dispose() {
    autosaveTimer?.cancel();
    pulseController.dispose();
    super.dispose();
  }

  void resetGame() {
    map = List.generate(rows, (_) => List.generate(cols, (_) => MapTile(TileType.floor)));
    // generate walls and puzzles
    for (int r = 0; r < rows; r++) {
      for (int c = 0; c < cols; c++) {
        if (r == 0 || c == 0 || r == rows - 1 || c == cols - 1) {
          map[r][c] = MapTile(TileType.wall);
        } else if (rng.nextDouble() < 0.08) {
          map[r][c] = MapTile(TileType.wall);
        } else if (rng.nextDouble() < 0.05) {
          map[r][c] = MapTile(TileType.puzzle);
        }
      }
    }
    // Place doors and goal
    map[1][cols ~/ 2] = MapTile(TileType.doorLocked);
    map[rows - 2][cols ~/ 2] = MapTile(TileType.goal);

    // starting player at center
    player = Player(row: rows ~/ 2, col: cols ~/ 2);
    map[player.row][player.col].visited = true;
    inventory.clear();
    score = 0;
    message = 'Yangi oyin boshlandi! Xarita kashf eting.';
    setState(() {});
  }

  void _autosave() {
    // In single-file demo we just display a message
    setState(() {
      message = 'Oyin avtomatik saqlandi (${DateTime.now().toLocal().toIso8601String()})';
    });
  }

  void tryMove(int dr, int dc) {
    int nr = player.row + dr;
    int nc = player.col + dc;
    if (nr < 0 || nc < 0 || nr >= rows || nc >= cols) return;
    final tile = map[nr][nc];
    if (tile.type == TileType.wall) {
      setState(() => message = 'Tosiq — devor bor.');
      return;
      }
      if (tile.type == TileType.doorLocked) {
        if (inventory.contains('kalit')) {
          // open the door
          map[nr][nc] = MapTile(TileType.doorOpen);
          inventory.remove('kalit');
          score += 10;
          setState(() => message = 'Siz kalit bilan eshikni ochdingiz!');
          return;
        } else {
          setState(() => message = 'Eshik qulflangan. Kalit kerak.');
          return;
        }
      }
      // move player
      setState(() {
        player.row = nr;
        player.col = nc;
        tile.visited = true;
        message = 'Joy: ($nr, $nc)';
      });
      // check tile events
      if (tile.type == TileType.puzzle) {
        _openPuzzle(nr, nc);
      } else if (tile.type == TileType.goal) {
        _onGoal();
      }

      // random chance to find an item on floor
      if (rng.nextDouble() < 0.12) {
        final found = rng.nextBool() ? 'kalit' : 'eski harita';
        inventory.add(found);
        score += 5;
        setState(() => message = 'Siz $found topdingiz!');
      }
    }

  void _openPuzzle(int r, int c) async {
    // a variety of puzzles; choose randomly
    final choice = rng.nextInt(3);
    bool solved = false;
    switch (choice) {
      case 0:
        solved = await showDialog(context: context, builder: (_) => const SliderPuzzleDialog()) ?? false;
        break;
      case 1:
        solved = await showDialog(context: context, builder: (_) => const CodeGuessDialog()) ?? false;
        break;
      case 2:
        solved = await showDialog(context: context, builder: (_) => const PatternMemoryDialog()) ?? false;
    }
    if (solved) {
      setState(() {
        score += 20;
        map[r][c] = MapTile(TileType.floor);
        inventory.add('xazina qismi');
        message = 'Jumboq yechildi — mukofot olindi!';
      });
    } else {
      setState(() => message = 'Jumboq yechilmagan. Keyinroq urinib koring.');
      }
      }

  void _onGoal() async {
    // require certain number of 'xazina qismi' to win
    final have = inventory.where((e) => e == 'xazina qismi').length;
    if (have >= 3) {
      final won = await showDialog(context: context, builder: (_) => const WinDialog()) ?? false;
      if (won) {
        // restart
        resetGame();
      }
    } else {
      setState(() => message = 'Sizga xazinani ochish uchun 3 ta xazina qismi kerak. Hozir: $have');
    }
  }

  void useInventoryItem(String item) {
    if (!inventory.contains(item)) return;
    setState(() {
      inventory.remove(item);
      score += 2;
      message = '$item ishlatildi.';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Puzzle Explorer'),
        actions: [
          IconButton(onPressed: resetGame, icon: const Icon(Icons.refresh)),
          IconButton(
            onPressed: () => showDialog(context: context, builder: (_) => const InventoryDialog()),
            icon: const Icon(Icons.backpack),
          ),
        ],
      ),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.all(8.0),
          child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text('Holat: $message', style: const TextStyle(fontSize: 14)),
            Row(children: [
              Text('Ball: $score'),
              const SizedBox(width: 12),
              Row(children: [
                const Icon(Icons.circle, size: 12),
                const SizedBox(width: 6),
                Text('Inventar: ${inventory.length}')
              ])
            ])
          ]),
        ),
        Expanded(
          child: Center(
            child: AspectRatio(
              aspectRatio: cols / rows,
              child: Container(
                margin: const EdgeInsets.all(8.0),
                decoration: BoxDecoration(borderRadius: BorderRadius.circular(8), border: Border.all(color: Colors.black12)),
                child: GestureDetector(
                  onPanUpdate: (details) {
                    // simple swipe detection
                    if (details.delta.dx.abs() > details.delta.dy.abs()) {
                      if (details.delta.dx > 0) tryMove(0, 1); else tryMove(0, -1);
                    } else {
                      if (details.delta.dy > 0) tryMove(1, 0); else tryMove(-1, 0);
                    }
                  },
                  child: CustomPaint(
                    painter: MapPainter(map: map, player: player, pulse: pulseController),
                    child: Container(),
                  ),
                ),
              ),
            ),
          ),
        ),
        Container(
          color: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 12),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      IconButton(
                        onPressed: () => tryMove(-1, 0),
                        icon: const Icon(Icons.arrow_upward),
                      ),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          IconButton(
                            onPressed: () => tryMove(0, -1),
                            icon: const Icon(Icons.arrow_back),
                          ),
                          const SizedBox(width: 4),
                          IconButton(
                            onPressed: () => tryMove(0, 1),
                            icon: const Icon(Icons.arrow_forward),
                          ),
                        ],
                      ),
                      IconButton(
                        onPressed: () => tryMove(1, 0),
                        icon: const Icon(Icons.arrow_downward),
                      ),
                    ],
                  ),
                ],
              ),
              ElevatedButton.icon(
                onPressed: () => showModalBottomSheet(
                  context: context,
                  builder: (_) => _buildInventorySheet(),
                ),
                icon: const Icon(Icons.inventory_2),
                label: const Text('Inventar'),
              ),
            ],
          ),
        )
      ]),
    );
  }

  Widget _buildInventorySheet() {
    return Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
            const Text('Inventar', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        if (inventory.isEmpty)
    const Padding(padding: EdgeInsets.all(8.0), child: Text('Sizda hech narsa yoq'))
        else
        Wrap(spacing: 8, children: inventory.map((i) => ActionChip(label: Text(i), onPressed: () => useInventoryItem(i))).toList()),
        const SizedBox(height: 12),
        ElevatedButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Yopish'))
        ]),
    );
  }
}

class Player {
  int row, col;
  Player({required this.row, required this.col});
}

// -------------------- MAP PAINTER --------------------
class MapPainter extends CustomPainter {
  final List<List<MapTile>> map;
  final Player player;
  final AnimationController pulse;
  MapPainter({required this.map, required this.player, required this.pulse}) : super(repaint: pulse);

  @override
  void paint(Canvas canvas, Size size) {
    final rows = map.length;
    final cols = map[0].length;
    final cellW = size.width / cols;
    final cellH = size.height / rows;
    final paint = Paint()..style = PaintingStyle.fill;

    for (int r = 0; r < rows; r++) {
      for (int c = 0; c < cols; c++) {
        final tile = map[r][c];
        final rect = Rect.fromLTWH(c * cellW, r * cellH, cellW, cellH);
        switch (tile.type) {
          case TileType.floor:
            paint.color = tile.visited ? const Color(0xFFEDF2FF) : const Color(0xFFEFEFF3);
            break;
          case TileType.wall:
            paint.color = const Color(0xFF8B8F98);
            break;
          case TileType.doorLocked:
            paint.color = const Color(0xFFB388FF);
            break;
          case TileType.doorOpen:
            paint.color = const Color(0xFFB3E5FC);
            break;
          case TileType.goal:
            paint.color = const Color(0xFFFFF3B0);
            break;
          case TileType.puzzle:
            paint.color = const Color(0xFFD1FFD6);
            break;
        }
        canvas.drawRect(rect.deflate(1), paint);
      }
    }

    // draw player
    final pRect = Rect.fromCenter(
      center: Offset((player.col + 0.5) * cellW, (player.row + 0.5) * cellH),
      width: cellW * 0.6,
      height: cellH * 0.6,
    );
    final pulseFactor = 0.9 + 0.1 * sin(pulse.lastElapsedDuration?.inMilliseconds ?? 0 / 400.0);
    final playerPaint = Paint()..color = Colors.indigo.withOpacity(0.95);
    canvas.drawRRect(RRect.fromRectAndRadius(pRect, Radius.circular(6.0 * pulseFactor)), playerPaint);

    // grid lines
    final line = Paint()..color = Colors.black12..style = PaintingStyle.stroke..strokeWidth = 1;
    for (int r = 0; r <= rows; r++) {
      canvas.drawLine(Offset(0, r * cellH), Offset(size.width, r * cellH), line);
    }
    for (int c = 0; c <= cols; c++) {
      canvas.drawLine(Offset(c * cellW, 0), Offset(c * cellW, size.height), line);
    }
  }

  @override
  bool shouldRepaint(covariant MapPainter oldDelegate) => true;
}

// -------------------- INVENTORY DIALOG --------------------
class InventoryDialog extends StatefulWidget {
  const InventoryDialog({super.key});

  @override
  State<InventoryDialog> createState() => _InventoryDialogState();
}

class _InventoryDialogState extends State<InventoryDialog> {
  List<String> items = ['kalit', 'eski harita', 'xazina qismi'];

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Namuna inventar (demo)'),
      content: SingleChildScrollView(
        child: Wrap(spacing: 8, children: items.map((i) => Chip(label: Text(i))).toList()),
      ),
      actions: [TextButton(onPressed: () => Navigator.of(context).pop(), child: const Text('Yopish'))],
    );
  }
}

// -------------------- PUZZLE DIALOGS (3 types) --------------------
class SliderPuzzleDialog extends StatefulWidget {
  const SliderPuzzleDialog({super.key});

  @override
  State<SliderPuzzleDialog> createState() => _SliderPuzzleDialogState();
}

class _SliderPuzzleDialogState extends State<SliderPuzzleDialog> {
  // a mini sliding tile puzzle (3x3)
  late List<int> tiles;

  @override
  void initState() {
    super.initState();
    tiles = List.generate(9, (i) => i);
    tiles.shuffle();
    if (!_isSolvable()) tiles = [0,1,2,3,4,5,6,7,8];
  }

  bool _isSolvable() {
    int inv = 0;
    for (int i = 0; i < 9; i++) {
      for (int j = i + 1; j < 9; j++) {
        if (tiles[i] != 0 && tiles[j] != 0 && tiles[i] > tiles[j]) inv++;
      }
    }
    return inv % 2 == 0;
  }

  void _tapIndex(int idx) {
    final r = idx ~/ 3; final c = idx % 3;
    final neighbors = [
      if (r > 0) idx - 3,
      if (r < 2) idx + 3,
      if (c > 0) idx - 1,
      if (c < 2) idx + 1,
    ];
    for (final n in neighbors) {
      if (tiles[n] == 0) {
        setState(() => tiles[n] = tiles[idx]);
        tiles[idx] = 0;
        break;
      }
    }
  }

  bool _isSolved() {
    for (int i = 0; i < 8; i++) {
      if (tiles[i] != i + 1) return false;
    }
    return tiles[8] == 0;
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Slayd jumboq'),
      content: SizedBox(
        width: 240,
        height: 240,
        child: GridView.count(
          crossAxisCount: 3,
          children: List.generate(9, (i) {
            final val = tiles[i];
            return GestureDetector(
              onTap: () { _tapIndex(i); if (_isSolved()) Navigator.of(context).pop(true); },
              child: Container(
                margin: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: val == 0 ? Colors.white : Colors.blueGrey[100],
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: Colors.black12),
                ),
                child: Center(child: val == 0 ? const SizedBox() : Text('$val', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold))),
              ),
            );
          }),
        ),
      ),
      actions: [TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Chiqish'))],
    );
  }
}

class CodeGuessDialog extends StatefulWidget {
  const CodeGuessDialog({super.key});

  @override
  State<CodeGuessDialog> createState() => _CodeGuessDialogState();
}

class _CodeGuessDialogState extends State<CodeGuessDialog> {
  final TextEditingController ctrl = TextEditingController();
  late String code;

  @override
  void initState() {
    super.initState();
    code = (100 + Random().nextInt(900)).toString();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Kod taxmin qilish'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        const Text('3 xonali kodni toping. Qiyinchilik: oson.'),
        const SizedBox(height: 8),
        TextField(controller: ctrl, keyboardType: TextInputType.number, decoration: const InputDecoration(hintText: 'XXX')),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Bosh tortish')),
        ElevatedButton(onPressed: () {
          if (ctrl.text.trim() == code) Navigator.of(context).pop(true);
          else ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Notogri kod')));
        }, child: const Text('Tekshirish'))
      ],
    );
  }
}

class PatternMemoryDialog extends StatefulWidget {
  const PatternMemoryDialog({super.key});

  @override
  State<PatternMemoryDialog> createState() => _PatternMemoryDialogState();
}

class _PatternMemoryDialogState extends State<PatternMemoryDialog> {
  late List<int> sequence;
  late List<int> inputSeq;
  bool showing = true;
  int index = 0;

  @override
  void initState() {
    super.initState();
    final r = Random();
    sequence = List.generate(4, (_) => r.nextInt(4));
    inputSeq = [];
    Future.delayed(const Duration(milliseconds: 500), _showStep);
  }

  void _showStep() async {
    for (int i = 0; i < sequence.length; i++) {
      setState(() => index = sequence[i]);
      await Future.delayed(const Duration(milliseconds: 600));
      setState(() => index = -1);
      await Future.delayed(const Duration(milliseconds: 200));
    }
    setState(() => showing = false);
  }

  void _press(int v) {
    if (showing) return;
    inputSeq.add(v);
    if (inputSeq.length == sequence.length) {
      if (IterableEquality().equals(sequence, inputSeq)) Navigator.of(context).pop(true);
      else Navigator.of(context).pop(false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Yodlash oyini'),
      content: SizedBox(
        width: 260,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(showing ? 'Kuzat: Ekrandagi ketma-ketlikni yodlang' : 'Endi siz takrorlang'),
          const SizedBox(height: 12),
          GridView.count(
            shrinkWrap: true,
            crossAxisCount: 2,
            childAspectRatio: 2.2,
            children: List.generate(4, (i) {
              final active = index == i && showing;
              return GestureDetector(
                onTap: () => _press(i),
                child: Container(
                  margin: const EdgeInsets.all(6),
                  alignment: Alignment.center,
                  decoration: BoxDecoration(borderRadius: BorderRadius.circular(8), color: active ? Colors.orangeAccent : Colors.grey[200]),
                  child: Text(' ${i + 1} ', style: const TextStyle(fontSize: 20)),
                ),
              );
            }),
          )
        ]),
      ),
      actions: [TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Chiqish'))],
    );
  }
}

// -------------------- WIN DIALOG --------------------
class WinDialog extends StatelessWidget {
  const WinDialog({super.key});

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
        title: const Text('Tabriklaymiz!'),
        content: Column(mainAxisSize: MainAxisSize.min, children: const [
        Text('Siz xazinani topdingiz! Oyin tugadi.'),
            ]),
            actions: [
            TextButton(onPressed: () => Navigator.of(context).pop(true), child: const Text('Yangi oyin')),
    ],
    );
  }
}

// -------------------- UTILITIES --------------------
class IterableEquality {
  bool equals(List a, List b) {
    if (a.length != b.length) return false;
    for (int i = 0; i < a.length; i++) if (a[i] != b[i]) return false;
    return true;
  }
}

// End of file
