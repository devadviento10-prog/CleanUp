import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

import 'schedule_page.dart';

class MapPage extends StatefulWidget {
  const MapPage({
    super.key,
    required this.serviceType,
    required this.address,
    required this.notes,
  });

  final String serviceType;
  final String address;
  final String notes;

  @override
  State<MapPage> createState() => _MapPageState();
}

class _MapPageState extends State<MapPage> {
  final MapController _mapController = MapController();
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;

  LatLng? _currentLocation;
  List<Map<String, dynamic>> _cleaners = [];
  Map<String, dynamic>? _selectedCleaner;
  bool _isLoadingLocation = true;

  @override
  void initState() {
    super.initState();
    _loadLocation();
  }

  Future<void> _loadLocation() async {
    try {
      LocationPermission permission = await Geolocator.checkPermission();

      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.denied ||
          permission == LocationPermission.deniedForever) {
        throw Exception('Location permission denied');
      }

      final position = await Geolocator.getCurrentPosition();
      final current = LatLng(position.latitude, position.longitude);
      final cleaners = await _loadOnlineCleaners(current);

      if (!mounted) return;

      setState(() {
        _currentLocation = current;
        _cleaners = cleaners;
        _selectedCleaner = cleaners.isNotEmpty ? cleaners.first : null;
        _isLoadingLocation = false;
      });
    } catch (_) {
      const fallback = LatLng(15.9762, 120.5710);
      final cleaners = await _loadOnlineCleaners(fallback);

      if (!mounted) return;

      setState(() {
        _currentLocation = fallback;
        _cleaners = cleaners;
        _selectedCleaner = cleaners.isNotEmpty ? cleaners.first : null;
        _isLoadingLocation = false;
      });
    }
  }

  Future<List<Map<String, dynamic>>> _loadOnlineCleaners(LatLng base) async {
    final snapshot = await _firestore
        .collection('users')
        .where('activeRole', isEqualTo: 'cleaner')
        .where('availabilityStatus', isEqualTo: 'online')
        .where('adminApprovalStatus', isEqualTo: 'approved')
        .get();

    final cleaners = <Map<String, dynamic>>[];

    for (final doc in snapshot.docs) {
      final data = doc.data();

      final lat = data['liveLat'];
      final lng = data['liveLng'];

      if (lat is! num || lng is! num) continue;

      final cleanerLat = lat.toDouble();
      final cleanerLng = lng.toDouble();

      final firstName = (data['firstName'] ?? '').toString();
      final lastName = (data['lastName'] ?? '').toString();
      final fullName = '$firstName $lastName'.trim();

      final km = Geolocator.distanceBetween(
            base.latitude,
            base.longitude,
            cleanerLat,
            cleanerLng,
          ) /
          1000.0;

      cleaners.add({
        'id': doc.id,
        'name': fullName.isEmpty ? 'Cleaner' : fullName,
        'phone': (data['phone'] ?? '').toString(),
        'lat': cleanerLat,
        'lng': cleanerLng,
        'distance': '${km.toStringAsFixed(1)} km away',
        'serviceArea': (data['serviceArea'] ?? '').toString(),
        'experience': (data['experience'] ?? '').toString(),
        'cleaningRate': (data['cleaningRate'] ?? '').toString(),
      });
    }

    cleaners.sort((a, b) {
      final aDistance =
          double.tryParse(a['distance'].toString().split(' ').first) ?? 9999;
      final bDistance =
          double.tryParse(b['distance'].toString().split(' ').first) ?? 9999;
      return aDistance.compareTo(bDistance);
    });

    return cleaners;
  }

  List<LatLng> get _routePoints {
    if (_currentLocation == null || _selectedCleaner == null) return [];

    return [
      _currentLocation!,
      LatLng(
        (_selectedCleaner!['lat'] as num).toDouble(),
        (_selectedCleaner!['lng'] as num).toDouble(),
      ),
    ];
  }

  void _selectCleaner(Map<String, dynamic> cleaner) {
    setState(() {
      _selectedCleaner = cleaner;
    });

    _mapController.move(
      LatLng(
        (cleaner['lat'] as num).toDouble(),
        (cleaner['lng'] as num).toDouble(),
      ),
      15,
    );
  }

  void _continue() {
    if (_currentLocation == null || _selectedCleaner == null) return;

    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => SchedulePage(
          serviceType: widget.serviceType,
          address: widget.address,
          notes: widget.notes,
          customerLat: _currentLocation!.latitude,
          customerLng: _currentLocation!.longitude,
          cleaner: _selectedCleaner!,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final center = _currentLocation ?? const LatLng(15.9762, 120.5710);

    return Scaffold(
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: center,
              initialZoom: 14,
            ),
            children: [
              TileLayer(
                urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
                userAgentPackageName: 'com.example.cleanup',
                maxZoom: 19,
              ),
              if (_routePoints.isNotEmpty)
                PolylineLayer(
                  polylines: [
                    Polyline(
                      points: _routePoints,
                      strokeWidth: 4,
                      color: const Color(0xFF34C759),
                    ),
                  ],
                ),
              MarkerLayer(
                markers: [
                  if (_currentLocation != null)
                    Marker(
                      point: _currentLocation!,
                      width: 60,
                      height: 60,
                      child: const Icon(
                        Icons.my_location,
                        color: Colors.blue,
                        size: 34,
                      ),
                    ),
                  ..._cleaners.map((cleaner) {
                    final selected = _selectedCleaner?['id'] == cleaner['id'];

                    return Marker(
                      point: LatLng(
                        (cleaner['lat'] as num).toDouble(),
                        (cleaner['lng'] as num).toDouble(),
                      ),
                      width: 90,
                      height: 90,
                      child: GestureDetector(
                        onTap: () => _selectCleaner(cleaner),
                        child: Column(
                          children: [
                            Icon(
                              Icons.location_on,
                              color: selected ? Colors.green : Colors.red,
                              size: selected ? 44 : 36,
                            ),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(12),
                                boxShadow: const [
                                  BoxShadow(
                                    color: Colors.black12,
                                    blurRadius: 4,
                                  ),
                                ],
                              ),
                              child: Text(
                                cleaner['name'].toString().split(' ').first,
                                style: const TextStyle(
                                  fontSize: 11,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),
                ],
              ),
            ],
          ),

          SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  CircleAvatar(
                    backgroundColor: Colors.white,
                    child: IconButton(
                      icon: const Icon(Icons.arrow_back),
                      onPressed: () => Navigator.pop(context),
                    ),
                  ),
                  CircleAvatar(
                    backgroundColor: Colors.white,
                    child: IconButton(
                      icon: const Icon(Icons.my_location),
                      onPressed: () {
                        if (_currentLocation != null) {
                          _mapController.move(_currentLocation!, 15);
                        }
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),

          Align(
            alignment: Alignment.bottomCenter,
            child: Container(
              padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(30),
                ),
              ),
              child: _isLoadingLocation
                  ? const Padding(
                      padding: EdgeInsets.symmetric(vertical: 30),
                      child: Center(child: CircularProgressIndicator()),
                    )
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Center(
                          child: Container(
                            width: 48,
                            height: 5,
                            decoration: BoxDecoration(
                              color: Colors.black26,
                              borderRadius: BorderRadius.circular(10),
                            ),
                          ),
                        ),
                        const SizedBox(height: 16),
                        Row(
                          children: [
                            const Expanded(
                              child: Text(
                                'Online Cleaners',
                                style: TextStyle(
                                  fontSize: 20,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                            ),
                            Text(
                              '${_cleaners.length} available',
                              style: const TextStyle(
                                color: Colors.black54,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                        Text(
                          widget.address,
                          style: const TextStyle(
                            color: Colors.black54,
                            height: 1.35,
                          ),
                        ),
                        const SizedBox(height: 16),

                        if (_cleaners.isNotEmpty)
                          SizedBox(
                            height: _cleaners.length == 1 ? 130 : 230,
                            child: ListView.builder(
                              itemCount: _cleaners.length,
                              itemBuilder: (context, index) {
                                final cleaner = _cleaners[index];
                                final selected =
                                    _selectedCleaner?['id'] == cleaner['id'];

                                return GestureDetector(
                                  onTap: () => _selectCleaner(cleaner),
                                  child: Container(
                                    width: double.infinity,
                                    margin: const EdgeInsets.only(bottom: 12),
                                    padding: const EdgeInsets.all(16),
                                    decoration: BoxDecoration(
                                      color: selected
                                          ? const Color(0xFFE8F8ED)
                                          : const Color(0xFFF5F5F5),
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(
                                        color: selected
                                            ? const Color(0xFF34C759)
                                            : Colors.transparent,
                                        width: 2,
                                      ),
                                    ),
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          children: [
                                            const CircleAvatar(
                                              backgroundColor:
                                                  Color(0xFF34C759),
                                              child: Icon(
                                                Icons.person,
                                                color: Colors.white,
                                              ),
                                            ),
                                            const SizedBox(width: 12),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    cleaner['name'].toString(),
                                                    style: const TextStyle(
                                                      fontSize: 16,
                                                      fontWeight:
                                                          FontWeight.bold,
                                                    ),
                                                  ),
                                                  Text(
                                                    cleaner['distance']
                                                        .toString(),
                                                    style: const TextStyle(
                                                      color: Colors.black54,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                            if (selected)
                                              const Icon(
                                                Icons.check_circle,
                                                color: Color(0xFF34C759),
                                              ),
                                          ],
                                        ),
                                        const SizedBox(height: 12),
                                        Text(
                                          'Phone: ${cleaner['phone'] ?? ''}',
                                        ),
                                        if ((cleaner['serviceArea'] ?? '')
                                            .toString()
                                            .isNotEmpty)
                                          Padding(
                                            padding:
                                                const EdgeInsets.only(top: 4),
                                            child: Text(
                                              'Area: ${cleaner['serviceArea']}',
                                            ),
                                          ),
                                        if ((cleaner['cleaningRate'] ?? '')
                                            .toString()
                                            .isNotEmpty)
                                          Padding(
                                            padding:
                                                const EdgeInsets.only(top: 4),
                                            child: Text(
                                              'Rate: ${cleaner['cleaningRate']}',
                                            ),
                                          ),
                                      ],
                                    ),
                                  ),
                                );
                              },
                            ),
                          )
                        else
                          Container(
                            width: double.infinity,
                            padding: const EdgeInsets.all(16),
                            decoration: BoxDecoration(
                              color: const Color(0xFFF5F5F5),
                              borderRadius: BorderRadius.circular(16),
                            ),
                            child: const Text(
                              'No online cleaners available right now. Ask a cleaner to switch their availability to Online.',
                            ),
                          ),

                        const SizedBox(height: 18),

                        SizedBox(
                          width: double.infinity,
                          height: 54,
                          child: ElevatedButton(
                            onPressed:
                                _selectedCleaner == null ? null : _continue,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: const Color(0xFF34C759),
                              disabledBackgroundColor: Colors.grey.shade300,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(14),
                              ),
                            ),
                            child: const Text(
                              'Continue to Schedule',
                              style: TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
            ),
          ),
        ],
      ),
    );
  }
}