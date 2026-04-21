import 'package:flutter/material.dart';
import 'screens/dashboard_screen.dart';
import 'screens/veri_giris_screen.dart';
import 'services/api_service.dart'; // <--- BU SATIR EKSİKTİ, EKLENDİ

void main() {
  runApp(AksaApp());
}

class AksaApp extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'AKSA Sağlık',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(primarySwatch: Colors.teal, useMaterial3: true),
      home: MainPage(),
    );
  }
}

class MainPage extends StatefulWidget {
  @override
  _MainPageState createState() => _MainPageState();
}

class _MainPageState extends State<MainPage> {
  int _currentIndex = 0;
  String seciliKullanici = "ahmet_yilmaz"; 
  List<String> kullanicilar = [];
  final ApiService _apiService = ApiService();

  @override
  void initState() {
    super.initState();
    _kullaniciListesiniGuncelle();
  }

  void _kullaniciListesiniGuncelle() async {
    var liste = await _apiService.getTumKullanicilar();
    setState(() {
      if (liste.isNotEmpty) {
        kullanicilar = liste;
        if (!kullanicilar.contains(seciliKullanici)) {
          seciliKullanici = kullanicilar.first;
        }
      } else {
        kullanicilar = [seciliKullanici];
      }
    });
  }

  void _yeniKullaniciEkleDialog() {
    TextEditingController _controller = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text("Yeni Kullanıcı Ekle"),
        content: TextField(controller: _controller, decoration: InputDecoration(hintText: "Ad Soyad")),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: Text("İptal")),
          ElevatedButton(
            onPressed: () {
              if (_controller.text.isNotEmpty) {
                setState(() {
                  String yeni = _controller.text.toLowerCase().replaceAll(" ", "_");
                  if (!kullanicilar.contains(yeni)) kullanicilar.add(yeni);
                  seciliKullanici = yeni;
                });
                Navigator.pop(context);
              }
            }, 
            child: Text("Ekle ve Seç")
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final List<Widget> _pages = [
      DashboardScreen(kullaniciId: seciliKullanici), 
      VeriGirisScreen(kullaniciId: seciliKullanici)
    ];

    return Scaffold(
      // AppBar kısmını şu şekilde güncelle
appBar: AppBar(
  title: Column(
    crossAxisAlignment: CrossAxisAlignment.start,
    children: [
      Text("Hoş Geldin,", style: TextStyle(fontSize: 14, color: Colors.grey.shade300)),
      Text(seciliKullanici.replaceAll("_", " ").toUpperCase(), style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
    ],
  ),
  backgroundColor: Color(0xFF0F172A), // Lacivert gece mavisi
  foregroundColor: Colors.white,
  elevation: 0,
  actions: [
    IconButton(icon: Icon(Icons.notifications_none), onPressed: () {}),
    PopupMenuButton<String>(
      icon: Icon(Icons.account_circle),
      onSelected: (val) => setState(() => seciliKullanici = val),
      itemBuilder: (context) => kullanicilar.map((k) => PopupMenuItem(value: k, child: Text(k))).toList(),
    ),
    IconButton(icon: Icon(Icons.person_add_alt), onPressed: _yeniKullaniciEkleDialog),
  ],
),
      body: _pages[_currentIndex],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _currentIndex,
        onTap: (idx) => setState(() => _currentIndex = idx),
        items: [
          BottomNavigationBarItem(icon: Icon(Icons.dashboard), label: "Panel"),
          BottomNavigationBarItem(icon: Icon(Icons.add_circle), label: "Veri Ekle"),
        ],
      ),
    );
  }
}