import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'api_service.dart';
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

class _HomePageState extends State<HomePage> with SingleTickerProviderStateMixin {
  String selectedLeague = "Todas";

  String selectedFilter = "Hoy";

  String searchQuery = "";
  bool showSearch = false;

final List<String> filters = ["Anteriores", "Hoy", "Mañana", "Próximos"];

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
late final AnimationController logoController;

@override
void initState() {
  super.initState();

  logoController = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 2),
  )..repeat();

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
  logoController.dispose();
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

final lowerSearch = searchQuery.toLowerCase();

final now = DateTime.now();
final today = DateTime(now.year, now.month, now.day);
final tomorrow = today.add(const Duration(days: 1));
final dayAfterTomorrow = today.add(const Duration(days: 2));

final filteredMatches = apiMatches.where((match) {
  final dateString = match["fixture"]?["date"];
  if (dateString == null) return false;

  final matchDate = DateTime.parse(dateString).toLocal();
  final matchDay = DateTime(matchDate.year, matchDate.month, matchDate.day);

  bool passesFilter;

  if (selectedFilter == "Anteriores") {
    passesFilter = matchDay.isBefore(today);
  } else if (selectedFilter == "Hoy") {
    passesFilter = matchDay.isAtSameMomentAs(today);
  } else if (selectedFilter == "Mañana") {
    passesFilter = matchDay.isAtSameMomentAs(tomorrow);
  } else {
    // Próximos: de pasado mañana en adelante
    passesFilter = !matchDay.isBefore(dayAfterTomorrow);
  }

    final homeTeam =
      match["teams"]["home"]["name"].toString().toLowerCase();

  final awayTeam =
      match["teams"]["away"]["name"].toString().toLowerCase();

  final leagueName = match["league"]["name"].toString();

  final leagueNameLower = leagueName.toLowerCase();

  final passesSearch =
      searchQuery.isEmpty ||
      homeTeam.contains(lowerSearch) ||
      awayTeam.contains(lowerSearch) ||
      leagueNameLower.contains(lowerSearch);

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

  final priority =
      getPriority(statusA).compareTo(
        getPriority(statusB),
      );

  // Si tienen diferente estado
  if (priority != 0) {
    return priority;
  }

  // Si tienen el mismo estado, ordenar por fecha
  final dateA = DateTime.parse(
    a["fixture"]["date"],
  );

  final dateB = DateTime.parse(
    b["fixture"]["date"],
  );

  return dateA.compareTo(dateB);

}); 

debugPrint("API MATCHES: ${apiMatches.length}");
debugPrint("FILTERED MATCHES: ${filteredMatches.length}");

for (var match in filteredMatches) {
  debugPrint(
    "${match["fixture"]["date"]} -> ${match["teams"]["home"]["name"]} vs ${match["teams"]["away"]["name"]}",
  );
}

debugPrint("VISIBLE MATCHES: $visibleMatches");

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

//ANIMACION DE LA PANTALLA DE CARGA INICIAL\\

if (isLoading) {
  return Scaffold(
    backgroundColor: const Color(0xFF0D0F14),
    body: Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [

                              AnimatedBuilder(
            animation: logoController,
            builder: (context, child) {
              return Transform.rotate(
                angle: logoController.value * 2 * 3.1416,
                child: child,
              );
            },
            child: Image.asset(
              "assets/icons/ball.png",
              width: 130,
              height: 130,
            ),
          ),

          const SizedBox(height: 20),

          RichText(
            text: const TextSpan(
              children: [
                TextSpan(
                  text: "WIN",
                  style: TextStyle(
                    fontSize: 40,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 3,
                    color: Colors.white,
                  ),
                ),
                TextSpan(
                  text: "PROB",
                  style: TextStyle(
                    fontSize: 40,
                    fontWeight: FontWeight.w900,
                    letterSpacing: 3,
                    color: Color.fromARGB(255, 25, 46, 38),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 10),

          const Text(
            "Predicciones Inteligentes",
            style: TextStyle(
              fontSize: 16,
              color: Colors.white70,
            ),
          ),

          const Text(
            "de Fútbol en Vivo",
            style: TextStyle(
              fontSize: 16,
              color: Colors.white70,
            ),
          ),

          const SizedBox(height: 35),

          const Text(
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
  preferredSize: const Size.fromHeight(90),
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


// CAMBIO DEL NOMBRE PRINCIPAL\\

                        Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                     Container(
                      padding: EdgeInsets.all(
                        MediaQuery.of(context).size.width < 500 ? 4 : 6,
                      ),
                      child: Image.asset(
                        "assets/icons/ball.png",
                        width: MediaQuery.of(context).size.width < 500 ? 36 : 42,
                        height: MediaQuery.of(context).size.width < 500 ? 36 : 42,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        RichText(
                          text: const TextSpan(
                            children: [
                              TextSpan(
                                text: "WIN",
                                style: TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 1.5,
                                  color: Colors.white,
                                ),
                              ),
                              TextSpan(
                                text: "PROB",
                                style: TextStyle(
                                  fontSize: 24,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 1.5,
                                  color: Color(0xFF34D399),
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          "Pronósticos con IA · ${apiMatches.length} partidos hoy",
                          style: const TextStyle(
                            fontSize: 11,
                            color: Colors.white70,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                Row(
                  children: [
                    GestureDetector(
                      onTap: () {
                        showFavorites();
                      },
                      child: Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.08),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: const Icon(
                          Icons.star_border,
                          color: Colors.white,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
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
                    ),
                  ],
                ),
              ],
            ),

          ],
        ),
      ),
    ),
  ),
),
      body: ListView(
        padding: EdgeInsets.all(
  MediaQuery.of(context).size.width < 500
      ? 10
      : 16,
),
        children: [
          
                    // 🔥 PESTAÑAS DE TIEMPO + BÚSQUEDA
 const SizedBox(height: 12),
Row(
  children: [
    ...filters.map((filter) {
      final isSelected = selectedFilter == filter;

      return Expanded(
        child: GestureDetector(
          onTap: () {
            setState(() {
              selectedFilter = filter;
            });
          },
          child: Container(
            margin: const EdgeInsets.only(right: 6),
            padding: const EdgeInsets.symmetric(vertical: 8),
            decoration: BoxDecoration(
              color: isSelected
                  ? const Color(0xFFFF6B4A)
                  : const Color(0xFF1C2230),
              borderRadius: BorderRadius.circular(10),
            ),
            child: Text(
              filter,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: isSelected
                    ? const Color(0xFF4A1B0C)
                    : Colors.white70,
                fontWeight: FontWeight.w600,
                fontSize: 12,
              ),
            ),
          ),
        ),
      );
    }),
    GestureDetector(
      onTap: () {
        setState(() {
          showSearch = !showSearch;
        });
      },
      child: Container(
        padding: const EdgeInsets.all(9),
        decoration: BoxDecoration(
          color: const Color(0xFF1C2230),
          borderRadius: BorderRadius.circular(10),
        ),
        child: const Icon(
          Icons.search,
          color: Colors.white70,
          size: 18,
        ),
      ),
    ),
  ],
),

if (showSearch) ...[
  const SizedBox(height: 10),
  Container(
    height: 40,
    decoration: BoxDecoration(
      color: const Color(0xFF1C2230),
      borderRadius: BorderRadius.circular(12),
    ),
    child: TextField(
      autofocus: true,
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

const SizedBox(height: 16),

           // 🔥 MATCHES FILTRADOS
if (filteredMatches.isEmpty)
  Padding(
    padding: const EdgeInsets.symmetric(vertical: 50),
    child: Column(
      children: [
        Icon(
          Icons.search_off,
          size: 42,
          color: Colors.white.withValues(alpha: 0.3),
        ),
        const SizedBox(height: 14),
        Text(
          searchQuery.isNotEmpty
              ? 'No encontramos nada para "$searchQuery"'
              : "No hay partidos en esta categoría",
          textAlign: TextAlign.center,
          style: const TextStyle(
            color: Colors.white70,
            fontWeight: FontWeight.w600,
            fontSize: 15,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          searchQuery.isNotEmpty
              ? "Revisa la ortografía o prueba con otro equipo o liga"
              : "Prueba con otra pestaña de tiempo",
          textAlign: TextAlign.center,
          style: TextStyle(
            color: Colors.white.withValues(alpha: 0.4),
            fontSize: 12,
          ),
        ),
      ],
    ),
  )
else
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

Map<String, dynamic>? homeStats;
Map<String, dynamic>? awayStats;
Map<String, dynamic>? headToHead;

String predictedScore = "--";

int predictionConfidence = 50;

  bool isFavorite = false;

@override
void initState() {
  super.initState();

  loadTeamStats();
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

Future<void> loadTeamStats() async {
  debugPrint("######## LOAD TEAM STATS ########");

  final homeTeamId =
      int.tryParse(
        widget.match["teams"]["home"]["id"].toString(),
      );

  final awayTeamId =
      int.tryParse(
        widget.match["teams"]["away"]["id"].toString(),
      );

  debugPrint("🏠 HOME TEAM ID: $homeTeamId");
  debugPrint("✈️ AWAY TEAM ID: $awayTeamId");

  if (homeTeamId == null || awayTeamId == null) {
    return;
  }

  final results = await Future.wait([
    ApiService.getTeamStats(homeTeamId),
    ApiService.getTeamStats(awayTeamId),
  ]);

  homeStats = results[0];
  awayStats = results[1];

  debugPrint("HOME STATS:");
  debugPrint(homeStats.toString());

  debugPrint("AWAY STATS:");
  debugPrint(awayStats.toString());

  if (mounted) {
    setState(() {});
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

  final league =
    widget.match["league"]["name"]
        .toString()
        .toLowerCase();        

int homeStrength = 50;
int awayStrength = 50;

double homeForm = 0;
double awayForm = 0;

double homeAttack = 0;
double awayAttack = 0;

double homeDefense = 0;
double awayDefense = 0;

if (homeStats != null) {
  final homeSplit = homeStats!["home"];

  homeAttack = double.tryParse(
        (homeSplit != null && homeSplit["matches"] > 0
                ? homeSplit["avgGoalsFor"]
                : homeStats!["avgGoalsFor"])
            .toString(),
      ) ??
      1.0;

  homeDefense = 3 -
      (double.tryParse(
            (homeSplit != null && homeSplit["matches"] > 0
                    ? homeSplit["avgGoalsAgainst"]
                    : homeStats!["avgGoalsAgainst"])
                .toString(),
          ) ??
          1.0);

  homeForm = (((int.tryParse(
                    homeStats!["wins"].toString(),
                  ) ??
                  0) *
              3) +
          (int.tryParse(
                homeStats!["draws"].toString(),
              ) ??
              0))
      .toDouble();
}

if (awayStats != null) {
  final awaySplit = awayStats!["away"];

  awayAttack = double.tryParse(
        (awaySplit != null && awaySplit["matches"] > 0
                ? awaySplit["avgGoalsFor"]
                : awayStats!["avgGoalsFor"])
            .toString(),
      ) ??
      1.0;

  awayDefense = 3 -
      (double.tryParse(
            (awaySplit != null && awaySplit["matches"] > 0
                    ? awaySplit["avgGoalsAgainst"]
                    : awayStats!["avgGoalsAgainst"])
                .toString(),
          ) ??
          1.0);

  awayForm = (((int.tryParse(
                    awayStats!["wins"].toString(),
                  ) ??
                  0) *
              3) +
          (int.tryParse(
                awayStats!["draws"].toString(),
              ) ??
              0))
      .toDouble();
}
// ========================================
// EQUIPOS
// ========================================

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

// Peso según la competición

if (league.contains("champions")) {
  homeStrength += 8;
  awayStrength += 8;
}

if (league.contains("premier")) {
  homeStrength += 6;
  awayStrength += 6;
}

if (league.contains("laliga")) {
  homeStrength += 5;
  awayStrength += 5;
}

if (league.contains("serie a")) {
  homeStrength += 5;
  awayStrength += 5;
}

if (league.contains("bundesliga")) {
  homeStrength += 5;
  awayStrength += 5;
}

if (league.contains("libertadores")) {
  homeStrength += 7;
  awayStrength += 7;
}

if (league.contains("world cup")) {
  homeStrength += 10;
  awayStrength += 10;
}

// Ventaja real por jugar de local

int homeAdvantage = 5;

if (eliteTeams.contains(homeTeam)) {
  homeAdvantage = 8;
}

if (strongTeams.contains(homeTeam)) {
  homeAdvantage = 6;
}

homeStrength += homeAdvantage;

final strengthDifference =
    (homeStrength - awayStrength).abs();

if (strengthDifference >= 20) {

  if (homeStrength > awayStrength) {
    homeStrength += 8;
  } else {
    awayStrength += 8;
  }

}

// ventaja adicional para equipos fuertes jugando en casa

if (eliteTeams.contains(homeTeam)) {
  homeStrength += 4;
}

if (strongTeams.contains(homeTeam)) {
  homeStrength += 2;
}

debugPrint("========== TEAM STATS ==========");

debugPrint("HOME STATS VARIABLE:");
debugPrint(homeStats.toString());

debugPrint("AWAY STATS VARIABLE:");
debugPrint(awayStats.toString());

debugPrint("MATCH STATS:");
debugPrint(widget.match["stats"].toString());


// La forma reciente influye, pero no domina

homeStrength += (homeForm * 1.2).round();
awayStrength += (awayForm * 1.2).round();

// El ataque es el factor más importante

homeStrength += (homeAttack * 3.5).round();
awayStrength += (awayAttack * 3.5).round();

// La defensa también pesa

homeStrength += (homeDefense * 2.5).round();
awayStrength += (awayDefense * 2.5).round();

// Bonus por capacidad ofensiva

if (homeAttack >= 2.5) {
  homeStrength += 4;
} else if (homeAttack >= 2.0) {
  homeStrength += 2;
}

if (awayAttack >= 2.5) {
  awayStrength += 4;
} else if (awayAttack >= 2.0) {
  awayStrength += 2;
}

// Penalización por defensa débil

if (homeDefense <= 0.5) {
  homeStrength -= 2;
}

if (awayDefense <= 0.5) {
  awayStrength -= 2;
}

// Historial entre ambos equipos

if (headToHead != null) {

  final int homeWins =
      (headToHead!["homeWins"] ?? 0).toInt();

  final int awayWins =
      (headToHead!["awayWins"] ?? 0).toInt();

  final int draws =
      (headToHead!["draws"] ?? 0).toInt();

  final int totalMatches =
      (headToHead!["matches"] ?? 0).toInt();

  if (totalMatches >= 3) {

    homeStrength += homeWins * 3;

    awayStrength += awayWins * 3;

    if (draws >= 3) {

      homeStrength -= 1;
      awayStrength -= 1;

    }

  }

}

// ==========================================
// PESO SEGÚN CANTIDAD DE PARTIDOS DISPONIBLES
// ==========================================

final int homeMatches =
    int.tryParse(
      homeStats?["matches"]?.toString() ?? "0",
    ) ??
    0;

final int awayMatches =
    int.tryParse(
      awayStats?["matches"]?.toString() ?? "0",
    ) ??
    0;

// Máximo peso cuando tenemos 5 o más partidos
final double homeReliability =
    (homeMatches / 5).clamp(0.0, 1.0).toDouble();

final double awayReliability =
    (awayMatches / 5).clamp(0.0, 1.0).toDouble();

// Promedio neutral utilizado cuando hay pocos datos
const double neutralGoals = 1.30;

// Ataque ajustado según cantidad de partidos
final double adjustedHomeAttack =
    neutralGoals +
    (homeAttack - neutralGoals) * homeReliability;

final double adjustedAwayAttack =
    neutralGoals +
    (awayAttack - neutralGoals) * awayReliability;

// Defensa ajustada según cantidad de partidos
final double homeGoalsAgainst =
    3 - homeDefense;

final double awayGoalsAgainst =
    3 - awayDefense;

final double adjustedHomeGoalsAgainst =
    neutralGoals +
    (homeGoalsAgainst - neutralGoals) *
        homeReliability;

final double adjustedAwayGoalsAgainst =
    neutralGoals +
    (awayGoalsAgainst - neutralGoals) *
        awayReliability;

debugPrint(
  "📊 CONFIABILIDAD STATS HOME: ${(homeReliability * 100).toStringAsFixed(0)}%",
);

debugPrint(
  "📊 CONFIABILIDAD STATS AWAY: ${(awayReliability * 100).toStringAsFixed(0)}%",
);

double expectedHomeGoals =
    (adjustedHomeAttack * 0.70) +
    (homeForm * 0.12) +
    (homeStrength / 110) -
    (adjustedAwayGoalsAgainst * 0.25);

double expectedAwayGoals =
    (adjustedAwayAttack * 0.70) +
    (awayForm * 0.12) +
    (awayStrength / 130) -
    (adjustedHomeGoalsAgainst * 0.25);

// Evitar valores negativos

if (expectedHomeGoals < 0.2) {
  expectedHomeGoals = 0.2;
}

if (expectedAwayGoals < 0.2) {
  expectedAwayGoals = 0.2;
}

  debugPrint(
    "xG HOME: ${expectedHomeGoals.toStringAsFixed(2)}");

debugPrint(
    "xG AWAY: ${expectedAwayGoals.toStringAsFixed(2)}");    

int convertXGToGoals(double xg) {

  if (xg < 0.60) return 0;

  if (xg < 1.20) return 1;

  if (xg < 1.90) return 2;

  if (xg < 2.60) return 3;

  if (xg < 3.30) return 4;

  return 5;

}

int predictedHomeGoals =
    convertXGToGoals(expectedHomeGoals);

int predictedAwayGoals =
    convertXGToGoals(expectedAwayGoals);

 // ==========================================
// LIMITAR PREDICCIÓN SEGÚN DATOS DISPONIBLES
// ==========================================

if (homeMatches < 3 || awayMatches < 3) {
  if (predictedHomeGoals > 2) {
    predictedHomeGoals = 2;
  }

  if (predictedAwayGoals > 2) {
    predictedAwayGoals = 2;
  }
}

if (homeMatches < 2 || awayMatches < 2) {
  if (predictedHomeGoals > 1) {
    predictedHomeGoals = 1;
  }

  if (predictedAwayGoals > 1) {
    predictedAwayGoals = 1;
  }
}   

// Reducir goles cuando ambos ataques son bajos

if (homeAttack < 1.2 && awayAttack < 1.2) {

  if (predictedHomeGoals > 2) {
    predictedHomeGoals = 2;
  }

  if (predictedAwayGoals > 2) {
    predictedAwayGoals = 2;
  }

}

// Limitar resultados exagerados

predictedHomeGoals =
    predictedHomeGoals.clamp(0, 4);

predictedAwayGoals =
    predictedAwayGoals.clamp(0, 4);

// Si ambos son muy altos, reducir un poco el marcador

if (predictedHomeGoals >= 3 &&
    predictedAwayGoals >= 3) {

  if (predictedHomeGoals > predictedAwayGoals) {
    predictedAwayGoals--;
  } else if (predictedAwayGoals > predictedHomeGoals) {
    predictedHomeGoals--;
  }
}

debugPrint(
    "PREDICCION: $predictedHomeGoals - $predictedAwayGoals");

int confidence = 55;

final difference =
    (homeStrength - awayStrength).abs();

final xgDifference =
    (expectedHomeGoals - expectedAwayGoals).abs();

if (difference >= 40) {
  confidence = 88;
} else if (difference >= 30) {
  confidence = 80;
} else if (difference >= 20) {
  confidence = 72;
} else if (difference >= 10) {
  confidence = 64;
}

// Ajuste por diferencia de goles esperados

if (xgDifference >= 1.5) {
  confidence += 6;
} else if (xgDifference >= 1.0) {
  confidence += 4;
} else if (xgDifference <= 0.30) {
  confidence -= 6;
}

// Ajuste por forma reciente

final formDifference =
    (homeForm - awayForm).abs();

if (formDifference >= 10) {
  confidence += 5;
} else if (formDifference >= 6) {
  confidence += 3;
}

// Ajuste por historial directo

if (headToHead != null) {

  final int totalMatches =
      (headToHead!["matches"] ?? 0).toInt();

  if (totalMatches >= 3) {

    final int winsDifference =
    (((headToHead!["homeWins"] ?? 0).toInt()) -
    ((headToHead!["awayWins"] ?? 0).toInt()))
        .abs();

    confidence += winsDifference * 2;

  }

}

// Limitar entre 50% y 95%

confidence = confidence.clamp(50, 95);

// Equipos muy parejos

if (difference <= 4) {
  homeStrength += 1;
  awayStrength += 1;
}

if (difference >= 15) {

  if (homeStrength > awayStrength) {

    predictedHomeGoals += 1;

    if (predictedAwayGoals > 0) {
      predictedAwayGoals -= 1;
    }

  } else {

    predictedAwayGoals += 1;

    if (predictedHomeGoals > 0) {
      predictedHomeGoals -= 1;
    }

  }

}

predictedHomeGoals = predictedHomeGoals.clamp(0, 5);
predictedAwayGoals = predictedAwayGoals.clamp(0, 5);

predictedScore =
    "$predictedHomeGoals - $predictedAwayGoals";

predictionConfidence = confidence;

// Ajuste final de confianza según el marcador esperado

if (predictedHomeGoals == predictedAwayGoals) {
  predictionConfidence -= 5;
}

predictionConfidence =
    predictionConfidence.clamp(50, 95);


int draw;

if (difference <= 5) {
  draw = 32;
} else if (difference <= 10) {
  draw = 27;
} else if (difference <= 20) {
  draw = 22;
} else if (difference <= 30) {
  draw = 16;
} else {
  draw = 10;
}

// Ajuste usando la diferencia de xG

if (xgDifference <= 0.30) {
  draw += 6;
} else if (xgDifference <= 0.60) {
  draw += 3;
} else if (xgDifference >= 1.50) {
  draw -= 4;
}

draw = draw.clamp(8, 35);

final total =
    homeStrength + awayStrength;

int home =
    ((homeStrength / total) * (100 - draw)).round();

int away =
    (100 - draw) - home;

// Evitar diferencias exageradas

if ((home - away).abs() > 40) {
  if (home > away) {
    home -= 5;
    away += 5;
  } else {
    away -= 5;
    home += 5;
  }
}

// Ajuste para favoritos muy fuertes

if (homeStrength >= awayStrength + 20) {
  home += 3;
  away -= 3;
}

if (awayStrength >= homeStrength + 20) {
  away += 3;
  home -= 3;
}

home = home.clamp(5, 90);
away = away.clamp(5, 90);
draw = draw.clamp(5, 35);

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

Future<void> showTeamDetails(dynamic team) async {

final leagueName =
    widget.match["league"]["name"];

final lastMatches = await ApiService.getTeamLastMatches(team["name"]);

if (!mounted) return;

  showDialog(
    context: context,
    builder: (context) {
      return AlertDialog(
        backgroundColor: const Color(0xFF1B2230),

        title: Column(
          children: [

            Image.network(
  ApiService.getLogo(
  team["logo"] ?? "",
  int.tryParse(team["id"].toString(),
  ),
  ),
  width: MediaQuery.of(context).size.width < 500 ? 55 : 80,
  height: MediaQuery.of(context).size.width < 500 ? 55 : 80,
  fit: BoxFit.contain,
  errorBuilder: (context, error, stackTrace) {

    debugPrint(
      "ERROR LOGO TEAM DETAILS: $error"
    );

    return const Icon(
      Icons.sports_soccer,
      size: 80,
    );
  },
),
            SizedBox(
  height:
      MediaQuery.of(context).size.width < 500
          ? 6
          : 12,

    ),

            Text(
              team["name"],
              textAlign: TextAlign.center,
              style: TextStyle(
                color: Colors.white,
                fontSize:
    MediaQuery.of(context).size.width < 500
        ? 18
        : 24,
                fontWeight: FontWeight.bold,
              ),
            ),
          ],
        ),

        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [

        Container(
  width:
    MediaQuery.of(context).size.width < 500
        ? 220
        : 380,
  padding: EdgeInsets.all(
  MediaQuery.of(context).size.width < 500
      ? 10
      : 16,
),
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

SizedBox(
  height:
      MediaQuery.of(context).size.width < 500
          ? 8
          : 12,
),

Row(
  mainAxisAlignment:
      MainAxisAlignment.spaceBetween,
  children: const [
    Text("🌍 País"),
    Text("Próximamente"),
  ],
),

SizedBox(
  height:
      MediaQuery.of(context).size.width < 500
          ? 8
          : 12,
),

Row(
  mainAxisAlignment:
      MainAxisAlignment.spaceBetween,
  children: const [
    Text("📈 Forma"),
    Text("Próximamente"),
  ],
),

SizedBox(
  height:
      MediaQuery.of(context).size.width < 500
          ? 8
          : 12,
),

Row(
  mainAxisAlignment:
      MainAxisAlignment.spaceBetween,
  children: const [
    Text("🏅 Ranking"),
    Text("Próximamente"),
  ],
),
    ],
  ),
),

const SizedBox(height: 14),

if (lastMatches.isEmpty)
  const Text(
    "Sin partidos recientes registrados",
    style: TextStyle(color: Colors.white54, fontSize: 13),
  )
else
  Container(
    width:
      MediaQuery.of(context).size.width < 500
          ? 220
          : 380,
    padding: const EdgeInsets.all(12),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.05),
      borderRadius: BorderRadius.circular(14),
    ),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          "⚽ Últimos 5 partidos",
          style: TextStyle(
            color: Colors.white70,
            fontWeight: FontWeight.bold,
            fontSize: 13,
          ),
        ),
        const SizedBox(height: 8),
        ...lastMatches.map((match) {
          final homeName = match["home_team_name"] ?? "";
          final awayName = match["away_team_name"] ?? "";
          final homeScore = match["home_score"] ?? 0;
          final awayScore = match["away_score"] ?? 0;

          final isHome = homeName == team["name"];
          final opponent = isHome ? awayName : homeName;
          final teamScore = isHome ? homeScore : awayScore;
          final opponentScore = isHome ? awayScore : homeScore;

          String resultLetter;
          Color resultColor;

          if (teamScore > opponentScore) {
            resultLetter = "V";
            resultColor = const Color(0xFF2ECC71);
          } else if (teamScore < opponentScore) {
            resultLetter = "D";
            resultColor = const Color(0xFFE74C3C);
          } else {
            resultLetter = "E";
            resultColor = const Color(0xFFF1C40F);
          }

          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Row(
              children: [
                Container(
                  width: 22,
                  height: 22,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: resultColor,
                    borderRadius: BorderRadius.circular(6),
                  ),
                  child: Text(
                    resultLetter,
                    style: const TextStyle(
                      color: Colors.black,
                      fontWeight: FontWeight.bold,
                      fontSize: 12,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    "vs $opponent",
                    style: const TextStyle(fontSize: 13),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                Text(
                  "$teamScore - $opponentScore",
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 13,
                  ),
                ),
              ],
            ),
          );
        }),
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
      widget.match["fixture"]["status"]["short"] ?? "";

  String statusText;

  switch (status) {
    case "NS":
      statusText = "⚪ Próximamente";
      break;

    case "1H":
      statusText = "🟢 Primer tiempo";
      break;

    case "HT":
      statusText = "🟡 Descanso";
      break;

    case "2H":
      statusText = "🟢 Segundo tiempo";
      break;

    case "FT":
      statusText = "🔴 Finalizado";
      break;

    default:
      statusText = status;
  }

  showDialog(
    context: context,
    builder: (context) {
      return AlertDialog(
        backgroundColor: const Color(0xFF1B2230),

        insetPadding: EdgeInsets.symmetric(
          horizontal:
              MediaQuery.of(context).size.width < 500
                  ? 20
                  : 40,
          vertical:
              MediaQuery.of(context).size.width < 500
                  ? 10
                  : 20,
        ),

        title: Column(
          children: [

            Row(
              mainAxisAlignment:
                  MainAxisAlignment.spaceEvenly,
              children: [

                Flexible(
                  flex: 1,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [

                      Image.network(
                        ApiService.getLogo(
  widget.match["teams"]["home"]["logo"] ?? "",
  int.tryParse(
    widget.match["teams"]["home"]["id"].toString(),
  ),
),
                        width: MediaQuery.of(context).size.width < 500 ? 36 : 50,
                        height: MediaQuery.of(context).size.width < 500 ? 36 : 50,
                      ),

                      const SizedBox(height: 6),

                      SizedBox(
                        width: double.infinity,
                        child: Text(
                          widget.match["teams"]["home"]["name"],
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: MediaQuery.of(context).size.width < 500 ? 14 : 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),

                      const SizedBox(height: 6),

                      const SizedBox.shrink(),

                    ],
                  ),
                ),

                const Text(
                  "VS",
                  style: TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),

                Flexible(
                  flex: 1,
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [

                      Image.network(
 ApiService.getLogo(
  widget.match["teams"]["away"]["logo"] ?? "",
  int.tryParse(
    widget.match["teams"]["away"]["id"].toString(),
  ),
),
                        width: MediaQuery.of(context).size.width < 500 ? 36 : 50,
                        height: MediaQuery.of(context).size.width < 500 ? 36 : 50,
                      ),

                      const SizedBox(height: 6),

                      SizedBox(
                        width: double.infinity,
                        child: Text(
                          widget.match["teams"]["away"]["name"],
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: MediaQuery.of(context).size.width < 500 ? 14 : 16,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),

                      const SizedBox(height: 6),

                      const SizedBox.shrink(),

                    ],
                  ),
                ),

              ],
            ),

          ],
        ),

        content: SizedBox(
          width: 350,
          child: SingleChildScrollView(
            child: Column(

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

  const SizedBox(height: 12),

  Container(
    padding: const EdgeInsets.all(10),
    decoration: BoxDecoration(
      color: Colors.white.withValues(alpha: 0.05),
      borderRadius: BorderRadius.circular(14),
    ),
    child: Column(
      children: [

        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text("🏆 Local"),
            Text("$homeProb%"),
          ],
        ),

        const SizedBox(height: 8),

        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text("🤝 Empate"),
            Text("$drawProb%"),
          ],
        ),

        const SizedBox(height: 8),

        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text("✈️ Visita"),
            Text("$awayProb%"),
          ],
        ),

      ],
    ),
  ),

  const SizedBox(height: 18),

  const Text(
    "Predicción IA",
    style: TextStyle(
      color: Colors.greenAccent,
      fontWeight: FontWeight.bold,
    ),
  ),

  const SizedBox(height: 6),

  Text(
    predictedScore,
    style: const TextStyle(
      color: Colors.greenAccent,
      fontSize: 28,
      fontWeight: FontWeight.bold,
    ),
  ),

  const SizedBox(height: 6),

  Text(
    "Confiabilidad IA: $predictionConfidence%",
    style: const TextStyle(
      color: Colors.white70,
    ),
  ),

  const SizedBox(height: 12),

  Text(
    "${widget.match["goals"]["home"] ?? 0} - ${widget.match["goals"]["away"] ?? 0}",
    style: const TextStyle(
      color: Colors.white,
      fontSize: 30,
      fontWeight: FontWeight.bold,
    ),
  ),

  const SizedBox(height: 10),

  Text(
    statusText,
    style: TextStyle(
      fontSize: 18,
      fontWeight: FontWeight.bold,
      color: status == "FT"
          ? Colors.redAccent
          : status == "NS"
              ? Colors.orangeAccent
              : Colors.greenAccent,
    ),
  ),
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

  padding: EdgeInsets.all(
    MediaQuery.of(context).size.width < 500
        ? 6
        : 10,
  ),

  decoration: BoxDecoration(
    color: Colors.white.withValues(alpha:0.05),
    borderRadius: BorderRadius.circular(20),
    border: Border.all(color: Colors.white10),

  
  ),
  child: ClipRRect(
  borderRadius: BorderRadius.circular(20),
  child: Padding(
    padding: EdgeInsets.symmetric(
  horizontal: 10,
  vertical: MediaQuery.of(context).size.width < 500
      ? 4
      : 10,
),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [

         Row(
  children: [

    Image.network(
  ApiService.getLogo(
    widget.match["league"]["logo"],
  ),
  width: 20,
  height: 20,

  loadingBuilder: (
    context,
    child,
    loadingProgress,
  ) {
    if (loadingProgress == null) {
      debugPrint("LOGO LIGA CARGADO");
      return child;
    }

    return const SizedBox(
      width: 20,
      height: 20,
      child: CircularProgressIndicator(
        strokeWidth: 2,
      ),
    );
  },

  errorBuilder: (
    context,
    error,
    stackTrace,
  ) {

    debugPrint(
      "ERROR LOGO LIGA: $error"
    );

    return const Icon(
      Icons.sports_soccer,
      size: 20,
    );
  },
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
      Image.network(
              ApiService.getLogo(
  widget.match["teams"]["home"]["logo"] ?? "",
  int.tryParse(
    widget.match["teams"]["home"]["id"].toString(),
  ),
),
  width: MediaQuery.of(context).size.width < 500
    ? 36
    : 50,

height: MediaQuery.of(context).size.width < 500
    ? 36
    : 50,
  fit: BoxFit.contain,
  errorBuilder: (context, error, stackTrace) {

    debugPrint(
      "ERROR ESCUDO LOCAL: $error"
    );

    return const Icon(
      Icons.sports_soccer,
      size: 50,
    );
  },
),

      const SizedBox(width: 8),

      Expanded(
        child: Text(
          widget.match["teams"]["home"]["name"],
          style: TextStyle(
            fontSize:
    MediaQuery.of(context).size.width < 500
        ? 12
        : MediaQuery.of(context).size.width < 700
            ? 14
            : 18,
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
            "${homeXG.toStringAsFixed(1)} G",
            style: TextStyle(
              fontSize:
    MediaQuery.of(context).size.width < 500
        ? 11
        : 14,
              color: Colors.white54,
            ),
          ),
        ],
      ),
    ),

    // CENTRO
    SizedBox(
  width:
      MediaQuery.of(context).size.width < 500
          ? 75
          : 110,
      child: Column(
        children: [

          const SizedBox(height: 2),

          Text(
  "$homeGoals - $awayGoals",
  style: TextStyle(
    fontSize:
    MediaQuery.of(context).size.width < 500
        ? 18
        : 22,
    fontWeight: FontWeight.bold,
    color: Colors.white,
  ),
),

const SizedBox(height: 1),

Text(
  "Empate $drawProb%",
  style: const TextStyle(
    color: Colors.white54,
    fontSize: 11,
  ),
),

const SizedBox(height: 4),

Container(
  padding: const EdgeInsets.symmetric(
    horizontal: 8,
    vertical: 2,
  ),
  decoration: BoxDecoration(
    color: Colors.white.withValues(alpha: 0.05),
    borderRadius: BorderRadius.circular(12),
  ),
  child: Text(
    predictionText,
    textAlign: TextAlign.center,
    style: TextStyle(
      color: Colors.white,
      fontSize:
    MediaQuery.of(context).size.width < 500
        ? 10
        : 11,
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
        ? 12
        : MediaQuery.of(context).size.width < 700
            ? 14
            : 18,
            fontWeight: FontWeight.w700,
          ),
        ),
      ),

      const SizedBox(width: 8),

      Image.network(
              ApiService.getLogo(
  widget.match["teams"]["away"]["logo"] ?? "",
  int.tryParse(
    widget.match["teams"]["away"]["id"].toString(),
  ),
),
  width: MediaQuery.of(context).size.width < 500
    ? 36
    : 50,

height: MediaQuery.of(context).size.width < 500
    ? 36
    : 50,
  fit: BoxFit.contain,

  loadingBuilder: (
    context,
    child,
    loadingProgress,
  ) {
    if (loadingProgress == null) {
      debugPrint("ESCUDO VISITANTE CARGADO");
      return child;
    }

    return const CircularProgressIndicator();
  },

  errorBuilder: (
    context,
    error,
    stackTrace,
  ) {

    debugPrint(
      "ERROR ESCUDO VISITANTE: $error"
    );

    return const Icon(
      Icons.sports_soccer,
      size: 50,
    );
  },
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
    "${awayXG.toStringAsFixed(1)} G",
    style: TextStyle(
      color: Colors.white54,
      fontSize:
    MediaQuery.of(context).size.width < 500
        ? 11
        : 14,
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