import 'dart:math' show cos, sqrt, asin;
import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:location/location.dart';
import 'package:first_app/local_packages/google_place/google_place.dart';

class NearbyMatchesMapScreen extends StatefulWidget {
  const NearbyMatchesMapScreen({super.key});

  @override
  State<NearbyMatchesMapScreen> createState() => _NearbyMatchesMapScreenState();
}

class _NearbyMatchesMapScreenState extends State<NearbyMatchesMapScreen> {
  final Completer<GoogleMapController> _controller = Completer();
  LatLng? userLocation;
  final List<Marker> markers = [];
  final TextEditingController _searchController = TextEditingController();
  late GooglePlaceService googlePlace;

  List<PlaceSuggestion> _suggestions = [];
  bool _isSearching = false;

  @override
  void initState() {
    super.initState();
    googlePlace = GooglePlaceService("AIzaSyCJ8os2e1tA3JjOm3yXRng1vsKF6AZZZt8");
    _getUserLocation();
  }

  Future<void> _getUserLocation() async {
    final location = Location();

    bool serviceEnabled = await location.serviceEnabled();
    if (!serviceEnabled) {
      serviceEnabled = await location.requestService();
      if (!serviceEnabled) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Trebuie să activezi serviciul de locație.'),
          ),
        );
        return;
      }
    }

    PermissionStatus permissionGranted = await location.hasPermission();
    if (permissionGranted == PermissionStatus.denied) {
      permissionGranted = await location.requestPermission();
      if (permissionGranted != PermissionStatus.granted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Ai refuzat permisiunea pentru locație.'),
          ),
        );
        return;
      }
    }

    final locData = await location.getLocation();
    if (!mounted) return;

    setState(() {
      userLocation = LatLng(locData.latitude!, locData.longitude!);
    });

    final controller = await _controller.future;
    controller.animateCamera(CameraUpdate.newLatLngZoom(userLocation!, 12));

    _loadMatches();
  }

  Future<void> _loadMatches() async {
    if (userLocation == null) return;

    final snapshot =
        await FirebaseFirestore.instance.collection('Matches').get();
    final matches = snapshot.docs;

    markers.clear();

    for (var doc in matches) {
      final data = doc.data();

      final double? matchLat = data['latitude']?.toDouble();
      final double? matchLng = data['longitude']?.toDouble();

      if (matchLat == null || matchLng == null) continue;

      final distance = _calculateDistance(
        userLocation!.latitude,
        userLocation!.longitude,
        matchLat,
        matchLng,
      );

      if (distance <= 50) {
        final marker = Marker(
          markerId: MarkerId(doc.id),
          position: LatLng(matchLat, matchLng),
          infoWindow: InfoWindow(
            title: data['sport'],
            snippet: '${data['location']} (${data['city']})',
          ),
        );
        markers.add(marker);
      }
    }

    setState(() {});
  }

  double _calculateDistance(lat1, lon1, lat2, lon2) {
    const p = 0.017453292519943295;
    final a =
        0.5 -
        cos((lat2 - lat1) * p) / 2 +
        cos(lat1 * p) * cos(lat2 * p) * (1 - cos((lon2 - lon1) * p)) / 2;
    return 12742 * asin(sqrt(a));
  }

  void _loadSuggestions(String input) async {
    if (input.length < 3) {
      setState(() {
        _suggestions = [];
      });
      return;
    }

    setState(() {
      _isSearching = true;
    });

    final results = await googlePlace.autocomplete(input);

    setState(() {
      _suggestions = results;
      _isSearching = false;
    });
  }

  void _selectSuggestion(PlaceSuggestion suggestion) async {
    final details = await googlePlace.getPlaceDetails(suggestion.placeId);

    setState(() {
      userLocation = LatLng(details.lat, details.lng);
      _searchController.text = suggestion.description;
      _suggestions = [];
    });

    final controller = await _controller.future;
    controller.animateCamera(CameraUpdate.newLatLngZoom(userLocation!, 12));
    _loadMatches();
  }

  @override
  Widget build(BuildContext context) {
    final fallbackLocation = const LatLng(45.9432, 24.9668);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Meciuri din apropiere'),
        backgroundColor: const Color(0xFF00C853),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Column(
              children: [
                Row(
                  children: [
                    Expanded(
                      child: TextField(
                        controller: _searchController,
                        decoration: const InputDecoration(
                          hintText: "Caută o locație...",
                          fillColor: Colors.white,
                          filled: true,
                        ),
                        onChanged: _loadSuggestions,
                      ),
                    ),
                    IconButton(
                      icon: const Icon(Icons.search),
                      onPressed: () => _loadSuggestions(_searchController.text),
                    ),
                  ],
                ),
                if (_suggestions.isNotEmpty)
                  Container(
                    color: Colors.white,
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: _suggestions.length,
                      itemBuilder: (context, index) {
                        final suggestion = _suggestions[index];
                        return ListTile(
                          title: Text(suggestion.description),
                          onTap: () => _selectSuggestion(suggestion),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
          Expanded(
            child:
                userLocation == null
                    ? const Center(child: CircularProgressIndicator())
                    : GoogleMap(
                      initialCameraPosition: CameraPosition(
                        target: userLocation ?? fallbackLocation,
                        zoom: 12,
                      ),
                      myLocationEnabled: true,
                      myLocationButtonEnabled: true,
                      onMapCreated:
                          (controller) => _controller.complete(controller),
                      markers: markers.toSet(),
                    ),
          ),
        ],
      ),
    );
  }
}
