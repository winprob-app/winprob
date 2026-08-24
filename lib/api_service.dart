import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';

class ApiService {

  static const String baseUrl =
    "https://winprob-backend-node.onrender.com";

  static String getLogo(String? url, [int? teamId]) {
  if (url == null || url.isEmpty) {
    debugPrint("⚠️ GET LOGO: URL VACÍA - teamId=$teamId");
    return "";
  }

  final finalUrl = teamId != null
      ? "$baseUrl/logo?teamId=$teamId&url=${Uri.encodeComponent(url)}"
      : "$baseUrl/logo?url=${Uri.encodeComponent(url)}";

  debugPrint("🖼️ GET LOGO");
  debugPrint("   teamId: $teamId");
  debugPrint("   original: $url");
  debugPrint("   final: $finalUrl");

  return finalUrl;
}

  static Future<List<dynamic>> getMatches() async {
  try {

    final response = await http.get(
      Uri.parse("$baseUrl/matches"),
    );

    debugPrint("STATUS CODE: ${response.statusCode}");
    debugPrint("BODY: ${response.body}");

    final data = jsonDecode(response.body);

    if (data is List) {

      debugPrint("PARTIDOS RECIBIDOS: ${data.length}");

      if (data.isNotEmpty) {
        debugPrint("========== PRIMER PARTIDO ==========");
        debugPrint(data.first.toString());
      }

      return data;
    }

    return [];

  } catch (e) {
    debugPrint("ERROR API: $e");
    return [];
  }
}

static Future<Map<String, dynamic>?> getTeamStats(
  int teamId, {
  int limit = 10,
}) async {
  try {
    debugPrint("📊 SOLICITANDO STATS DEL EQUIPO: $teamId");

    final response = await http.get(
      Uri.parse(
        "$baseUrl/stats?teamId=$teamId&limit=$limit",
     ),
    );

    debugPrint(
      "📊 STATS TEAM $teamId - STATUS: ${response.statusCode}",
    );

    debugPrint(
      "📊 STATS TEAM $teamId - BODY: ${response.body}",
    );

    if (response.statusCode != 200) {
      return null;
    }

    final data = jsonDecode(response.body);

    if (data is Map<String, dynamic>) {
      return data;
    }

    return null;
  } catch (e) {
    debugPrint(
      "❌ ERROR OBTENIENDO STATS TEAM $teamId: $e",
    );

    return null;
  }
}

static Future<List<dynamic>> getTeamLastMatches(String teamName) async {
  try {
    final response = await http.get(
      Uri.parse(
        "$baseUrl/team-matches?teamName=${Uri.encodeComponent(teamName)}",
      ),
    );

    debugPrint("📜 ÚLTIMOS PARTIDOS - STATUS: ${response.statusCode}");

    if (response.statusCode != 200) {
      return [];
    }

    final data = jsonDecode(response.body);

    if (data is List) {
      return data;
    }

    return [];
  } catch (e) {
    debugPrint("❌ ERROR OBTENIENDO ÚLTIMOS PARTIDOS: $e");
    return [];
  }
}

}
