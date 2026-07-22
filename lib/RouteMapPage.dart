import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';

class RouteMapPage extends StatefulWidget {
  final LatLng destination;

  const RouteMapPage({Key? key, required this.destination}) : super(key: key);

  @override
  _RouteMapPageState createState() => _RouteMapPageState();
}

class _RouteMapPageState extends State<RouteMapPage> {
  LatLng? startPoint;
  List<LatLng> routePoints = [];
  final TextEditingController _searchController = TextEditingController();
  final MapController _mapController = MapController();
  LatLng? _selectedLocation;

  double? distance;
  double? duration;

  Future<void> searchLocation(String value) async {
    try {
      List<Location> locations = await locationFromAddress(value);
      if (locations.isNotEmpty) {
        setState(() {
          _selectedLocation =
              LatLng(locations[0].latitude, locations[0].longitude);
          _mapController.move(_selectedLocation!, 13.0);
        });
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('ไม่พบตำแหน่ง')),
      );
    }
  }

  Future<void> fetchRoute(LatLng start, LatLng end) async {
    final url =
        'https://router.project-osrm.org/route/v1/driving/${start.longitude},${start.latitude};${end.longitude},${end.latitude}?overview=full&geometries=geojson';
    final response = await http.get(Uri.parse(url));

    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      final geometry = data['routes'][0]['geometry']['coordinates'];
      final distance = data['routes'][0]['legs'][0]['distance'] /
          1000; 
      final duration = data['routes'][0]['legs'][0]['duration'] /
          60; 

      setState(() {
        routePoints = geometry
            .map<LatLng>((coord) => LatLng(coord[1], coord[0]))
            .toList();
        this.distance = distance;
        this.duration = duration;
      });

      _showDistanceAndDuration(distance, duration);
    } else {
      throw Exception('Failed to load route');
    }
  }

  void _showDistanceAndDuration(double distance, double duration) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          'ระยะทาง: ${distance.toStringAsFixed(2)} กม.\nเวลา: ${duration.toStringAsFixed(2)} นาที',
        ),
      ),
    );
  }

  Future<void> useCurrentLocation() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('กรุณาเปิด GPS')),
        );
        return; 
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.deniedForever ||
            permission == LocationPermission.denied) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('ไม่ได้รับอนุญาตให้เข้าถึงตำแหน่ง')),
          );
          return; 
        }
      }

      Position position = await Geolocator.getCurrentPosition(
          desiredAccuracy: LocationAccuracy.high);
      setState(() {
        startPoint = LatLng(position.latitude, position.longitude);
        _mapController.move(startPoint!, 13.0);
      });
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('ไม่สามารถรับตำแหน่งปัจจุบันได้')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('ดูเส้นทาง'),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: TextField(
              controller: _searchController,
              decoration: const InputDecoration(
                hintText: 'ค้นหาตำแหน่ง...',
                suffixIcon: Icon(Icons.search),
                border: OutlineInputBorder(),
              ),
              onSubmitted: searchLocation,
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(8.0),
            child: Container(
              decoration: BoxDecoration(
                border: Border.all(
                  color: Colors.black, 
                  width: 1, 
                ),
                borderRadius:
                    BorderRadius.circular(10), 
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                    horizontal:
                        16.0), 
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    ElevatedButton(
                      onPressed: useCurrentLocation,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color.fromARGB(
                            255, 21, 90, 148), 
                        foregroundColor: Colors.white, 
                        padding: const EdgeInsets.symmetric(
                            vertical: 9.0, horizontal: 15.0), 
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(
                              30.0), 
                        ),
                        elevation: 5, 
                      ),
                      child: const Text(
                        'ใช้ตำแหน่งปัจจุบัน',
                        style: TextStyle(
                          fontSize: 14, 
                          fontWeight: FontWeight.bold, 
                        ),
                      ),
                    ),
                    ElevatedButton(
                      onPressed: () {
                        if (startPoint == null) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(
                              content:
                                  Text('กรุณาเลือกจุดเริ่มต้นก่อนดูเส้นทาง!'),
                              duration: Duration(seconds: 2),
                            ),
                          );
                        } else {
                          fetchRoute(startPoint!, widget.destination);
                        }
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: const Color.fromARGB(
                            255, 48, 116, 51), 
                        foregroundColor: Colors.white, 
                        padding: const EdgeInsets.symmetric(
                            vertical: 9.0, horizontal: 15.0), 
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(
                              30.0), 
                        ),
                        elevation: 5, 
                      ),
                      child: const Text(
                        'ดูเส้นทาง',
                        style: TextStyle(
                          fontSize: 14, 
                          fontWeight: FontWeight.bold, 
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          Expanded(
            child: FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCenter: widget.destination,
                initialZoom: 14.0,
                onTap: (tapPosition, point) {
                  setState(() {
                    startPoint = point;
                  });
                },
              ),
              children: [
                TileLayer(
                  urlTemplate:
                      "https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png",
                  subdomains: ['a', 'b', 'c'],
                ),
                MarkerLayer(
                  markers: [
                    if (startPoint != null)
                      Marker(
                        point: startPoint!,
                        width: 40,
                        height: 40,
                        child: const Icon(
                          Icons.my_location,
                          color: Colors.blue,
                          size: 40,
                        ),
                      ),
                    Marker(
                      point: widget.destination,
                      width: 40,
                      height: 40,
                      child: const Icon(
                        Icons.location_on,
                        color: Colors.red,
                        size: 40,
                      ),
                    ),
                    if (_selectedLocation != null)
                      Marker(
                        point: _selectedLocation!,
                        width: 40,
                        height: 40,
                        child: const Icon(
                          Icons.place,
                          color: Colors.green,
                          size: 40,
                        ),
                      ),
                  ],
                ),
                if (routePoints.isNotEmpty)
                  PolylineLayer(
                    polylines: [
                      Polyline(
                        points: routePoints,
                        strokeWidth: 4.0,
                        color: Colors.blue,
                      ),
                    ],
                  ),
              ],
            ),
          ),
          if (distance != null && duration != null)
            Padding(
              padding: const EdgeInsets.all(16.0),
              child: Container(
                decoration: BoxDecoration(
                  color: const Color.fromARGB(255, 0, 0, 0).withOpacity(0.1),
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(
                      color: const Color.fromARGB(255, 0, 0, 0), width: 1),
                ),
                padding: const EdgeInsets.all(12.0),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Text(
                      'ระยะทาง: ${distance!.toStringAsFixed(2)} กม.',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: const Color.fromARGB(255, 0, 0, 0),
                      ),
                    ),
                    Text(
                      'เวลา: ${duration!.toStringAsFixed(2)} นาที',
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.bold,
                        color: const Color.fromARGB(255, 0, 0, 0),
                      ),
                    ),
                  ],
                ),
              ),
            )
        ],
      ),
    );
  }
}
