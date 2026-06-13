import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'api_service.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'dart:async';

void main() {
  runApp(const WinProbApp());
}

class WinProbApp extends StatelessWidget {
  const WinProbApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'WinProb',
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF0D0F14),
      ),
      home: const HomePage(),
    );
  }
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  String selectedLeague = "Todas";

  String selectedFilter = "Hoy";

  String searchQuery = "";

final List<String> filters = ["En vivo", "Hoy", "Próximos"];

  final Map<String, String> teamLogos = {
    "Barcelona": "barcelona.png",
    "Real Madrid": "real_madrid.png",
    "Arsenal": "arsenal.png",
    "Man City": "manchester.png",
    "Inter": "inter.png",
    "Milan": "milan.png",
  };

  final List<String> leagues = [
  "Todas",
  "Premier League",
  "La Liga",
  "Serie A",
  "Bundesliga",
  "Ligue 1",
  "Brasileirão",
  "Libertadores",
  "Sudamericana",
  "Liga BetPlay",
];

  final List<Map<String, dynamic>> matches = const [
    {
      "league": "La Liga",
      "home": "Barcelona",
      "away": "Real Madrid",
      "homeProb": 55,
      "awayProb": 45,
    },
    {
      "league": "Premier League",
      "home": "Man City",
      "away": "Arsenal",
      "homeProb": 60,
      "awayProb": 40,
    },
    {
      "league": "Serie A",
      "home": "Inter",
      "away": "Milan",
      "homeProb": 50,
      "awayProb": 50,
    },
  ];

List<dynamic> apiMatches = [];
bool isLoading = true;

Set<String> favoriteTeams = {};

int visibleMatches = 8;

Timer? refreshTimer;

@override
void initState() {
  super.initState();

  loadFavorites();

Future.microtask(() {
  loadMatches();
});

refreshTimer = Timer.periodic(
  const Duration(minutes: 5),
  (timer) {
    loadMatches();
  },
);
}

@override
void dispose() {
  refreshTimer?.cancel();
  super.dispose();
}

Future<void> loadFavorites() async {
  final prefs =
      await SharedPreferences.getInstance();

  final keys = prefs.getKeys();

  setState(() {
    favoriteTeams = keys
        .where((key) => prefs.getBool(key) == true)
        .toSet();
  });
}

Future<void> loadMatches() async {
  debugPrint("🚀 ENTRO A LOAD MATCHES");

  try {
    final data = await ApiService.getMatches();

    for (var match in data) {
  match["cached"] = true;
}

    debugPrint("PARTIDOS RECIBIDOS: ${data.length}");

    setState(() {
      apiMatches = data;
      isLoading = false;
    });

  } catch (e) {
    debugPrint("ERROR: $e");

    setState(() {
      isLoading = false;
    });
  }
}

void showFavorites() {
  showModalBottomSheet(
    context: context,
    backgroundColor: const Color(0xFF1B2230),
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(
        top: Radius.circular(25),
      ),
    ),
    builder: (context) {
      return Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [

            const Text(
              "Mis favoritos",
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 20),

            ...favoriteTeams.map(
  (team) => ListTile(
    leading: const Icon(
      Icons.star,
      color: Colors.amber,
    ),

    title: Text(team),

    onTap: () {

      setState(() {
        searchQuery = team.toLowerCase();
      });

      Navigator.pop(context);
    },
  ),
),

            const SizedBox(height: 20),

            TextButton(
              onPressed: () {
                Navigator.pop(context);
              },
              child: const Text(
                "✕ Cerrar",
                style: TextStyle(fontSize: 16),
              ),
            ),
          ],
        ),
      );
    },
  );
}

  @override
Widget build(BuildContext context) {

final now = DateTime.now();

final lowerSearch = searchQuery.toLowerCase();

final filteredMatches = apiMatches.where((match) {
  final dateString = match["fixture"]?["date"];
  if (dateString == null) return false;

  final matchDate = DateTime.parse(dateString);
  final status = match["fixture"]["status"]["short"];

  bool passesFilter = true;

  if (selectedFilter == "En vivo") {
    passesFilter = ["1H", "2H", "HT"].contains(status);
  }

  if (selectedFilter == "Hoy") {
    passesFilter = matchDate.isAfter(
      now.subtract(const Duration(hours: 6)),
    );
  }

  if (selectedFilter == "Próximos") {
    passesFilter = matchDate.isAfter(now);
  }

  final homeTeam =
      match["teams"]["home"]["name"].toString().toLowerCase();

  final awayTeam =
      match["teams"]["away"]["name"].toString().toLowerCase();

  final passesSearch =
      searchQuery.isEmpty ||
      homeTeam.contains(lowerSearch) ||
      awayTeam.contains(lowerSearch);

  final leagueName = match["league"]["name"].toString();

final passesLeague =
    selectedLeague == "Todas" ||
    leagueName == selectedLeague;

return passesFilter && passesSearch && passesLeague;
}).toList();

filteredMatches.sort((a, b) {
  final statusA = a["fixture"]["status"]["short"];
  final statusB = b["fixture"]["status"]["short"];

  int getPriority(String status) {
    if (["1H", "HT", "2H"].contains(status)) return 1;
    if (status == "NS") return 2;
    if (status == "FT") return 3;
    return 4;
  }

  return getPriority(statusA).compareTo(
    getPriority(statusB),
  );
});

int topProbability = 0;

for (var match in apiMatches) {

  final homeGoals =
      int.tryParse(match["goals"]["home"]?.toString() ?? "0") ?? 0;

  final awayGoals =
      int.tryParse(match["goals"]["away"]?.toString() ?? "0") ?? 0;

  int currentProb = 50;

  if (homeGoals > awayGoals) {
    currentProb = 65;
  } else if (awayGoals > homeGoals) {
    currentProb = 65;
  }

  if (currentProb > topProbability) {
    topProbability = currentProb;
  }
}

if (isLoading) {
  return Scaffold(
    backgroundColor: Color(0xFF0D0F14),
    body: Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [

          Container(
  padding: const EdgeInsets.all(20),
  decoration: BoxDecoration(
    shape: BoxShape.circle,
    gradient: const LinearGradient(
      colors: [
        Colors.greenAccent,
        Color(0xFF00C853),
      ],
    ),
    boxShadow: [
      BoxShadow(
        color: Colors.greenAccent.withValues(alpha: 0.35),
        blurRadius: 25,
        spreadRadius: 3,
      ),
    ],
  ),
  child: const Icon(
    Icons.sports_soccer,
    size: 55,
    color: Colors.black,
  ),
),

          SizedBox(height: 20),

          Text(
  "WINPROB",
  style: TextStyle(
    fontSize: 42,
    fontWeight: FontWeight.w900,
    letterSpacing: 4,
    color: Colors.white,
  ),
),

          SizedBox(height: 10),

          Text(
            "Predicciones Inteligentes",
            style: TextStyle(
              fontSize: 16,
              color: Colors.white70,
            ),
          ),

          Text(
            "de Fútbol en Vivo",
            style: TextStyle(
              fontSize: 16,
              color: Colors.white70,
            ),
          ),

          SizedBox(height: 35),

          CircularProgressIndicator(),

          SizedBox(height: 15),

          Text(
              "Analizando partidos en tiempo real...",
            style: TextStyle(
              color: Colors.white54,
            ),
          ),
        ],
      ),
    ),
  );
}

    return Scaffold(
      appBar: PreferredSize(
  preferredSize: const Size.fromHeight(200),
  child: Container(
    decoration: const BoxDecoration(
      gradient: LinearGradient(
        colors: [
          Color(0xFF0D0F14),
          Color(0xFF141A28),
        ],
        begin: Alignment.topLeft,
        end: Alignment.bottomRight,
      ),
    ),
    child: SafeArea(
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: 16, 
          vertical: 8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [

            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [ 
                Expanded(
  child: Column(
    crossAxisAlignment: CrossAxisAlignment.center,
  children: [

    Center(
  child: Column(
    children: [

      Container(
        padding: const EdgeInsets.all(10),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [
              Colors.greenAccent,
              Color(0xFF00C853),
            ],
          ),
          borderRadius: BorderRadius.circular(14),
        ),
        child: const Icon(
          Icons.sports_soccer,
          color: Colors.black,
          size: 24,
        ),
      ),

      const SizedBox(height: 4),

      const Text(
        "WINPROB",
        style: TextStyle(
          fontSize: 26,
          fontWeight: FontWeight.w900,
          letterSpacing: 2,
          color: Colors.white,
        ),
      ),

      const SizedBox(height: 4),

      const Text(
        "AI Football Predictions",
        style: TextStyle(
          fontSize: 12,
          color: Colors.white70,
          fontWeight: FontWeight.w600,
        ),
      ),

    ],
  ),
),
    Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 8,
        vertical: 2,
      ),
      decoration: BoxDecoration(
        color: Colors.greenAccent.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        "${apiMatches.length} partidos hoy",
        style: const TextStyle(
          color: Colors.greenAccent,
          fontSize: 11,
          fontWeight: FontWeight.bold,
        ),
      ),
    ),

  ],
),
),

Container(
  padding: const EdgeInsets.all(8),
  decoration: BoxDecoration(
    color: Colors.white.withValues(alpha: 0.08),
    borderRadius: BorderRadius.circular(12),
  ),
  child: const Icon(
    Icons.notifications_none,
    color: Colors.white,
  ),
),              ],
            ),

            const SizedBox(height: 12),

            Container(
              height: 40,
              decoration: BoxDecoration(
                color: const Color(0xFF1C2230),
                borderRadius: BorderRadius.circular(12),
              ),
              child: TextField(
                onChanged: (value) {
                  setState(() {
                    searchQuery = value.toLowerCase();
                  });
                },
                style: const TextStyle(color: Colors.white),
                decoration: const InputDecoration(
                  hintText: "Buscar equipo o liga...",
                  hintStyle: TextStyle(color: Colors.white38),
                  prefixIcon: Icon(Icons.search, color: Colors.white38),
                  border: InputBorder.none,
                ),
              ),
            ),

          ],
        ),
      ),
    ),
  ),
),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          
          // 🔥 CHIPS DE LIGAS
 const SizedBox(height: 12),
SingleChildScrollView(
  scrollDirection: Axis.horizontal,
  child: Row(
  children: [

    GestureDetector(
      onTap: () {
        showFavorites();
      },
      child: Container(
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 8,
        ),
        decoration: BoxDecoration(
          color: const Color(0xFF1C2230),
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: Colors.amber.withValues(alpha: 0.4),
          ),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.star,
              color: Colors.amber,
              size: 16,
            ),
            const SizedBox(width: 6),
            Text(
              "${favoriteTeams.length}",
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    ),

    ...leagues.map((league) {
      final isSelected = selectedLeague == league;

      return GestureDetector(
        onTap: () {
          setState(() {
            selectedLeague = league;
          });
        },
  child: Container(
  margin: const EdgeInsets.only(right: 8),
  padding: const EdgeInsets.symmetric(
    horizontal: 14,
    vertical: 8,
  ),
  decoration: BoxDecoration(
    color: isSelected
        ? const Color(0xFF2ECC71)
        : const Color(0xFF1C2230),
    borderRadius: BorderRadius.circular(20),
    border: Border.all(
      color: isSelected
          ? Colors.greenAccent
          : Colors.white10,
    ),
  ),
  child: Text(
    league,
    style: TextStyle(
      color: isSelected
          ? Colors.black
          : Colors.white70,
      fontWeight: FontWeight.w600,
    ),
  ),
),
);
}),
],
),
),

const SizedBox(height: 16),

          // 🔥 MATCHES FILTRADOS
         ListView.builder(
  shrinkWrap: true,
  physics: const NeverScrollableScrollPhysics(),
  itemCount: filteredMatches.length > visibleMatches
    ? visibleMatches
    : filteredMatches.length,
  itemBuilder: (context, index) {
    return MatchCard(
      match: filteredMatches[index],
      teamLogos: teamLogos,
    );
  },
),

if (filteredMatches.length > visibleMatches)
  Padding(
    padding: const EdgeInsets.symmetric(vertical: 20),
    child: Center(
      child: ElevatedButton(
        onPressed: () {
          setState(() {
            visibleMatches += 8;
          });
        },
        child: const Text("Ver más"),
      ),
    ),
  ),
        ],
      ),
    );
  }
}

class MatchCard extends StatefulWidget {
  final Map<String, dynamic> match;
  final Map<String, String> teamLogos;

  const MatchCard({
  super.key,
  required this.match,
  required this.teamLogos,
});

  @override
  State<MatchCard> createState() => _MatchCardState();
}

class _MatchCardState extends State<MatchCard> {

  bool isFavorite = false;

@override
void initState() {
  super.initState();
}

String get teamId =>
    widget.match["teams"]["home"]["name"];


Future<void> saveFavorite() async {
  final prefs =
      await SharedPreferences.getInstance();

  await prefs.setBool(
    teamId,
    isFavorite,
  );
}

Future<int> calculateFormPoints(int teamId) async {

  try {

    final matches =
        await ApiService.getTeamForm(teamId);

    int points = 0;

    for (var match in matches) {

      final homeId =
          match["teams"]["home"]["id"];

      final homeGoals =
          match["goals"]["home"] ?? 0;

      final awayGoals =
          match["goals"]["away"] ?? 0;

      bool isHome =
          homeId == teamId;

      if (homeGoals == awayGoals) {

        points += 1;

      } else if (
          (isHome && homeGoals > awayGoals) ||
          (!isHome && awayGoals > homeGoals)
      ) {

        points += 3;
      }
    }

    return points;

  } catch (e) {

    debugPrint("ERROR FORM IA: $e");

    return 0;
  }
}

Map<String, int> calculateProbabilities() {

  final status = widget.match["fixture"]["status"]["short"];

  final int homeGoals =
    int.tryParse(
      widget.match["goals"]["home"]?.toString() ?? "0",
    ) ??
    0;

final int awayGoals =
    int.tryParse(
      widget.match["goals"]["away"]?.toString() ?? "0",
    ) ??
    0;

if (status == "NS") {

  final homeTeam =
      widget.match["teams"]["home"]["name"]
          .toString()
          .toLowerCase();

  final awayTeam =
      widget.match["teams"]["away"]["name"]
          .toString()
          .toLowerCase();

int homeStrength = 50;
int awayStrength = 50;

  final eliteTeams = [
  "real madrid",
  "barcelona",
  "manchester city",
  "liverpool",
  "bayern munich",
  "psg",
  "argentina",
  "brasil",
  "manchester united",
  "atletico nacional",
  "river plate",
  "boca juniors",
  "flamengo",
  "palmeiras",
];

final strongTeams = [
  "arsenal",
  "chelsea",
  "inter",
  "juventus",
  "milan",
  "atletico madrid",
  "borussia dortmund",
  "napoli",
  "colombia",
  "uruguay",
  "peñarol",
  "nacional",
  "tolima",
  "junior",
  "america de cali",
  "independiente santa fe",
  "once caldas",
  "racing club",
  "san lorenzo",
];

if (eliteTeams.contains(homeTeam)) {
  homeStrength += 20;
}

if (eliteTeams.contains(awayTeam)) {
  awayStrength += 20;
}

if (strongTeams.contains(homeTeam)) {
  homeStrength += 10;
}

if (strongTeams.contains(awayTeam)) {
  awayStrength += 10;
}

final strengthDifference =
    (homeStrength - awayStrength).abs();

if (strengthDifference >= 20) {

  if (homeStrength > awayStrength) {
    homeStrength += 8;
  } else {
    awayStrength += 8;
  }

}

homeStrength += 8;

final total =
    homeStrength + awayStrength;

int draw = 20;

int home =
    ((homeStrength / total) * 80).round();

int away =
    80 - home;

return {
  "home": home,
  "draw": draw,
  "away": away,
};

}
  final int goalDiff = homeGoals - awayGoals;

  final elapsed =
    widget.match["fixture"]["status"]["elapsed"] ?? 0;

  // 🔴 Partido en vivo o terminado
  int home = 50;
  int away = 50;
  int draw = 25;

if (goalDiff != 0) {
  draw -= (goalDiff.abs() * 5);
}

  // ventaja por goles
  int impact = 10;

if (elapsed >= 60) {
  impact = 15;
}

if (elapsed >= 80) {
  impact = 20;
}

home += goalDiff * impact;
away -= goalDiff * impact;

  // ajuste por estado
  if (status == "FT") {
    draw = 0;
  }

  // clamp (evitar negativos o locuras)
  home = home.clamp(5, 90).toInt();
  away = away.clamp(5, 90).toInt();
  draw = draw.clamp(0, 40).toInt();

  // normalizar (para que sumen ~100)
  final total = home + away + draw;

  return {
    "home": ((home / total) * 100).round(),
    "away": ((away / total) * 100).round(),
    "draw": ((draw / total) * 100).round(),
  };
}

  Color getColor(int prob) {
    if (prob >= 60) return const Color(0xFF2ECC71);
    if (prob >= 45) return const Color(0xFFF1C40F);
    return const Color(0xFFE74C3C);
  }

void showTeamDetails(dynamic team) {

final leagueName =
    widget.match["league"]["name"];
  
  showDialog(
    context: context,
    builder: (context) {
      return AlertDialog(
        backgroundColor: const Color(0xFF1B2230),

        title: Column(
          children: [

            Image.network(
              team["logo"],
              width: 80,
              height: 80,
            ),

            const SizedBox(height: 12),

            Text(
              team["name"],
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 24,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),

        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [

        Container(
  width: 380,
  padding: const EdgeInsets.all(16),
  decoration: BoxDecoration(
    color: Colors.white.withValues(alpha: 0.05),
    borderRadius: BorderRadius.circular(14),
  ),
  child: Column(
    children: [

      Row(
  crossAxisAlignment: CrossAxisAlignment.start,
  children: [

    const SizedBox(
      width: 90,
      child: Text("🏆 Liga"),
    ),

    Expanded(
      child: Text(
        leagueName,
        textAlign: TextAlign.right,
        maxLines: 2,
      ),
    ),
  ],
),

const SizedBox(height: 12),

Row(
  mainAxisAlignment:
      MainAxisAlignment.spaceBetween,
  children: const [
    Text("🌍 País"),
    Text("Próximamente"),
  ],
),

const SizedBox(height: 12),

Row(
  mainAxisAlignment:
      MainAxisAlignment.spaceBetween,
  children: const [
    Text("📈 Forma"),
    Text("Próximamente"),
  ],
),

const SizedBox(height: 12),

Row(
  mainAxisAlignment:
      MainAxisAlignment.spaceBetween,
  children: const [
    Text("🏅 Ranking"),
    Text("Próximamente"),
  ],
),

const SizedBox(height: 12),

Row(
  mainAxisAlignment:
      MainAxisAlignment.spaceBetween,
  children: const [
    Text("⚽ Últimos 5"),
    Text("Próximamente"),
  ],
),
    ],
  ),
),    
          ],
        ),

        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
            },
            child: const Text(
              "Cerrar",
              style: TextStyle(
                color: Colors.greenAccent,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
        ],
      );
    },
  );
}

void showMatchDetails() {

  final probs = calculateProbabilities();

  final homeProb = probs["home"]!;
  final awayProb = probs["away"]!;
  final drawProb = probs["draw"]!;

final matchDate = DateTime.parse(
  widget.match["fixture"]["date"],
).toLocal();

final status =
    widget.match["fixture"]["status"]["short"];

String statusText = "🟠 Próximamente";

if (["1H", "HT", "2H"].contains(status)) {
  statusText = "🔴 EN VIVO";
} else if (status == "FT") {
  statusText = "✅ FINALIZADO";
}

  showDialog(
    context: context,
    builder: (context) {
      return AlertDialog(
  backgroundColor: const Color(0xFF1B2230),

  insetPadding: const EdgeInsets.symmetric(
    horizontal: 40,
    vertical: 20,
  ),
        title: Column(
  children: [

    Row(
      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
      children: [

        Column(
          children: [
            CachedNetworkImage(
  imageUrl: widget.match["teams"]["home"]["logo"],
  width: 50,
  height: 50,
  placeholder: (context, url) =>
      const SizedBox(
        width: 50,
        height: 50,
        child: CircularProgressIndicator(
          strokeWidth: 2,
        ),
      ),
  errorWidget: (context, url, error) =>
      const Icon(Icons.sports_soccer),
),
            const SizedBox(height: 6),
            SizedBox(
              width: 90,
              child: Text(
                widget.match["teams"]["home"]["name"],
                textAlign: TextAlign.center,
                style: const TextStyle(
  color: Colors.white,
  fontWeight: FontWeight.bold,
  fontSize: 13,
),
              ),
            ),
          ],
        ),

        const Text(
          "VS",
          style: TextStyle(
            color: Colors.white54,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),

        Column(
          children: [
            CachedNetworkImage(
  imageUrl: widget.match["teams"]["away"]["logo"],
  width: 50,
  height: 50,
  placeholder: (context, url) =>
      const SizedBox(
        width: 50,
        height: 50,
        child: CircularProgressIndicator(
          strokeWidth: 2,
        ),
      ),
  errorWidget: (context, url, error) =>
      const Icon(Icons.sports_soccer),
),
            const SizedBox(height: 6),
            SizedBox(
              width: 90,
              child: Text(
                widget.match["teams"]["away"]["name"],
                textAlign: TextAlign.center,
                style: const TextStyle(
  color: Colors.white,
  fontWeight: FontWeight.bold,
  fontSize: 13,
),
              ),
            ),
          ],
        ),
      ],
    ),

    const SizedBox(height: 12),

    Text(
      widget.match["league"]["name"],
      style: const TextStyle(
        color: Colors.white54,
        fontSize: 13,
      ),
    ),
  ],
),

        content: SizedBox(
  width: 520,
  child: SingleChildScrollView(
    child: Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [

    Center(
  child: Column(
    children: [

      Text(
        "📅 ${matchDate.day}/${matchDate.month}/${matchDate.year}",
        style: const TextStyle(
          color: Colors.white70,
          fontSize: 15,
          fontWeight: FontWeight.w600,
        ),
      ),

      const SizedBox(height: 4),

      Text(
        "🕒 ${matchDate.hour.toString().padLeft(2, '0')}:${matchDate.minute.toString().padLeft(2, '0')}",
        style: const TextStyle(
          color: Colors.white70,
          fontSize: 15,
          fontWeight: FontWeight.w600,
        ),
      ),
    ],
  ),
),

    const SizedBox(height: 10),

    Container(
  padding: const EdgeInsets.all(8),
  decoration: BoxDecoration(
    color: Colors.white.withValues(alpha: 0.05),
    borderRadius: BorderRadius.circular(14),
  ),
  child: Column(
    children: [

      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text("🏆 Local"),
          Text("$homeProb%"),
        ],
      ),

      const SizedBox(height: 8),

      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text("🤝 Empate"),
          Text("$drawProb%"),
        ],
      ),

      const SizedBox(height: 8),

      Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text("✈️ Visita"),
          Text("$awayProb%"),
        ],
      ),
    ],
  ),
),

const SizedBox(height: 14),

    const SizedBox(height: 16),

    Center(
  child: Column(
    children: [

      const Text(
        "MARCADOR",
        style: TextStyle(
          color: Colors.white54,
          fontSize: 12,
        ),
      ),

      const SizedBox(height: 6),

      Text(
        "${widget.match["goals"]["home"] ?? 0} - ${(widget.match["goals"]["away"] ?? 0)}",
        style: const TextStyle(
          fontSize: 30,
          fontWeight: FontWeight.bold,
          color: Colors.white,
        ),
      ),
    ],
  ),
),

const SizedBox(height: 14),

Center(
  child: Text(
    statusText,
    style: const TextStyle(
      fontSize: 18,
      fontWeight: FontWeight.bold,
      color: Colors.white,
    ),
  ),
),

Padding(
  padding: const EdgeInsets.only(top: 6),
  child: Center(
    child: Text(
      widget.match["fixture"]["status"]["short"] ?? "",
      style: const TextStyle(
        fontSize: 20,
        color: Colors.redAccent,
        fontWeight: FontWeight.bold,
      ),
    ),
  ),
),

    const SizedBox(height: 10),

                  ],
    ),
  ),
),

actions: [
  TextButton(
    onPressed: () {
      Navigator.pop(context);
    },
    child: const Text(
      "Cerrar",
      style: TextStyle(
        color: Colors.greenAccent,
        fontWeight: FontWeight.bold,
      ),
    ),
  ),
],

      );
    },
  );
}

  @override
Widget build(BuildContext context) {

final homeGoals = (widget.match["goals"]["home"] ?? 0);
final awayGoals = (widget.match["goals"]["away"] ?? 0);

final probs = calculateProbabilities();

final homeProb = probs["home"]!;
final awayProb = probs["away"]!;
final drawProb = probs["draw"]!;

String predictionText = "";

if ((homeProb - awayProb).abs() < 10) {
  predictionText = "⚖️ Partido equilibrado";
}
else if (homeProb > awayProb) {
  predictionText = "📈 Probable victoria local";
}
else {
  predictionText = "📈 Probable victoria visitante";
}

String confidence = "🔴 Baja";

final difference =
    (homeProb - awayProb).abs();

if (difference >= 30) {
  confidence = "Muy confiable";
}
else if (difference >= 15) {
  confidence = "Confiable";
}
else {
  confidence = "Impredecible";
}

double homeXG = 0;
double awayXG = 0;

if (homeProb > awayProb) {
  homeXG = 1.3 + ((homeProb - awayProb) / 50);
  awayXG = 0.9;
} else if (awayProb > homeProb) {
  awayXG = 1.3 + ((awayProb - homeProb) / 50);
  homeXG = 0.9;
} else {
  homeXG = 1.4;
  awayXG = 1.4;
}
  return GestureDetector(

  onTap: () {
    showMatchDetails();
  },

    child: Container(
  
  margin: const EdgeInsets.only(bottom: 2),
  padding: const EdgeInsets.all(10),

  decoration: BoxDecoration(
    color: Colors.white.withValues(alpha:0.05),
    borderRadius: BorderRadius.circular(20),
    border: Border.all(color: Colors.white10),

  
  ),
  child: ClipRRect(
  borderRadius: BorderRadius.circular(20),
  child: Padding(
    padding: const EdgeInsets.symmetric(
  horizontal: 12,
  vertical: 2,
),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [

         Row(
  children: [

    CachedNetworkImage(
  imageUrl: widget.match["league"]["logo"],
  width: 20,
  height: 20,
  placeholder: (context, url) =>
    const SizedBox(width: 42, height: 42),

errorWidget: (context, url, error) =>
    const Icon(Icons.sports_soccer),
),

    const SizedBox(width: 6),

    Expanded(
      child: Text(
        widget.match["league"]["name"],
        style: const TextStyle(
          color: Colors.white54,
          fontSize: 12,
          fontWeight: FontWeight.w500,
        ),
      ),
    ),
  ],
),

const SizedBox(height: 4),


     // TEAMS
   Row(
  children: [

    // LOCAL
    Expanded(
  child: Column(
    mainAxisAlignment: MainAxisAlignment.center,
    crossAxisAlignment: CrossAxisAlignment.start,
        children: [

GestureDetector(
 onTap: () async {
  setState(() {
    isFavorite = !isFavorite;
  });

  await saveFavorite();
},
  child: Icon(
    isFavorite
        ? Icons.star
        : Icons.star_border,
    color: isFavorite
        ? Colors.amber
        : Colors.white54,
    size: 20,
  ),
),

const SizedBox(width: 8),

          GestureDetector(
  onTap: () {
    showTeamDetails(
      widget.match["teams"]["home"],
    );
  },

  child: Row(
    children: [
      CachedNetworkImage(
  imageUrl: widget.match["teams"]["home"]["logo"],
  width: 50,
  height: 50,
  placeholder: (context, url) =>
    const SizedBox(width: 42, height: 42),

errorWidget: (context, url, error) =>
    const Icon(Icons.sports_soccer),
),

      const SizedBox(width: 8),

      Expanded(
        child: Text(
          widget.match["teams"]["home"]["name"],
          style: TextStyle(
            fontSize:
    MediaQuery.of(context).size.width < 500
        ? 14
        : MediaQuery.of(context).size.width < 700
            ? 16
            : 20,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),
    ],
  ),
),
          const SizedBox(height: 4),

          Text(
            "Local $homeProb%",
            style: TextStyle(
              color: getColor(homeProb),
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),

          Text(
            "${homeXG.toStringAsFixed(1)} goles",
            style: const TextStyle(
              fontSize: 14,
              color: Colors.white54,
            ),
          ),
        ],
      ),
    ),

    // CENTRO
    SizedBox(
      width: 110,
      child: Column(
        children: [

          const SizedBox(height: 4),

          Text(
  "$homeGoals - $awayGoals",
  style: const TextStyle(
    fontSize: 22,
    fontWeight: FontWeight.bold,
    color: Colors.white,
  ),
),

const SizedBox(height: 3),

Text(
  "Empate $drawProb%",
  style: const TextStyle(
    color: Colors.white54,
    fontSize: 11,
  ),
),

Container(
  padding: const EdgeInsets.symmetric(
    horizontal: 12,
    vertical: 5,
  ),
  decoration: BoxDecoration(
    color: confidence.contains("Muy confiable")
        ? Colors.green.withValues(alpha: 0.20)
        : confidence.contains("Confiable")
            ? Colors.lightGreen.withValues(alpha: 0.20)
            : confidence.contains("Riesgo")
                ? Colors.orange.withValues(alpha: 0.20)
                : Colors.red.withValues(alpha: 0.20),
    borderRadius: BorderRadius.circular(30),
    border: Border.all(
      color: confidence.contains("Muy confiable")
          ? Colors.greenAccent
          : confidence.contains("Confiable")
              ? Colors.lightGreenAccent
              : confidence.contains("Riesgo")
                  ? Colors.orangeAccent
                  : Colors.redAccent,
    ),
  ),
  child: Text(
    confidence,
    textAlign: TextAlign.center,
    style: const TextStyle(
      color: Colors.white,
      fontSize: 11,
      fontWeight: FontWeight.w700,
    ),
  ),
),


const SizedBox(height: 4),

Container(
  padding: const EdgeInsets.symmetric(
    horizontal: 10,
    vertical: 4,
  ),
  decoration: BoxDecoration(
    color: Colors.white.withValues(alpha: 0.05),
    borderRadius: BorderRadius.circular(12),
  ),
  child: Text(
    predictionText,
    textAlign: TextAlign.center,
    style: const TextStyle(
      color: Colors.white,
      fontSize: 11,
      fontWeight: FontWeight.bold,
    ),
  ),
),

            if (["1H", "HT", "2H", "FT", "NS"].contains(
  widget.match["fixture"]["status"]["short"],
))
  Text(
    widget.match["fixture"]["status"]["short"],
    style: const TextStyle(
      fontSize: 12,
      color: Colors.red,
      fontWeight: FontWeight.bold,
    ),
  ),
        ],
      ),
    ),

    // VISITA
    Flexible(
  child: Column(
    mainAxisAlignment: MainAxisAlignment.center,
    crossAxisAlignment: CrossAxisAlignment.end,
        children: [

GestureDetector(
  onTap: () async {

    final teamName =
        widget.match["teams"]["away"]["name"];

    final prefs =
        await SharedPreferences.getInstance();

    final current =
        prefs.getBool(teamName) ?? false;

    await prefs.setBool(
      teamName,
      !current,
    );

    setState(() {});
  },

  child: FutureBuilder(
    future: SharedPreferences.getInstance(),
    builder: (context, snapshot) {

      bool favorite = false;

      if (snapshot.hasData) {
        final prefs =
            snapshot.data!;

        favorite =
            prefs.getBool(
              widget.match["teams"]["away"]["name"],
            ) ??
            false;
      }

      return Icon(
        favorite
            ? Icons.star
            : Icons.star_border,
        color: favorite
            ? Colors.amber
            : Colors.white54,
        size: 20,
      );
    },
  ),
),

const SizedBox(height: 4),

          GestureDetector(
  onTap: () {
    showTeamDetails(
      widget.match["teams"]["away"],
    );
  },
  child: Row(
    mainAxisAlignment: MainAxisAlignment.end,
    children: [

      Flexible(
        child: Text(
          widget.match["teams"]["away"]["name"],
          maxLines: 2,
          overflow: TextOverflow.ellipsis,
          textAlign: TextAlign.right,
          style: TextStyle(
            fontSize:
    MediaQuery.of(context).size.width < 500
        ? 14
        : MediaQuery.of(context).size.width < 700
            ? 16
            : 20,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),

      const SizedBox(width: 8),

      CachedNetworkImage(
        imageUrl:
            widget.match["teams"]["away"]["logo"],
        width: 50,
        height: 50,
        placeholder: (context, url) =>
            const SizedBox(
              width: 50,
              height: 50,
            ),
        errorWidget: (context, url, error) =>
            const Icon(Icons.sports_soccer),
      ),

    ],
  ),
),

          const SizedBox(height: 4),

          Align(
            alignment: Alignment.centerRight,
            child: Text(
              "Visita $awayProb%",
               style: TextStyle(
              color: getColor(awayProb),
              fontWeight: FontWeight.bold,
              fontSize: 14,
            ),
          ),
        ),

          Align(
  alignment: Alignment.centerRight,
  child: Text(
    "${awayXG.toStringAsFixed(1)} goles",
    style: const TextStyle(
      color: Colors.white54,
      fontSize: 14,
    ),
  ),
),

        ],
      ),
    ),

  ],
),
    
      ]
    ),
  ),
  ),
),
);
}

}