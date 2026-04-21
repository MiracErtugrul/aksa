import 'dart:convert';
import 'package:http/http.dart' as http;

class ApiService {
  // Chrome üzerinden test ediyorsan: http://localhost:8000
  // Android Simülatör kullanıyorsan: http://10.0.2.2:8000
  final String baseUrl = "http://localhost:8000";

  // --- Tüm Kullanıcıları Getir ---
  Future<List<String>> getTumKullanicilar() async {
    try {
      final response = await http.get(Uri.parse('$baseUrl/kullanicilar'));
      if (response.statusCode == 200) {
        // Türkçe karakter desteği için utf8.decode kullanıyoruz
        List<dynamic> data = json.decode(utf8.decode(response.bodyBytes));
        return data.map((item) => item.toString()).toList();
      }
      return [];
    } catch (e) {
      print("Kullanıcı getirme hatası: $e");
      return [];
    }
  }

  // --- Yapay Zeka Risk Tahmini ve İşlenmiş Verileri Getir ---
  Future<Map<String, dynamic>> getRiskTahmini(String kullaniciId) async {
    try {
      final response = await http.get(Uri.parse('$baseUrl/ai/risk-tahmini/$kullaniciId'));
      if (response.statusCode == 200) {
        return json.decode(utf8.decode(response.bodyBytes));
      }
      throw Exception('Risk verisi alınamadı');
    } catch (e) {
      throw Exception('Bağlantı hatası: $e');
    }
  }

  // --- Sağlık Verisi Ekle (Hata Mesajlarını Yakalamak İçin Güncellendi) ---
  Future<Map<String, dynamic>> saglikVerisiEkle(Map<String, dynamic> veri) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/saglik-verisi-ekle'),
        headers: {"Content-Type": "application/json"},
        body: json.encode(veri),
      );
      
      // Backend'den gelen cevabı (200 veya 400 olsa da) decode edip gönderiyoruz
      return json.decode(utf8.decode(response.bodyBytes));
    } catch (e) {
      return {"detail": "Bağlantı hatası: Sunucuya ulaşılamıyor."};
    }
  }

  Future<Map<String, dynamic>> getBeslenmeVerisi(String kullaniciId) async {
  try {
    final response = await http.get(Uri.parse('$baseUrl/beslenme/ozet/$kullaniciId'));
    if (response.statusCode == 200) {
      return json.decode(utf8.decode(response.bodyBytes));
    }
    return {};
  } catch (e) {
    print("Beslenme verisi hatası: $e");
    return {};
  }
}

  // --- Semptom Ekle ---
  Future<Map<String, dynamic>> semptomEkle(Map<String, dynamic> veri) async {
    try {
      final response = await http.post(
        Uri.parse('$baseUrl/semptom-ekle'),
        headers: {"Content-Type": "application/json"},
        body: json.encode(veri),
      );
      return json.decode(utf8.decode(response.bodyBytes));
    } catch (e) {
      return {"detail": "Semptom gönderme hatası."};
    }
  }
}