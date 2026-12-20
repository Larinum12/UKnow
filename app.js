"use strict";

const reduceMotion = window.matchMedia("(prefers-reduced-motion: reduce)").matches;
const finePointer = window.matchMedia("(hover: hover) and (pointer: fine)").matches;
const $ = (s, r = document) => r.querySelector(s);
const $$ = (s, r = document) => Array.from(r.querySelectorAll(s));
const LANGS = ["ru", "uz", "en"];
const TG = '<a href="https://t.me/Uknow_AI" target="_blank" rel="noopener">@Uknow_AI</a>';

/* ---------------- i18n ----------------
   Russian lives in index.html (data-i18n, data-i18n-alt, data-i18n-aria) and is read from the page.
   Uzbek and English live here. Each key in the page must exist in both dictionaries. */
const T = {
  uz: {
    skip: "Asosiy qismga o‘tish",
    nav_idea: "G‘oya", nav_dir: "Yo‘nalishlar", nav_strategy: "Strategiya", nav_founder: "Asoschi",
    menu_note: "Telegramdagi Uknow AI kanali ishlayapti",
    hero_eyebrow: "Ta’lim ekotizimi · O‘zbekiston → Markaziy Osiyo",
    hero_l1: "Ko‘proq bil.", hero_l2: "Chuqurroq o‘yla.", hero_l3: "O‘zingnikini yarat.",
    hero_lead: "Sun’iy intellekt, dasturlash, tillar, matematika va sog‘lom tana senga moslashadigan yagona tizimda. Telegramdagi Uknow AI kanali allaqachon ishlayapti, qolgan yo‘nalishlar ishlab chiqilmoqda.",
    hero_cta1: "Yo‘nalishlarni ko‘rish", hero_cta2: "Uknow AI kanali",
    fact1_t: "Oflayn", fact1_d: "O‘zbekistonda", fact2_t: "Onlayn", fact2_d: "butun MDH\u00a0bo‘ylab", fact3_t: "Yo‘l", fact3_d: "aynan sen\u00a0uchun",
    idea_eyebrow: "G‘oya",
    idea_title: "degani <em>sen.</em>",
    idea_p1: "Nomning birinchi harfi sen haqingda, o‘qiyotgan inson haqida. Qolgan hamma narsa uning atrofida quriladi.",
    idea_p2: "Bu yerda sertifikatni shunchaki yig‘ish uchun o‘qishmaydi. Bilim o‘zingnikini qilish uchun kerak: sayt, bot, tadqiqot, karyera, yillar davomida saqlanadigan odat. Shuning uchun «hamma narsa haqida» ma’ruzalar kamroq, natija beradigan amaliyot ko‘proq.",
    idea_fig: "Kintsugi: oltin bilan to‘ldirilgan yoriqlar. Xatolar ham tajriba.",
    p1_t: "Avval amaliyot", p1_d: "Nazariya kerak. Lekin tushunish qo‘l bilan qilganda va haqiqiy vazifada xato qilganda keladi.",
    p2_t: "Sening yo‘ling", p2_d: "Sur’at, qiyinlik va mazmun senga moslashadi. Yangi boshlovchi va tajribali odam bir xil dastur bo‘yicha yurmasligi kerak.",
    p3_t: "Natija qo‘lingda", p3_d: "Dars ko‘rsatish, ishga tushirish yoki sotish mumkin bo‘lgan narsa tayyor bo‘lganda tugaydi.",
    ai_fig: "Qo‘l va chip · yangi asbob",
    ai_eyebrow: "Flagman", status_live: "Allaqachon ishlayapti", status_dev: "Ishlab chiqilmoqda",
    ai_lead: "Sun’iy intellekt, bir paytlar kompyuter bo‘lgani kabi, ish quroliga aylandi. Bu yerda uning imkoniyatlarini tushunish, unga vazifa qo‘yish va u bilan haqiqiy yechimlar yaratishni o‘rganasan.",
    l1_t: "Shaxsiylashtirish", l1_d: "Neyrotarmoqni o‘z vazifalaring, uslubing va kontekstingga moslash, toki u sening yordamching bo‘lsin.",
    l2_t: "Vazifa qo‘yish", l2_d: "Umumiy gaplar o‘rniga natija oladigan qilib yozish. Prompt yozish ham ko‘nikma.",
    l3_t: "Avtomatlashtirish", l3_d: "Saytlar, botlar, ish jarayonlari. Rutinani model bajaradi, inson boshqaradi.",
    l4_t: "AI-muhandis darajasi", l4_d: "Ishning katta qismini neyrotarmoqlarga topshirish: mahsulotlardan o‘quv va ilmiy vazifalargacha.",
    ai_cta: "Kanalni ochish", ai_note: "Yangiliklar, tahlillar, promptlar va amaliyot yangi boshlovchilar va oldinga ketayotganlar uchun.",
    lab_eyebrow: "O‘zing sinab ko‘r",
    lab_title: "Prompt <em>oldin va keyin.</em>",
    lab_lead: "Sun’iy intellekt aynan nima so‘ralsa, shunga javob beradi. Umumiy so‘rov umumiy javob beradi. Rol, kontekst, vazifa va formatga ega so‘rov esa darhol ishga solsa bo‘ladigan matn beradi.",
    lab_k1: "Rol", lab_k1d: "AI kim bo‘lishi kerak", lab_k2: "Kontekst", lab_k2d: "u nimani bilishi kerak",
    lab_k3: "Vazifa", lab_k3d: "aynan nima qilish kerak", lab_k4: "Format", lab_k4d: "javob qanday bo‘lishi kerak",
    lab_tabs: "Prompt oldin va keyin", lab_before: "Oldin", lab_after: "Keyin",
    lab_p_before: "Qahvaxonamiz haqida post yoz.",
    lab_v_before: "Dunyodagi istalgan qahvaxonaga mos keladigan umumiy matn chiqadi.",
    lab_p_after: '<b class="k1">Rol:</b> sen Farg‘onadagi kichik qahvaxonaning SMM-mutaxassisisan.<br /><b class="k2">Kontekst:</b> biz bir oy oldin ochildik, mehmonlarimiz asosan talabalar, ertalab bizda tinch.<br /><b class="k3">Vazifa:</b> soat 12:00 gacha kapuchinoga 20% chegirma haqida postning 3 ta variantini yoz.<br /><b class="k4">Format:</b> 400 belgigacha, samimiy ohangda, emojisiz, oxirida ertalab kelishga chaqir.',
    lab_v_after: "Aniq vaziyat uchun uchta tayyor variant. Faqat bittasini tanlash qoladi.",
    lab_ans: "AI javobi", lab_ans2: "AI javobi · 3 tadan 1-variant",
    lab_a_before: "Qahvaxonamizga keling! Bizda eng mazali qahva va shinam muhit. Sizni har kuni kutamiz!",
    lab_a_after: "Darsdan oldingi tong kapuchino bilan yaxshiroq o‘tadi. Soat 12:00 gacha u bizda 20% arzon, zalda esa tinch: darsdan oldin konspektni takrorlab olsa bo‘ladi. Ertalab kel, biz yaqindamiz.",
    lab_copy: "Promptni nusxalash", lab_copied: "Nusxalandi",
    lab_more: `Bunday tahlillar ko‘proq ${TG} kanalida`,
    dir_eyebrow: "Yo‘nalishlar",
    dir_title: "Bitta tizimga <em>beshta eshik.</em>",
    dir_lead: "Har bir yo‘nalishning o‘z yo‘li va o‘z sur’ati bor. Beshtasi ham hozir ishlab chiqilmoqda: dasturlar tayyorlanmoqda, sanalar ko‘rsatadigan narsa bo‘lganda paydo bo‘ladi.",
    code_t: "Dasturlash", code_s: "Birinchi qatordan odamlar foydalanadigan mahsulotgacha.",
    de_t: "Nemis tili", de_s: "Nemis tilli muhitda o‘qish, ish va hayot.",
    en_t: "Ingliz tili", en_s: "Global bilim va muloqot kaliti.",
    math_t: "Matematika", math_s: "Muhandislik, kod va AI uchun qat’iy fikrlash.",
    body_t: "Mashg‘ulot va salomatlik", body_s: "Bilimga asoslangan kuch va odatlar.",
    more: "Batafsil", swipe: "Suring", soon: "· ishlab chiqilmoqda",
    st_eyebrow: "Strategiya",
    st_title: "Bitta maqsad. <em>Unga ikki qadam.</em>",
    st_method: "Usul", road_fig: "Usul · Ipak yo‘li",
    st_s1_k: "Boshlanish nuqtasi", st_s1_t: "O‘zbekiston", st_s1_d: "Uyda ishonchli start: birinchi dasturlar, birinchi o‘quvchilar, halol fikr-mulohaza va formatlarni sinash.",
    st_s2_k: "Kengayish", st_s2_t: "Markaziy Osiyo", st_s2_d: "Model ishlaganda u chegaradan chiqadi: butun mintaqa va MDHdagi rusiyzabon auditoriyaga.",
    st_goal: "Maqsad", st_goal_t: "Ochiq va qulay ta’lim ekotizimi",
    st_goal_d: "Talabalar va o‘sishni xohlagan har bir inson uchun resurs. Bilim, amaliyot va odamlar bir-biriga bog‘langan muhit.",
    st_goal_k: "Integratsiya salohiyati",
    chip1: "Maktablar", chip2: "Kollejlar", chip3: "Universitetlar", chip4: "Magistratura",
    st_note: "Bu uzoq muddatli qarash. Bosqichlar va muddatlar loyiha rivojlangani sari aniqlashtiriladi.",
    pano_eyebrow: "Biz qayerdanmiz", pano_title: "Start <em>O‘zbekistonda.</em><br />Ufqda butun Markaziy Osiyo.", pano_fig: "Registon kechasi",
    f_fig: "Yangi zamon talabasi · obraz",
    f_eyebrow: "Asoschi", f_name: "Timur Ismailov",
    f_role: "Larinum brendi muallifi · FarDTU talabasi, «Sun’iy intellekt» yo‘nalishi",
    f_quote: "«Men o‘z ta’lim ekotizimimni yaratmoqchiman: insonga o‘qish, o‘sish va yangi narsa yaratishga yordam beradigan resursni».",
    f_text: "Timur o‘qishni Uknow va o‘z mahsulotlari ustidagi ish bilan birga olib boradi. Uni sun’iy intellekt, dasturlash va marketing qiziqtiradi, va doim yaratuvchi sifatida.",
    f_v1: "Fikrlash", f_v2: "Intizom", f_v3: "Yaratish",
    faq_eyebrow: "Savollar", faq_title: "Asosiysi <em>qisqacha.</em>", faq_fig: "Mutafakkir · atrofida neyrotarmoq",
    q1: "Yo‘nalishlar qachon boshlanadi?", a1: "Uknow AI allaqachon Telegram-kanal formatida ishlayapti. Qolgan yo‘nalishlar ishlab chiqilmoqda. Sanalarni dasturlar tayyor bo‘lganda e’lon qilamiz.",
    q2: "Bu onlaynmi yoki oflayn?", a2: "Ikkalasi ham. Oflayn O‘zbekistonda, jonli darslar o‘tadigan joylarda. Onlayn butun MDH bo‘ylab, jumladan O‘zbekistonda, istalgan shahardan.",
    q3: "Men umuman yangi boshlovchiman. Menga mos keladimi?", a3: "Ha. Yo‘l sening darajangdan quriladi: birinchi qadamlardan tortib, ishonchli ishlayotganlar uchun vazifalargacha.",
    q4: "Start haqida birinchi bo‘lib qanday bilaman?", a4: "Telegramda @Uknow_AI ga obuna bo‘l. Barcha yo‘nalishlar bo‘yicha yangiliklar o‘sha yerda chiqadi.",
    q5: "Bu qancha turadi?", a5: "Telegramdagi Uknow AI kanali bepul. Dasturlar narxi dasturlarning o‘zi bilan birga e’lon qilinadi.",
    q6: "Uknow kim uchun?", a6: "Bilim ish uchun kerak bo‘lgan maktab o‘quvchilari, talabalar va kattalar uchun: o‘qish, ish yoki o‘z loyihasi uchun. Istalgan darajadan boshlash mumkin.",
    cta_eyebrow: "Keyingi qadam", cta_title: "Bugun <em>boshla.</em>",
    cta_lead: "Telegramdagi Uknow AI kanali allaqachon ishlayapti. Unda o‘sha kechning o‘zida qo‘llash mumkin bo‘lgan tahlillar, promptlar va amaliyot bor.",
    qr_cap: "Telefon kamerasini qarat", cta_fig: "Elchi · signal yuborildi",
    footer_about: "O‘zbekistondan ta’lim ekotizimi. AI, kod, tillar, matematika va tana.",
    modal_cta: "Start haqida Telegramda bilish", modal_note: "Dastur tarkibi hali shakllanmoqda.",
    doc_title: "Uknow: ko‘proq bil, o‘zingnikini yarat",
    meta_desc: "O‘zbekistondan ta’lim ekotizimi: sun’iy intellekt, dasturlash, nemis va ingliz tillari, matematika va mashg‘ulotlar. Telegramdagi Uknow AI kanali allaqachon ishlayapti.",
    aria_home: "Uknow, bosh sahifaga", aria_top: "Uknow, yuqoriga", aria_lang: "Til", aria_menu: "Menyu", close: "Yopish",
    alt_hero: "Adras chopon va do‘ppi kiygan faylasufning marmar byusti",
    alt_idea: "Adrasdagi marmar byust: yoriqlari oltin bilan to‘ldirilgan, ulardan ikat naqshi porlaydi",
    alt_ai: "Ikat lentali marmar qo‘l naqshli porlayotgan mikrochip ustida",
    alt_road: "Adras xalatli marmar sayyoh porlayotgan yo‘laklar bilan qoplangan Ipak yo‘lidan tog‘lar va karvon tomon ketmoqda",
    alt_pano: "Tungi Registon va yarim oy fonida ipak xalatli marmar byust",
    alt_founder: "Asoschi obrazi: do‘ppi, ko‘zoynak, quloqchin, xudi va adras chopon kiygan yigit",
    alt_wise: "Adras kiygan oq-qora marmar mutafakkir, boshi atrofida neyrotarmoqqa o‘xshash oltin to‘r porlaydi",
    alt_cta: "Adras sharfli qanotli marmar elchi yulduzli osmonga oltin qog‘oz samolyotcha uchirmoqda",
    alt_qr: "Telegramdagi @Uknow_AI kanalining QR-kodi",
  },
  en: {
    skip: "Skip to content",
    nav_idea: "Idea", nav_dir: "Directions", nav_strategy: "Strategy", nav_founder: "Founder",
    menu_note: "The Uknow AI channel is already live",
    hero_eyebrow: "Learning ecosystem · Uzbekistan → Central Asia",
    hero_l1: "Know more.", hero_l2: "Think deeper.", hero_l3: "Build your own.",
    hero_lead: "AI, code, languages, maths and the body in one system that adapts to you. The Uknow AI channel is already live, and the other directions are in development.",
    hero_cta1: "See directions", hero_cta2: "Uknow AI channel",
    fact1_t: "In person", fact1_d: "in Uzbekistan", fact2_t: "Online", fact2_d: "across the\u00a0CIS", fact3_t: "A path", fact3_d: "built for\u00a0you",
    idea_eyebrow: "Idea",
    idea_title: "stands for <em>you.</em>",
    idea_p1: "The first letter of the name is about you, the person who learns. Everything else is built around them.",
    idea_p2: "Nobody here collects certificates for the sake of it. Knowledge is for making your own thing: a website, a bot, a study, a career, a habit that lasts for years. So fewer lectures “about everything” and more practice that ends with something that works.",
    idea_fig: "Kintsugi: cracks filled with gold. Mistakes are experience too.",
    p1_t: "Practice before theory", p1_d: "Theory matters. But understanding comes when you build with your hands and fail on a real task.",
    p2_t: "Your own path", p2_d: "Pace, difficulty and content adapt to you. A beginner and someone experienced shouldn’t follow the same programme.",
    p3_t: "A result in hand", p3_d: "A lesson is done when you have something you can show, launch or sell.",
    ai_fig: "Hand and chip · a new tool",
    ai_eyebrow: "Flagship", status_live: "Live now", status_dev: "In development",
    ai_lead: "AI has become a working tool, the way computers once did. Here you learn what it can do, how to set it tasks and how to build real solutions with it.",
    l1_t: "Personalisation", l1_d: "Tune a model to your tasks, style and context so it becomes your assistant.",
    l2_t: "Setting tasks", l2_d: "Write so you get results instead of vague answers. Prompting is a skill too.",
    l3_t: "Automation", l3_d: "Websites, bots, workflows. The model handles the routine, the human is in charge.",
    l4_t: "AI engineer level", l4_d: "Delegate most of the work to models: from products to study and research tasks.",
    ai_cta: "Open the channel", ai_note: "News, breakdowns, prompts and practice for beginners and for those going further.",
    lab_eyebrow: "Try it yourself",
    lab_title: "A prompt, <em>before and after.</em>",
    lab_lead: "AI answers exactly what it was asked. A vague request gets a vague answer. A request with a role, context, task and format gets text you can put to work right away.",
    lab_k1: "Role", lab_k1d: "who the AI should be", lab_k2: "Context", lab_k2d: "what it needs to know",
    lab_k3: "Task", lab_k3d: "what exactly to do", lab_k4: "Format", lab_k4d: "what the answer should look like",
    lab_tabs: "Prompt before and after", lab_before: "Before", lab_after: "After",
    lab_p_before: "Write a post about our coffee shop.",
    lab_v_before: "You get generic text that would fit any coffee shop in the world.",
    lab_p_after: '<b class="k1">Role:</b> you are the social media manager of a small coffee shop in Fergana.<br /><b class="k2">Context:</b> we opened a month ago, most guests are students, mornings are quiet.<br /><b class="k3">Task:</b> write 3 versions of a post about 20% off cappuccino before 12:00.<br /><b class="k4">Format:</b> under 400 characters, friendly tone, no emoji, end by inviting people to drop by in the morning.',
    lab_v_after: "Three ready versions for a specific situation. All that is left is to pick one.",
    lab_ans: "AI reply", lab_ans2: "AI reply · version 1 of 3",
    lab_a_before: "Come visit our coffee shop! We have the most delicious coffee and a cosy atmosphere. We’re waiting for you every day!",
    lab_a_after: "Mornings before class go better with a cappuccino. Until 12:00 it’s 20% off, and the room is quiet: you can go over your notes before the lecture. Drop by in the morning, we’re close.",
    lab_copy: "Copy prompt", lab_copied: "Copied",
    lab_more: `More breakdowns on ${TG}`,
    dir_eyebrow: "Directions",
    dir_title: "Five doors <em>into one system.</em>",
    dir_lead: "Each direction has its own path and its own pace. All five are in development: programmes are being built, and dates will appear when there is something to show.",
    code_t: "Programming", code_s: "From the first line to a product people actually use.",
    de_t: "German", de_s: "Study, work and life in a German-speaking world.",
    en_t: "English", en_s: "The key to global knowledge and communication.",
    math_t: "Mathematics", math_s: "Rigorous thinking for engineering, code and AI.",
    body_t: "Training & health", body_s: "Strength and habits built on knowledge.",
    more: "Details", swipe: "Swipe", soon: "· in development",
    st_eyebrow: "Strategy",
    st_title: "One goal. <em>Two steps to it.</em>",
    st_method: "Method", road_fig: "Method · the Silk Road",
    st_s1_k: "Starting point", st_s1_t: "Uzbekistan", st_s1_d: "A confident start at home: first programmes, first students, honest feedback and testing formats.",
    st_s2_k: "Expansion", st_s2_t: "Central Asia", st_s2_d: "Once the model works, it crosses borders: to the whole region and the Russian-speaking audience of the CIS.",
    st_goal: "Goal", st_goal_t: "An accessible learning ecosystem",
    st_goal_d: "A resource for students and anyone who wants to grow. An environment where knowledge, practice and people are connected.",
    st_goal_k: "Integration potential",
    chip1: "Schools", chip2: "Colleges", chip3: "Universities", chip4: "Master’s",
    st_note: "This is a long-term vision. Stages and timelines will be refined as the project grows.",
    pano_eyebrow: "Where we’re from", pano_title: "We start in <em>Uzbekistan.</em><br />All of Central Asia is on the horizon.", pano_fig: "Registan at night",
    f_fig: "A student of the new age · an image",
    f_eyebrow: "Founder", f_name: "Timur Ismailov",
    f_role: "Creator of the Larinum brand · student at Fergana State Technical University, Artificial Intelligence",
    f_quote: "“I want to build my own learning ecosystem: a resource that helps people learn, grow and create something new.”",
    f_text: "Timur combines his studies with building Uknow and his own products. He’s into AI, programming and marketing, always from the side of the one who creates.",
    f_v1: "Thinking", f_v2: "Discipline", f_v3: "Creation",
    faq_eyebrow: "Questions", faq_title: "The essentials, <em>briefly.</em>", faq_fig: "The thinker · a neural network around him",
    q1: "When do the directions start?", a1: "Uknow AI already works as a Telegram channel. The other directions are in development. We’ll announce dates when the programmes are ready.",
    q2: "Is it online or in person?", a2: "Both. In person in Uzbekistan, where live classes take place. Online across the CIS, including Uzbekistan, from any city.",
    q3: "I’m a complete beginner. Is this for me?", a3: "Yes. The path is built from your level: from first steps to tasks for people who already work confidently.",
    q4: "How do I hear about the launch first?", a4: "Subscribe to @Uknow_AI on Telegram. News about every direction will appear there.",
    q5: "How much does it cost?", a5: "The Uknow AI channel is free. Programme prices will appear together with the programmes.",
    q6: "Who is Uknow for?", a6: "For school students, university students and adults who need knowledge for real things: study, work or a project of their own. You can start at any level.",
    cta_eyebrow: "Next step", cta_title: "Start <em>today.</em>",
    cta_lead: "The Uknow AI channel is already live. Breakdowns, prompts and practice you can apply the same evening.",
    qr_cap: "Point your phone camera here", cta_fig: "The messenger · signal sent",
    footer_about: "A learning ecosystem from Uzbekistan. AI, code, languages, maths and the body.",
    modal_cta: "Get launch news on Telegram", modal_note: "The programme is still taking shape.",
    doc_title: "Uknow: know more, build your own",
    meta_desc: "A learning ecosystem from Uzbekistan: AI, programming, German, English, maths and training. The Uknow AI channel on Telegram is already live.",
    aria_home: "Uknow, home", aria_top: "Uknow, back to top", aria_lang: "Language", aria_menu: "Menu", close: "Close",
    alt_hero: "Marble bust of a philosopher in an Uzbek adras chapan and skullcap",
    alt_idea: "Marble bust in adras with cracks filled with gold and an ikat pattern glowing through them",
    alt_ai: "Marble hand with an ikat silk ribbon above a glowing microchip with a geometric pattern",
    alt_road: "Marble traveller in an adras robe walking along a Silk Road paved with glowing paths toward mountains and a caravan",
    alt_pano: "Marble bust in a silk robe against the Registan at night with a crescent moon",
    alt_founder: "Image of the founder: a young man in a skullcap, glasses, earphones, hoodie and adras chapan",
    alt_wise: "Black and white marble thinker in adras with a golden network like a neural net glowing around his head",
    alt_cta: "Winged marble messenger in an adras scarf launching a golden paper plane into the starry sky",
    alt_qr: "QR code for the @Uknow_AI Telegram channel",
  },
};

const DIRS = {
  ru: {
    code: { n: "01 / CODE", t: "Программирование", lead: "От первой строки до продукта, которым пользуются.",
      text: "Программа начнётся с логики: как думает компьютер и как разбить задачу на шаги. Дальше язык, проекты и ошибки, которые учат больше учебника. Цель курса: цифровой продукт, который не стыдно показать.",
      list: ["Алгоритмическое мышление и основы", "Веб и первые собственные проекты", "ИИ-инструменты в работе с кодом", "Портфолио из настоящих задач"] },
    de: { n: "02 / DE", t: "Немецкий язык", lead: "Язык для учёбы, работы и жизни в немецкоязычной среде.",
      text: "Германия, Австрия и Швейцария открывают дорогу в университеты, на стажировки и на работу. Программу строим вокруг конкретной цели: поступить, устроиться, переехать или просто свободно говорить.",
      list: ["Грамматика без страха", "Живая разговорная речь", "Язык под учёбу и работу", "Темп под твою цель"] },
    en: { n: "03 / EN", t: "Английский язык", lead: "Ключ к глобальным знаниям и общению.",
      text: "Документация, исследования, сильные курсы и новости ИИ чаще всего выходят на английском. Хотим учить так, чтобы язык работал в жизни: читать, говорить и писать без страха.",
      list: ["Чтение профессиональных текстов", "Разговорная практика", "Английский для IT и ИИ", "Путь к международному образованию"] },
    math: { n: "04 / MATH", t: "Математика", lead: "Строгое мышление как фундамент для инженерии, кода и ИИ.",
      text: "Логика, алгебра, анализ. Курс задуман без зубрёжки: важно понимать, откуда берутся формулы и где они пригодятся, в программировании, машинном обучении и инженерных задачах.",
      list: ["Логика и доказательства", "Алгебра и функции", "Математический анализ", "Математика для ИИ"] },
    body: { n: "05 / BODY", t: "Тренировки и здоровье", lead: "Голова работает лучше, когда тело в порядке.",
      text: "Сила, выносливость, питание и восстановление. Опора на знания, без мотивационных роликов и обещаний быстрых результатов.",
      list: ["Силовые и функциональные тренировки", "Питание без крайностей", "Сон и восстановление", "Привычки, которые держатся"] },
  },
  uz: {
    code: { n: "01 / CODE", t: "Dasturlash", lead: "Birinchi qatordan odamlar foydalanadigan mahsulotgacha.",
      text: "Dastur mantiqdan boshlanadi: kompyuter qanday o‘ylaydi va vazifani qadamlarga qanday bo‘lish kerak. Keyin til, loyihalar va darslikdan ko‘ra ko‘proq o‘rgatadigan xatolar. Kursning maqsadi: ko‘rsatishdan uyalmaydigan raqamli mahsulot.",
      list: ["Algoritmik fikrlash va asoslar", "Veb va birinchi shaxsiy loyihalar", "Kod bilan ishlashda AI vositalari", "Haqiqiy vazifalardan portfolio"] },
    de: { n: "02 / DE", t: "Nemis tili", lead: "Nemis tilli muhitda o‘qish, ish va hayot uchun til.",
      text: "Germaniya, Avstriya va Shveytsariya universitetlar, amaliyotlar va ish imkoniyatlarini ochadi. Dasturni aniq maqsad atrofida quryapmiz: o‘qishga kirish, ishga joylashish, ko‘chib o‘tish yoki shunchaki erkin gapirish.",
      list: ["Qo‘rquvsiz grammatika", "Jonli so‘zlashuv", "O‘qish va ish uchun til", "Maqsadingga mos sur’at"] },
    en: { n: "03 / EN", t: "Ingliz tili", lead: "Global bilim va muloqot kaliti.",
      text: "Hujjatlar, tadqiqotlar, kuchli kurslar va AI yangiliklari ko‘pincha ingliz tilida chiqadi. Ingliz tili hayotda ishlashi uchun o‘rgatmoqchimiz: qo‘rqmasdan o‘qish, gapirish va yozish.",
      list: ["Professional matnlarni o‘qish", "So‘zlashuv amaliyoti", "IT va AI uchun ingliz tili", "Xalqaro ta’limga yo‘l"] },
    math: { n: "04 / MATH", t: "Matematika", lead: "Qat’iy fikrlash muhandislik, kod va AI poydevori.",
      text: "Mantiq, algebra, analiz. Kurs yodlashsiz rejalashtirilgan: formulalar qayerdan kelib chiqishi va qayerda kerak bo‘lishini tushunish muhim, dasturlashda, mashinali o‘qitishda va muhandislik vazifalarida.",
      list: ["Mantiq va isbotlar", "Algebra va funksiyalar", "Matematik analiz", "AI uchun matematika"] },
    body: { n: "05 / BODY", t: "Mashg‘ulot va salomatlik", lead: "Tana tartibda bo‘lsa, bosh yaxshiroq ishlaydi.",
      text: "Kuch, chidamlilik, ovqatlanish va tiklanish. Asos bilim bo‘ladi, tez natija va’dalarisiz.",
      list: ["Kuch va funksional mashg‘ulotlar", "Haddan oshmasdan ovqatlanish", "Uyqu va tiklanish", "Saqlanib qoladigan odatlar"] },
  },
  en: {
    code: { n: "01 / CODE", t: "Programming", lead: "From the first line to a product people actually use.",
      text: "The programme will start with logic: how a computer thinks and how to break a task into steps. Then a language, projects and the mistakes that teach more than any textbook. The goal of the course is a digital product you’re proud to show.",
      list: ["Algorithmic thinking and the basics", "The web and your first projects", "AI tools for working with code", "A portfolio of real tasks"] },
    de: { n: "02 / DE", t: "German", lead: "A language for study, work and life in a German-speaking world.",
      text: "Germany, Austria and Switzerland open the way to universities, internships and jobs. We’re building the programme around a clear goal: get admitted, get hired, move, or simply speak freely.",
      list: ["Grammar without fear", "Real spoken language", "German for study and work", "A pace that fits your goal"] },
    en: { n: "03 / EN", t: "English", lead: "The key to global knowledge and communication.",
      text: "Documentation, research, strong courses and AI news usually come out in English first. We want to teach English that works in real life: reading, speaking and writing without fear.",
      list: ["Reading professional texts", "Speaking practice", "English for IT and AI", "A path to international education"] },
    math: { n: "04 / MATH", t: "Mathematics", lead: "Rigorous thinking as the foundation for engineering, code and AI.",
      text: "Logic, algebra, analysis. The course is planned without rote learning: what matters is where formulas come from and where they’re useful, in programming, machine learning and engineering.",
      list: ["Logic and proofs", "Algebra and functions", "Calculus and analysis", "Maths for AI"] },
    body: { n: "05 / BODY", t: "Training & health", lead: "The mind works better when the body is in shape.",
      text: "Strength, endurance, nutrition and recovery. Built on knowledge, with no motivational videos and no promises of quick results.",
      list: ["Strength and functional training", "Nutrition without extremes", "Sleep and recovery", "Habits that stick"] },
  },
};

const RU = {};
let lang = "ru";

function captureRussian() {
  $$("[data-i18n]").forEach((el) => { const k = el.dataset.i18n; if (!(k in RU)) RU[k] = el.innerHTML; });
  $$("[data-i18n-alt]").forEach((el) => { const k = el.dataset.i18nAlt; if (!(k in RU)) RU[k] = el.getAttribute("alt") || ""; });
  $$("[data-i18n-aria]").forEach((el) => { const k = el.dataset.i18nAria; if (!(k in RU)) RU[k] = el.getAttribute("aria-label") || ""; });
  RU.modal_note = "Состав программы ещё формируется.";
  RU.lab_copied = "Скопировано";
  RU.doc_title = document.title;
  RU.meta_desc = $('meta[name="description"]').getAttribute("content");
}

function t(key) {
  const dict = lang === "ru" ? RU : T[lang];
  return (dict && dict[key]) ?? RU[key] ?? "";
}

// one- and two-letter words stay on the line with the next word (only text between tags is touched)
const GLUE = /(^|[\s>(«“])([^\s<>]{1,2}) (?=\S)/g;
const glue = (html) => html.replace(GLUE, "$1$2\u00a0").replace(GLUE, "$1$2\u00a0");

function applyLang(next, save = true) {
  lang = LANGS.includes(next) ? next : "ru";
  document.documentElement.lang = lang;
  document.title = t("doc_title");
  $('meta[name="description"]').setAttribute("content", t("meta_desc"));
  $$("[data-i18n]").forEach((el) => { const v = t(el.dataset.i18n); if (v) el.innerHTML = glue(v); });
  $$("[data-i18n-alt]").forEach((el) => { const v = t(el.dataset.i18nAlt); if (v) el.setAttribute("alt", v); });
  $$("[data-i18n-aria]").forEach((el) => { const v = t(el.dataset.i18nAria); if (v) el.setAttribute("aria-label", v); });
  $$(".lang button").forEach((b) => b.setAttribute("aria-pressed", String(b.dataset.lang === lang)));
  if (save) { try { localStorage.setItem("uknow-lang", lang); } catch (_) { /* private mode */ } }
  if (openDir) fillModal(openDir);
  document.dispatchEvent(new CustomEvent("uknow:layout"));
}

/* ---------------- modal ---------------- */
const modal = $("#modal");
let openDir = null;

function fillModal(key) {
  const d = DIRS[lang][key];
  $("#modal-n").textContent = d.n;
  $("#modal-title").textContent = d.t;
  $("#modal-lead").textContent = d.lead;
  $("#modal-text").textContent = d.text;
  $("#modal-list").replaceChildren(...d.list.map((x) => Object.assign(document.createElement("li"), { textContent: x })));
  $("#modal-note").textContent = t("modal_note");
  $("#modal-avif").srcset = `${key}.avif`;
  $("#modal-img").src = `${key}.webp`;
}

function openModal(key) {
  openDir = key;
  fillModal(key);
  if (typeof modal.showModal === "function") modal.showModal();
  else modal.setAttribute("open", "");
  modal.scrollTop = 0;
  document.body.style.overflow = "hidden";
}

function closeModal() {
  if (modal.open && typeof modal.close === "function") modal.close();
  else { modal.removeAttribute("open"); openDir = null; document.body.style.overflow = ""; }
}

/* ---------------- terminal ---------------- */
const TERM_LINES = [
  ["$ uknow --path ai", ""],
  ["→ 01 personalize ....... ", "ok"],
  ["→ 02 prompt ............ ", "ok"],
  ["→ 03 automate .......... ", "ok"],
  ["→ 04 engineer .......... ", "next"],
];
function runTerminal(el) {
  const tag = (b) => `<span class="${b === "ok" ? "ok" : "go"}">${b}</span>`;
  const full = TERM_LINES.map(([a, b]) => a + (b ? tag(b) : ""));
  if (reduceMotion) { el.innerHTML = full.join("\n"); return; }
  // the first lines are on screen from the start, so the window is never empty; the rest types in and loops back here
  const PRE = 2;
  let line = PRE, ch = 0, timer = 0, visible = false;
  const done = full.slice(0, PRE);
  el.innerHTML = done.join("\n");
  const tick = () => {
    timer = 0;
    if (!visible) return; // paused off screen, resumes when it comes back
    const [txt, b] = TERM_LINES[line];
    ch++;
    el.innerHTML = [...done, txt.slice(0, ch) + (ch >= txt.length && b ? tag(b) : "")].join("\n");
    if (ch < txt.length) { timer = setTimeout(tick, 28 + Math.random() * 40); return; }
    done.push(full[line]);
    line++; ch = 0;
    if (line < TERM_LINES.length) timer = setTimeout(tick, 380);
    else timer = setTimeout(() => { done.length = PRE; line = PRE; el.innerHTML = done.join("\n"); timer = setTimeout(tick, 700); }, 4200);
  };
  new IntersectionObserver((es) => es.forEach((e) => {
    visible = e.isIntersecting;
    if (visible && !timer) tick();
  }), { threshold: 0.2 }).observe(el.closest(".term"));
}

/* ---------------- prompt lab ---------------- */
function initLab() {
  const tabs = $$(".lab__tabs [role=tab]");
  const card = $(".lab__card");
  if (!tabs.length || !card) return;
  const select = (btn, focus) => {
    tabs.forEach((b) => {
      const on = b === btn;
      b.setAttribute("aria-selected", String(on));
      b.tabIndex = on ? 0 : -1;
      document.getElementById(b.getAttribute("aria-controls")).hidden = !on;
    });
    card.dataset.state = btn.dataset.tab;
    if (focus) btn.focus();
    document.dispatchEvent(new CustomEvent("uknow:layout"));
  };
  tabs.forEach((b, i) => {
    b.addEventListener("click", () => select(b));
    b.addEventListener("keydown", (e) => {
      if (e.key !== "ArrowRight" && e.key !== "ArrowLeft") return;
      e.preventDefault();
      select(tabs[(i + (e.key === "ArrowRight" ? 1 : tabs.length - 1)) % tabs.length], true);
    });
  });
  card.dataset.state = "after";

  const btn = $(".lab__copy");
  const label = btn.querySelector("[data-i18n]");
  label.setAttribute("aria-live", "polite");
  btn.addEventListener("click", async () => {
    const text = $(".lab__pane:not([hidden]) .lab__prompt").innerText.trim();
    let ok = false;
    try { await navigator.clipboard.writeText(text); ok = true; } catch (_) {
      const ta = Object.assign(document.createElement("textarea"), { value: text });
      ta.setAttribute("readonly", ""); ta.style.cssText = "position:fixed;opacity:0;top:0;left:0";
      document.body.append(ta); ta.select();
      try { ok = document.execCommand("copy"); } catch (__) { ok = false; }
      ta.remove();
    }
    if (!ok) return;
    label.textContent = t("lab_copied");
    btn.classList.add("is-done");
    clearTimeout(btn._t);
    btn._t = setTimeout(() => { label.innerHTML = t("lab_copy"); btn.classList.remove("is-done"); }, 1800);
  });
}

/* ---------------- directions: swipe progress on phones ---------------- */
function initArcade() {
  const track = $(".arcade"), nav = $(".arcade__nav"), thumb = $(".arcade__bar i");
  if (!track || !nav || !thumb) return;
  let raf = 0;
  const update = () => {
    raf = 0;
    const sw = track.scrollWidth, cw = track.clientWidth;
    nav.classList.toggle("is-off", sw <= cw + 2);
    if (sw <= cw + 2) return;
    thumb.style.width = `${(cw / sw) * 100}%`;
    thumb.style.transform = `translateX(${(track.scrollLeft / cw) * 100}%)`;
    if (track.scrollLeft > 8) nav.classList.add("is-used");
  };
  track.addEventListener("scroll", () => { if (!raf) raf = requestAnimationFrame(update); }, { passive: true });
  window.addEventListener("resize", update);
  update();
}

/* ---------------- init ---------------- */
document.addEventListener("DOMContentLoaded", () => {
  captureRussian();
  const fromUrl = new URLSearchParams(location.search).get("lang");
  let saved = null;
  try { saved = localStorage.getItem("uknow-lang"); } catch (_) { /* ignore */ }
  if (LANGS.includes(fromUrl) && fromUrl !== "ru") applyLang(fromUrl, false);
  else if (!LANGS.includes(fromUrl) && saved && saved !== "ru") applyLang(saved);

  $$(".lang button").forEach((b) => b.addEventListener("click", () => applyLang(b.dataset.lang)));
  $("#year").textContent = String(new Date().getFullYear());
  const term = $("#term");
  if (term) runTerminal(term);
  initLab();
  initArcade();

  // reveal with stagger among siblings
  const reveals = $$(".reveal");
  reveals.forEach((el) => {
    const sibs = Array.from(el.parentElement.children).filter((c) => c.classList.contains("reveal"));
    el.style.setProperty("--d", `${Math.min(sibs.indexOf(el), 6) * 0.08}s`);
  });
  if ("IntersectionObserver" in window && !reduceMotion) {
    const io = new IntersectionObserver((entries) => {
      entries.forEach((e) => {
        if (e.isIntersecting) { e.target.classList.add("in"); io.unobserve(e.target); }
      });
    }, { threshold: 0.06 });
    reveals.forEach((el) => io.observe(el));
  } else {
    reveals.forEach((el) => el.classList.add("in"));
  }

  // active nav
  const links = $$(".nav a");
  const spy = new IntersectionObserver((entries) => {
    entries.forEach((e) => {
      if (!e.isIntersecting) return;
      links.forEach((a) => {
        const on = a.getAttribute("href") === `#${e.target.id}`;
        a.classList.toggle("is-active", on);
        if (on) a.setAttribute("aria-current", "location"); else a.removeAttribute("aria-current");
      });
    });
  }, { rootMargin: "-45% 0px -50% 0px" });
  ["idea", "ai", "directions", "strategy", "founder"].forEach((id) => { const s = document.getElementById(id); if (s) spy.observe(s); });

  // menu: the page behind becomes inert, focus stays in the header and the menu
  const burger = $(".burger");
  const menu = $("#menu");
  const behind = [$("#main"), $(".footer")];
  const setMenu = (open) => {
    burger.setAttribute("aria-expanded", String(open));
    menu.hidden = !open;
    document.body.style.overflow = open ? "hidden" : "";
    document.body.classList.toggle("menu-open", open);
    behind.forEach((el) => { if (el) el.inert = open; });
    if (open) { const first = $("#menu a"); if (first) first.focus({ preventScroll: true }); }
  };
  burger.addEventListener("click", () => setMenu(menu.hidden));
  $$("#menu a").forEach((a) => a.addEventListener("click", () => setMenu(false)));
  document.addEventListener("keydown", (e) => {
    if (menu.hidden) return;
    if (e.key === "Escape") { setMenu(false); burger.focus(); return; }
    if (e.key !== "Tab") return;
    const f = [$(".logo"), ...$$(".lang button"), burger, ...$$("#menu a")];
    const i = f.indexOf(document.activeElement);
    if (e.shiftKey && i <= 0) { e.preventDefault(); f[f.length - 1].focus(); }
    else if (!e.shiftKey && i === f.length - 1) { e.preventDefault(); f[0].focus(); }
  });
  window.matchMedia("(min-width: 1101px)").addEventListener("change", (m) => { if (m.matches && !menu.hidden) setMenu(false); });

  // modal
  $$(".arch-card").forEach((c) => c.addEventListener("click", () => openModal(c.dataset.dir)));
  modal.addEventListener("click", (e) => { if (e.target === modal || e.target.closest("[data-close]")) closeModal(); });
  modal.addEventListener("close", () => { openDir = null; document.body.style.overflow = ""; });

  // scroll-linked: header, progress, parallax
  const header = $("#header");
  const bar = $(".progress span");
  const heroU = $(".hero__u");
  const heroImg = $(".hero__img");
  const pano = $(".panorama");
  const panoImg = $(".panorama img");
  const stacked = window.matchMedia("(max-width: 759px), (max-width: 1100px) and (orientation: portrait)");
  let ticking = false;
  const onScroll = () => {
    ticking = false;
    const y = window.scrollY;
    const max = document.documentElement.scrollHeight - innerHeight;
    header.classList.toggle("is-scrolled", y > 24);
    bar.style.transform = `scaleX(${max > 0 ? y / max : 0})`;
    if (reduceMotion) return;
    if (y < innerHeight * 1.2) {
      heroU.style.setProperty("--py", `${y * 0.28}px`);
      heroImg.style.transform = `translate3d(0, ${y * 0.12}px, 0)`;
    }
    const r = pano.getBoundingClientRect();
    if (stacked.matches) panoImg.style.transform = "";
    else if (r.bottom > 0 && r.top < innerHeight) {
      const p = (r.top + r.height / 2 - innerHeight / 2) / innerHeight;
      panoImg.style.transform = `translate3d(0, ${p * -8}%, 0)`;
    }
  };
  window.addEventListener("scroll", () => { if (!ticking) { ticking = true; requestAnimationFrame(onScroll); } }, { passive: true });
  onScroll();

  // soft gold light following the cursor
  if (finePointer && !reduceMotion) {
    const glow = $(".glow");
    let tx = innerWidth / 2, ty = innerHeight / 2, x = tx, yy = ty, running = false;
    const loop = () => {
      x += (tx - x) * 0.12; yy += (ty - yy) * 0.12;
      glow.style.transform = `translate3d(${x}px, ${yy}px, 0)`;
      if (Math.abs(tx - x) + Math.abs(ty - yy) > 0.5) requestAnimationFrame(loop); else running = false;
    };
    window.addEventListener("pointermove", (e) => {
      tx = e.clientX; ty = e.clientY; glow.classList.add("on");
      if (!running) { running = true; requestAnimationFrame(loop); }
    }, { passive: true });
    document.addEventListener("pointerleave", () => glow.classList.remove("on"));
  }
});
