import 'package:flutter/material.dart';
import '../services/api_service.dart';

class VeriGirisScreen extends StatefulWidget {
  final String kullaniciId;
  VeriGirisScreen({required this.kullaniciId});

  @override
  _VeriGirisScreenState createState() => _VeriGirisScreenState();
}

class _VeriGirisScreenState extends State<VeriGirisScreen> {
  final ApiService _apiService = ApiService();
  final TextEditingController _adimController = TextEditingController();
  final TextEditingController _kalpController = TextEditingController();
  final TextEditingController _uykuController = TextEditingController();
  final TextEditingController _semptomController = TextEditingController();

  void _veriGonder() async {
    // Boş alan kontrolü
    if(_adimController.text.isEmpty || _kalpController.text.isEmpty) return;

    var response = await _apiService.saglikVerisiEkle({
      "kullanici_id": widget.kullaniciId,
      "adim_sayisi": int.parse(_adimController.text),
      "kalp_atisi": int.parse(_kalpController.text),
      "uyku_suresi": double.parse(_uykuController.text),
    });

    // Backend'den gelen hata detayını kontrol et
    if (response.containsKey('detail')) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("HATA: ${response['detail']}"), backgroundColor: Colors.red),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text("Başarıyla Kaydedildi!"), backgroundColor: Colors.green),
      );
      _adimController.clear(); _kalpController.clear(); _uykuController.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SingleChildScrollView(
        padding: EdgeInsets.all(20),
        child: Column(
          children: [
            Text("${widget.kullaniciId} için Sağlık Verisi", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            SizedBox(height: 20),
            TextField(controller: _adimController, decoration: InputDecoration(labelText: "Adım Sayısı", border: OutlineInputBorder()), keyboardType: TextInputType.number),
            SizedBox(height: 10),
            TextField(controller: _kalpController, decoration: InputDecoration(labelText: "Kalp Atış Hızı", border: OutlineInputBorder()), keyboardType: TextInputType.number),
            SizedBox(height: 10),
            TextField(controller: _uykuController, decoration: InputDecoration(labelText: "Uyku Süresi (Saat)", border: OutlineInputBorder()), keyboardType: TextInputType.number),
            SizedBox(height: 20),
            ElevatedButton(
              onPressed: _veriGonder,
              child: Text("Verileri Kaydet"),
              style: ElevatedButton.styleFrom(minimumSize: Size(double.infinity, 50), backgroundColor: Colors.teal, foregroundColor: Colors.white),
            ),
            Divider(height: 50),
            TextField(controller: _semptomController, decoration: InputDecoration(labelText: "Semptom (Nasıl hissediyorsun?)", border: OutlineInputBorder())),
            SizedBox(height: 10),
            ElevatedButton(
              onPressed: () async {
                await _apiService.semptomEkle({"kullanici_id": widget.kullaniciId, "semptom_metni": _semptomController.text});
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text("Semptom İletildi")));
                _semptomController.clear();
              },
              child: Text("Semptom Kaydet"),
            )
          ],
        ),
      ),
    );
  }
}