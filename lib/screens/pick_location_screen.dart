import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geocoding/geocoding.dart';
import 'package:first_app/local_packages/google_place/google_place.dart';

class PickLocationScreen extends StatefulWidget {
  const PickLocationScreen({super.key});

  @override
  State<PickLocationScreen> createState() => _PickLocationScreenState();
}

class _PickLocationScreenState extends State<PickLocationScreen> {
  final TextEditingController _searchController = TextEditingController();
  late GoogleMapController _mapController;
  LatLng? _pickedLocation;
  String? _pickedAddress;
  String? _pickedCity;
  List<PlaceSuggestion> predictions = [];

  final GooglePlaceService placeService = GooglePlaceService(
    'AIzaSyCJ8os2e1tA3JjOm3yXRng1vsKF6AZZZt8',
  );

  void _onMapCreated(GoogleMapController controller) {
    _mapController = controller;
  }

  Future<void> _onMapTap(LatLng coords) async {
    setState(() {
      _pickedLocation = coords;
    });
    try {
      final placemarks = await placemarkFromCoordinates(
        coords.latitude,
        coords.longitude,
      );
      if (placemarks.isNotEmpty) {
        final place = placemarks.first;
        setState(() {
          _pickedAddress =
              "${place.street}, ${place.locality ?? place.subAdministrativeArea ?? place.administrativeArea}, ${place.country}";
          _pickedCity =
              place.locality ??
              place.subAdministrativeArea ??
              place.administrativeArea ??
              '';
        });
      }
    } catch (_) {
      setState(() {
        _pickedAddress = 'Adresă indisponibilă';
        _pickedCity = '';
      });
    }
  }

  void autoCompleteSearch(String value) async {
    try {
      final results = await placeService.autocomplete(value);
      setState(() {
        predictions = results;
      });
    } catch (e) {
      debugPrint('Eroare la autocomplete: $e');
    }
  }

  void onSuggestionTap(PlaceSuggestion suggestion) async {
    try {
      final details = await placeService.getPlaceDetails(suggestion.placeId);
      if (details != null) {
        final latLng = LatLng(details.lat, details.lng);
        setState(() {
          _pickedLocation = latLng;
          _pickedAddress = details.address;
          _pickedCity = _extractCityFromAddress(details.address);
          _searchController.text = details.address;
          predictions = [];
        });
        _mapController.animateCamera(CameraUpdate.newLatLng(latLng));
      }
    } catch (e) {
      debugPrint('Eroare la getPlaceDetails: $e');
    }
  }

  String _extractCityFromAddress(String address) {
    final parts = address.split(',').map((e) => e.trim()).toList();
    for (int i = parts.length - 2; i >= 0; i--) {
      if (parts[i].contains(RegExp(r'[0-9]'))) continue;
      if (parts[i].toLowerCase().contains('romania')) continue;
      return parts[i];
    }
    return '';
  }

  void _submitLocation() {
    if (_pickedLocation != null && _pickedAddress != null) {
      Navigator.pop(context, {
        'lat': _pickedLocation!.latitude,
        'lng': _pickedLocation!.longitude,
        'address': _pickedAddress,
        'city': _pickedCity,
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Alege locația')),
      body: Stack(
        children: [
          GoogleMap(
            onMapCreated: _onMapCreated,
            initialCameraPosition: const CameraPosition(
              target: LatLng(44.4268, 26.1025),
              zoom: 13,
            ),
            onTap: _onMapTap,
            markers:
                _pickedLocation != null
                    ? {
                      Marker(
                        markerId: const MarkerId('picked'),
                        position: _pickedLocation!,
                      ),
                    }
                    : {},
          ),
          Positioned(
            top: 10,
            left: 15,
            right: 15,
            child: Column(
              children: [
                Material(
                  elevation: 5,
                  borderRadius: BorderRadius.circular(8),
                  child: TextField(
                    controller: _searchController,
                    onChanged: autoCompleteSearch,
                    decoration: const InputDecoration(
                      hintText: 'Caută locație...',
                      contentPadding: EdgeInsets.all(12),
                      border: InputBorder.none,
                    ),
                  ),
                ),
                if (predictions.isNotEmpty)
                  Container(
                    margin: const EdgeInsets.only(top: 5),
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: ListView.builder(
                      shrinkWrap: true,
                      itemCount: predictions.length,
                      itemBuilder: (context, index) {
                        return ListTile(
                          title: Text(predictions[index].description),
                          onTap: () => onSuggestionTap(predictions[index]),
                        );
                      },
                    ),
                  ),
              ],
            ),
          ),
          if (_pickedAddress != null)
            Positioned(
              bottom: 90,
              left: 20,
              right: 20,
              child: Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.9),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  'Adresă: $_pickedAddress\nOraș: $_pickedCity',
                  textAlign: TextAlign.center,
                ),
              ),
            ),
          Positioned(
            bottom: 20,
            left: 20,
            right: 20,
            child: ElevatedButton.icon(
              onPressed: _submitLocation,
              icon: const Icon(Icons.check),
              label: const Text('Confirmă locația'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.teal,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
