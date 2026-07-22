import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:latlong2/latlong.dart';
import 'package:location/location.dart';
import 'package:intl/intl.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key, required this.title});

  final String title;

  @override
  _HomePageState createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  User? _user;
  String? _username;
  String? _accountType; 

  String _searchShopName = '';
  String _searchSubdistrict = '';

  final List<String> subdistrictsInHatYai = [
    'หาดใหญ่',
    'ควนลัง',
    'คลองแห',
    'คลองอู่ตะเภา',
    'คูเต่า',
    'ทุ่งตำเสา',
    'ท่าข้าม',
    'น้ำน้อย',
    'บ้านพรุ',
    'พะตง'
  ];

  @override
  void initState() {
    super.initState();
    _checkUserStatus();
  }

  Future<void> _checkUserStatus() async {
    final currentUser = FirebaseAuth.instance.currentUser;

    if (currentUser == null) {
      setState(() {
        _user = null;
        _username = null;
        _accountType = null; 
      });
    } else {
      setState(() {
        _user = currentUser;
      });

      
      DocumentSnapshot userDoc = await FirebaseFirestore.instance
          .collection('users')
          .doc(_user!.uid)
          .get();

      setState(() {
        _username = userDoc.get('username') ?? 'ไม่มีชื่อผู้ใช้';
        _accountType =
            userDoc.get('accountType') ?? 'ทั่วไป'; 
      });
    }
  }

  
  Future<double> _getAverageRating(String promotionId) async {
    final reviewsSnapshot = await FirebaseFirestore.instance
        .collection('promotions')
        .doc(promotionId)
        .collection('reviews')
        .get();

    if (reviewsSnapshot.docs.isEmpty) {
      return 0.0; 
    }

    double totalRating = 0.0;
    for (var reviewDoc in reviewsSnapshot.docs) {
      totalRating += reviewDoc['rating']; 
    }

    double averageRating =
        totalRating / reviewsSnapshot.docs.length; 

    
    await FirebaseFirestore.instance
        .collection('promotions')
        .doc(promotionId)
        .update({'averageRating': averageRating});

    return averageRating; 
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.title),
      ),
      drawer: Drawer(
        child: ListView(
          padding: EdgeInsets.zero,
          children: <Widget>[
            DrawerHeader(
              decoration: BoxDecoration(
                color: const Color.fromARGB(255, 0, 14, 26),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'ยินดีต้อนรับ',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                    ),
                  ),
                  const SizedBox(height: 8.0),
                  Text(
                    _user != null ? _username ?? 'ผู้ใช้' : 'บุคคลทั่วไป',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                    ),
                  ),
                ],
              ),
            ),
            if (_user != null)
              ListTile(
                leading: const Icon(Icons.person),
                title: const Text('โปรไฟล์'),
                onTap: () {
                  Navigator.pushNamed(context, '/profile');
                },
              ),
            // แสดงปุ่มโปรโมทเฉพาะเมื่อ accountType เป็นเจ้าของร้าน
            if (_user != null && _accountType == 'เจ้าของร้าน')
              ListTile(
                leading: const Icon(Icons.star),
                title: const Text('โปรโมท'),
                onTap: () {
                  Navigator.pushNamed(context, '/promoet');
                },
              ),
            if (_user != null)
              ListTile(
                leading: const Icon(Icons.logout),
                title: const Text('ออกจากระบบ'),
                onTap: () async {
                  await FirebaseAuth.instance.signOut();
                  setState(() {
                    _user = null;
                    _username = null;
                    _accountType = null;
                  });
                  Navigator.pushReplacementNamed(context, '/login');
                },
              ),
            if (_user == null) ...[
              ListTile(
                leading: const Icon(Icons.login),
                title: const Text('เข้าสู่ระบบ'),
                onTap: () {
                  Navigator.pushNamed(context, '/login');
                },
              ),
              ListTile(
                leading: const Icon(Icons.app_registration),
                title: const Text('สมัครสมาชิก'),
                onTap: () {
                  Navigator.pushNamed(context, '/register');
                },
              ),
            ],
          ],
        ),
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.all(16.0),
            child: Column(
              children: [
                TextField(
                  decoration: InputDecoration(
                    labelText: 'ค้นหาชื่อร้าน',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    prefixIcon: Icon(Icons.search),
                    contentPadding:
                        EdgeInsets.symmetric(vertical: 14, horizontal: 16),
                  ),
                  onChanged: (value) {
                    setState(() {
                      _searchShopName = value;
                    });
                  },
                ),
                SizedBox(height: 16),
                TextField(
                  decoration: InputDecoration(
                    labelText: 'ค้นหาตำบลในหาดใหญ่',
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    prefixIcon: Icon(Icons.location_on),
                    contentPadding:
                        EdgeInsets.symmetric(vertical: 14, horizontal: 16),
                  ),
                  onChanged: (value) {
                    setState(() {
                      _searchSubdistrict = value;
                    });
                  },
                ),
              ],
            ),
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream: FirebaseFirestore.instance
                  .collection('promotions')
                  .snapshots(),
              builder: (context, snapshot) {
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final promotions = snapshot.data!.docs.where((promotion) {
                  final shopName =
                      (promotion['shopName'] as String?)?.toLowerCase() ?? '';
                  final address =
                      (promotion['address'] as String?)?.toLowerCase() ?? '';

                  return shopName.contains(_searchShopName.toLowerCase()) &&
                      (_searchSubdistrict.isEmpty ||
                          subdistrictsInHatYai.any((subdistrict) =>
                              address.contains(subdistrict.toLowerCase()) &&
                              address
                                  .contains(_searchSubdistrict.toLowerCase())));
                }).toList();

                return GridView.builder(
                  gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                    crossAxisCount: 2,
                    crossAxisSpacing: 8.0,
                    mainAxisSpacing: 8.0,
                    childAspectRatio: 0.75, 
                  ),
                  itemCount: promotions.length,
                  itemBuilder: (context, index) {
                    final promotion =
                        promotions[index].data() as Map<String, dynamic>;

                    // Retrieve image URLs
                    final imageUrls =
                        List<String>.from(promotion['imageUrls'] ?? []);
                    final firstImageUrl =
                        imageUrls.isNotEmpty ? imageUrls[0] : null;

                    final shopName =
                        (promotion['shopName'] as String?) ?? 'ไม่มีชื่อร้าน';
                    final address =
                        (promotion['address'] as String?) ?? 'ไม่มีที่อยู่';

                    return FutureBuilder<double>(
                      future: _getAverageRating(promotions[index].id),
                      builder: (context, ratingSnapshot) {
                        if (ratingSnapshot.connectionState ==
                            ConnectionState.waiting) {
                          return Center(child: CircularProgressIndicator());
                        }

                        if (ratingSnapshot.hasError) {
                          return Center(
                              child: Text('Error: ${ratingSnapshot.error}'));
                        }

                        final averageRating = ratingSnapshot.data ?? 0.0;

                        return GestureDetector(
                          onTap: () {
                            Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (context) => PromotionDetailPage(
                                  promotionId: promotions[index].id,
                                ),
                              ),
                            );
                          },
                          child: Card(
                            margin: const EdgeInsets.all(8.0),
                            elevation: 6,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(0.0),
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                
                                Padding(
                                  padding: const EdgeInsets.all(8.0),
                                  child: firstImageUrl != null
                                      ? ClipRRect(
                                          borderRadius:
                                              BorderRadius.circular(0.0),
                                          child: Image.network(
                                            firstImageUrl,
                                            width: double.infinity,
                                            height: 120,
                                            fit: BoxFit.cover,
                                          ),
                                        )
                                      : Container(
                                          width: double.infinity,
                                          height: 120,
                                          decoration: BoxDecoration(
                                            borderRadius:
                                                BorderRadius.circular(0.0),
                                            color: Colors.grey[300],
                                          ),
                                          child: Icon(Icons.image,
                                              size: 50,
                                              color: Colors.grey[700]),
                                          alignment: Alignment.center,
                                        ),
                                ),

                                // Right block (Text)
                                Padding(
                                  padding: const EdgeInsets.all(8.0),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        shopName,
                                        style: const TextStyle(
                                          fontSize: 16,
                                          fontWeight: FontWeight.bold,
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      Text(
                                        address,
                                        style: TextStyle(
                                          fontSize: 14,
                                          color: Colors.grey[600],
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      SizedBox(height: 8),
                                      Row(
                                        children: [
                                          Icon(Icons.star, color: Colors.amber),
                                          Text(
                                            averageRating.toStringAsFixed(1),
                                            style: TextStyle(
                                              fontSize: 14,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                          ),
                        );
                      },
                    );
                  },
                );
              },
            ),
          )
        ],
      ),
    );
  }
}

class PromotionDetailPage extends StatelessWidget {
  final String promotionId;

  const PromotionDetailPage({super.key, required this.promotionId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('รายละเอียดร้านเพิ่มเติม'),
      ),
      body: FutureBuilder<DocumentSnapshot>(
        future: FirebaseFirestore.instance
            .collection('promotions')
            .doc(promotionId)
            .get(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            if (snapshot.hasError) {
              return const Center(child: Text('เกิดข้อผิดพลาดในการโหลดข้อมูล'));
            }
            return const Center(child: CircularProgressIndicator());
          }

          final promotion = snapshot.data!.data() as Map<String, dynamic>;

          final imageUrls = promotion['imageUrls'] as List<dynamic>?;
          final shopName =
              (promotion['shopName'] as String?) ?? 'ไม่มีชื่อร้าน';
          final address = (promotion['address'] as String?) ?? 'ไม่มีที่อยู่';
          final phoneNumber =
              (promotion['phone'] as String?) ?? 'ไม่มีหมายเลขโทรศัพท์';
          final details =
              (promotion['description'] as String?) ?? 'รายละเอียดไม่ระบุ';

          final location = promotion['location'] as GeoPoint?;

          final userName = promotion['userName'] as String?;
          final userProfileImage = promotion['userProfileImage'] as String?;

          // Debug print for checking lat and lng values
          debugPrint("destinationLat: ${location?.latitude}");
          debugPrint("destinationLng: ${location?.longitude}");

          return SingleChildScrollView(
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  
                  imageUrls != null && imageUrls.isNotEmpty
                      ? SizedBox(
                          height: 350,
                          child: ListView.builder(
                            scrollDirection: Axis.horizontal,
                            itemCount: imageUrls.length,
                            itemBuilder: (context, index) {
                              final imageUrl = imageUrls[index] as String;
                              return GestureDetector(
                                onTap: () {
                                  Navigator.push(
                                    context,
                                    MaterialPageRoute(
                                      builder: (context) => ImageFullScreenPage(
                                          imageUrl: imageUrl),
                                    ),
                                  );
                                },
                                child: Container(
                                  margin: const EdgeInsets.only(right: 12.0),
                                  width:
                                      MediaQuery.of(context).size.width * 0.6,
                                  decoration: BoxDecoration(
                                    borderRadius: BorderRadius.circular(0.0),
                                    boxShadow: [
                                      BoxShadow(
                                        color: Colors.black.withOpacity(0.3),
                                        offset: const Offset(0, 4),
                                        blurRadius: 8,
                                      ),
                                    ],
                                  ),
                                  child: ClipRRect(
                                    borderRadius: BorderRadius.circular(0.0),
                                    child: Image.network(
                                      imageUrl,
                                      fit: BoxFit.cover,
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        )
                      : Container(
                          width: double.infinity,
                          height: 300,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16.0),
                            color: Colors.grey[300],
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withOpacity(0.3),
                                offset: const Offset(0, 4),
                                blurRadius: 8,
                              ),
                            ],
                          ),
                          child: Icon(
                            Icons.image,
                            size: 100,
                            color: Colors.grey.shade700,
                          ),
                          alignment: Alignment.center,
                        ),

                  const SizedBox(height: 16.0),
                 
                  // แสดงชื่อร้าน
                  Text(
                    shopName,
                    style: const TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  const SizedBox(height: 8.0),
                  // แสดงที่อยู่
                  Container(
  height: 1, 
  color: Colors.grey.shade300, 
  margin: const EdgeInsets.symmetric(vertical: 8.0), 
), 
                  
                  Text(
                    'ที่อยู่: $address',
                    style: const TextStyle(fontSize: 18),
                  ),
                  const SizedBox(height: 8.0),
                   Container(
  height: 1, 
  color: Colors.grey.shade300, 
  margin: const EdgeInsets.symmetric(vertical: 8.0), 
), 
                  
                  Text(
                    'โทรศัพท์: $phoneNumber',
                    style: const TextStyle(fontSize: 18),
                  ),
                  const SizedBox(height: 16.0),
                   Container(
  height: 1, // ความหนา
  color: Colors.grey.shade300, 
  margin: const EdgeInsets.symmetric(vertical: 8.0), 
), 
                  // แสดงรายละเอียดเพิ่มเติม
                  Text(
                    'รายละเอียดเพิ่มเติม: $details',
                    style: const TextStyle(fontSize: 16),
                  ),
                  const SizedBox(height: 16.0),
                  
                  
                  if (location != null)
                    Center(
                      child: ElevatedButton.icon(
                        onPressed: () async {
                          Location locationService = Location();
                          bool serviceEnabled =
                              await locationService.serviceEnabled();
                          if (!serviceEnabled) {
                            serviceEnabled =
                                await locationService.requestService();
                            if (!serviceEnabled) return;
                          }

                          PermissionStatus permissionGranted =
                              await locationService.hasPermission();
                          if (permissionGranted == PermissionStatus.denied) {
                            permissionGranted =
                                await locationService.requestPermission();
                            if (permissionGranted != PermissionStatus.granted)
                              return;
                          }

                          final latitude = location.latitude;
                          final longitude = location.longitude;

                          
                          Navigator.pushNamed(
                            context,
                            '/RouteMapPage',
                            arguments: LatLng(latitude,
                                longitude), 
                          );
                        },
                        icon: const Icon(
                          Icons.directions,

                          size: 20, 
                        ),
                        label: const Text(
                          'ดูเส้นทาง',
                          style: TextStyle(
                            fontSize: 14, 
                            fontWeight:
                                FontWeight.bold, 
                          ),
                        ),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color.fromARGB(
                              255, 255, 255, 255), 
                          foregroundColor:
                              const Color.fromARGB(255, 0, 0, 0), 
                          padding: const EdgeInsets.symmetric(
                              vertical: 12.0, horizontal: 24.0), 
                          shape: RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(15.0), 
                          ),
                          elevation: 5, 
                        ),
                      ),
                    )
                  else
                    const SizedBox(
                        height: 16.0), 
                         Container(
  height: 1, // ความหนา
  color: Colors.grey.shade300, // สีของเส้น
  margin: const EdgeInsets.symmetric(vertical: 8.0), 
),  
                  const SizedBox(height: 0.0),
                  if (userName != null && userProfileImage != null)
                    Row(
                      children: [
                        CircleAvatar(
                          backgroundImage: NetworkImage(userProfileImage),
                          radius: 24,
                        ),
                        const SizedBox(width: 8.0),
                        Text(
                          'โพสต์โดย: $userName',
                          style: const TextStyle(fontSize: 16),
                        ),
                        const Spacer(),
                        
                        TextButton(
                          onPressed: () {
                            final userId = promotion['userId'];
                            if (userId != null) {
                              Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (context) =>
                                      UserProfilePage(userId: userId),
                                ),
                              );
                            } else {
                              ScaffoldMessenger.of(context).showSnackBar(
                                const SnackBar(
                                    content: Text('ไม่พบข้อมูลผู้ใช้')),
                              );
                            }
                          },
                          child: const Text('ดูโปรไฟล์'),
                        ),
                      ],
                    ),
                  
                   Container(
  height: 1, 
  color: Colors.grey.shade300, 
  margin: const EdgeInsets.symmetric(vertical: 8.0), 
), 
                  ElevatedButton.icon(
                    onPressed: () {
                      showReviewDialog(context, promotionId);
                    },
                    icon: const Icon(
                      Icons.rate_review,
                      size: 24, 
                    ),
                    label: const Text(
                      'เขียนรีวิว',
                      style: TextStyle(
                        fontSize: 14, 
                        fontWeight: FontWeight.bold, 
                      ),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color.fromARGB(
                          255, 255, 255, 255), 
                      foregroundColor: const Color.fromARGB(
                          255, 0, 0, 0), // Text and icon color
                      padding: const EdgeInsets.symmetric(
                          vertical: 10.0, horizontal: 20.0), 
                      shape: RoundedRectangleBorder(
                        borderRadius:
                            BorderRadius.circular(15.0), 
                      ),
                      elevation: 5, 
                    ),
                  ),
                  const SizedBox(height: 16.0),

                  
                  const Text(
                    'รีวิว:',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  StreamBuilder<QuerySnapshot>(
                    stream: FirebaseFirestore.instance
                        .collection('promotions')
                        .doc(promotionId)
                        .collection('reviews')
                        .orderBy('timestamp', descending: true)
                        .snapshots(),
                    builder: (context, reviewSnapshot) {
                      if (!reviewSnapshot.hasData) {
                        return const Center(child: CircularProgressIndicator());
                      }

                      final reviews = reviewSnapshot.data!.docs;

                      return ListView.builder(
                        shrinkWrap: true,
                        itemCount: reviews.length,
                        itemBuilder: (context, index) {
                          final reviewData =
                              reviews[index].data() as Map<String, dynamic>;
                          final rating = reviewData['rating'] as double;
                          final reviewText = reviewData['reviewText'] as String;

                          // ตรวจสอบค่าของ timestamp
                          final timestamp = reviewData['timestamp'];
                          DateTime reviewTime = timestamp != null
                              ? (timestamp is Timestamp
                                  ? timestamp.toDate()
                                  : DateTime.now())
                              : DateTime.now();

                          
                          final userName =
                              reviewData['userName'] as String? ?? 'Anonymous';

                          
                          final userProfileImage =
                              reviewData['userProfileImage'] as String?;

                          
                          final reviewId = reviews[index].id;

                          return Padding(
                            padding: const EdgeInsets.symmetric(vertical: 8.0),
                            child: Card(
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(0),
                              ),
                              elevation: 4,
                              child: Padding(
                                padding: const EdgeInsets.all(12.0),
                                child: Row(
                                  children: [
                                    
                                    CircleAvatar(
                                      radius: 24,
                                      backgroundImage: userProfileImage != null
                                          ? NetworkImage(userProfileImage)
                                          : const AssetImage('assets/11.png')
                                              as ImageProvider,
                                    ),
                                    const SizedBox(width: 12.0),

                                    
                                    Expanded(
                                      child: Column(
                                        crossAxisAlignment:
                                            CrossAxisAlignment.start,
                                        children: [
                                          Row(
                                            children: [
                                              const Icon(Icons.star,
                                                  color: Colors.amber),
                                              const SizedBox(width: 4),
                                              Text(
                                                '$rating / 5',
                                                style: const TextStyle(
                                                    fontWeight:
                                                        FontWeight.bold),
                                              ),
                                            ],
                                          ),
                                          const SizedBox(height: 8.0),
                                          Text(reviewText),
                                          const SizedBox(height: 8.0),
                                          
                                          Text(
                                            'รีวิวโดย $userName',
                                            style: TextStyle(
                                                color: Colors.grey[600],
                                                fontSize: 12),
                                          ),
                                          const SizedBox(height: 4.0),
                                          
                                          Text(
                                            'รีวิวเมื่อ: ${DateFormat('dd MMM yyyy, HH:mm').format(reviewTime)}',
                                            style: TextStyle(
                                                color: Colors.grey[600],
                                                fontSize: 12),
                                          ),
                                          const SizedBox(height: 8.0),
                                          
                                          TextButton(
                                            onPressed: () {
                                              Navigator.push(
                                                context,
                                                MaterialPageRoute(
                                                  builder: (context) =>
                                                      ReplyPage(
                                                    promotionId: promotionId,
                                                    reviewId: reviewId,
                                                  ),
                                                ),
                                              );
                                            },
                                            child: const Text(
                                                'ดูคอมเมนต์เพิ่มเติม'),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          );
                        },
                      );
                    },
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  void showReviewDialog(BuildContext context, String promotionId) {
    showDialog(
      context: context,
      builder: (context) {
        final TextEditingController reviewController = TextEditingController();
        double rating = 0;

        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              title: const Text('เขียนรีวิว'),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text('ให้คะแนน'),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: List.generate(5, (index) {
                      return IconButton(
                        icon: Icon(
                          Icons.star,
                          color: index < rating ? Colors.amber : Colors.grey,
                        ),
                        onPressed: () {
                          setState(() {
                            rating = index + 1.0;
                          });
                        },
                      );
                    }),
                  ),
                  TextField(
                    controller: reviewController,
                    maxLines: 3,
                    decoration: const InputDecoration(
                        hintText: 'เขียนความคิดเห็นของคุณ...'),
                  ),
                  const SizedBox(height: 12.0),
                  // Display user info fetched from Firestore
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('ยกเลิก'),
                ),
                ElevatedButton(
                  onPressed: () async {
                    final user = FirebaseAuth.instance.currentUser;
                    if (user == null) {
                      
                      Navigator.pop(context); 
                      Navigator.pushNamed(context, '/login'); 
                      return;
                    }

                    if (rating > 0 && reviewController.text.isNotEmpty) {
                      try {
                        
                        DocumentSnapshot userSnapshot = await FirebaseFirestore
                            .instance
                            .collection('users')
                            .doc(user.uid)
                            .get();

                        if (userSnapshot.exists) {
                          var userData =
                              userSnapshot.data() as Map<String, dynamic>;
                          String userName = userData['username'] ?? 'Anonymous';
                          String userProfileImage =
                              userData['profileImageUrl'] ?? '';

                          
                          await FirebaseFirestore.instance
                              .collection('promotions')
                              .doc(promotionId)
                              .collection('reviews')
                              .add({
                            'rating': rating,
                            'reviewText': reviewController.text,
                            'userName': userName,
                            'userProfileImage': userProfileImage,
                            'timestamp': FieldValue.serverTimestamp(),
                          });

                          Navigator.pop(context);
                        }
                      } catch (e) {
                        ScaffoldMessenger.of(context).showSnackBar(
                          SnackBar(content: Text('เกิดข้อผิดพลาด: $e')),
                        );
                      }
                    } else {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                            content: Text('กรุณาให้คะแนนและเขียนความคิดเห็น')),
                      );
                    }
                  },
                  child: const Text('ส่งรีวิว'),
                ),
              ],
            );
          },
        );
      },
    );
  }

  // Method for showing the dialog to write a reply
  Future<void> showReplyDialog(
      BuildContext context, String reviewId, String promotionId) async {
    TextEditingController replyController = TextEditingController();

    await showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('ตอบกลับรีวิว'),
          content: TextField(
            controller: replyController,
            decoration: const InputDecoration(hintText: 'พิมพ์การตอบกลับ'),
            maxLines: null,
          ),
          actions: [
            TextButton(
              onPressed: () async {
                if (replyController.text.isNotEmpty) {
                  final user = FirebaseAuth.instance.currentUser;
                  if (user != null) {
                    await FirebaseFirestore.instance
                        .collection('promotions')
                        .doc(promotionId)
                        .collection('reviews')
                        .doc(reviewId)
                        .collection('replies')
                        .add({
                      'replyText': replyController.text,
                      'userName': user.displayName ?? 'ผู้ใช้',
                      'timestamp': FieldValue.serverTimestamp(),
                    });
                  }
                  Navigator.pop(context);
                }
              },
              child: const Text('ตอบกลับ'),
            ),
            TextButton(
              onPressed: () {
                Navigator.pop(context);
              },
              child: const Text('ยกเลิก'),
            ),
          ],
        );
      },
    );
  }
}

class UserProfilePage extends StatelessWidget {
  final String userId;

  const UserProfilePage({super.key, required this.userId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('โปรไฟล์ผู้โพสต์'),
      ),
      body: FutureBuilder<DocumentSnapshot>(
        future:
            FirebaseFirestore.instance.collection('users').doc(userId).get(),
        builder: (context, snapshot) {
          if (!snapshot.hasData) {
            if (snapshot.hasError) {
              return const Center(child: Text('เกิดข้อผิดพลาดในการโหลดข้อมูล'));
            }
            return const Center(child: CircularProgressIndicator());
          }

          final user = snapshot.data!.data() as Map<String, dynamic>;

          final userName = user['username'] ?? 'ไม่มีชื่อ';
          final userProfileImage = user['profileImageUrl'] ?? '';
          final userEmail = user['email'] ?? 'ไม่มีอีเมล';
          final userPhone = user['phone'] ?? 'ไม่มีเบอร์โทร';

          return SingleChildScrollView(  // Make the entire content scrollable
            child: Padding(
              padding: const EdgeInsets.all(16.0),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // แสดงรูปโปรไฟล์ผู้ใช้
                  CircleAvatar(
                    backgroundImage: userProfileImage.isNotEmpty
                        ? NetworkImage(userProfileImage)
                        : null,
                    radius: 40,
                    child: userProfileImage.isEmpty
                        ? const Icon(Icons.person, size: 40)
                        : null,
                  ),
                  const SizedBox(height: 16.0),
                  Text(
                    userName,
                    style: const TextStyle(
                        fontSize: 24, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8.0),
                  Text(
                    'อีเมล: $userEmail',
                    style: const TextStyle(fontSize: 18),
                  ),
                  const SizedBox(height: 8.0),
                  Text(
                    'เบอร์โทร: $userPhone',
                    style: const TextStyle(fontSize: 18),
                  ),
                  const SizedBox(height: 16.0),
                  // แสดงร้านที่ผู้โพสต์เคยกรอก
                  const Text(
                    'ร้านที่เคยโพสต์:',
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 8.0),
                  FutureBuilder<QuerySnapshot>(
                    future: FirebaseFirestore.instance
                        .collection('promotions')
                        .where('userId', isEqualTo: userId)
                        .get(),
                    builder: (context, promotionSnapshot) {
                      if (!promotionSnapshot.hasData) {
                        if (promotionSnapshot.hasError) {
                          return const Center(
                              child: Text('เกิดข้อผิดพลาดในการโหลดข้อมูล'));
                        }
                        return const Center(child: CircularProgressIndicator());
                      }

                      final promotions = promotionSnapshot.data!.docs;

                      if (promotions.isEmpty) {
                        return const Text('ไม่มีร้านที่โพสต์');
                      }

                      return ListView.builder(
                        shrinkWrap: true,
                        physics: const NeverScrollableScrollPhysics(),
                        itemCount: promotions.length,
                        itemBuilder: (context, index) {
                          final promotion =
                              promotions[index].data() as Map<String, dynamic>;

                          // Extract data from Firestore
                          final shopName =
                              promotion['shopName'] ?? 'ไม่มีชื่อร้าน';
                          final address =
                              promotion['address'] ?? 'ไม่มีที่อยู่';
                          final imageUrls =
                              List<String>.from(promotion['imageUrls'] ?? []);
                          final firstImageUrl =
                              imageUrls.isNotEmpty ? imageUrls[0] : null;

                          return FutureBuilder<QuerySnapshot>(
                            future: FirebaseFirestore.instance
                                .collection('promotions')
                                .doc(promotions[index].id)
                                .collection('ratings')
                                .get(),
                            builder: (context, ratingSnapshot) {
                              if (!ratingSnapshot.hasData) {
                                if (ratingSnapshot.hasError) {
                                  return const Center(
                                      child: Text(
                                          'เกิดข้อผิดพลาดในการโหลดข้อมูล'));
                                }
                                return const Center(
                                    child: CircularProgressIndicator());
                              }

                              final ratings = ratingSnapshot.data!.docs;
                              double averageRating = 0;

                              if (ratings.isNotEmpty) {
                                int totalRating = 0;
                                for (var rating in ratings) {
                                  int stars = int.tryParse(
                                          rating['stars'].toString()) ??
                                      0;
                                  totalRating += stars;
                                }
                                averageRating = totalRating / ratings.length;
                              }

                              return Card(
                                margin: const EdgeInsets.symmetric(
                                    vertical: 8.0, horizontal: 0.0),
                                elevation: 6,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(0.0),
                                ),
                                child: ListTile(
                                  contentPadding: const EdgeInsets.all(16.0),
                                  leading: firstImageUrl != null
                                      ? ClipRRect(
                                          borderRadius:
                                              BorderRadius.circular(0.0),
                                          child: Image.network(
                                            firstImageUrl,
                                            width: 100,
                                            height: 100,
                                            fit: BoxFit.cover,
                                          ),
                                        )
                                      : Container(
                                          width: 100,
                                          height: 100,
                                          decoration: BoxDecoration(
                                            borderRadius:
                                                BorderRadius.circular(12.0),
                                            color: Colors.grey[300],
                                          ),
                                          child: Icon(Icons.image,
                                              size: 50,
                                              color: Colors.grey[700]),
                                          alignment: Alignment.center,
                                        ),
                                  title: Text(
                                    shopName,
                                    style: const TextStyle(
                                      fontSize: 18,
                                      fontWeight: FontWeight.bold,
                                      color: Color.fromARGB(255, 0, 0, 0),
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                  subtitle: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        address,
                                        style: TextStyle(
                                          fontSize: 16,
                                          color: Colors.grey[600],
                                        ),
                                        maxLines: 1,
                                        overflow: TextOverflow.ellipsis,
                                      ),
                                      const SizedBox(
                                          height: 4), // Add some spacing
                                      Row(
                                        children: [
                                          Icon(
                                            Icons.star,
                                            color: Colors.yellow[700],
                                            size: 18,
                                          ),
                                          Text(
                                            averageRating.toStringAsFixed(1),
                                            style:
                                                const TextStyle(fontSize: 16),
                                          ),
                                        ],
                                      ),
                                    ],
                                  ),
                                  trailing: const Icon(Icons.arrow_forward_ios,
                                      color: Color.fromARGB(255, 0, 0, 0)),
                                  onTap: () {
                                    Navigator.push(
                                      context,
                                      MaterialPageRoute(
                                        builder: (context) =>
                                            PromotionDetailPage(
                                          promotionId: promotions[index].id,
                                        ),
                                      ),
                                    );
                                  },
                                ),
                              );
                            },
                          );
                        },
                      );
                    },
                  )
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}


class ImageFullScreenPage extends StatelessWidget {
  final String imageUrl;

  const ImageFullScreenPage({super.key, required this.imageUrl});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        title: const Text('ดูภาพเต็มจอ'),
        actions: [
          IconButton(
            icon: const Icon(Icons.close),
            onPressed: () {
              Navigator.pop(context); // ปิดหน้าจอเต็มจอ
            },
          ),
        ],
      ),
      body: Center(
        child: Container(
          width: 300, // กำหนดความกว้างให้เต็มหน้าจอ
          height: 300, // กำหนดความสูงของกล่องที่แสดงภาพ
          child: InteractiveViewer(
            minScale: 0.5, // การขยายขนาดต่ำสุด
            maxScale: 4.0, // การขยายขนาดสูงสุด
            scaleEnabled: true, // เปิดใช้งานการขยาย
            child: Image.network(
              imageUrl,
              fit: BoxFit.cover, // ขยายให้เต็มหน้าจอ
            ),
          ),
        ),
      ),
    );
  }
}

class ReplyPage extends StatelessWidget {
  final String promotionId;
  final String reviewId;

  ReplyPage({required this.promotionId, required this.reviewId});

  @override
  Widget build(BuildContext context) {
    TextEditingController replyController = TextEditingController();

    return Scaffold(
      appBar: AppBar(title: const Text('ตอบกลับรีวิว')),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('promotions')
                    .doc(promotionId)
                    .collection('reviews')
                    .doc(reviewId)
                    .collection('replies')
                    .orderBy('timestamp', descending: true)
                    .snapshots(),
                builder: (context, snapshot) {
                  if (!snapshot.hasData) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final replies = snapshot.data!.docs;
                  return ListView.builder(
                    itemCount: replies.length,
                    itemBuilder: (context, index) {
                      final replyData =
                          replies[index].data() as Map<String, dynamic>;
                      final replyText = replyData['replyText'] as String;
                      final replyUserName = replyData['userName'] as String;
                      final replyUserProfileImage =
                          replyData['userProfileImage'] as String?;
                      final replyId = replies[index].id;

                      return Padding(
                        padding: const EdgeInsets.only(bottom: 8.0),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                // Display profile image of the user who replied
                                CircleAvatar(
                                  radius: 20,
                                  backgroundImage:
                                      replyUserProfileImage != null &&
                                              replyUserProfileImage.isNotEmpty
                                          ? NetworkImage(replyUserProfileImage)
                                          : const AssetImage('assets/11.png')
                                              as ImageProvider,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      // Display the username of the user who replied
                                      Text(
                                        '$replyUserName:',
                                        style: const TextStyle(
                                            fontWeight: FontWeight.bold),
                                      ),
                                      // Display the reply text
                                      Text(
                                        replyText,
                                        style: const TextStyle(
                                            fontStyle: FontStyle.italic),
                                      ),
                                    ],
                                  ),
                                ),
                              ],
                            ),
                            TextButton(
                              onPressed: () {
                                final user = FirebaseAuth.instance.currentUser;
                                if (user != null) {
                                  // ผู้ใช้เข้าสู่ระบบแล้ว ให้แสดง dialog สำหรับตอบกลับ
                                  _showReplyDialog(context, replyController,
                                      replyId, promotionId, reviewId);
                                } else {
                                  // ผู้ใช้ยังไม่ได้เข้าสู่ระบบ ให้ไปหน้า login
                                  Navigator.pushNamed(context, '/login');
                                }
                              },
                              child: const Text('ตอบกลับคำตอบนี้'),
                            ),
                            _buildNestedReplies(promotionId, reviewId, replyId),
                          ],
                        ),
                      );
                    },
                  );
                },
              ),
            ),
            TextField(
              controller: replyController,
              decoration: const InputDecoration(hintText: 'พิมพ์การตอบกลับ'),
              maxLines: null,
            ),
            const SizedBox(height: 12),
            ElevatedButton(
              onPressed: () async {
                final user = FirebaseAuth.instance.currentUser;
                if (user != null) {
                  // User is logged in, proceed with submitting the reply
                  await _submitReply(
                      replyController, promotionId, reviewId, null);
                } else {
                  // User is not logged in, navigate to the login page
                  Navigator.pushNamed(context, '/login');
                }
              },
              child: const Text('ตอบกลับ'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _submitReply(TextEditingController controller,
      String promotionId, String reviewId, String? parentReplyId) async {
    if (controller.text.isNotEmpty) {
      final user = FirebaseAuth.instance.currentUser;
      if (user != null) {
        // ดึงข้อมูลผู้ใช้จาก Firestore
        DocumentSnapshot userSnapshot = await FirebaseFirestore.instance
            .collection('users')
            .doc(user.uid)
            .get();

        if (userSnapshot.exists) {
          var userData = userSnapshot.data() as Map<String, dynamic>;
          String userName = userData['username'] ?? 'Anonymous';
          String userProfileImage = userData['profileImageUrl'] ?? '';

          // ข้อมูลที่ใช้ในการตอบกลับ
          final replyData = {
            'replyText': controller.text,
            'userName': userName,
            'userProfileImage': userProfileImage,
            'timestamp': FieldValue.serverTimestamp(),
          };

          // ชุดการเรียกใช้งาน Firestore สำหรับการบันทึกคำตอบ
          CollectionReference repliesCollection = FirebaseFirestore.instance
              .collection('promotions')
              .doc(promotionId)
              .collection('reviews')
              .doc(reviewId)
              .collection('replies');

          if (parentReplyId != null) {
            repliesCollection =
                repliesCollection.doc(parentReplyId).collection('replies');
          }

          await repliesCollection.add(replyData);
          controller.clear();
        }
      }
    }
  }

  void _showReplyDialog(BuildContext context, TextEditingController controller,
      String replyId, String promotionId, String reviewId) {
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('ตอบกลับคำตอบนี้'),
          content: TextField(
            controller: controller,
            decoration: const InputDecoration(hintText: 'พิมพ์การตอบกลับ'),
            maxLines: null,
          ),
          actions: [
            TextButton(
              onPressed: () {
                Navigator.pop(context);
              },
              child: const Text('ยกเลิก'),
            ),
            ElevatedButton(
              onPressed: () async {
                await _submitReply(controller, promotionId, reviewId, replyId);
                Navigator.pop(context);
              },
              child: const Text('ตอบกลับ'),
            ),
          ],
        );
      },
    );
  }

  Widget _buildNestedReplies(
      String promotionId, String reviewId, String parentReplyId) {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance
          .collection('promotions')
          .doc(promotionId)
          .collection('reviews')
          .doc(reviewId)
          .collection('replies')
          .doc(parentReplyId)
          .collection('replies')
          .orderBy('timestamp', descending: true)
          .snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) {
          return const SizedBox.shrink();
        }

        final nestedReplies = snapshot.data!.docs;
        return Padding(
          padding: const EdgeInsets.only(left: 32.0),
          child: Column(
            children: nestedReplies.map((nestedReply) {
              final nestedReplyData =
                  nestedReply.data() as Map<String, dynamic>;
              final nestedReplyText = nestedReplyData['replyText'] as String;
              final nestedReplyUserName = nestedReplyData['userName'] as String;
              final nestedReplyUserProfileImage =
                  nestedReplyData['userProfileImage'] as String?;

              return Padding(
                padding: const EdgeInsets.only(bottom: 8.0),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Display user's profile image (similar to review)
                    CircleAvatar(
                      radius: 20,
                      backgroundImage: nestedReplyUserProfileImage != null &&
                              nestedReplyUserProfileImage.isNotEmpty
                          ? NetworkImage(nestedReplyUserProfileImage)
                          : const AssetImage('assets/11.png') as ImageProvider,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          // Display username of the user who replied
                          Text(
                            '$nestedReplyUserName:',
                            style: const TextStyle(fontWeight: FontWeight.bold),
                          ),
                          // Display the reply text
                          Text(
                            nestedReplyText,
                            style: const TextStyle(fontStyle: FontStyle.italic),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }).toList(),
          ),
        );
      },
    );
  }
}
