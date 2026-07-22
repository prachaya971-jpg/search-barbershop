import 'dart:io';
import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_storage/firebase_storage.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

class EditPromotionPage extends StatefulWidget {
  final String promotionId;

  const EditPromotionPage({super.key, required this.promotionId});

  @override
  _EditPromotionPageState createState() => _EditPromotionPageState();
}

class _EditPromotionPageState extends State<EditPromotionPage> {
   final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;
  final TextEditingController _shopNameController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _addressController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();

  bool _isLoading = false;
  List<String> _imageUrls = [];
   LatLng _selectedLocation = LatLng(7.005, 100.467); 
  @override
  void initState() {
    super.initState();
    _loadPromotionData();
  }
     Future<void> _updatePromotion() async {
    setState(() => _isLoading = true);
    try {
      await _firestore.collection('promotions').doc(widget.promotionId).update({
        'shopName': _shopNameController.text.trim(),
        'description': _descriptionController.text.trim(),
        'address': _addressController.text.trim(),
        'phone': _phoneController.text.trim(),
        'location': GeoPoint(_selectedLocation.latitude, _selectedLocation.longitude),
      });
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('อัปเดตโปรโมชั่นเรียบร้อยแล้ว')),
      );
      Navigator.pop(context);
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('เกิดข้อผิดพลาด: $e')),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _openFullMap() async {
    final LatLng? selectedLocation = await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => FullMapPage(
          initialLocation: _selectedLocation,
        ),
      ),
    );

    if (selectedLocation != null) {
      setState(() {
        _selectedLocation = selectedLocation;
      });
    }
  }
   Future<void> _loadPromotionData() async {
    setState(() => _isLoading = true);
    try {
      DocumentSnapshot promotionDoc = await _firestore
          .collection('promotions')
          .doc(widget.promotionId)
          .get();
      if (promotionDoc.exists) {
        Map<String, dynamic> data = promotionDoc.data() as Map<String, dynamic>;
        _shopNameController.text = data['shopName'] ?? '';
        _descriptionController.text = data['description'] ?? '';
        _addressController.text = data['address'] ?? '';
        _phoneController.text = data['phone'] ?? '';
        _imageUrls = List<String>.from(data['imageUrls'] ?? []);
        GeoPoint location = data['location'] ?? GeoPoint(7.005, 100.467);
        _selectedLocation = LatLng(location.latitude, location.longitude);
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('เกิดข้อผิดพลาด: $e')),
      );
    } finally {
      setState(() => _isLoading = false);
    }
  }

  Future<void> _deleteImage(String imageUrl) async {
    try {
      // ลบรูปจาก Firebase Storage
      await _storage.refFromURL(imageUrl).delete();

      // ลบ URL ออกจาก Firestore
      _imageUrls.remove(imageUrl);
      await _firestore.collection('promotions').doc(widget.promotionId).update({
        'imageUrls': _imageUrls,
      });

      setState(() {});
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('เกิดข้อผิดพลาด: $e')),
      );
    }
  }

  Future<void> _addImage() async {
    final picker = ImagePicker();
    final pickedFile = await picker.pickImage(source: ImageSource.gallery);

    if (pickedFile != null) {
      File imageFile = File(pickedFile.path);
      try {
        String fileName = DateTime.now().toIso8601String();
        Reference ref = _storage.ref().child('promotions/$fileName');
        await ref.putFile(imageFile);

       
        String imageUrl = await ref.getDownloadURL();
        _imageUrls.add(imageUrl);

        
        await _firestore
            .collection('promotions')
            .doc(widget.promotionId)
            .update({
          'imageUrls': _imageUrls,
        });

        setState(() {});
      } catch (e) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('เกิดข้อผิดพลาด: $e')),
        );
      }
    }
  }

  

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('แก้ไขโปรโมชั่น'),
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : Padding(
              padding: const EdgeInsets.all(16.0),
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TextField(
                      controller: _shopNameController,
                      decoration: const InputDecoration(
                        labelText: 'ชื่อร้าน',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 16.0),
                    TextField(
                      controller: _descriptionController,
                      maxLines: 3,
                      decoration: const InputDecoration(
                        labelText: 'คำอธิบาย',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 16.0),
                    TextField(
                      controller: _addressController,
                      decoration: const InputDecoration(
                        labelText: 'ที่อยู่',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 16.0),
                    TextField(
                      controller: _phoneController,
                      keyboardType: TextInputType.phone,
                      decoration: const InputDecoration(
                        labelText: 'เบอร์โทรศัพท์',
                        border: OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 16.0),
                    SizedBox(
                      height: 150, 
                      child: ListView.builder(
                        scrollDirection: Axis.horizontal,
                        itemCount: _imageUrls.length + 1,
                        itemBuilder: (context, index) {
                          if (index == _imageUrls.length) {
                            return GestureDetector(
                              onTap: _addImage,
                              child: Container(
                                width: 150,
                                height: 150,
                                margin:
                                    const EdgeInsets.symmetric(horizontal: 8.0),
                                decoration: BoxDecoration(
                                  color: Colors.grey[300],
                                  borderRadius: BorderRadius.circular(10),
                                  border:
                                      Border.all(color: Colors.blue, width: 2),
                                ),
                                child: const Icon(Icons.add_a_photo,
                                    size: 40, color: Colors.blue),
                              ),
                            );
                          }
                          return Container(
                            margin: const EdgeInsets.symmetric(
                                horizontal: 8.0), 
                            child: Stack(
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(
                                      10), 
                                  child: Image.network(
                                    _imageUrls[index],
                                    fit: BoxFit.cover,
                                    width: 150, 
                                    height: 150, 
                                  ),
                                ),
                                Positioned(
                                  top: 5,
                                  right: 5,
                                  child: GestureDetector(
                                    onTap: () =>
                                        _deleteImage(_imageUrls[index]),
                                    child: const CircleAvatar(
                                      radius: 15,
                                      backgroundColor: Colors.red,
                                      child: Icon(Icons.close,
                                          size: 18, color: Colors.white),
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
                    TextButton(
                      onPressed: _openFullMap,
                      child: const Text('เลือกตำแหน่งบนแผนที่'),
                    ),
                    const SizedBox(height: 24.0),
                    ElevatedButton(
                      onPressed: _isLoading ? null : _updatePromotion,
                      child: const Text('บันทึก'),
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

  const FullMapPage({super.key, required this.initialLocation});

  @override
  _FullMapPageState createState() => _FullMapPageState();
}

class _FullMapPageState extends State<FullMapPage> {
  late MapController _mapController;
  late LatLng _selectedLocation;

  @override
  void initState() {
    super.initState();
    _mapController = MapController();
    _selectedLocation = widget.initialLocation;
  }

  void _onMapTapped(LatLng point) {
    setState(() {
      _selectedLocation = point;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('เลือกตำแหน่งบนแผนที่'),
      ),
      body: Column(
        children: [
          Expanded(
            child: FlutterMap(
  mapController: _mapController,
  options: MapOptions(
    initialCenter: _selectedLocation,
    initialZoom: 13.0,
    onTap: (_, point) => _onMapTapped(point),
  ),
  children: [
    TileLayer(
      urlTemplate: 'https://{s}.tile.openstreetmap.org/{z}/{x}/{y}.png',
      subdomains: ['a', 'b', 'c'],
    ),
    MarkerLayer(
      markers: [
        Marker(
  point: _selectedLocation,
  width: 40.0,
  height: 40.0,
  child: const Icon(
    Icons.location_on,
    color: Colors.red,
    size: 40.0,
  ),
),
      ],
    ),
  ],
),
          ),
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: ElevatedButton(
              onPressed: () {
                Navigator.of(context).pop(_selectedLocation);
              },
              child: const Text('เลือกตำแหน่งนี้'),
            ),
          ),
        ],
      ),
    );
  }
}