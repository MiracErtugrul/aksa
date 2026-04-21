from fastapi import FastAPI, HTTPException
import firebase_admin
from firebase_admin import credentials, firestore
from pydantic import BaseModel, Field
from typing import Optional, List
from datetime import datetime, timedelta
import re
import os
import joblib
import numpy as np
import hashlib
from sentence_transformers import SentenceTransformer, util
from fastapi.middleware.cors import CORSMiddleware
from routers.beslenme import beslenme_router

# --- 0. KURULUM VE MODELLER ---
base_dir = os.path.dirname(os.path.abspath(__file__))

try:
    ml_model = joblib.load(os.path.join(base_dir, "..", "aksa_ai", "saglik_modeli.pkl"))
    nlp_model = SentenceTransformer('paraphrase-multilingual-MiniLM-L12-v2')
    
    kategori_sozlugu = {
        "Nörolojik / Baş Ağrısı": "Başım çok ağrıyor, şakaklarım zonkluyor.",
        "Sindirim Sistemi": "Midem bulanıyor, karın ağrısı ve şişkinlik var.",
        "Genel Halsizlik": "Kendimi çok yorgun ve bitkin hissediyorum.",
        "Solunum Yolu": "Öksürüyorum, nefes almakta zorlanıyorum."
    }
    kategori_isimleri = list(kategori_sozlugu.keys())
    kategori_vektorleri = nlp_model.encode(list(kategori_sozlugu.values()), convert_to_tensor=True)
    print("✅ Yapay Zeka Modelleri Aktif")
except Exception as e:
    print(f"⚠️ Model Yükleme Hatası: {e}")
    ml_model, nlp_model = None, None

app = FastAPI()
app.add_middleware(CORSMiddleware, allow_origins=["*"], allow_methods=["*"], allow_headers=["*"])

if not firebase_admin._apps:
    cred = credentials.Certificate("serviceAccountKey.json")
    firebase_admin.initialize_app(cred)
db = firestore.client()

# --- 1. MODELLER ---
class SaglikVerisi(BaseModel):
    kullanici_id: str
    adim_sayisi: int = Field(..., ge=0, le=100000)
    kalp_atisi: int = Field(..., ge=30, le=220)
    uyku_suresi: float = Field(..., ge=0, le=24)
    su_miktari: float = Field(default=2.0, ge=0)
    tarih: Optional[str] = datetime.now().strftime("%Y-%m-%d %H:%M:%S")

class SemptomVerisi(BaseModel):
    kullanici_id: str
    semptom_metni: str
    tarih: Optional[str] = datetime.now().strftime("%Y-%m-%d %H:%M:%S")

# --- 2. YARDIMCI FONKSİYONLAR ---
def veri_mantikli_mi(veri: SaglikVerisi):
    if veri.adim_sayisi > 20000 and veri.kalp_atisi < 50:
        return "Yüksek hareketlilikte bu kadar düşük nabız imkansızdır."
    if veri.adim_sayisi == 0 and veri.kalp_atisi > 160:
        return "Hareketsizken 160+ nabız anomali veya hatalı giriştir."
    return None

def kullanici_anonimlestir(kullanici_id: str):
    return hashlib.sha256(kullanici_id.encode()).hexdigest()[:12]

def akilli_semptom_kategorize(metinler: List[str]):
    if not nlp_model or not metinler: return []
    tespitler = []
    for m in metinler:
        v = nlp_model.encode(m.lower(), convert_to_tensor=True)
        scores = util.cos_sim(v, kategori_vektorleri)[0]
        for idx, s in enumerate(scores):
            if s > 0.45: tespitler.append(kategori_isimleri[idx])
    return list(set(tespitler))

def oneri_uret(score, kategoriler, anomali, bugun, ortalamalar):
    """
    Modül 3 - Madde 5: Risk skorunun nedenini açıklayan görselleştirme metni üretir.
    """
    mesajlar = []
    
    if anomali:
        return "🚨 ACİL DURUM: Kritik nabız veya hareket anomalisi tespit edildi. Lütfen hemen dinlenin ve bir sağlık kuruluşuna danışın!"

    # Nabız Analizi (Örnek: Normalin %20 üzerindeyse)
    if bugun['kalp_atisi'] > (ortalamalar['kalp'] * 1.2):
        mesajlar.append(f"Kalp atışınız ({bugun['kalp_atisi']} bpm) son 7 günlük ortalamanızın %20 üzerinde.")
    
    # Uyku Analizi
    if bugun['uyku_suresi'] < 5:
        mesajlar.append("Yetersiz uyku süresi bağışıklık sisteminizi zayıflatabilir.")

    # Semptom Bazlı Öneriler
    if "Nörolojik / Baş Ağrısı" in kategoriler:
        mesajlar.append("Tespit edilen baş ağrısı semptomunuz için sıvı tüketiminizi artırmanızı öneririz.")

    # Genel Durum
    if score > 60:
        ana_mesaj = f"Risk skorunuz %{score} ile yüksek seviyede. " + " ".join(mesajlar)
    elif score > 30:
        ana_mesaj = "Orta düzeyde bir risk tespit edildi. " + " ".join(mesajlar)
    else:
        ana_mesaj = "Verileriniz normal seyrediyor. Sağlıklı yaşam tarzına devam edin!"

    return ana_mesaj

# --- 3. API ROTARLARI ---

@app.post("/saglik-verisi-ekle")
async def saglik_verisi_ekle(veri: SaglikVerisi):
    hata = veri_mantikli_mi(veri)
    if hata: raise HTTPException(status_code=400, detail=hata)
    
    veri_dict = veri.dict()
    veri_dict["anonim_id"] = kullanici_anonimlestir(veri.kullanici_id)
    db.collection("saglik_verileri").add(veri_dict)
    return {"mesaj": "Kaydedildi"}

app.include_router(beslenme_router, prefix="/beslenme", tags=["Beslenme"]) # Modül 5 Entegrasyonu

@app.get("/ai/risk-tahmini/{kullanici_id}")
async def ai_risk_tahmini(kullanici_id: str):
    try:
        docs = db.collection("saglik_verileri").where("kullanici_id", "==", kullanici_id).stream()
        v_list = [d.to_dict() for d in docs]
        
        if not v_list:
            return {"mesaj": "Veri bulunamadı"}

        v_list.sort(key=lambda x: x.get('tarih', ''))
        
        # --- MODÜL 2: PENCERELEME (SLIDING WINDOW) ---
        yedi_gun_once = (datetime.now() - timedelta(days=7)).strftime("%Y-%m-%d")
        aktif_liste = [v for v in v_list if v.get('tarih', '') >= yedi_gun_once]
        
        # Eğer son 7 günde hiç veri yoksa, sistem çökmesin diye tüm geçmişi kullan
        analiz_listesi = aktif_liste if aktif_liste else v_list
        bugun = v_list[-1] # En güncel veri
        
        # Ortalamaları Hesapla
        avg_adim = sum(v['adim_sayisi'] for v in analiz_listesi) / len(analiz_listesi)
        avg_kalp = sum(v['kalp_atisi'] for v in analiz_listesi) / len(analiz_listesi)
        avg_uyku = sum(v['uyku_suresi'] for v in analiz_listesi) / len(analiz_listesi)
        ortalamalar = {"kalp": avg_kalp, "uyku": avg_uyku, "adim": avg_adim}

        # --- MODÜL 3 & 7: ANALİZ ---
        score = 25 
        if ml_model:
            try:
                girdi = np.array([[bugun['adim_sayisi'], bugun['kalp_atisi'], bugun['uyku_suresi']]])
                score = int(ml_model.predict_proba(girdi)[0][1] * 100)
            except: score = 30

        anomali = bugun['kalp_atisi'] > 160 or (bugun['kalp_atisi'] > 130 and bugun['adim_sayisi'] < 50)

        # NLP Analizi
        s_docs = db.collection("semptomlar").where("kullanici_id", "==", kullanici_id).stream()
        semptom_list = [s.to_dict().get("semptom_metni", "") for s in s_docs]
        semptom_kategorileri = akilli_semptom_kategorize(semptom_list)

        # --- SONUÇ PAKETİ ---
        return {
            "risk_skoru": f"%{score}",
            "is_anomali": anomali,
            "islenmis_veriler": {
                "adim": int(bugun['adim_sayisi']), 
                "kalp": int(bugun['kalp_atisi']), 
                "uyku": round(bugun['uyku_suresi'], 1), 
                "su": bugun.get('su_miktari', 2.0)
            },
            "haftalik_ortalamalar": { # Modül 2'nin arayüze yansıyan kısmı
                "adim": int(avg_adim),
                "kalp": int(avg_kalp),
                "uyku": round(avg_uyku, 1)
            },
            "yapay_zeka_onerisi": oneri_uret(score, semptom_kategorileri, anomali, bugun, ortalamalar)
        }
    except Exception as e:
        print(f"HATA: {e}")
        raise HTTPException(status_code=500, detail=str(e))

@app.get("/kullanicilar")
async def kullanicilari_getir():
    docs = db.collection("saglik_verileri").stream()
    return list({doc.to_dict().get("kullanici_id") for doc in docs})

@app.post("/semptom-ekle")
async def semptom_ekle(veri: SemptomVerisi):
    db.collection("semptomlar").add(veri.dict())
    return {"mesaj": "Semptom Alındı"}