import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';

class ApiService {

  static const String baseUrl =
  "https://winprob-backend-node.onrender.com";

  static Future<List<dynamic>> getMatches() async {
    try {
      final response = await http.get(
        Uri.parse("$baseUrl/matches"),
      );

      debugPrint("STATUS CODE: ${response.statusCode}");
      debugPrint("BODY: ${response.body}");

      final data = jsonDecode(response.body);

      if (data is List) {
        return data;
      }

      return [];

    } catch (e) {
      debugPrint("ERROR API: $e");
      return [];
    }
  }

  static Future<List<dynamic>> getTeamForm(int teamId) async {

    final response = await http.get(
      Uri.parse("$baseUrl/team-form/$teamId"),
    );

    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    }

    throw Exception(
      "Error obteniendo forma del equipo",
    );
  }

}