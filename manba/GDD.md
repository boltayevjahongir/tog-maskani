# Tog' Maskani — o'yin dizayni hujjati

Manba: loyiha muallifining dastlabki dizayn hujjati (2026-12-22, o'zgartirilmagan).

Ushbu o‘yinning **to‘liq o‘yin dizayni hujjati (Game Design Document — GDD)** darajasidagi barcha mayda detallari ketma-ketlikda, tizimli ravishda jamlandi.

---

### 1. O‘yinning Umumiy Konsepti (High Concept)

* **Ishchi nomi:** *Mountain Retreat: Restoration* / *Highland Sanctuary* (Tog‘ Maskani).
* **Janr:** Cozy Simulation, Environmental Restoration, First-Person / Third-Person Co-op (1–4 o‘yinchi).
* **Maqsadli auditoriya va davomiylik:** 1 kishi uchun **10–14 soat** (kuniga 1.5–2 soatdan 1 hafta), 3–4 kishilik Co-op jamoa uchun **6–8 soat** (3–4 kechada yakunlanadi).
* **Asosiy falsafa:** Vaqt bosimi yo‘q, yutqazish yo‘q, jang yo‘q. O‘yinchiga realistik tabiat qo‘ynida jismoniy mehnatning vizual va ovozli natijasidan (before/after effekti) estetik zavq berish.

---

### 2. Dunyo Tuzilishi va Xarita (World & Level Design)

Xarita baland tog‘ yonbag‘rida joylashgan yagona, lekin **5 ta mantiqiy sektorga (zonalarga)** bo‘lingan yirik hududdan iborat:

1. **1-Zona: Tog‘ So‘qmog‘i va Kirish Darvozasi (The Trail & Gate)**
* *Boshlang‘ich holat:* Qulagan qarag‘ay daraxti yo‘lni to‘sgan, temir darvoza zanglagan va pechak bilan o‘ralgan, tosh yo‘lak xazon va loy ostida ko‘rinmaydi.
* *Asosiy ishlar:* Daraxtni arralab bo‘laklash, darvoza zangini tozalash va moylash, yo‘lakni barg puflagich va belkurak bilan ochish.


2. **2-Zona: Markaziy Hovli va Qadimiy Favvora (Courtyard & Fountain)**
* *Boshlang‘ich holat:* Keng tosh maydonni tikanli butalar va baland yovvoyi o‘tlar bosgan, o‘rtadagi tosh favvora qurib qolgan va ichi barg-tuproqqa to‘la.
* *Asosiy ishlar:* Chakalakzorni o‘rish, tosh plitalar orasidagi o‘tlarni yulish, moxni bosimli suv bilan yuvish, tog‘ bulog‘idan keladigan quvurni tozalab favvorani ishga tushirish.


3. **3-Zona: Tog‘ Saroyi / Dalahovli va Terrasa (The Manor & Terrace)**
* *Boshlang‘ich holat:* Ikki qavatli yog‘och-tosh bino. Ayvon (terrasa) panjaralari singan, tom tarnovlari (gutters) xazon bilan tiqilgan, derazalar chang va o‘rgimchak to‘ri bilan qoplangan.
* *Asosiy ishlar:* Tarnovlarni tozalash, singan taxtalarni almashtirish va silliqlash (sanding), yog‘ochni himoya laki bilan bo‘yash, derazalarni yuvish, ayvon chiroqlarini ulash.


4. **4-Zona: Yuqori Bog‘ va Issiqxona (Upper Garden & Greenhouse)**
* *Boshlang‘ich holat:* O‘sib ketgan manzarali butalar (shaklsiz yashil massaga aylangan), singan oynali eski issiqxona, qurigan gulzorlar.
* *Asosiy ishlar:* Butalarga maxsus qaychi bilan geometrik yoki hayvon shaklini berish (topiary), issiqxona oynalarini tiklash, tuproqni yumshatib tog‘ gullari va manzarali o‘simliklar ekish.


5. **5-Zona: Kuzatuv Maydoni va Qishki Tayyorgarlik (The Overlook & Winter Prep)**
* *Boshlang‘ich holat:* Vodiy va bulutlarga qarab turuvchi yog‘och shiypon (gazebo), o‘tin ombori va ochiq o‘choq (firepit).
* *Asosiy ishlar:* Shiyponni tiklash, qish uchun o‘tin yorib taxlash, barcha hududlardagi chiroqlarni yoqish va birinchi qor yog‘ishini kutib olish.



---

### 3. Batafsil O‘yin Mexanikalari (Core Mechanics)

Har bir ish turi alohida taktil (his qilinadigan) mexanikaga ega:

* **O‘t va Chakalakzor Kesish:**
* *O‘roq (Machete):* Qalin pechaklar va tikanli butalarni qarsillatib kesish.
* *Trimmer:* Baland o‘tlarni qisqartirish (kesilgan o‘tlar fizik zarrachalar sifatida yerga sochiladi).
* *Zanjirli arra (Chainsaw):* Qulagan daraxtlarni 1 metrlik bo‘laklarga arralash (arralash jarayonida qipiq uchadi va daraxt tushish fizikasi ishlaydi).


* **Tozalash va Yuvish:**
* *Barg puflagich (Leaf Blower):* Xazonlarni havo oqimi bilan bir joyga to‘plash (barglar shamol yo‘nalishiga qarab realistik uchadi).
* *Bosimli suv purkagich (Pressure Washer):* Tosh devorlar, haykallar va zinapoyalardagi qalin yashil mox va loyni qatlam-qatlam yuvib tushirish.
* *Qirg‘ich (Crevice Weeder):* Tosh plitalar orasidagi yoriqlardan ildizi bilan begona o‘tlarni sug‘urib olish.


* **Ta’mirlash va Qurilish:**
* *Zımpara (Sander) va Lak cho‘tkasi:* Eski qoraygan yog‘och panjaralarni silliqlab, yangi yog‘och rangini ochish va ustidan lak surtish.
* *Duradgorlik:* Singan taxtalarni bolg‘a va mix yordamida yangisiga almashtirish.


* **Utilizatsiya va Qayta Ishlash:**
* Kesilgan shoxlarni **Shox maydalagichga (Wood Chipper)** solish — mashina ularni maydalab, gulzorlar tagiga sepiladigan tabiiy o‘g‘itga (mulch) aylantiradi.
* Ortiqcha chiqindi va qurigan barglarni maxsus olov chuqurida yoqish (tutun osmonga ko‘tariladi).



---

### 4. Asboblar va Rivojlanish Tizimi (Equipment & Upgrades)

O‘yinchi hududni tozalagani sari "Eko-ball" yoki byudjet yig‘adi va ombordagi asboblarni yangilaydi:

| Kategoriya | Boshlang‘ich (1-daraja) | O‘rta (2-daraja) | Yuqori (3-daraja) |
| --- | --- | --- | --- |
| **Kesish** | Qo‘l o‘rog‘i va oddiy qaychi | Akkumulyatorli trimmer | Keng qamrovli maysa o‘rgich va zanjirli arra |
| **Barg/Axlat** | Yog‘och supurgi va xaskash | Qo‘l barg puflagichi | Kuchli ryukzakli turbo-puflagich |
| **Yuvish** | Chelak va qattiq cho‘tka | Oddiy shlang va kichik purkagich | Yuqori bosimli sanoat Karcher (keng nasadkali) |
| **Tashish** | Qo‘lda ko‘tarish (1 dona) | Bir g‘ildirakli zambilg‘altak | Kichik bog‘ kvadrotsikli (pritsepli) |

---

### 5. Jonli Tabiat, Ob-havo va Ekologiya Tizimi

O‘yinning eng asosiy "sehri" — hudud tozalangani sari tabiatning o‘yinchiga javob qaytarishidir:

* **24 Soatlik Vaqt Sikli:**
* *06:00 (Tong):* Pastki vodiydan tuman ko‘tariladi, quyosh nurlari daraxtlar orasidan tushadi (God Rays), qushlar uyg‘onadi.
* *13:00 (Kunduz):* Yorqin quyosh, moviy osmon va tog‘ cho‘qqilari bo‘ylab suzib yuruvchi bulutlar.
* *18:30 (Oltin soat):* Qizg‘ish-oltin quyosh botishi, uzoq tog‘lar soyaga cho‘madi.
* *21:00 (Tun):* Yulduzli osmon, o‘yinchi o‘rnatgan bog‘ fonuslari va saroy derazalaridan tushadigan issiq nur, chigirtkalar ovozi.


* **Dinamik Ob-havo:**
* *Bulutli va Tumanli:* Bulutlar bevosita tog‘ yonbag‘ridagi hudud ichidan suzib o‘tadi (ko‘rish masofasi biroz qisqaradi, atmosfera chuqurlashadi).
* *Yomg‘ir:* Yomg‘ir tomchilari barglarga uriladi, tosh yo‘laklar namlanib yaltiraydi, tarnovlardan suv oqadi. Yomg‘ir paytida tuproq yumshagani uchun o‘t yulish 2 barobar tezlashadi.
* *Qor (Final fazasi):* Barcha hududlar 90%+ tozalangach, ob-havo sovib, yengil va sokin qor yog‘adi. Tozalangan daraxt shoxlari, tosh devorlar va issiq yonib turgan chiroqlar ustiga qor qo‘nadi.


* **Fauna (Jonivorlarning Qaytishi):**
* *0–25% tozalik:* Hudud bo‘sh, faqat shamol va qarg‘alar ovozi.
* *25–50% tozalik:* Kapalaklar, asalarilar (gullar ekilgach) va mayda sayroqi qushlar paydo bo‘ladi.
* *50–75% tozalik:* Daraxtlarda olmaxonlar yuguradi, favvora ishga tushgach qushlar suv ichishga keladi.
* *75–100% tozalik:* O‘rmon chetidan kiyiklar va tulkilar chiqib, o‘yinchidan qo‘rqmasdan bog‘ chetida yuradi. O‘yinchi qushlar uchun **uycha (birdhouse)** yasab ilsa, qushlar unga uya quradi.



---

### 6. Co-op (1–4 O‘yinchi) Mexanikalari va Rollar

3–4 kishi birga o‘ynaganda hamma bir-biriga xalaqit bermasligi va o‘yin qiziq bo‘lishi uchun:

* **Sinergiya (Birgalikdagi harakatlar):**
* *Og‘ir yuklar:* Katta xarsangtosh yoki qulagan daraxtni 1 kishi sekin sudraydi, 2 kishi birga ko‘tarsa yugurib olib boradi.
* *Zanjirli ish:* 1-o‘yinchi trimmer bilan o‘t o‘radi, 2-o‘yinchi orqasidan barg puflagich bilan uyadi, 3-o‘yinchi zambilg‘altakda maydalagichga tashiydi.


* **Kichik ijtimoiy detallar:**
* Ayvonda samovar yoki choynakda choy damlash — o‘yinchilar birga o‘tirib choy ichsa, vaqtinchalik "Tezkor harakat" (Stamina/Speed buff) oladi.
* Bir-biriga suv purkagich sepish yoki barg uyumi ichiga sakrash kabi yengil hazil elementlari.
* **Photo Mode (Foto rejim):** O‘yinchilar istalgan paytda "Oldin va Keyin" (Before / After) taqqoslash suratlarini olishi va saroy devoridagi ramkalarga osib qo‘yishi mumkin.



---

### 7. Ovoz Dizayni (ASMR & Audio Architecture)

Bu janrning 50% muvaffaqiyati ovozga bog‘liq:

* **Foley (Harakat ovozlari):** Oyoq ostida quruq barglarning g‘ichirlashi, ho‘l tosh ustidagi qadam, zanglagan temir eshikning g‘ijirlashi va moylangandan keyin silliq yopilishi.
* **Asboblar ASMR:** Qaychining metall ovozi, bosimli suvning toshga urilishi, zımparaning yog‘ochni silliqlashi, shox maydalagichning yog‘ochni yutishi.
* **Musiqa:** Doimiy musiqa bo‘lmaydi — faqat tabiat ovozlari (shamol, qushlar, suv). Faqatgina muhim bosqich yakunlanganda yoki quyosh botayotganda 30–40 soniyalik sokin akustik gitara yoki pianino kuyi chalinadi.

---

### 8. Vizual Uslub va Texnik Arxitektura (UE5 Stack)

* **Kamera:** Asosiy rejim **First-Person** (asboblarning har bir detalini va chang-mox tozalash aniqligini ko‘rish uchun), lekin istalgan tugma bilan **Third-Person** rejimiga o‘tish imkoniyati (Co-op da do‘stlarni ko‘rish va manzarani tomosha qilish uchun).
* **Grafik uslub:** *Photorealistic Nature + Warm Lighting* (Realistik teksturalar, lekin ko‘zni charchatmaydigan yumshoq va iliq ranglar palitrasi).
* **Texnik vositalar (Unreal Engine 5):**
* **Lumen:** Daraxt shoxlari orasidan o‘tadigan dinamik quyosh nurlari va bino ichidagi tabiiy yorug‘lik.
* **Nanite:** Tog‘ qoyalari, minglab toshlar va daraxt po‘stloqlarining yuqori detallashuvi.
* **Ultra Dynamic Sky:** Bulutlar, tuman, yomg‘ir, yuzalarning namlanishi va qor qoplamini real vaqtda boshqarish.
* **Runtime Virtual Texture (RVT) / Vertex Painting:** Mox, loy va changni real vaqtda bosimli suv bilan yuvib tashlash mexanikasi uchun.
* **Steam Multiplayer (Online Co-op):** P2P (Peer-to-Peer) ulanish — o‘yinchilardan biri xost (Host) bo‘ladi va qolgan 3 do‘sti Steam orqali to‘g‘ridan-to‘g‘ri ulanadi (alohida server xarajati talab qilmaydi).
