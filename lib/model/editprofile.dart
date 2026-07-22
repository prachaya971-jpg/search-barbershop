import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:image_picker/image_picker.dart';
import 'dart:io';
import 'package:firebase_storage/firebase_storage.dart';

class EditProfilePage extends StatefulWidget {
  const EditProfilePage({super.key});

  @override
  _EditProfilePageState createState() => _EditProfilePageState();
}

class _EditProfilePageState extends State<EditProfilePage> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseStorage _storage = FirebaseStorage.instance;
  final ImagePicker _picker = ImagePicker();
  User? _user;
  Map<String, dynamic>? _userData;
  String _username = '';
  String _phone = '';
  XFile? _profileImage;
  String? _profileImageUrl;

  late TextEditingController _usernameController;
  late TextEditingController _phoneController;

  bool _isLoading = false;  

  @override
  void initState() {
    super.initState();
    _user = _auth.currentUser;
    _fetchUserData();
    _usernameController = TextEditingController();
    _phoneController = TextEditingController();
  }

  @override
  void dispose() {
    _usernameController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  Future<void> _fetchUserData() async {
    if (_user != null) {
      DocumentSnapshot userDoc =
          await _firestore.collection('users').doc(_user!.uid).get();
      setState(() {
        _userData = userDoc.data() as Map<String, dynamic>?;
        _username = _userData?['username'] ?? '';
        _phone = _userData?['phone'] ?? '';
        _profileImageUrl = _userData?['profileImageUrl'];

        _usernameController.text = _username;
        _phoneController.text = _phone;
      });
    }
  }

  Future<void> _pickImage() async {
    final pickedFile = await _picker.pickImage(source: ImageSource.gallery);
    if (pickedFile != null) {
      setState(() {
        _profileImage = pickedFile;
      });
    }
  }

  Future<String?> _uploadImage() async {
    try {
      if (_profileImage != null) {
        final file = File(_profileImage!.path);
        final storageRef = _storage.ref().child('profile_images/${_user!.uid}.jpg');
        
        await storageRef.putFile(file);
        final downloadUrl = await storageRef.getDownloadURL();
        return downloadUrl;
      }
      return null;
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Upload failed: $e')),
      );
      return null;
    }
  }

  Future<void> _saveProfile() async {
    if (_user != null) {
      String? imageUrl;
      setState(() {
        _isLoading = true;  // Start loading
      });

      try {
        if (_profileImage != null) {
          imageUrl = await _uploadImage();
        }

        await _firestore.collection('users').doc(_user!.uid).update({
          'username': _usernameController.text,
          'phone': _phoneController.text,
          if (imageUrl != null) 'profileImageUrl': imageUrl,
        });

        await _firestore.collection('promotions').get().then((promotionSnapshot) async {
          for (var promotion in promotionSnapshot.docs) {
            var reviews = await promotion.reference.collection('reviews').get();
            for (var review in reviews.docs) {
              await review.reference.update({
                'userName': _usernameController.text,
                if (imageUrl != null) 'userProfileImage': imageUrl,
              });

              var replies = await review.reference.collection('replies').get();
              for (var reply in replies.docs) {
                await reply.reference.update({
                  'userName': _usernameController.text,
                  if (imageUrl != null) 'userProfileImage': imageUrl,
                });
              }
            }
          }
        });

        if (mounted) {
          Navigator.pushReplacementNamed(context, '/profile');
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('Error: $e')),
          );
        }
      } finally {
        if (mounted) {
          setState(() {
            _isLoading = false;  
          });
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('แก้ไขโปรไฟล์'),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Stack(
                children: [
                  CircleAvatar(
                    radius: 50,
                    backgroundColor: const Color.fromARGB(255, 0, 0, 0),
                    backgroundImage: _profileImage != null
                        ? FileImage(File(_profileImage!.path))
                        : (_profileImageUrl != null
                            ? NetworkImage(_profileImageUrl!)
                            : null),
                    child: _profileImage == null && _profileImageUrl == null
                        ? Text(
                            _user?.displayName != null && _user!.displayName!.isNotEmpty
                                ? _user!.displayName!.substring(0, 1)
                                : 'U',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 40,
                              fontWeight: FontWeight.bold,
                            ),
                          )
                        : null,
                  ),
                  Positioned(
                    bottom: 0,
                    right: 0,
                    child: IconButton(
                      icon: const Icon(Icons.camera_alt, color: Colors.white),
                      onPressed: _pickImage,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16.0),
            TextField(
              controller: _usernameController,
              decoration: const InputDecoration(
                labelText: 'ชื่อผู้ใช้',
              ),
            ),
            const SizedBox(height: 8.0),
            TextField(
              controller: _phoneController,
              decoration: const InputDecoration(
                labelText: 'เบอร์โทรศัพท์',
              ),
            ),
            const SizedBox(height: 24.0),
            ElevatedButton(
              onPressed: _isLoading ? null : _saveProfile,  
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color.fromARGB(255, 0, 0, 0),
                padding: const EdgeInsets.symmetric(vertical: 16.0),
              ),
              child: _isLoading
                  ? const CircularProgressIndicator(
                      color: Colors.white,
                    )
                  : const Text(
                      'บันทึก',
                      style: TextStyle(fontSize: 18.0, color: Colors.white),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
