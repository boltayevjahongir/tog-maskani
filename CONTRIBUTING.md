# Contributing / Hissa qo'shish qoidalari

## The one rule: every change is a branch

`main` is protected. Nobody — including the maintainers — pushes to it directly. **Whoever changes anything uploads the change
as a branch and opens a pull request.** If you publish a modified version of the game somewhere else, please also send your
changes back here as a branch, so everyone can use them.

### How

1. **No write access?** Press **Fork**, then work in your fork. **Collaborator?** Work in this repository.
2. Create a branch from the latest `main`, one change per branch:

       git switch main && git pull
       git switch -c tuzatish/qisqa-nom      # a fix
       git switch -c yangi/qisqa-nom         # a new feature
       git switch -c model/qisqa-nom         # models, textures, sounds

3. Make the change and run the built-in test — it must end with `SINOV O'TDI`:

       godot --headless --path . --import
       godot --headless --path . -- --sinov --ovozsiz

4. Commit, push the branch, open a pull request into `main`. Say **what** changed and **why**; add a screenshot for anything visible.
5. The maintainer reviews and merges. Branches are deleted after merging.

### What goes into a branch

- Do not commit `.godot/`, builds, or personal paths, server addresses, passwords and keys.
- Models, textures and sounds: only your own work, generated material, or files whose license allows redistribution
  under this project's license. Say where each file came from in the pull request.
- Keep files under 50 MB.
- Interface text is in Uzbek for now; translations are welcome as their own branch.

---

## O'zbekcha

**Bitta qoida: har bir o'zgarish — alohida branch.** `main` himoyalangan, unga hech kim (loyiha egalari ham) to'g'ridan-to'g'ri
yozmaydi. Kim nimani o'zgartirsa, o'zgarishini branch qilib yuklaydi va pull request ochadi. O'yinning o'zgartirilgan nusxasini
boshqa joyda tarqatsangiz ham, o'zgarishlaringizni shu yerga branch qilib yuboring.

1. Yozish huquqingiz bo'lmasa **Fork** qiling, bo'lsa shu repozitoriyda ishlang.
2. Yangi `main` dan branch oching: `tuzatish/...` (xato tuzatish), `yangi/...` (yangi imkoniyat), `model/...` (model, tekstura, tovush).
   Bitta branch — bitta o'zgarish.
3. Sinovni o'tkazing: `godot --headless --path . -- --sinov --ovozsiz` oxirida `SINOV O'TDI` chiqishi kerak.
4. Branch'ni yuklang va `main` ga pull request oching: **nima** o'zgardi va **nega**; ko'rinadigan o'zgarish bo'lsa surat qo'shing.
5. Loyiha egasi ko'rib chiqib qo'shadi.

`.godot/`, yig'ilgan nusxalar, shaxsiy yo'llar, server manzillari, parol va kalitlar yuklanmaydi. Model, tekstura va tovush faqat
o'zingizniki, generatsiya qilingan yoki litsenziyasi tarqatishga ruxsat beradigan bo'lsin; manbasini yozing. Fayl 50 MB dan oshmasin.
