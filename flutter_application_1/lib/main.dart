import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(
    options: DefaultFirebaseOptions.currentPlatform,
  );

  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'BlueWear',
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: const Color(0xFFF5F9FF),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFF398CE9),
        ),
      ),
      home: const HomePage(),
    );
  }
}

// ================= PRODUCT MODEL =================

class Product {
  final String id;
  final String name;
  final String category;
  final int price;
  final String image;
  final String tag;

  const Product({
    this.id = '',
    required this.name,
    required this.category,
    required this.price,
    required this.image,
    this.tag = '',
  });

  // แปลงข้อมูลจาก Firestore Document เป็น Product Model
  factory Product.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    final img = (data['imageUrl'] ?? '').toString();
    return Product(
      id: doc.id,
      name: data['name'] ?? '',
      category: data['category'] ?? '',
      price: (data['price'] ?? 0).toInt(),
      image: img.isNotEmpty
          ? img
          : 'https://images.unsplash.com/photo-1521572163474-6864f9cf17ab?w=500',
      tag: data['tag'] ?? '',
    );
  }
}

// ================= HOME PAGE =================

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  int cartCount = 0;
  int selectedCategory = 0;
  int selectedNav = 0;

  String searchText = '';
  bool favoriteMode = false;

  final TextEditingController searchController = TextEditingController();

  final CollectionReference<Map<String, dynamic>> _col =
      FirebaseFirestore.instance.collection('products');

  final List<String> categories = [
    'ทั้งหมด',
    'เสื้อ',
    'กางเกง',
    'เดรส',
    'รองเท้า',
    'กระเป๋า',
  ];

  final List<IconData> categoryIcons = [
    Icons.grid_view_rounded,
    Icons.checkroom,
    Icons.shopping_bag_outlined,
    Icons.woman,
    Icons.directions_walk,
    Icons.shopping_bag,
  ];

  final Set<String> favorites = {};
  final List<Product> cart = [];

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }

  // ================= BUILD =================

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              buildHeader(),
              buildWelcome(),
              buildSearch(),
              buildCategories(),
              buildProductTitle(),
              buildProductsFromFirestore(),
              const SizedBox(height: 25),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => showProductForm(),
        backgroundColor: const Color(0xFF398CE9),
        foregroundColor: Colors.white,
        child: const Icon(Icons.add),
      ),
      bottomNavigationBar: buildBottomNav(),
    );
  }

  // ================= HEADER =================

  Widget buildHeader() {
    return Padding(
      padding: const EdgeInsets.all(20),
      child: Row(
        children: [
          const Icon(
            Icons.checkroom,
            color: Color(0xFF398CE9),
            size: 32,
          ),
          const SizedBox(width: 8),
          const Text(
            'BlueWear',
            style: TextStyle(
              fontSize: 25,
              fontWeight: FontWeight.bold,
              color: Color(0xFF173D6C),
            ),
          ),
          const Spacer(),
          Stack(
            children: [
              IconButton(
                onPressed: showCart,
                icon: const Icon(
                  Icons.shopping_cart_outlined,
                  size: 25,
                  color: Color(0xFF173D6C),
                ),
              ),
              if (cartCount > 0)
                Positioned(
                  right: 5,
                  top: 3,
                  child: CircleAvatar(
                    radius: 9,
                    backgroundColor: Colors.red,
                    child: Text(
                      '$cartCount',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const CircleAvatar(
            radius: 21,
            backgroundColor: Color(0xFFDCEEFF),
            child: Icon(
              Icons.person,
              color: Color(0xFF398CE9),
            ),
          ),
        ],
      ),
    );
  }

  // ================= WELCOME =================

  Widget buildWelcome() {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 20),
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            Color(0xFFE0F0FF),
            Color(0xFFF1F7FF),
          ],
        ),
        borderRadius: BorderRadius.circular(22),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'WELCOME TO BLUEWEAR',
            style: TextStyle(
              color: Color(0xFF398CE9),
              fontSize: 11,
              letterSpacing: 2,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'ค้นหาสไตล์ที่เป็นคุณ\nในทุกวัน',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: Color(0xFF173D6C),
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'เลือกเสื้อผ้าที่ใช่ เติมความมั่นใจในสไตล์ของคุณ',
            style: TextStyle(
              color: Colors.blueGrey,
              fontSize: 12,
            ),
          ),
          const SizedBox(height: 18),
          ClipRRect(
            borderRadius: BorderRadius.circular(15),
            child: Image.network(
              'https://images.unsplash.com/photo-1483985988355-763728e1935b?w=900',
              width: double.infinity,
              height: 165,
              fit: BoxFit.cover,
            ),
          ),
        ],
      ),
    );
  }

  // ================= SEARCH =================

  Widget buildSearch() {
    return Container(
      margin: const EdgeInsets.all(20),
      padding: const EdgeInsets.symmetric(horizontal: 15),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        boxShadow: [
          BoxShadow(
            color: Colors.blue.withOpacity(0.05),
            blurRadius: 12,
          ),
        ],
      ),
      child: TextField(
        controller: searchController,
        decoration: const InputDecoration(
          hintText: 'ค้นหาเสื้อผ้าที่คุณต้องการ...',
          border: InputBorder.none,
          icon: Icon(
            Icons.search,
            color: Color(0xFF398CE9),
          ),
        ),
        onChanged: (value) {
          setState(() {
            searchText = value;
          });
        },
      ),
    );
  }

  // ================= CATEGORIES =================

  Widget buildCategories() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        sectionTitle('หมวดหมู่สินค้า', 'OUR COLLECTION'),
        SizedBox(
          height: 110,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 15),
            itemCount: categories.length,
            itemBuilder: (context, index) {
              bool selected = selectedCategory == index;

              return GestureDetector(
                onTap: () {
                  setState(() {
                    selectedCategory = index;
                    favoriteMode = false;
                    selectedNav = 0;
                  });
                },
                child: Container(
                  width: 85,
                  margin: const EdgeInsets.symmetric(horizontal: 5),
                  decoration: BoxDecoration(
                    color: selected ? const Color(0xFF398CE9) : Colors.white,
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        categoryIcons[index],
                        size: 26,
                        color: selected
                            ? Colors.white
                            : const Color(0xFF398CE9),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        categories[index],
                        style: TextStyle(
                          fontSize: 11,
                          color: selected ? Colors.white : Colors.blueGrey,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }

  // ================= SECTION TITLE =================

  Widget sectionTitle(String title, String subtitle) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 25, 20, 15),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            subtitle,
            style: const TextStyle(
              color: Color(0xFF398CE9),
              fontSize: 10,
              letterSpacing: 2,
            ),
          ),
          const SizedBox(height: 5),
          Text(
            title,
            style: const TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.bold,
              color: Color(0xFF173D6C),
            ),
          ),
        ],
      ),
    );
  }

  // ================= PRODUCT TITLE =================

  Widget buildProductTitle() {
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 25, 20, 15),
      child: Row(
        children: [
          Expanded(
            child: Text(
              favoriteMode ? 'รายการโปรด' : 'สินค้าแนะนำ',
              style: const TextStyle(
                fontSize: 21,
                fontWeight: FontWeight.bold,
                color: Color(0xFF173D6C),
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ================= PRODUCTS FROM FIRESTORE =================

  Widget buildProductsFromFirestore() {
    return StreamBuilder<QuerySnapshot>(
      stream: _col.snapshots(),
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Padding(
            padding: EdgeInsets.all(40),
            child: Center(child: CircularProgressIndicator()),
          );
        }

        if (snapshot.hasError) {
          return Padding(
            padding: const EdgeInsets.all(20),
            child: Center(
              child: Text(
                'เกิดข้อผิดพลาดในการโหลดข้อมูล: ${snapshot.error}',
                textAlign: TextAlign.center,
                style: const TextStyle(color: Colors.red),
              ),
            ),
          );
        }

        final docs = snapshot.data?.docs ?? [];

        List<Product> filteredProducts = docs
            .map((doc) => Product.fromFirestore(doc))
            .where((product) {
          bool matchCategory = selectedCategory == 0 ||
              product.category == categories[selectedCategory];

          bool matchSearch =
              product.name.toLowerCase().contains(searchText.toLowerCase());

          bool matchFavorite =
              !favoriteMode || favorites.contains(product.name);

          return matchCategory && matchSearch && matchFavorite;
        }).toList();

        if (filteredProducts.isEmpty) {
          return const Padding(
            padding: EdgeInsets.all(35),
            child: Center(
              child: Text(
                'ไม่พบสินค้า กดปุ่ม + เพื่อเพิ่มสินค้า',
                style: TextStyle(color: Colors.blueGrey),
              ),
            ),
          );
        }

        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 15),
          child: GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: filteredProducts.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              mainAxisSpacing: 15,
              crossAxisSpacing: 12,
              childAspectRatio: 0.66,
            ),
            itemBuilder: (context, index) {
              final product = filteredProducts[index];
              final isFavorite = favorites.contains(product.name);

              return GestureDetector(
                onLongPress: () => showProductActions(product),
                child: Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(17),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.blue.withOpacity(0.06),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Expanded(
                        child: Stack(
                          children: [
                            ClipRRect(
                              borderRadius: const BorderRadius.vertical(
                                top: Radius.circular(17),
                              ),
                              child: Image.network(
                                product.image,
                                width: double.infinity,
                                height: double.infinity,
                                fit: BoxFit.cover,
                                errorBuilder: (context, error, stackTrace) {
                                  return Container(
                                    color: Colors.grey[200],
                                    child: const Center(
                                      child: Icon(Icons.image,
                                          size: 40, color: Colors.grey),
                                    ),
                                  );
                                },
                              ),
                            ),
                            if (product.tag.isNotEmpty)
                              Positioned(
                                top: 8,
                                left: 8,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 9,
                                    vertical: 4,
                                  ),
                                  decoration: BoxDecoration(
                                    color: const Color(0xFF398CE9),
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: Text(
                                    product.tag,
                                    style: const TextStyle(
                                      color: Colors.white,
                                      fontSize: 10,
                                    ),
                                  ),
                                ),
                              ),
                            Positioned(
                              right: 5,
                              top: 5,
                              child: IconButton(
                                onPressed: () {
                                  setState(() {
                                    if (isFavorite) {
                                      favorites.remove(product.name);
                                    } else {
                                      favorites.add(product.name);
                                    }
                                  });
                                },
                                icon: Icon(
                                  isFavorite
                                      ? Icons.favorite
                                      : Icons.favorite_border,
                                  color: isFavorite ? Colors.red : Colors.grey,
                                ),
                                style: IconButton.styleFrom(
                                  backgroundColor: Colors.white,
                                ),
                              ),
                            ),
                            // ปุ่มเมนูแก้ไข/ลบ
                            Positioned(
                              left: 5,
                              bottom: 5,
                              child: IconButton(
                                onPressed: () => showProductActions(product),
                                icon: const Icon(
                                  Icons.more_vert,
                                  color: Color(0xFF173D6C),
                                  size: 20,
                                ),
                                style: IconButton.styleFrom(
                                  backgroundColor: Colors.white,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      Padding(
                        padding: const EdgeInsets.all(10),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              product.category,
                              style: const TextStyle(
                                color: Colors.blueGrey,
                                fontSize: 10,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              product.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    '฿${product.price}',
                                    style: const TextStyle(
                                      color: Color(0xFF398CE9),
                                      fontWeight: FontWeight.bold,
                                      fontSize: 16,
                                    ),
                                  ),
                                ),
                                InkWell(
                                  onTap: () {
                                    setState(() {
                                      cart.add(product);
                                      cartCount = cart.length;
                                    });

                                    ScaffoldMessenger.of(context)
                                        .showSnackBar(
                                      SnackBar(
                                        content: Text(
                                          'เพิ่ม ${product.name} ลงตะกร้าแล้ว',
                                        ),
                                        duration: const Duration(seconds: 1),
                                      ),
                                    );
                                  },
                                  child: Container(
                                    padding: const EdgeInsets.all(8),
                                    decoration: BoxDecoration(
                                      color: const Color(0xFFE5F2FF),
                                      borderRadius: BorderRadius.circular(9),
                                    ),
                                    child: const Icon(
                                      Icons.add,
                                      color: Color(0xFF398CE9),
                                      size: 19,
                                    ),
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
          ),
        );
      },
    );
  }

  // ================= CRUD =================

  void showProductActions(Product product) {
    showModalBottomSheet(
      context: context,
      builder: (ctx) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(Icons.edit),
              title: const Text('แก้ไข'),
              onTap: () {
                Navigator.pop(ctx);
                showProductForm(product: product);
              },
            ),
            ListTile(
              leading: const Icon(Icons.delete, color: Colors.red),
              title: const Text('ลบ'),
              onTap: () {
                Navigator.pop(ctx);
                deleteProduct(product);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<void> showProductForm({Product? product}) async {
    final name = TextEditingController(text: product?.name ?? '');
    final price = TextEditingController(text: product?.price.toString() ?? '');
    final image = TextEditingController(text: product?.image ?? '');
    final tag = TextEditingController(text: product?.tag ?? '');
    String category =
        (product != null && categories.skip(1).contains(product.category))
            ? product.category
            : categories[1];

    await showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setD) => AlertDialog(
          title: Text(product == null ? 'เพิ่มสินค้า' : 'แก้ไขสินค้า'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: name,
                  decoration: const InputDecoration(labelText: 'ชื่อสินค้า'),
                ),
                DropdownButtonFormField<String>(
                  initialValue: category,
                  items: categories
                      .skip(1)
                      .map((c) => DropdownMenuItem(value: c, child: Text(c)))
                      .toList(),
                  onChanged: (v) => setD(() => category = v!),
                  decoration: const InputDecoration(labelText: 'หมวดหมู่'),
                ),
                TextField(
                  controller: price,
                  keyboardType: TextInputType.number,
                  decoration: const InputDecoration(labelText: 'ราคา'),
                ),
                TextField(
                  controller: image,
                  decoration: const InputDecoration(labelText: 'ลิงก์รูปภาพ'),
                ),
                TextField(
                  controller: tag,
                  decoration:
                      const InputDecoration(labelText: 'แท็ก (ไม่บังคับ)'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('ยกเลิก'),
            ),
            FilledButton(
              onPressed: () async {
                if (name.text.trim().isEmpty) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('กรุณาใส่ชื่อสินค้า')),
                  );
                  return;
                }
                final data = {
                  'name': name.text.trim(),
                  'category': category,
                  'price': int.tryParse(price.text.trim()) ?? 0,
                  'imageUrl': image.text.trim(),
                  'tag': tag.text.trim(),
                };
                try {
                  if (product == null) {
                    await _col.add(data);
                  } else {
                    await _col.doc(product.id).update(data);
                  }
                  if (ctx.mounted) Navigator.pop(ctx);
                } catch (e) {
                  if (context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('บันทึกไม่สำเร็จ: $e')),
                    );
                  }
                }
              },
              child: const Text('บันทึก'),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> deleteProduct(Product p) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text('ลบสินค้า'),
        content: Text('ต้องการลบ "${p.name}" ใช่หรือไม่?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: const Text('ยกเลิก'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: const Text('ลบ', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
    if (ok == true) {
      try {
        await _col.doc(p.id).delete();
        setState(() {
          cart.removeWhere((c) => c.id == p.id);
          cartCount = cart.length;
          favorites.remove(p.name);
        });
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('ลบไม่สำเร็จ: $e')),
          );
        }
      }
    }
  }

  // ================= CART =================

  void showCart() {
    showDialog(
      context: context,
      builder: (context) {
        int total = cart.fold(
          0,
          (sum, product) => sum + product.price,
        );

        return AlertDialog(
          title: const Text('ตะกร้าสินค้า'),
          content: SizedBox(
            width: double.maxFinite,
            child: cart.isEmpty
                ? const Text('ยังไม่มีสินค้าในตะกร้า')
                : Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      ...cart.map(
                        (product) => ListTile(
                          title: Text(product.name),
                          subtitle: Text('฿${product.price}'),
                          trailing: IconButton(
                            icon: const Icon(
                              Icons.delete_outline,
                              color: Colors.red,
                            ),
                            onPressed: () {
                              setState(() {
                                cart.remove(product);
                                cartCount = cart.length;
                              });
                              Navigator.pop(context);
                              showCart();
                            },
                          ),
                        ),
                      ),
                      const Divider(),
                      Text(
                        'รวมทั้งหมด ฿$total',
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 18,
                          color: Color(0xFF398CE9),
                        ),
                      ),
                    ],
                  ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('ปิด'),
            ),
          ],
        );
      },
    );
  }

  // ================= BOTTOM NAVIGATION =================

  Widget buildBottomNav() {
    return NavigationBar(
      selectedIndex: selectedNav,
      backgroundColor: Colors.white,
      indicatorColor: const Color(0xFFDCEEFF),
      onDestinationSelected: (index) {
        setState(() {
          selectedNav = index;

          if (index == 0) {
            favoriteMode = false;
            selectedCategory = 0;
            searchText = '';
            searchController.clear();
          }

          if (index == 1) {
            favoriteMode = false;
            selectedCategory = 0;
          }

          if (index == 2) {
            favoriteMode = true;
            selectedCategory = 0;
            searchText = '';
            searchController.clear();
          }
        });

        if (index == 3) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('หน้าข้อมูลโปรไฟล์อยู่ระหว่างการพัฒนา'),
            ),
          );
        }
      },
      destinations: const [
        NavigationDestination(
          icon: Icon(Icons.home_outlined),
          selectedIcon: Icon(Icons.home),
          label: 'หน้าหลัก',
        ),
        NavigationDestination(
          icon: Icon(Icons.search),
          label: 'ค้นหา',
        ),
        NavigationDestination(
          icon: Icon(Icons.favorite_border),
          selectedIcon: Icon(Icons.favorite),
          label: 'รายการโปรด',
        ),
        NavigationDestination(
          icon: Icon(Icons.person_outline),
          label: 'โปรไฟล์',
        ),
      ],
    );
  }
}