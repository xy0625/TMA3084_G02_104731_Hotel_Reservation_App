import 'dart:async';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

class HotelMapLocation {
  const HotelMapLocation({
    required this.id,
    required this.name,
    required this.location,
    required this.point,
  });

  static HotelMapLocation? tryParse(String id, Map<String, dynamic> data) {
    final latitude = data['latitude'] ?? data['lat'];
    final longitude = data['longitude'] ?? data['lng'];
    if (latitude is! num || longitude is! num) return null;

    final lat = latitude.toDouble();
    final lng = longitude.toDouble();
    if (lat < -90 || lat > 90 || lng < -180 || lng > 180) return null;

    return HotelMapLocation(
      id: id,
      name: data['name'] is String ? data['name'] as String : 'Hotel',
      location: data['location'] is String
          ? data['location'] as String
          : 'Unknown location',
      point: LatLng(lat, lng),
    );
  }

  final String id;
  final String name;
  final String location;
  final LatLng point;
}

class NearestHotel {
  const NearestHotel({required this.hotel, required this.distanceMeters});

  final HotelMapLocation hotel;
  final double distanceMeters;
}

NearestHotel? findNearestHotel(
  Iterable<HotelMapLocation> hotels,
  LatLng location,
) {
  NearestHotel? nearest;
  for (final hotel in hotels) {
    final distanceMeters = Geolocator.distanceBetween(
      location.latitude,
      location.longitude,
      hotel.point.latitude,
      hotel.point.longitude,
    );
    if (nearest == null || distanceMeters < nearest.distanceMeters) {
      nearest = NearestHotel(hotel: hotel, distanceMeters: distanceMeters);
    }
  }
  return nearest;
}

class HotelMapPage extends StatefulWidget {
  const HotelMapPage({super.key, this.firestore});

  final FirebaseFirestore? firestore;

  @override
  State<HotelMapPage> createState() => _HotelMapPageState();
}

class _HotelMapPageState extends State<HotelMapPage> {
  static const _fcsitUnimasCenter = LatLng(1.4681509, 110.4290985);

  final _mapController = MapController();
  final _searchController = TextEditingController();
  late final Stream<QuerySnapshot<Map<String, dynamic>>> _hotelsStream;
  Position? _currentPosition;
  HotelMapLocation? _selectedHotel;
  String _searchQuery = '';
  bool _isLocating = false;

  @override
  void initState() {
    super.initState();
    _hotelsStream = (widget.firestore ?? FirebaseFirestore.instance)
        .collection('hotels')
        .snapshots();
    _searchController.addListener(_onSearchChanged);
  }

  @override
  void dispose() {
    _searchController
      ..removeListener(_onSearchChanged)
      ..dispose();
    _mapController.dispose();
    super.dispose();
  }

  void _onSearchChanged() {
    setState(() => _searchQuery = _searchController.text.trim().toLowerCase());
  }

  void _showMessage(String message) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _showCurrentLocation() async {
    if (_isLocating) return;
    setState(() => _isLocating = true);
    try {
      if (!await Geolocator.isLocationServiceEnabled()) {
        _showMessage('Turn on location services to find your position.');
        return;
      }

      var permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }
      if (permission == LocationPermission.denied) {
        _showMessage('Location permission was denied.');
        return;
      }
      if (permission == LocationPermission.deniedForever) {
        _showMessage(
          'Location permission is disabled. Enable it in your device settings.',
        );
        return;
      }

      final position = await Geolocator.getCurrentPosition(
        locationSettings: const LocationSettings(
          accuracy: LocationAccuracy.high,
          timeLimit: Duration(seconds: 15),
        ),
      );
      if (!mounted) return;
      setState(() => _currentPosition = position);
      _mapController.move(LatLng(position.latitude, position.longitude), 15);
    } on TimeoutException {
      _showMessage('Getting your location timed out. Please try again.');
    } on LocationServiceDisabledException {
      _showMessage('Turn on location services to find your position.');
    } on PermissionDeniedException {
      _showMessage('Location permission is required to find your position.');
    } finally {
      if (mounted) setState(() => _isLocating = false);
    }
  }

  void _selectHotel(HotelMapLocation hotel) {
    setState(() => _selectedHotel = hotel);
    _mapController.move(hotel.point, 15);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Hotel Map')),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: _hotelsStream,
        builder: (context, snapshot) {
          final documents = snapshot.data?.docs ?? const [];
          final allHotels = documents
              .map(
                (document) =>
                    HotelMapLocation.tryParse(document.id, document.data()),
              )
              .whereType<HotelMapLocation>()
              .toList();
          final hotels = allHotels.where((hotel) {
            if (_searchQuery.isEmpty) return true;
            return hotel.name.toLowerCase().contains(_searchQuery) ||
                hotel.location.toLowerCase().contains(_searchQuery);
          }).toList();
          final selectedHotelId = _selectedHotel?.id;
          HotelMapLocation? visibleSelection;
          if (selectedHotelId != null) {
            for (final hotel in hotels) {
              if (hotel.id == selectedHotelId) {
                visibleSelection = hotel;
                break;
              }
            }
          }
          final position = _currentPosition;
          final nearestHotel = position == null
              ? null
              : findNearestHotel(
                  allHotels,
                  LatLng(position.latitude, position.longitude),
                );
          final showBottomCard = visibleSelection != null || position != null;

          return Stack(
            children: [
              FlutterMap(
                mapController: _mapController,
                options: const MapOptions(
                  initialCenter: _fcsitUnimasCenter,
                  initialZoom: 16,
                ),
                children: [
                  TileLayer(
                    urlTemplate:
                        'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                    userAgentPackageName: 'com.example.hotel_reservation_app',
                  ),
                  MarkerLayer(
                    markers: [
                      ...hotels.map(
                        (hotel) => Marker(
                          point: hotel.point,
                          width: 52,
                          height: 56,
                          child: IconButton(
                            tooltip: hotel.name,
                            onPressed: () => _selectHotel(hotel),
                            icon: Icon(
                              Icons.location_on,
                              size: 44,
                              color: hotel.id == visibleSelection?.id
                                  ? Theme.of(context).colorScheme.tertiary
                                  : Theme.of(context).colorScheme.primary,
                            ),
                          ),
                        ),
                      ),
                      if (_currentPosition case final position?)
                        Marker(
                          point: LatLng(position.latitude, position.longitude),
                          width: 40,
                          height: 40,
                          child: const Icon(
                            Icons.my_location,
                            color: Colors.blue,
                            size: 32,
                          ),
                        ),
                    ],
                  ),
                ],
              ),
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: TextField(
                        controller: _searchController,
                        decoration: InputDecoration(
                          hintText: 'Search hotels by name or location',
                          prefixIcon: const Icon(Icons.search),
                          suffixIcon: _searchQuery.isEmpty
                              ? null
                              : IconButton(
                                  tooltip: 'Clear search',
                                  onPressed: _searchController.clear,
                                  icon: const Icon(Icons.clear),
                                ),
                          border: InputBorder.none,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 76,
                right: 12,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: Theme.of(context).colorScheme.surface
                        .withValues(alpha: 0.9),
                    borderRadius: BorderRadius.circular(4),
                  ),
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 6, vertical: 3),
                    child: Text(
                      '© OpenStreetMap contributors',
                      style: TextStyle(fontSize: 10),
                    ),
                  ),
                ),
              ),
              Positioned(
                right: 16,
                bottom: showBottomCard ? 132 : 24,
                child: FloatingActionButton(
                  onPressed: _isLocating ? null : _showCurrentLocation,
                  tooltip: 'Show my location',
                  child: _isLocating
                      ? const SizedBox(
                          width: 22,
                          height: 22,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.my_location),
                ),
              ),
              if (snapshot.hasError)
                Positioned(
                  top: 76,
                  left: 12,
                  right: 12,
                  child: Card(
                    color: Theme.of(context).colorScheme.errorContainer,
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Text('Unable to load hotels: ${snapshot.error}'),
                    ),
                  ),
                )
              else if (snapshot.connectionState == ConnectionState.waiting)
                const Center(child: CircularProgressIndicator())
              else if (documents.isEmpty)
                const _MapMessage(
                  message: 'Add hotels to the hotels collection to map them.',
                )
              else if (hotels.isEmpty)
                _MapMessage(
                  message: _searchQuery.isNotEmpty
                      ? 'No matching hotels. Try another search.'
                      : 'Hotel documents need valid latitude and longitude fields.',
                )
              else if (documents.length != allHotels.length)
                Positioned(
                  left: 12,
                  right: 72,
                  bottom: showBottomCard ? 124 : 16,
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(10),
                      child: Text(
                        '${documents.length - allHotels.length} hotel(s) have no valid coordinates and are not shown.',
                      ),
                    ),
                  ),
                ),
              if (showBottomCard)
                Positioned(
                  left: 12,
                  right: 76,
                  bottom: 12,
                  child: Card(
                    child: Padding(
                      padding: const EdgeInsets.all(12),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          if (visibleSelection != null)
                            Row(
                              children: [
                                const Icon(Icons.hotel),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        visibleSelection.name,
                                        style: Theme.of(context)
                                            .textTheme
                                            .titleSmall,
                                      ),
                                      Text(visibleSelection.location),
                                    ],
                                  ),
                                ),
                                IconButton(
                                  tooltip: 'Close hotel details',
                                  onPressed: () =>
                                      setState(() => _selectedHotel = null),
                                  icon: const Icon(Icons.close),
                                ),
                              ],
                            ),
                          if (position != null) ...[
                            if (visibleSelection != null)
                              const Divider(height: 16),
                            if (nearestHotel != null)
                              Text(
                                'Nearest hotel: ${nearestHotel.hotel.name} · '
                                '${(nearestHotel.distanceMeters / 1000).toStringAsFixed(1)} km away',
                                style: Theme.of(context).textTheme.bodyMedium,
                              )
                            else
                              const Text(
                                'No hotels with valid coordinates were found.',
                              ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _MapMessage extends StatelessWidget {
  const _MapMessage({required this.message});

  final String message;

  @override
  Widget build(BuildContext context) {
    return Positioned(
      left: 16,
      right: 16,
      bottom: 16,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Text(message, textAlign: TextAlign.center),
        ),
      ),
    );
  }
}
