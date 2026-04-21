import pandas as pd
from sklearn.ensemble import RandomForestClassifier
from sklearn.model_selection import train_test_split
import joblib
import os

# 1. Veri setini oku
csv_path = "Sleep_health_and_lifestyle_dataset.csv"
if not os.path.exists(csv_path):
    print(f"Hata: {csv_path} bulunamadı!")
else:
    df = pd.read_csv(csv_path)

    # 2. İhtiyacımız olan sütunları seç ve isimlerini Türkçeleştir
    # Kaggle: 'Daily Steps', 'Heart Rate', 'Sleep Duration'
    features = df[['Daily Steps', 'Heart Rate', 'Sleep Duration']].copy()
    features.columns = ['adim_sayisi', 'kalp_atisi', 'uyku_suresi']

    # 3. Risk durumunu belirle (Stress Level >= 6 ise riskli (1), değilse (0))
    # Bu veri setinde stres seviyesi sağlık için iyi bir göstergedir.
    target = df['Stress Level'].apply(lambda x: 1 if x >= 6 else 0)

    # 4. Veriyi eğitim ve test olarak ayır
    X_train, X_test, y_train, y_test = train_test_split(features, target, test_size=0.2, random_state=42)

    # 5. Modeli eğit
    model = RandomForestClassifier(n_estimators=100, random_state=42)
    model.fit(X_train, y_train)

    # 6. Başarıyı kontrol et
    skor = model.score(X_test, y_test)
    print(f"Model başarı oranı: %{skor * 100:.2f}")

    # 7. Kaydet
    joblib.dump(model, 'saglik_modeli.pkl')
    print("Yeni model 'saglik_modeli.pkl' adıyla başarıyla kaydedildi!")