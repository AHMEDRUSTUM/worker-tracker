# 📍 Worker Tracker: Mobil Personel Takip Sistemi

![Project Banner](https://via.placeholder.com/1000x300?text=Worker+Tracker+Project+Banner) 
*(Not: Buraya projenin varsa bir kapak görselini veya mimari şemasını ekleyebilirsin)*

**Worker Tracker**, saha çalışanlarının konumlarını, mesai durumlarını ve görevlerini gerçek zamanlı olarak takip etmeyi sağlayan bulut tabanlı bir mobil yönetim sistemidir. Bu proje, **Clean Architecture** prensiplerine sadık kalınarak **Flutter** ve **Firebase** ile geliştirilmiştir.

---

## 🚀 Projenin Amacı
Şirketlerin saha operasyonlarındaki "Personel nerede?", "Mesaiye başladı mı?", "Hakedişi ne kadar?" gibi sorularına dijital ve şeffaf bir çözüm sunmak; verimsizliği ortadan kaldırarak operasyonel süreçleri optimize etmektir.

---

## 🌟 Temel Özellikler

### 📱 Çalışan Uygulaması (Mobile)
- **Güvenli Giriş:** Admin onaylı üyelik sistemi.
- **Canlı Konum Takibi:** Arka planda kesintisiz GPS takibi (Battery Optimized).
- **Geofencing (Coğrafi Sınır):** Sadece belirlenen şantiye/ofis sınırları içinde "Vardiya Başlat" özelliği.
- **State Machine Entegrasyonu:** Vardiya durumları (Idle, Running, Paused) arasında hatasız geçiş.
- **Görev Yönetimi:** Atanan görevleri görüntüleme ve durum güncelleme.

### 💻 Yönetici Paneli (Web/Admin)
- **Dashboard:** Tüm personelin harita üzerinde canlı izlenmesi.
- **Personel Yönetimi:** Kullanıcı onaylama ve yetkilendirme.
- **Lokasyon Tanımlama:** Harita üzerinde yeni çalışma sahaları (Geofence) ve yarıçap belirleme.
- **Raporlama:** Otomatik maaş/hakediş hesaplama ve geçmiş vardiya raporları.

---

## 🛠️ Kullanılan Teknolojiler ve Mimari

Bu proje, sürdürülebilirlik ve test edilebilirlik için **Clean Architecture** yapısında geliştirilmiştir.

| Alan | Teknoloji / Kütüphane |
|---|---|
| **Dil** | Dart (3.x) |
| **Framework** | Flutter (3.x) |
| **State Management** | Riverpod |
| **Backend (BaaS)** | Firebase (Auth, Firestore, Cloud Functions) |
| **Mimari** | Clean Architecture (Domain, Data, Presentation Layers) |
| **Harita** | Google Maps API & Geolocation |
| **Arka Plan Servisi** | flutter_background_service |
| **Tasarım** | Custom UI & Material Design 3 |

---

## 📂 Veritabanı Yapısı (NoSQL)

Proje verileri **Cloud Firestore** üzerinde aşağıdaki koleksiyon yapısıyla tutulmaktadır:

* `users`: Kullanıcı temel bilgileri ve rolleri.
* `sites`: Tanımlı iş sahaları ve koordinatları.
* `sessions`: Başlatılan vardiyalar ve süre bilgileri.
* `presence`: Canlı konum verileri (Real-time).
* `tasks`: Personele atanan görevler.

---

## 📸 Ekran Görüntüleri

| Giriş Ekranı | Çalışan Ana Sayfa | Yönetici Paneli |
|---|---|---|
| ![Login](path/to/image1.png) | ![Worker Home](path/to/image2.png) | ![Admin Panel](path/to/image3.png) |

*(Not: `screenshots` adında bir klasör açıp görsellerini oraya koyabilir ve buraya linkleyebilirsin)*

---

## 🏁 Kurulum ve Çalıştırma

Projeyi yerel makinenizde çalıştırmak için:

1. **Repoyu klonlayın:**
   ```bash
   git clone [https://github.com/AHMEDRUSTUM/worker-tracker.git](https://github.com/AHMEDRUSTUM/worker-tracker.git)