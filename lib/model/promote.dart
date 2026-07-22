import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:location/location.dart' as loc; // Alias 'location' import
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:geocoding/geocoding.dart';

class PromotePage extends StatefulWidget {
  const PromotePage({super.key});

  @override
  _PromotePageState createState() => _PromotePageState();
}

class _PromotePageState extends State<PromotePage> {
  final TextEditingController _shopNameController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final ImagePicker _picker = ImagePicker();
  List<XFile> _imageFiles = [];
  bool isSubmitting = false;
  User? _currentUser;
  String? _userName;
  String? _userProfileImage;

  // Map-related variables
  LatLng _currentLocation = LatLng(7.005, 100.467); 
  LatLng _selectedLocation = LatLng(7.005, 100.467); 
  final loc.Location _location = loc.Location(); 

  @override
  void initState() {
    super.initState();
    _fetchUserData();
    _getCurrentLocation();
  }

  Future<void> _fetchUserData() async {
    _currentUser = FirebaseAuth.instance.currentUser;
    if (_currentUser != null) {
      final userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(_currentUser!.uid)
          .get();
      if (userDoc.exists) {
        setState(() {
          _userName = userDoc['username'] ?? 'ผู้ใช้ไม่มีชื่อ';
          _userProfileImage = userDoc['profileImageUrl'];
        });
      }
    }
  }

  Future<void> _getCurrentLocation() async {
  try {
    loc.LocationData locationData = await _location.getLocation(); 
    if (locationData.latitude != null && locationData.longitude != null) {
      setState(() {
        _currentLocation =
            LatLng(locationData.latitude!, locationData.longitude!);
        _selectedLocation = _currentLocation;
      });
    }
  } catch (e) {
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('ไม่สามารถดึงตำแหน่งปัจจุบันได้')),
      );
    }
  }
}

  Future<void> _pickImages() async {
    final pickedFiles = await _picker.pickMultiImage();
    if (pickedFiles.isNotEmpty) {
      setState(() {
        _imageFiles = pickedFiles;
      });
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('กรุณาเลือกรูปภาพ')),
      );
    }
  }

  Future<List<String>> _uploadImages() async {
    List<String> imageUrls = [];
    for (XFile imageFile in _imageFiles) {
      final file = File(imageFile.path);
      final storageRef = FirebaseStorage.instance
          .ref()
          .child('promotions/${DateTime.now().toIso8601String()}');
      final uploadTask = storageRef.putFile(file);
      final snapshot = await uploadTask.whenComplete(() => {});
      final downloadUrl = await snapshot.ref.getDownloadURL();
      imageUrls.add(downloadUrl);
    }
    return imageUrls;
  }

  Future<void> _submitPromotion() async {
    final shopName = _shopNameController.text;
    final address = _addressController.text;
    final phone = _phoneController.text;
    final description = _descriptionController.text;

    if (shopName.isEmpty ||
        address.isEmpty ||
        phone.isEmpty ||
        description.isEmpty ||
        _imageFiles.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('กรุณากรอกข้อมูลให้ครบถ้วนและเพิ่มรูปภาพ')),
      );
      return;
    }

    setState(() {
      isSubmitting = true;
    });

    try {
      final imageUrls = await _uploadImages();
      await FirebaseFirestore.instance.collection('promotions').add({
        'shopName': shopName,
        'address': address,
        'phone': phone,
        'description': description,
        'imageUrls': imageUrls,
        'userId': _currentUser?.uid ?? '',
        'userName': _userName ?? 'ผู้ใช้ไม่มีชื่อ',
        'userProfileImage': _userProfileImage ?? '',
        'location': GeoPoint(_selectedLocation.latitude,
            _selectedLocation.longitude),
        'createdAt': FieldValue.serverTimestamp(),
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('ส่งข้อมูลโปรโมทเรียบร้อย')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('เกิดข้อผิดพลาด: $e')),
      );
    } finally {
      _shopNameController.clear();
      _addressController.clear();
      _phoneController.clear();
      _descriptionController.clear();
      setState(() {
        _imageFiles = [];
        isSubmitting = false;
      });
    }
  }

  Future<void> _openFullMap() async {
    final LatLng? selectedLocation = await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => FullMapPage(
          initialLocation: _currentLocation,
        ),
      ),
    );

    if (selectedLocation != null) {
      setState(() {
        _selectedLocation = selectedLocation;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('โปรโมท'),
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            children: [
              if (_userName != null)
                Row(
                  children: [
                    CircleAvatar(
                      backgroundImage: _userProfileImage != null &&
                              _userProfileImage!.isNotEmpty
                          ? NetworkImage(_userProfileImage!)
                          : null,
                      child: _userProfileImage == null ||
                              _userProfileImage!.isEmpty
                          ? const Icon(Icons.person)
                          : null,
                    ),
                    const SizedBox(width: 10),
                    Text(
                      'สวัสดี, $_userName',
                      style: const TextStyle(fontSize: 18),
                    ),
                  ],
                ),
              const SizedBox(height: 16.0),
              SizedBox(
                height: 150,
                child: ListView.builder(
                  scrollDirection: Axis.horizontal,
                  itemCount: _imageFiles.length + 1,
                  itemBuilder: (context, index) {
                    if (index == _imageFiles.length) {
                      return Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 8.0),
                        child: GestureDetector(
                          onTap: _pickImages,
                          child: Container(
                            width: 150,
                            height: 150,
                            decoration: BoxDecoration(
                              color: Colors.grey[300],
                              borderRadius: BorderRadius.circular(10),
                              border: Border.all(color: Colors.blue, width: 2),
                            ),
                            child: const Icon(
                              Icons.add_a_photo,
                              size: 40,
                              color: Colors.blue,
                            ),
                          ),
                        ),
                      );
                    }

                    return Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8.0),
                      child: Stack(
                        children: [
                          Image.file(
                            File(_imageFiles[index].path),
                            width: 100,
                            height: 100,
                            fit: BoxFit.cover,
                          ),
                          Positioned(
                            top: 5,
                            right: 5,
                            child: GestureDetector(
                              onTap: () {
                                setState(() {
                                  _imageFiles.removeAt(index);
                                });
                              },
                              child: const CircleAvatar(
                                radius: 12,
                                backgroundColor: Colors.red,
                                child: Icon(
                                  Icons.close,
                                  size: 16,
                                  color: Colors.white,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
              ),
              const SizedBox(height: 16.0),
              TextField(
                controller: _shopNameController,
                decoration: const InputDecoration(
                  labelText: 'ชื่อร้าน',
                ),
              ),
              const SizedBox(height: 16.0),
              TextField(
                controller: _addressController,
                decoration: const InputDecoration(
                  labelText: 'ที่อยู่',
                ),
              ),
              const SizedBox(height: 16.0),
              TextField(
                controller: _phoneController,
                decoration: const InputDecoration(
                  labelText: 'เบอร์โทรศัพท์',
                ),
              ),
              const SizedBox(height: 16.0),
              TextField(
                controller: _descriptionController,
                maxLines: 4,
                decoration: const InputDecoration(
                  labelText: 'รายละเอียด',
                ),
              ),
              const SizedBox(height: 16.0),
              TextButton(
                onPressed: _openFullMap,
                child: const Text('เลือกตำแหน่งบนแผนที่'),
              ),
              const SizedBox(height: 16.0),
              ElevatedButton(
                onPressed: isSubmitting ? null : _submitPromotion,
                child: isSubmitting
                    ? const CircularProgressIndicator()
                    : const Text('ส่งข้อมูล'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class FullMapPage extends StatefulWidget {
  final LatLng initialLocation;

  const FullMapPage({Key? key, required this.initialLocation}) : super(key: key);

  @override
  _FullMapPageState createState() => _FullMapPageState();
}

class _FullMapPageState extends State<FullMapPage> {
  LatLng? _selectedLocation;
  TextEditingController _searchController = TextEditingController();
  final MapController _mapController = MapController();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('เลือกตำแหน่งบนแผนที่'),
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
              onSubmitted: (value) async {
                try {
                  // Use geocoding to search for a location
                  List<Location> locations = await locationFromAddress(value);
                  if (locations.isNotEmpty) {
                    setState(() {
                      _selectedLocation = LatLng(locations[0].latitude, locations[0].longitude);
                      _mapController.move(_selectedLocation!, 13.0); // Move map to selected location
                    });
                  }
                } catch (e) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('ไม่พบตำแหน่ง')),
                  );
                }
              },
            ),
          ),
          Expanded(
            child: FlutterMap(
              mapController: _mapController,
              options: MapOptions(
                initialCenter: widget.initialLocation,  // ใช้ initialCenter แทน center
                initialZoom: 13.0,                      // ใช้ initialZoom แทน zoom
                onTap: (tapPosition, latLng) {
                  setState(() {
                    _selectedLocation = latLng;
                  });
                },
              ),
              children: [
                TileLayer(
                  urlTemplate: 'https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png',
                  subdomains: ['a', 'b', 'c'],
                ),
                 if (_selectedLocation != null)
                  MarkerLayer(
                    markers: [
                      Marker(
                        point: _selectedLocation!,
                        width: 80.0,
                        height: 80.0,
                        child: const Icon(
                          Icons.location_on,
                          color: Colors.red,
                          size: 40,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () {
          if (_selectedLocation != null) {
            Navigator.of(context).pop(_selectedLocation);
          } else {
            ScaffoldMessenger.of(context).showSnackBar(
              const SnackBar(content: Text('กรุณาเลือกตำแหน่งก่อนยืนยัน')),
            );
          }
        },
        label: const Text('ยืนยันตำแหน่ง'),
        icon: const Icon(Icons.check),
      ),
    );
  }
}