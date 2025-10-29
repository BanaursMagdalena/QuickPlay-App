import 'dart:convert';
import 'package:http/http.dart' as http;

class PlaceSuggestion {
  final String description;
  final String placeId;

  PlaceSuggestion({required this.description, required this.placeId});
}

class PlaceDetails {
  final double lat;
  final double lng;
  final String address;

  PlaceDetails({required this.lat, required this.lng, required this.address});
}

class GooglePlaceService {
  final String apiKey;
  final String baseUrl = 'https://maps.googleapis.com/maps/api/place';

  GooglePlaceService(this.apiKey);

  Future<List<PlaceSuggestion>> autocomplete(String input) async {
    final url =
        Uri.parse('$baseUrl/autocomplete/json?input=$input&key=$apiKey');
    final response = await http.get(url);

    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      final predictions = data['predictions'] as List;
      return predictions.map((p) {
        return PlaceSuggestion(
          description: p['description'],
          placeId: p['place_id'],
        );
      }).toList();
    } else {
      throw Exception('Eroare la autocomplete');
    }
  }

  // Future<PlaceDetails?> getFirstTextSearchResult(String query) async {
  //   final url = Uri.parse(
  //       '$baseUrl/textsearch/json?query=${Uri.encodeComponent(query)}&key=$apiKey');
  //   final response = await http.get(url);

  //   if (response.statusCode == 200) {
  //     final data = json.decode(response.body);
  //     final results = data['results'];
  //     if (results != null && results.isNotEmpty) {
  //       final first = results[0];
  //       final location = first['geometry']['location'];
  //       return PlaceDetails(
  //         lat: location['lat'],
  //         lng: location['lng'],
  //         address: first['formatted_address'] ?? first['name'] ?? query,
  //       );
  //     }
  //   }

  //   return null;
  // }

  Future<PlaceDetails> getPlaceDetails(String placeId) async {
    final url =
        Uri.parse('$baseUrl/details/json?place_id=$placeId&key=$apiKey');
    final response = await http.get(url);

    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      final result = data['result'];
      final location = result['geometry']['location'];
      return PlaceDetails(
        lat: location['lat'],
        lng: location['lng'],
        address: result['formatted_address'],
      );
    } else {
      throw Exception('Eroare la detalii locație');
    }
  }
}
