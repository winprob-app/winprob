import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter/foundation.dart';

class ApiService {

  static const String baseUrl =
    "https://winprob-backend-node.onrender.com";

  static String getLogo(String? url, [int? teamId]) {
  if (url == null || url.isEmpty) {
    return "";
  }

  if (teamId != null) {
    return "$baseUrl/logo?teamId=$teamId&url=${Uri.encodeComponent(url)}";
  }

  return "$baseUrl/logo?url=${Uri.encodeComponent(url)}";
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
}