import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';


class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  _ProfilePageState createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final FirebaseAuth _auth = FirebaseAuth.instance;
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  User? _user;
  Map<String, dynamic>? _userData;

  @override
  void initState() {
    super.initState();
    _user = _auth.currentUser;
    _fetchUserData();
  }

  Future<void> _fetchUserData() async {
    if (_user != null) {
      DocumentSnapshot userDoc =
          await _firestore.collection('users').doc(_user!.uid).get();
      setState(() {
        _userData = userDoc.data() as Map<String, dynamic>?;
      });
    }
  }

  Future<void> _deletePromotion(String promotionId) async {
    try {
      await _firestore.collection('promotions').doc(promotionId).delete();
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('ลบเรียบร้อย')),
      );
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('เกิดข้อผิดพลาด: $e')),
      );
    }
  }

  Future<bool> _showDeleteConfirmationDialog() async {
    return await showDialog<bool>(
          context: context,
          builder: (context) {
            return AlertDialog(
              title: const Text('ยืนยันการลบ'),
              content: const Text('คุณแน่ใจหรือไม่ว่าต้องการลบโพสต์นี้?'),
              actions: [
                TextButton(
                  onPressed: () {
                    Navigator.of(context).pop(false); // ไม่ลบ
                  },
                  child: const Text('ยกเลิก'),
                ),
                TextButton(
                  onPressed: () {
                    Navigator.of(context).pop(true); // ยืนยันการลบ
                  },
                  child: const Text('ยืนยัน'),
                ),
              ],
            );
          },
        ) ??
        false; // คืนค่า false ถ้าผู้ใช้ปิดกล่องโต้ตอบ
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('โปรไฟล์'),
      ),
      body: _user == null
          ? const Center(child: Text('กรุณาเข้าสู่ระบบ'))
          : Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // ส่วนข้อมูลผู้ใช้
                  Center(
                    child: CircleAvatar(
                      radius: 50,
                      backgroundColor: const Color.fromARGB(255, 0, 0, 0),
                      backgroundImage: _userData?['profileImageUrl'] != null
                          ? NetworkImage(_userData!['profileImageUrl'])
                          : null,
                      child: _userData?['profileImageUrl'] == null
                          ? Text(
                              _user?.displayName != null &&
                                      _user!.displayName!.isNotEmpty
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
                  ),

                 Column(
  crossAxisAlignment: CrossAxisAlignment.start,
  children: [
    const SizedBox(height: 8.0),
    Text(
      'ชื่อผู้ใช้: ${_userData?['username'] ?? 'ไม่ระบุ'}',
      style: const TextStyle(fontSize: 18.0),
    ),
    const SizedBox(height: 16.0),
    Text(
      'อีเมล: ${_user?.email ?? 'ไม่ระบุ'}',
      style: const TextStyle(fontSize: 18.0),
    ),
    const SizedBox(height: 8.0),
    Text(
      'เบอร์โทร: ${_userData?['phone'] ?? 'ไม่ระบุ'}',
      style: const TextStyle(fontSize: 18.0),
    ),
    const SizedBox(height: 16.0),
    ElevatedButton(
  onPressed: () {
    Navigator.pushNamed(context, '/editprofile'); 
  },
  style: ElevatedButton.styleFrom(
    padding: const EdgeInsets.symmetric(vertical: 16.0, horizontal: 32.0), 
    shape: RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(30.0), 
    ),
    elevation: 5, 
  ),
  child: const Text(
    'แก้ไขโปรไฟล์',
    style: TextStyle(
      fontSize: 18.0, 
      fontWeight: FontWeight.bold, 
  ),
),

  ],
),

                  const SizedBox(height: 24.0),
                  const Text(
                    'โพสต์ของคุณ:',
                    style:
                        TextStyle(fontSize: 18.0, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8.0),
              
                  Expanded(
                    child: StreamBuilder<QuerySnapshot>(
                      stream: _firestore
                          .collection('promotions')
                          .where('userId', isEqualTo: _user!.uid)
                          .snapshots(),
                      builder: (context, snapshot) {
                        if (!snapshot.hasData) {
                          return const Center(
                              child: CircularProgressIndicator());
                        }
                        if (snapshot.data!.docs.isEmpty) {
                          return const Center(
                              child: Text('ไม่มีโพสต์ที่จะแสดง'));
                        }
                        return ListView.builder(
                          itemCount: snapshot.data!.docs.length,
                          itemBuilder: (context, index) {
                            var promotion = snapshot.data!.docs[index];
                            var data = promotion.data() as Map<String, dynamic>;
                            return Card(
                              child: ListTile(
                                leading: data.containsKey('imageUrls') &&
                                        data['imageUrls'] != null &&
                                        data['imageUrls'].isNotEmpty
                                    ? Image.network(
                                        data['imageUrls'][0],
                                        width: 50,
                                        height: 50,
                                        fit: BoxFit.cover,
                                      )
                                    : const Icon(Icons.image),
                                title: Text(
                                  data['shopName'] ?? 'ไม่มีชื่อร้าน',
                                  maxLines: 1, 
                                  overflow: TextOverflow
                                      .ellipsis, 
                                ),
                                subtitle: Text(
                                  'ที่อยู่: ${data['address'] ?? 'ไม่มีที่อยู่'}',
                                  maxLines: 1, 
                                  overflow: TextOverflow
                                      .ellipsis, 
                                ),
                                trailing: Row(
                                  mainAxisSize: MainAxisSize.min,
                                  children: [
                                    IconButton(
                                      icon: const Icon(Icons.edit),
                                      onPressed: () {
                                        Navigator.pushNamed(
                                          context,
                                          '/editpromotion',
                                          arguments: promotion.id,
                                        );
                                      },
                                    ),
                                    IconButton(
                                      icon: const Icon(Icons.delete),
                                      onPressed: () async {
                                        bool confirmDelete =
                                            await _showDeleteConfirmationDialog();
                                        if (confirmDelete) {
                                          await _deletePromotion(promotion.id);
                                        }
                                      },
                                    ),
                                  ],
                                ),
                              ),
                            );
                          },
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
    );
  }
}
