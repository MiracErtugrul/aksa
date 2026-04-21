import 'package:flutter/material.dart';
import '../services/api_service.dart';

class BeslenmeDetayScreen extends StatelessWidget {
  final String kullaniciId;
  final ApiService _apiService = ApiService();

  BeslenmeDetayScreen({required this.kullaniciId});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3F4F6),
      appBar: AppBar(
        title: const Text("Beslenme Analizi", style: TextStyle(color: Colors.black87)),
        backgroundColor: Colors.white,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.black87),
      ),
      body: FutureBuilder(
        future: _apiService.getBeslenmeVerisi(kullaniciId),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());
          if (!snapshot.hasData || snapshot.data == null) return const Center(child: Text("Veri alınamadı."));

          var data = snapshot.data as Map;
          var hedefler = data['hedefler'] ?? {};
          var mevcut = data['mevcut'] ?? {};

          return SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildCalorieCard(mevcut['kalori'] ?? 0, hedefler['kalori'] ?? 2000),
                const SizedBox(height: 25),
                const Text("Makro Besin Değerleri", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 15),
                Row(
                  children: [
                    _macroBox("Protein", "${mevcut['protein']}g", Colors.orange),
                    const SizedBox(width: 10),
                    _macroBox("Karbonh.", "${mevcut['karbonhidrat']}g", Colors.blue),
                    const SizedBox(width: 10),
                    _macroBox("Yağ", "${mevcut['yag']}g", Colors.red),
                  ],
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  Widget _buildCalorieCard(int mevcut, int hedef) {
    double yuzde = mevcut / hedef;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(25),
      ),
      child: Column(
        children: [
          const Text("Kalan Kalori", style: TextStyle(color: Colors.grey)),
          Text("${hedef - mevcut} kcal", style: const TextStyle(fontSize: 32, fontWeight: FontWeight.bold, color: Colors.green)),
          const SizedBox(height: 20),
          LinearProgressIndicator(
            value: yuzde > 1.0 ? 1.0 : yuzde,
            minHeight: 12,
            backgroundColor: Colors.grey.shade200,
            borderRadius: BorderRadius.circular(10),
            color: yuzde > 1.0 ? Colors.red : Colors.green,
          ),
          const SizedBox(height: 10),
          Text("Alınan: $mevcut / Hedef: $hedef", style: const TextStyle(fontSize: 12)),
        ],
      ),
    );
  }

  Widget _macroBox(String label, String value, Color color) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(15),
        decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
        child: Column(
          children: [
            Text(label, style: const TextStyle(fontSize: 10, color: Colors.grey)),
            const SizedBox(height: 5),
            Text(value, style: const TextStyle(fontWeight: FontWeight.bold)),
            Container(margin: const EdgeInsets.only(top: 8), height: 4, width: 20, color: color),
          ],
        ),
      ),
    );
  }
}