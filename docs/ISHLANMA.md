# Tog' Maskani — ishlanma daftari

Bu fayl ishlab chiquvchilar uchun: nima qurilgan, nima tekshirilgan, nima qolgan. Umumiy tanishuv: [README](../README.md).

Tog' yonbag'ridagi tashlandiq maskanni tiklash o'yini. Dizayn hujjati: `manba/GDD.md`.
Maqsad qilingan ko'rinish (8 ta konsept rasm): `manba/konsept/`.

**Hozirgi holat (2026-12-22): v1 — sayr + 1–2-hudud vazifalari + xarita.**
Asosiy talab: "shunchaki sayr qilish ham odamga dam berishi kerak, missiyani bajarish — ikki karra". Vaqt bosimi, yutqazish yo'q.

## Ishga tushirish

    godot --path .

macOS'da oson yo'li: `bash tools/ilova.sh` ish stoliga **Tog' Maskani** belgisini qo'yadi (u shu papkadagi o'yinni
Godot orqali ochadi, alohida nusxa emas).

Yangi o'yin (saqlovni e'tiborsiz qoldirib): oxiriga `-- --yangi` qo'shiladi. Saqlov: har 30 soniyada, hudud tiklanganda va Esc bilan chiqishda
(`~/Library/Application Support/Godot/app_userdata/Tog' Maskani/saqlov.json` + `saqlov.png`).

| Tugma | Vazifa |
|---|---|
| W A S D / strelkalar | yurish |
| Shift | tez yurish |
| Bo'sh joy | sakrash |
| Sichqoncha | atrofga qarash |
| Chap tugma (bosib turiladi) | qo'ldagi asbobni ishlatish |
| 1–5 yoki g'ildirak | asbob tanlash: 1 qo'l, 2 machete, 3 zanjirli arra, 4 barg puflagich, 5 bosimli suv |
| E | olish / qo'yish / kranni ochish / o'rindiqqa o'tirish |
| M | to'liq xarita (burchakda kichik xarita doim ko'rinadi) |
| V | kamera: ko'zdan / tepadan (orqadan-yuqoridan, gavda va qo'ldagi asbob ko'rinadi) |
| T | vaqtni tezlashtirish (kun–tun) |
| G | grafika sifati: past / o'rta / yuqori |
| H | yordam oynasi |
| F11 | to'liq ekran |
| Esc | pauza, yana Esc — saqlab chiqish |

## Vazifalar (v1)

Boshida faqat qo'l bor. O'yin **ustaxonaga qarab** boshlanadi (so'qmoq boshi, 6 m); undan E bilan machete, arra va puflagich olinadi.
Navbatdagi ish kichik xaritadan tashqarida bo'lsa, xarita chetida sariq uchburchak yo'nalishni ko'rsatadi; ustaxonagacha masofa vazifa yonida yoziladi.
Bo'sh qo'llar ko'rinmaydi; qo'l bilan qilinadigan ish (o't, favvora, E) yaqinida ko'tariladi.

**1-hudud: So'qmoq va darvoza**
1. Qulagan qarag'ayni arralash — 4 ta sariq halqa (arra, har biri ~2,6 s).
2. 5 ta g'o'lani o'tin taxlamiga tashish (E — ko'tarish, taxlam yonida E — qo'yish).
3. So'qmoqni xazondan ochish (puflagich; 86 % ga yetganda qolgani o'zi tozalanadi).
4. Darvozadagi 3 ta chakalakni chopish (machete, har biriga 3 zarba) — shundan keyin o'tish ochiladi.
5. Darvoza ortidagi nasosdan **bosimli suv** olinadi (E), darvoza yuviladi (~10 s).

**2-hudud: Hovli va favvora**
1. 10 ta tikanli butani chopish (machete).
2. Tosh orasidagi 30 ta begona o'tni yulish (qo'l, bosib turiladi).
3. Hovlini xazondan tozalash (puflagich).
4. Toshlardagi moxni yuvish (bosimli suv; 92 %).
5. Favvora: ichidagi xazonni qo'lda olish → yuvish → yuqoridagi buloq kranini ochish (E) → favvora ishlaydi.

Tabiatning javobi: hudud tiklanganda qushlar ko'payadi, kapalaklar qaytadi, 2-hududdan keyin favvora suvi va tovushi.
Ekranda: chapda rasmli vazifa kartasi (foiz bilan), pastda rasmli asboblar qatori, o'ngda kichik xarita (sariq nuqtalar — bajarilmagan ishlar),
qo'llar va qo'ldagi asbob ko'rinadi. Noto'g'ri asbob bilan nishonga qaralsa, qaysi asbob kerakligi yoziladi.

## Nima bor (dunyo)

- 480×480 m tog' yonbag'ri: so'qmoq boshi (ustaxona) → kirish darvozasi → markaziy hovli (favvora) → tog' saroyi, yuqori bog',
  kuzatuv maydoni (shiypon, ko'l va qorli cho'qqilar manzarasi), aylanma so'qmoq, irmoq (yog'och ko'prik va tosh kechuv).
- Kun–tun aylanishi (24 daqiqa = 1 sutka), tonggi tuman, tunda chiroqlar, oy va yulduzlar.
- ~2500 yaqin archa + ~5400 uzoq archa, 72 bargli daraxt, toshlar, o't (o'yinchi atrofida oqib yuklanadi).
- Konseptga mos yangi modellar (rasm generatori → rasmdan 3D model): saroy, tosh arkali darvoza, o'yma tosh favvora, ustaxona, tosh devor,
  yog'och shiypon va o'rindiq, fonar, shox maydalagich, qulagan qarag'ay, g'o'la, o'tin taxlami, tikanli buta, nasos, kran,
  qo'ldagi machete / arra / bosimli suv to'pponchasi. Qo'lqopli qo'llar va puflagich barg o'yinidan.
- Tovushlar hammasi sintez qilingan: tabiat (`tools/ovoz.py`), ish tovushlari (`tools/ovoz_ish.py`).

## Tekshirilgan (2026-12-22)

- `godot --headless --path . -- --sinov --ovozsiz` → **SINOV O'TDI**. Sinov barcha 12 vazifani haqiqiy mexanika orqali bajaradi
  (asbob olish, 4 kesim, 5 g'o'la, so'qmoq va hovli xazoni, chakalak, darvoza, 10 buta, 30 o't, mox, favvora, kran → tiklanish 100 %),
  holatni saqlab qayta yuklaydi, keyin 5 ta so'qmoqni fizika bilan yurib chiqadi. Sinov o'z saqloviga yozadi (`user://sinov`), o'yinnikiga tegmaydi.
- Yarim bajarilgan saqlov to'g'ri tiklanadi (kesilgan qarag'ay, taxlangan g'o'lalar, yarim yuvilgan darvoza) — suratda ko'rilgan.
- Kadr tezligi (`-- --olchov`, M3 Pro, 1600×900, o'rta sifat, yonida boshqa Godot oynasi ochiq edi): 53–78 kadr/s
  (boshi 53, hovli 56, manzara 78, o'rmon 65, tun 54). To'liq ekran (Retina) o'lchanmagan.
- Skrinshotlar: `screenshots/v1_*.jpg` (asboblar qo'lda, xarita, oldin/keyin).
  Olish: `-- --suratlar --hud --out=<papka> --asbob=arra --faqat=v_qaragay2 --ish=40`; tugagan holat: `--saqlov=user://sinov`.

- 2026-12-23: tepadan kamera (V) — sinov saqlovdan tiklanishini, nishon va yer nuqtasini tekshiradi; suratda arra, puflagich, bosimli suv,
  machete shu rejimda ishlashi ko'rilgan. Ekran yozuvlari (sarlavha, maslahat, "E - ..." ko'rsatmasi) ilgari ekrandan tashqarida
  qolib ketgan edi — tuzatildi va suratda ko'rildi (`--yozuv`, `--pauza`, `--qollar`, `--tepadan`, `--egilish=` kalitlari).

- 2026-12-23: **yurish.** Ishchi modeliga 16 suyakli skelet o'rnatildi (`tools/rig_qil.gd` → `models/ishchi_mv_rig.scn`), harakat
  `scripts/body.gd` da: turish, yurish, yugurish, sakrash, asbob ushlash, g'o'la ko'tarish, machete zarbasi, qo'l bilan ish.
  Qadam fazasi bosib o'tilgan masofaga bog'langan (ikki qadam = 1,3 m yurishda, 2,7 m yugurishda), qadam tovushi tovon yerga
  tekkanda chiqadi, ko'zdan kamerada bosh shu qadamga mos tebranadi. Tezlik: yurish 2,6 m/s (ilgari 3,3), yugurish 5,6 m/s.
  Tekshirilgan: 8 kadrli yon ko'rinish, holatlar surati (`--gavda --kamera=... --faza= --tezlik= --holat= --zarba=`),
  o'yin ichida yozilgan video `video/yurish_namuna.mp4` (`--joy=x,z --yur[=k] --yugur --yon=k`, `--izla` joyni chop etadi).

## Tekshirilmagan / qilinmagan

- Gavda harakati protsedurali (kodda hisoblanadi), jonli aktyor yozuvi emas: barmoqlar qimirlamaydi, zinapoya/qiyalikka oyoq moslashmaydi.
- Ekrandagi soat yozuvi suratda tekshirilmagan.

- **Odam o'ynab ko'rmagan**: qiziqarliligi, ish hajmi (taxminan 25–35 daqiqa) va qo'l-asbob joylashuvi faqat suratda baholangan.
- Tovushlar quloq bilan eshitilmagan (fayllar yaratilgani va xatosiz ijro etilishi tekshirilgan).
- Fonar ustuni biroz qiyshiq (model), kran qiya yonbag'irda turibdi.
- GDD'dan hali yo'q: 3–5-hudud (saroy, bog', kuzatuv maydoni), asbob yangilanishi (Eko-ball), shox maydalagich ishi, ob-havo,
  jonivorlar (kiyik va h.k.), foto rejimi, uchinchi shaxs kamerasi, birga o'ynash.

## Yangi modellar (konseptga mos)

`manba/buyumlar.json` — 19 ta buyum (yuqoridagi ro'yxat). Rasmlari `manba/buyum/` da (`python3 manba/buyum.py` — lokal rasm generatori API'sini chaqiradi, sizda bo'lmasa rasmni istalgan usulda tayyorlang).
3D ga aylantirish: rasmdan 3D model yasaydigan istalgan vosita (biz ComfyUI ishlatdik), natija `models/<nom>.glb` ga qo'yiladi.
Tekislash: `python3 -I tools/tekisla.py <nom>`
(`buyumlar.json` kalitlari: `oq`, `boyi`, `teskari`, `tik`), keyin `godot --headless --path . --import`. Ko'rish: `tools/view.tscn`.
Piktogrammalar: `python3 tools/piktogramma.py` → `tex/ic_*.png`.

## Tuzilishi

- `scripts/terrain.gd` relyef (terrasalar, so'qmoqlar, irmoq), `world.gd` dunyo, `meshkit.gd` protsedura meshlari,
  `sky.gd` osmon va kun aylanishi, `walker.gd` o'yinchi, `hud.gd`, `sfx.gd`, `main.gd` (buyruq qatori kalitlari, sinov, o'lchov).
- `body.gd` tepadan ko'rinishdagi skeletli gavda va uning harakati; `walker.gd` qadam fazasini (`gait`) hisoblaydi.
- `game.gd` vazifalar, asbob mantig'i, saqlash (hammasi `tick(dt)` ichida); `rig.gd` qo'llar, qo'ldagi asbob va effektlar;
  `dirt.gd` tozalanadigan xazon/mox xaritasi (0,25 m katak, yer shaderi o'qiydi); `mapview.gd` xarita.
- `shaders/` yer, osmon, o't, qoya, suv, uzoq tog'lar, archa, `kir` (model ustidagi mox/zang qatlami).
- Yangi `class_name` skript, tekstura yoki tovush qo'shilsa: `godot --headless --path . --import`.
- Archa teksturasi (`tex/archa_shox.png`) mipmap bilan import qilinishi shart (aks holda uzoqdagi archalar siyrak ko'rinadi).

## Repozitoriy va nusxa chiqarish

- GitHub: `boltayevjahongir/tog-maskani` (ochiq, GPL-3.0). `main` himoyalangan: hamma o'zgarish (egasiniki ham) branch + pull request orqali kiradi.
- Yangi o'zgarish: `git switch -c yangi/nom` → commit → `git push -u origin yangi/nom` → `gh pr create` → `gh pr merge --squash`.
- Modellardan chiqariladigan teksturalar (`models/*.png`) git'da yo'q: `godot --headless --path . --import` ularni GLB ichidan qayta chiqaradi.
- O'ynaladigan nusxalar: Godot eksport shablonlari (Editor → Manage Export Templates) o'rnatilgach
  `godot --headless --path . --export-release "Windows" build/windows/TogMaskani.exe` (shuningdek `"Linux"`, `"macOS"`), keyin
  arxivlab `gh release create v0.1.0 build/*.zip`. Sozlamalar: `export_presets.cfg`.
