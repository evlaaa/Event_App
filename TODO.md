# 📋 EventApp Geliştirme TODO Listesi

## 🎯 Proje Hedefi
Etkinlik yönetim sistemine kullanıcı profilleri, özel etkinlikler (davet kodu ile), arama özellikleri ve gelişmiş profil/ayarlar sayfaları eklemek.

---

## 📊 Veritabanı Yapısı

### 1. **users** Collection (YENİ)
```
users/{userId}
├── uid: string
├── email: string
├── displayName: string
├── firstName: string
├── lastName: string
├── username: string (benzersiz)
├── phoneNumber: string (opsiyonel)
├── profilePhotoUrl: string
├── createdAt: timestamp
└── settings: map
    ├── pushNotifications: boolean
    ├── emailNotifications: boolean
    └── theme: string
```

### 2. **events** Collection (GÜNCELLENECEk)
```
events/{eventId}
├── [Mevcut alanlar...]
├── visibility: string → "public" | "private"
├── inviteCode: string (6 haneli, örn: "ABC123")
└── status: string → "active" | "completed" | "cancelled"
```

### 3. **inviteCodes** Collection (YENİ)
```
inviteCodes/{inviteCode}
├── eventId: string
├── createdAt: timestamp
└── createdByUid: string
```

---

## ✅ Görevler (16 Adım)

### 🔧 Backend & Models

- [ ] **1. Users collection ve User model oluştur**
  - `lib/models/user_model.dart` dosyası oluştur
  - fromFirestore, toFirestore metodları ekle
  - Username benzersizlik kontrolü için yardımcı fonksiyon

- [ ] **2. Kayıt ekranını güncelle - firstName, lastName, username ekle**
  - `register_screen.dart` → 4 yeni TextField ekle (firstName, lastName, username, phoneNumber)
  - Username benzersizlik kontrolü yap (Firestore query)
  - Kayıt sonrası users collection'a kullanıcı bilgilerini yaz
  - Firebase Auth displayName güncelle

- [ ] **3. Event model güncelle - visibility, inviteCode, status alanları**
  - `lib/models/event_model.dart` dosyası oluştur
  - visibility, inviteCode, status alanları ekle
  - Davet kodu oluşturucu fonksiyon (6 haneli random: A-Z, 0-9)

---

### 🎨 Admin Panel (Etkinlik Oluşturma)

- [ ] **4. Admin panel - etkinlik türü seçimi ve davet kodu oluşturma**
  - Etkinlik oluşturma dialog'una visibility seçimi ekle (Public/Private radio buttons)
  - Private seçilirse otomatik 6 haneli kod oluştur
  - Kod oluşturulunca "Kod kopyalandı!" snackbar göster
  - inviteCodes collection'a kod kaydet

- [ ] **9. Admin panel - oluşturulan etkinlikleri düzenleme özelliği**
  - Her etkinlik kartına "Düzenle" ikonu ekle
  - Edit dialog oluştur (mevcut bilgiler dolu gelsin)
  - Firestore'da event güncelle

- [ ] **10. Admin panel - etkinlik iptal etme (status: cancelled)**
  - Her etkinlik kartına "İptal Et" butonu ekle
  - Onay dialog göster
  - status → "cancelled" olarak güncelle
  - İptal edilen etkinlikler listede "İptal Edildi" badge'i ile gözüksün

---

### 🔍 Etkinlikler Sayfası (Event List)

- [ ] **5. Event list - sadece public ve active etkinlikleri göster**
  - Firestore query güncelle: `.where('visibility', isEqualTo: 'public').where('status', isEqualTo: 'active')`
  - Firestore index oluşturulması gerekecek (hata mesajı geldiğinde linke tıkla)

- [ ] **6. Event list - arama çubuğu (lokasyon, başlık) ve özel ID ile katıl butonu**
  - Sayfanın üst kısmına TextField ekle (arama ikonu ile)
  - Arama çubuğunun yanına '+' FloatingActionButton ekle
  - Arama TextEditingController ile canlı filtreleme (title veya location içinde arama)

- [ ] **7. Özel etkinlik arama dialog - davet kodu girip etkinliğe ulaş**
  - '+' butonuna basınca dialog aç
  - 6 haneli kod girişi için TextField (uppercase otomatik)
  - inviteCodes collection'da ara → eventId bul → event detayına git
  - Kod bulunamazsa "Geçersiz davet kodu" hatası

---

### 📄 Etkinlik Detay

- [ ] **8. Event detail - davet kodunu göster ve kopyala (oluşturan için)**
  - Etkinliği oluşturan kullanıcı ise "Davet Kodu" bölümü göster
  - Kod + Copy ikonu (Clipboard'a kopyala)
  - Kopyalanınca "Kod kopyalandı!" snackbar

---

### 👤 Profil Sayfası

- [ ] **11. Profil sayfası - kullanıcı bilgileri göster ve düzenle**
  - Profil fotoğrafı (CircleAvatar)
  - İsim, soyisim, kullanıcı adı, telefon göster
  - "Profili Düzenle" butonu → Edit dialog
  - Firestore users collection güncelle

- [ ] **12. Profil sayfası - katıldığım etkinlikler listesi**
  - Alt kısma "Katıldığım Etkinlikler" başlığı
  - participants subcollection'da userId'si olan etkinlikleri bul
  - Sadece status: "active" olanları göster
  - Mini kart şeklinde listele (horizontal scroll)

- [ ] **13. Profil sayfası - biten etkinlikler (completed) listesi**
  - "Geçmiş Etkinlikler" başlığı
  - Katıldığı etkinliklerden status: "completed" olanları göster
  - Gri tonlarda göster (tarihi geçti göstergesi)

---

### ⚙️ Ayarlar Sayfası

- [ ] **14. Ayarlar sayfası oluştur - şifre değiştir, profil fotoğrafı, bildirimler**
  - `lib/screens/settings_screen.dart` oluştur
  - Profil fotoğrafı yükleme (image_picker paketi)
  - Şifre değiştirme (Firebase reauthenticate + updatePassword)
  - Push/Email bildirimleri toggle switch
  - Tema seçimi (Light/Dark)
  - Firestore users/settings güncelle

---

### 🤖 Otomasyonlar

- [ ] **15. Otomatik etkinlik durumu güncelleme - tarihi geçenleri completed yap**
  - Event list ve profil sayfalarında etkinlikleri gösterirken kontrol et
  - Eğer `event.date < DateTime.now()` ve `status == "active"` ise
  - Firestore'da status'ü "completed" olarak güncelle
  - (Bonus: Cloud Function ile scheduled görev)

- [ ] **16. Firestore seed script güncelle - yeni alanlarla veri ekle**
  - `scripts/seed_firestore.js` → visibility, inviteCode, status ekle
  - Örnek private etkinlikler ekle (davet kodu ile)
  - inviteCodes collection'a örnek kodlar ekle
  - users collection'a örnek kullanıcılar ekle

---

## 📦 Yeni Paketler

```yaml
dependencies:
  image_picker: ^1.0.4  # Profil fotoğrafı yükleme
  clipboard: ^0.1.3      # Davet kodu kopyalama (veya Clipboard sınıfı kullan)
```

---

## 🔥 Firestore Index Gereksinimleri

Uygulama çalıştırılınca şu queryler için index hataları gelecek, konsoldaki linklere tıklayıp oluştur:

1. `events` → `visibility == "public"` + `status == "active"` + `orderBy date`
2. `events` → `createdByUid` + `orderBy createdAt desc`

---

## 🎯 Öncelik Sırası

**High Priority (Önce yapılacaklar):**
- ✅ 1, 2, 3 → Backend & Models
- ✅ 4, 5, 6, 7 → Arama ve davet kodu sistemi
- ✅ 11, 12 → Profil temel özellikleri

**Medium Priority:**
- ✅ 8, 9, 10 → Admin panel geliştirmeleri
- ✅ 14 → Ayarlar sayfası

**Low Priority:**
- ✅ 13, 15, 16 → Otomasyonlar ve seed data

---

## 📝 Notlar

- **Username benzersizliği:** Kayıt sırasında Firestore'da `.where('username', isEqualTo: username)` query ile kontrol et
- **Davet kodu formatı:** 6 karakter, A-Z ve 0-9 (örn: "A3F9K2")
- **Status değişimleri:** active → completed (otomatik), active → cancelled (manuel)
- **Profil fotoğrafı:** Firebase Storage'a yüklenecek, URL Firestore'da saklanacak

---

## ✨ Bonus Özellikler (İsteğe Bağlı)

- [ ] QR kod ile etkinlik paylaşma (davet kodu QR olarak)
- [ ] Etkinlik bildirimleri (1 gün önce hatırlatma)
- [ ] Etkinlik yorumları/değerlendirme sistemi
- [ ] Katılımcı listesini görüntüleme (şu an TODO var)
- [ ] Sosyal medya entegrasyonu (etkinlik paylaşma)

---

**Son Güncelleme:** 14 Ocak 2026
