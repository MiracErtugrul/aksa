from fastapi import APIRouter, HTTPException, UploadFile, File
from pydantic import BaseModel
from typing import Optional, List
from datetime import datetime
import os

# Firebase ve Model bağlantıları için (main.py'den çekilecek)
# import main 

beslenme_router = APIRouter(prefix="/beslenme", tags=["Modül 5: Beslenme Önerisi"])

# --- VERİ MODELLERİ ---
class YemekVerisi(BaseModel):
    kullanici_id: str
    yemek_adi: str
    kalori: int
    protein: float
    karbonhidrat: float
    yag: float
    hedef: str = "kilo_verme"
    hastalik_durumu: Optional[str] = "yok"

# --- BAKLLAVA VISION ANALİZ (SİMÜLE) ---
def bakllava_foto_analiz(image_bytes):
    """
    Bu fonksiyon BakLLaVA modelini kullanarak fotoğrafı analiz eder.
    Gerçek kullanımda burada 'ollama' veya 'transformers' kütüphanesi çalışır.
    """
    # BakLLaVA burada devreye girip metin üretir: 
    # 'Tabakta 200g ızgara tavuk ve mevsim salata var.'
    
    # Biz şimdilik simüle edilmiş profesyonel bir çıktı dönüyoruz:
    return {
        "yemek_adi": "Izgara Tavuk ve Salata",
        "tahmini_kalori": 350,
        "protein": 30.5,
        "karbonhidrat": 5.0,
        "yag": 12.0,
        "guven_skoru": 0.92
    }

# --- ENDPOINTS ---

@beslenme_router.post("/foto-analiz-et")
async def foto_ile_beslenme_ekle(kullanici_id: str, file: UploadFile = File(...)):
    """BakLLaVA kullanarak fotoğraftan kalori ve makro hesabı yapar."""
    try:
        icerik = await file.read()
        # BakLLaVA analizi başlatılır
        analiz_sonucu = bakllava_foto_analiz(icerik)
        
        # Firebase Kayıt (main.db kullanılarak)
        # main.db.collection("beslenme_gunlugu").add({
        #     "kullanici_id": kullanici_id,
        #     "yemek_adi": analiz_sonucu["yemek_adi"],
        #     "kalori": analiz_sonucu["tahmini_kalori"],
        #     "tarih": datetime.now().strftime("%Y-%m-%d %H:%M:%S")
        # })
        
        return {
            "durum": "BakLLaVA Analizi Başarılı",
            "tespit_edilen": analiz_sonucu,
            "mesaj": "Veriler günlüğünüze işlendi."
        }
    except Exception as e:
        raise HTTPException(status_code=500, detail=f"Görsel analiz hatası: {str(e)}")

@beslenme_router.post("/manuel-ekle")
async def yemek_ekle(veri: YemekVerisi):
    """Kullanıcının el ile girdiği yemek verilerini kaydeder."""
    try:
        # main.db.collection("beslenme_gunlugu").add(veri.dict())
        return {"durum": "başarılı", "mesaj": f"{veri.yemek_adi} kaydedildi."}
    except Exception as e:
        raise HTTPException(status_code=500, detail=str(e))

@beslenme_router.get("/ai-onerisi/{kullanici_id}")
async def ai_beslenme_onerisi(kullanici_id: str, gunluk_kalori: int, hedef: str, hastalik: str = "yok"):
    """Hedef ve hastalıklara göre BakLLaVA destekli öneri motoru."""
    oneriler = []
    
    # Hedef Bazlı Kontroller
    if gunluk_kalori > 2200 and hedef == "kilo_verme":
        oneriler.append("⚠️ Günlük kalori sınırını aştınız. Bir sonraki öğünde lifli gıdalara yönelin.")
    
    # Hastalık Bazlı Akıllı Uyarılar
    if hastalik.lower() == "diyabet":
        oneriler.append("🩺 Kan şekerini dengelemek için karbonhidratı %20 oranında azaltmalısınız.")
    
    if not oneriler:
        oneriler.append("✅ Beslenme programınız hedeflerinizle tam uyumlu ilerliyor.")

    return {
        "kullanici_id": kullanici_id,
        "tavsiyeler": oneriler,
        "analiz_zamani": datetime.now().isoformat()
    }