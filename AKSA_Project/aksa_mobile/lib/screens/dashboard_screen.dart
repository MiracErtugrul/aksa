import 'package:flutter/material.dart';
import '../services/api_service.dart';

class DashboardScreen extends StatefulWidget {
  final String kullaniciId;
  DashboardScreen({required this.kullaniciId});

  @override
  _DashboardScreenState createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  final ApiService _apiService = ApiService();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF3F4F6),
      body: FutureBuilder(
        future: _apiService.getRiskTahmini(widget.kullaniciId),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }
          if (snapshot.hasError || !snapshot.hasData) {
            return const Center(child: Text("Sunucuya ulaşılamıyor."));
          }

          // Backend'den gelen tüm veri paketi
          var data = snapshot.data as Map<String, dynamic>;
          
          // Modül 2 & 4: Verileri parçalama
          var stats = data['islenmis_veriler'] ?? {"adim": 0, "kalp": 0, "uyku": 0, "su": 0.0};
          var ortalamalar = data['haftalik_ortalamalar'] ?? {};
          
          // Modül 7: Anomali kontrolü
          bool anomaliVarMi = data['is_anomali'] ?? false;
          
          // Modül 3: Risk skoru temizleme
          int riskSkoru = 0;
          try {
            riskSkoru = int.parse((data['risk_skoru'] ?? "0").replaceAll("%", ""));
          } catch (e) {
            riskSkoru = 0;
          }

          return RefreshIndicator(
            onRefresh: () async => setState(() {}),
            child: SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SizedBox(height: 40), // SafeArea alternatifi
                  
                  // MODÜL 7: KRİTİK ALARM BANNERI
                  if (anomaliVarMi) _buildEmergencyBanner(),

                  // MODÜL 3 & 4: RİSK GÖSTERGESİ (GRADYAN KART)
                  _buildRiskCard(riskSkoru),

                  const SizedBox(height: 25),
                  const Text(
                    "Günlük Durum Raporu", 
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1F2937))
                  ),
                  const SizedBox(height: 15),

                  // MODÜL 2 & 4: STAT CARDS (Ortalamalar eklendi)
                  _buildStatsGrid(stats, ortalamalar),

                  const SizedBox(height: 25),
                  
                  // MODÜL 3: AI ASİSTAN MESAJI (Açıklanabilir AI)
                  _buildAICard(data['yapay_zeka_onerisi'] ?? "Analiz yapılıyor..."),

                  const SizedBox(height: 25),
                  _buildSectionTitle("Yaşam Planınız"),
                  _buildActionCard("Beslenme", "Düşük karbonhidratlı menü", Icons.restaurant, Colors.green),
                  _buildActionCard("Egzersiz", "45 dk hafif tempolu yürüyüş", Icons.directions_run, Colors.blue),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  // --- WIDGET BİLEŞENLERİ ---

  Widget _buildEmergencyBanner() {
    return Container(
      margin: const EdgeInsets.only(bottom: 15),
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.red.shade600, 
        borderRadius: BorderRadius.circular(15),
        boxShadow: [BoxShadow(color: Colors.red.withOpacity(0.3), blurRadius: 10)]
      ),
      child: const Row(children: [
        Icon(Icons.warning_amber_rounded, color: Colors.white, size: 28),
        SizedBox(width: 12),
        Expanded(
          child: Text(
            "KRİTİK DURUM TESPİT EDİLDİ!\nLütfen dinlenin ve nabzınızı kontrol edin.", 
            style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 13)
          )
        ),
      ]),
    );
  }

  Widget _buildRiskCard(int score) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(25),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: score > 50 
              ? [Colors.orange.shade700, Colors.red.shade600] 
              : [const Color(0xFF0D9488), const Color(0xFF2DD4BF)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(30),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.1), blurRadius: 20, offset: const Offset(0, 10))],
      ),
      child: Column(children: [
        const Text("SAĞLIK ANALİZ PUANI", style: TextStyle(color: Colors.white, letterSpacing: 1.5, fontSize: 12, fontWeight: FontWeight.w600)),
        const SizedBox(height: 20),
        Stack(alignment: Alignment.center, children: [
          SizedBox(
            width: 100, 
            height: 100, 
            child: CircularProgressIndicator(
              value: score / 100, 
              strokeWidth: 10, 
              color: Colors.white,
              backgroundColor: Colors.white24,
            )
          ),
          Text("%$score", style: const TextStyle(color: Colors.white, fontSize: 26, fontWeight: FontWeight.bold)),
        ]),
        const SizedBox(height: 20),
        Text(
          score > 50 ? "Detaylı İnceleme Önerilir" : "Her Şey Yolunda", 
          style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w500)
        ),
      ]),
    );
  }

  Widget _buildStatsGrid(Map stats, Map orts) {
    return GridView.count(
      shrinkWrap: true, 
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2, 
      mainAxisSpacing: 15, 
      crossAxisSpacing: 15, 
      childAspectRatio: 1.05, // Ortalamalar için alan açıldı
      children: [
        _statCard("Adım", stats['adim'].toString(), "Ort: ${orts['adim'] ?? '-'}", Icons.bolt, Colors.orange),
        _statCard("Kalp", "${stats['kalp']} bpm", "Ort: ${orts['kalp'] ?? '-'}", Icons.favorite, Colors.red),
        _statCard("Uyku", "${stats['uyku']} sa", "Ort: ${orts['uyku'] ?? '-'}", Icons.nightlight_round, Colors.indigo),
        _statCard("Su", "${stats['su']} L", "-", Icons.water_drop, Colors.blue),
      ],
    );
  }

  Widget _statCard(String label, String val, String avg, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(15),
      decoration: BoxDecoration(
        color: Colors.white, 
        borderRadius: BorderRadius.circular(25),
        boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.03), blurRadius: 10, offset: const Offset(0, 5))]
      ),
      child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
        Icon(icon, color: color, size: 30),
        const SizedBox(height: 8),
        Text(val, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF111827))),
        Text(label, style: const TextStyle(color: Colors.grey, fontSize: 12)),
        if (avg != "-") ...[
           const Divider(height: 15, thickness: 0.5),
           Text(avg, style: TextStyle(fontSize: 10, color: Colors.blueGrey.shade600, fontWeight: FontWeight.w600)),
        ]
      ]),
    );
  }

  Widget _buildAICard(String msg) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFF1E293B), 
        borderRadius: BorderRadius.circular(25),
        border: Border.all(color: Colors.amber.withOpacity(0.3))
      ),
      child: Row(children: [
        const Icon(Icons.auto_awesome, color: Colors.amber, size: 30),
        const SizedBox(width: 15),
        Expanded(
          child: Text(
            msg, 
            style: const TextStyle(color: Color(0xFFE2E8F0), fontStyle: FontStyle.italic, fontSize: 13, height: 1.4)
          )
        ),
      ]),
    );
  }

  Widget _buildSectionTitle(String t) => Padding(
    padding: const EdgeInsets.only(bottom: 10), 
    child: Text(t, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: Color(0xFF374151)))
  );
  
  Widget _buildActionCard(String t, String s, IconData i, Color c, {VoidCallback? onTap}) {
  return Card(
    elevation: 0,
    margin: const EdgeInsets.only(bottom: 12), 
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    child: ListTile(
      onTap: onTap, // BU SATIR EKSİK OLABİLİR: Tıklama olayını buraya bağladık
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 5),
      leading: CircleAvatar(backgroundColor: c.withOpacity(0.1), child: Icon(i, color: c)), 
      title: Text(t, style: const TextStyle(fontWeight: FontWeight.bold)), 
      subtitle: Text(s, style: const TextStyle(fontSize: 12)), 
      trailing: const Icon(Icons.arrow_forward_ios, size: 14, color: Colors.grey)
    ),
  );
}
}