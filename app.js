"use strict";

const reduceMotion = window.matchMedia("(prefers-reduced-motion: reduce)").matches;
const finePointer = window.matchMedia("(hover: hover) and (pointer: fine)").matches;
const $ = (s, r = document) => r.querySelector(s);
const $$ = (s, r = document) => Array.from(r.querySelectorAll(s));

/* ---------------- i18n ---------------- */
const T = {
  uz: {
    skip: "Asosiy qismga o‘tish",
    nav_idea: "G‘oya", nav_dir: "Yo‘nalishlar", nav_strategy: "Strategiya", nav_founder: "Asoschi",
    hero_fig: "Adrasdagi faylasuf · marmar, ipak, tun",
    hero_eyebrow: "Ta’lim ekotizimi · O‘zbekiston → Markaziy Osiyo",
    hero_l1: "Ko‘proq bil.", hero_l2: "Chuqurroq o‘yla.", hero_l3: "O‘zingnikini yarat.",
    hero_lead: "Sun’iy intellekt, dasturlash, tillar, matematika va sog‘lom tana — senga moslashadigan yagona tizimda. O‘zbekistonda oflayn, butun MDH bo‘ylab onlayn.",
    hero_cta1: "Yo‘nalishlarni ko‘rish", hero_cta2: "Uknow AI kanali",
    fact1_t: "Oflayn", fact1_d: "O‘zbekistonda", fact2_t: "Onlayn", fact2_d: "butun MDH bo‘ylab", fact3_t: "Yo‘l", fact3_d: "aynan sen uchun",
    idea_eyebrow: "G‘oya",
    idea_title: " — bu <em>sen.</em>",
    idea_p1: "Nom kursdan ham, platformadan ham boshlanmaydi. U o‘qiyotgan insondan boshlanadi.",
    idea_p2: "Bu yerda sertifikatni shunchaki yig‘ish uchun o‘qimaydi. Bilim o‘zingnikini qilish uchun kerak: sayt, bot, tadqiqot, karyera, yillar davomida saqlanadigan odat. Shuning uchun «hamma narsa haqida» ma’ruzalar kamroq, natija beradigan amaliyot ko‘proq.",
    p1_t: "Avval amaliyot", p1_d: "Nazariya kerak. Lekin tushunish qo‘l bilan qilganda va haqiqiy vazifada xato qilganda keladi.",
    p2_t: "Sening yo‘ling", p2_d: "Sur’at, qiyinlik va mazmun senga moslashadi. Yangi boshlovchi va tajribali odam bir xil dastur bo‘yicha yurmasligi kerak.",
    p3_t: "Iste’mol emas, yaratish", p3_d: "Maqsad — darsni oxirigacha ko‘rish emas. Maqsad — ko‘rsatish, ishga tushirish yoki sotish mumkin bo‘lgan narsa yaratish.",
    ai_fig: "Qo‘l va chip · yangi asbob",
    ai_eyebrow: "Flagman", status_live: "Allaqachon ishlayapti", status_dev: "Ishlab chiqilmoqda",
    ai_lead: "Sun’iy intellekt — o‘rganish uchun navbatdagi mavzu emas. Bu yangi ish quroli. Uning imkoniyatlarini tushunish, vazifani to‘g‘ri qo‘yish va u bilan haqiqiy yechimlar yaratish muhim.",
    l1_t: "Shaxsiylashtirish", l1_d: "Neyrotarmoqni o‘z vazifalaring, uslubing va kontekstingga moslash — u qidiruv tizimi emas, yordamchi bo‘lsin.",
    l2_t: "Vazifa qo‘yish", l2_d: "Umumiy gaplar emas, natija oladigan qilib yozish. Prompt — bu ko‘nikma.",
    l3_t: "Avtomatlashtirish", l3_d: "Saytlar, botlar, ish jarayonlari. Rutinani model bajaradi, inson boshqaradi.",
    l4_t: "AI-muhandis darajasi", l4_d: "Ishning katta qismini neyrotarmoqlarga topshirish: mahsulotlardan o‘quv va ilmiy vazifalargacha.",
    ai_cta: "Kanalni ochish", ai_note: "Yangiliklar, tahlillar, promptlar va amaliyot — yangi boshlovchilar va oldinga ketayotganlar uchun.",
    dir_eyebrow: "Yo‘nalishlar",
    dir_title: "Bitta tizimga <em>beshta eshik.</em>",
    dir_lead: "Har bir yo‘nalish — o‘z sur’atiga ega alohida yo‘l. Hozir hammasi ishlab chiqilmoqda: dasturlar tayyorlanmoqda, sanalar ko‘rsatadigan narsa bo‘lganda paydo bo‘ladi.",
    code_t: "Dasturlash", code_s: "Birinchi qatordan odamlar foydalanadigan mahsulotgacha.",
    de_t: "Nemis tili", de_s: "Nemis tilli muhitda o‘qish, ish va hayot.",
    en_t: "Ingliz tili", en_s: "Global bilim va muloqot kaliti.",
    math_t: "Matematika", math_s: "Muhandislik, kod va AI uchun qat’iy fikrlash.",
    body_t: "Mashg‘ulot va salomatlik", body_s: "Bilimga asoslangan kuch va odatlar.",
    more: "Batafsil",
    st_eyebrow: "Strategiya",
    st_title: "Bitta maqsad. <em>Unga ikki qadam.</em>",
    st_method: "Usul",
    st_s1_k: "Boshlanish nuqtasi", st_s1_t: "O‘zbekiston", st_s1_d: "Uyda ishonchli start: birinchi dasturlar, birinchi o‘quvchilar, halol fikr-mulohaza va formatlarni sinash.",
    st_s2_k: "Kengayish", st_s2_t: "Markaziy Osiyo", st_s2_d: "Model ishlaganda u chegaradan chiqadi: butun mintaqa va MDHdagi rusiyzabon auditoriyaga.",
    st_goal: "Maqsad", st_goal_t: "Ochiq va qulay ta’lim ekotizimi",
    st_goal_d: "Talabalar va o‘sishni xohlagan har bir inson uchun resurs. Kurslar to‘plami emas — bilim, amaliyot va odamlar bir-biriga bog‘langan muhit.",
    st_goal_k: "Integratsiya salohiyati",
    chip1: "Maktablar", chip2: "Kollejlar", chip3: "Universitetlar", chip4: "Magistratura",
    st_note: "Bu uzoq muddatli qarash. Bosqichlar va muddatlar loyiha rivojlangani sari aniqlashtiriladi.",
    pano_eyebrow: "Biz qayerdanmiz", pano_title: "Start — <em>O‘zbekiston.</em><br />Ufq — butun Markaziy Osiyo.", pano_fig: "Registon kechasi",
    f_eyebrow: "Asoschi", f_name: "Temur Ismoilov",
    f_role: "Larinum · FarDTU talabasi, «Sun’iy intellekt» yo‘nalishi",
    f_quote: "«Men navbatdagi kursni emas, o‘z ta’lim ekotizimimni yaratmoqchiman — insonga o‘qish, o‘sish va yangi narsa yaratishga yordam beradigan resursni».",
    f_text: "Temur o‘qishni Uknow va o‘z mahsulotlari ustidagi ish bilan birga olib boradi. Uni sun’iy intellekt, dasturlash va marketing qiziqtiradi — va har doim ma’lumotni shunchaki iste’mol qiluvchi emas, yaratuvchi sifatida.",
    f_v1: "Fikrlash", f_v2: "Intizom", f_v3: "Yaratish",
    faq_eyebrow: "Savollar", faq_title: "Asosiysi <em>qisqacha.</em>",
    q1: "Yo‘nalishlar qachon boshlanadi?", a1: "Uknow AI allaqachon Telegram-kanal formatida ishlayapti. Qolgan yo‘nalishlar ishlab chiqilmoqda. Sanalar dasturlar tayyor bo‘lganda e’lon qilinadi, undan oldin emas.",
    q2: "Bu onlaynmi yoki oflayn?", a2: "Ikkalasi ham. Oflayn — O‘zbekistonda, jonli darslar bor joylarda. Onlayn — butun MDH bo‘ylab, jumladan O‘zbekistonda, istalgan shahardan.",
    q3: "Men umuman yangi boshlovchiman. Menga mos keladimi?", a3: "Ha. Yo‘l sening darajangdan quriladi: birinchi qadamlardan tortib, ishonchli ishlayotganlar uchun vazifalargacha.",
    q4: "Start haqida birinchi bo‘lib qanday bilaman?", a4: "Telegramda @Uknow_AI ga obuna bo‘l. Barcha yo‘nalishlar bo‘yicha yangiliklar o‘sha yerda chiqadi.",
    cta_eyebrow: "Keyingi qadam", cta_title: "Bugun <em>boshla.</em>",
    cta_lead: "Uknow AI kanali — ekotizimning allaqachon ishlayotgan qismi. O‘sha kechning o‘zida qo‘llash mumkin bo‘lgan tahlillar, promptlar va amaliyot.",
    footer_about: "O‘zbekistondan ta’lim ekotizimi. AI, kod, tillar, matematika va tana.",
    modal_cta: "Start haqida Telegramda bilish", modal_note: "Dastur tarkibi hali shakllanmoqda.",
    idea_fig: "Kintsugi: oltin bilan to‘ldirilgan yoriqlar. Xatolar ham tajriba.", road_fig: "Usul · Ipak yo‘li",
    f_fig: "Yangi zamon talabasi · obraz", faq_fig: "Mutafakkir · atrofida neyrotarmoq", cta_fig: "Elchi · signal yuborildi",
    doc_title: "Uknow — ko‘proq bil, o‘zingnikini yarat",
  },
  en: {
    skip: "Skip to content",
    nav_idea: "Idea", nav_dir: "Directions", nav_strategy: "Strategy", nav_founder: "Founder",
    hero_fig: "Philosopher in adras · marble, silk, night",
    hero_eyebrow: "Learning ecosystem · Uzbekistan → Central Asia",
    hero_l1: "Know more.", hero_l2: "Think deeper.", hero_l3: "Build your own.",
    hero_lead: "AI, code, languages, maths and the body — in one system that adapts to you. In person in Uzbekistan, online across the CIS.",
    hero_cta1: "See directions", hero_cta2: "Uknow AI channel",
    fact1_t: "In person", fact1_d: "in Uzbekistan", fact2_t: "Online", fact2_d: "across the CIS", fact3_t: "A path", fact3_d: "built for you",
    idea_eyebrow: "Idea",
    idea_title: " — is <em>you.</em>",
    idea_p1: "The name doesn’t start with a course or a platform. It starts with the person who learns.",
    idea_p2: "Nobody here collects certificates for the sake of it. Knowledge is for making your own thing: a website, a bot, a study, a career, a habit that lasts for years. So fewer lectures “about everything” and more practice that ends with something that works.",
    p1_t: "Practice before theory", p1_d: "Theory matters. But understanding comes when you build with your hands and fail on a real task.",
    p2_t: "Your own path", p2_d: "Pace, difficulty and content adapt to you. A beginner and someone experienced shouldn’t follow the same programme.",
    p3_t: "Create, don’t just consume", p3_d: "The goal isn’t to finish a video. It’s to make something you can show, launch or sell.",
    ai_fig: "Hand and chip · a new tool",
    ai_eyebrow: "Flagship", status_live: "Live now", status_dev: "In development",
    ai_lead: "AI isn’t just another subject to study. It’s a new working tool. What matters is knowing what it can do, setting tasks well and building real solutions with it.",
    l1_t: "Personalisation", l1_d: "Tune a model to your tasks, style and context so it becomes an assistant, not a search engine.",
    l2_t: "Setting tasks", l2_d: "Write so you get results, not vague answers. Prompting is a skill.",
    l3_t: "Automation", l3_d: "Websites, bots, workflows. The model handles the routine, the human is in charge.",
    l4_t: "AI engineer level", l4_d: "Delegate most of the work to models: from products to study and research tasks.",
    ai_cta: "Open the channel", ai_note: "News, breakdowns, prompts and practice — for beginners and for those going further.",
    dir_eyebrow: "Directions",
    dir_title: "Five doors <em>into one system.</em>",
    dir_lead: "Each direction is its own path with its own pace. All of them are in development: programmes are being built, and dates will appear when there is something to show.",
    code_t: "Programming", code_s: "From the first line to a product people actually use.",
    de_t: "German", de_s: "Study, work and life in a German-speaking world.",
    en_t: "English", en_s: "The key to global knowledge and communication.",
    math_t: "Mathematics", math_s: "Rigorous thinking for engineering, code and AI.",
    body_t: "Training & health", body_s: "Strength and habits built on knowledge.",
    more: "Details",
    st_eyebrow: "Strategy",
    st_title: "One goal. <em>Two steps to it.</em>",
    st_method: "Method",
    st_s1_k: "Starting point", st_s1_t: "Uzbekistan", st_s1_d: "A confident start at home: first programmes, first students, honest feedback and testing formats.",
    st_s2_k: "Expansion", st_s2_t: "Central Asia", st_s2_d: "Once the model works, it crosses borders: to the whole region and the Russian-speaking audience of the CIS.",
    st_goal: "Goal", st_goal_t: "An accessible learning ecosystem",
    st_goal_d: "A resource for students and anyone who wants to grow. Not a pile of courses, but an environment where knowledge, practice and people are connected.",
    st_goal_k: "Integration potential",
    chip1: "Schools", chip2: "Colleges", chip3: "Universities", chip4: "Master’s",
    st_note: "This is a long-term vision. Stages and timelines will be refined as the project grows.",
    pano_eyebrow: "Where we’re from", pano_title: "Start — <em>Uzbekistan.</em><br />Horizon — all of Central Asia.", pano_fig: "Registan at night",
    f_eyebrow: "Founder", f_name: "Timur Ismailov",
    f_role: "Larinum · student at Fergana State Technical University, Artificial Intelligence",
    f_quote: "“I don’t want to build another course. I want my own learning ecosystem — a resource that helps people learn, grow and create something new.”",
    f_text: "Timur combines his studies with building Uknow and his own products. He’s into AI, programming and marketing — always more as someone who creates than someone who just consumes information.",
    f_v1: "Thinking", f_v2: "Discipline", f_v3: "Creation",
    faq_eyebrow: "Questions", faq_title: "The essentials, <em>briefly.</em>",
    q1: "When do the directions start?", a1: "Uknow AI already works as a Telegram channel. The other directions are in development. Dates will be announced when the programmes are ready, not before.",
    q2: "Is it online or in person?", a2: "Both. In person — in Uzbekistan, where live classes are available. Online — across the CIS, including Uzbekistan, from any city.",
    q3: "I’m a complete beginner. Is this for me?", a3: "Yes. The path is built from your level: from first steps to tasks for people who already work confidently.",
    q4: "How do I hear about the launch first?", a4: "Subscribe to @Uknow_AI on Telegram. News about every direction will appear there.",
    cta_eyebrow: "Next step", cta_title: "Start <em>today.</em>",
    cta_lead: "The Uknow AI channel is the part of the ecosystem that already works. Breakdowns, prompts and practice you can apply the same evening.",
    footer_about: "A learning ecosystem from Uzbekistan. AI, code, languages, maths and the body.",
    modal_cta: "Get launch news on Telegram", modal_note: "The programme is still taking shape.",
    idea_fig: "Kintsugi: cracks filled with gold. Mistakes are experience too.", road_fig: "Method · the Silk Road",
    f_fig: "A student of the new age · an image", faq_fig: "The thinker · a neural network around him", cta_fig: "The messenger · signal sent",
    doc_title: "Uknow — know more, build your own",
  },
};

const DIRS = {
  ru: {
    code: { n: "01 / CODE", t: "Программирование", lead: "От первой строки до продукта, которым пользуются.",
      text: "Начинаем с логики: как думает компьютер и как разбить задачу на шаги. Дальше — язык, проекты и ошибки, которые учат больше учебника. В конце — цифровой продукт, который не стыдно показать.",
      list: ["Алгоритмическое мышление и основы", "Веб и первые собственные проекты", "ИИ-инструменты в работе с кодом", "Портфолио из настоящих задач"] },
    de: { n: "02 / DE", t: "Немецкий язык", lead: "Язык для учёбы, работы и жизни в немецкоязычной среде.",
      text: "Германия, Австрия, Швейцария — это университеты, стажировки и работа. Немецкий здесь не ради оценки, а ради конкретной цели: поступить, устроиться, переехать или просто свободно говорить.",
      list: ["Грамматика без страха", "Живая разговорная речь", "Язык под учёбу и работу", "Темп под твою цель"] },
    en: { n: "03 / EN", t: "Английский язык", lead: "Ключ к глобальным знаниям и общению.",
      text: "Документация, исследования, сильные курсы и новости ИИ чаще всего выходят на английском. Учим так, чтобы им пользоваться: читать, говорить, писать, а не сдавать тест ради теста.",
      list: ["Чтение профессиональных текстов", "Разговорная практика", "Английский для IT и ИИ", "Путь к международному образованию"] },
    math: { n: "04 / MATH", t: "Математика", lead: "Строгое мышление — фундамент для инженерии, кода и ИИ.",
      text: "Логика, алгебра, анализ. Без зубрёжки формул — с пониманием, откуда они берутся и где пригодятся: в программировании, машинном обучении, инженерных задачах.",
      list: ["Логика и доказательства", "Алгебра и функции", "Математический анализ", "Математика для ИИ"] },
    body: { n: "05 / BODY", t: "Тренировки и здоровье", lead: "Голова работает лучше, когда тело в порядке.",
      text: "Сила, выносливость, питание и восстановление. Привычки строятся на знаниях, а не на мотивационных роликах, и без обещаний быстрых результатов.",
      list: ["Силовые и функциональные тренировки", "Питание без крайностей", "Сон и восстановление", "Привычки, которые держатся"] },
  },
  uz: {
    code: { n: "01 / CODE", t: "Dasturlash", lead: "Birinchi qatordan odamlar foydalanadigan mahsulotgacha.",
      text: "Mantiqdan boshlaymiz: kompyuter qanday o‘ylaydi va vazifani qadamlarga qanday bo‘lish kerak. Keyin — til, loyihalar va darslikdan ko‘ra ko‘proq o‘rgatadigan xatolar. Oxirida — ko‘rsatishdan uyalmaydigan raqamli mahsulot.",
      list: ["Algoritmik fikrlash va asoslar", "Veb va birinchi shaxsiy loyihalar", "Kod bilan ishlashda AI vositalari", "Haqiqiy vazifalardan portfolio"] },
    de: { n: "02 / DE", t: "Nemis tili", lead: "Nemis tilli muhitda o‘qish, ish va hayot uchun til.",
      text: "Germaniya, Avstriya, Shveytsariya — bu universitetlar, amaliyotlar va ish. Nemis tili bu yerda baho uchun emas, aniq maqsad uchun: o‘qishga kirish, ishga joylashish, ko‘chib o‘tish yoki shunchaki erkin gapirish.",
      list: ["Qo‘rquvsiz grammatika", "Jonli so‘zlashuv", "O‘qish va ish uchun til", "Maqsadingga mos sur’at"] },
    en: { n: "03 / EN", t: "Ingliz tili", lead: "Global bilim va muloqot kaliti.",
      text: "Hujjatlar, tadqiqotlar, kuchli kurslar va AI yangiliklari ko‘pincha ingliz tilida chiqadi. Undan foydalanish uchun o‘rgatamiz: o‘qish, gapirish, yozish — test uchun test topshirish emas.",
      list: ["Professional matnlarni o‘qish", "So‘zlashuv amaliyoti", "IT va AI uchun ingliz tili", "Xalqaro ta’limga yo‘l"] },
    math: { n: "04 / MATH", t: "Matematika", lead: "Qat’iy fikrlash — muhandislik, kod va AI poydevori.",
      text: "Mantiq, algebra, analiz. Formulalarni yodlamasdan — ular qayerdan kelib chiqishi va qayerda kerak bo‘lishini tushunib: dasturlashda, mashinali o‘qitishda, muhandislik vazifalarida.",
      list: ["Mantiq va isbotlar", "Algebra va funksiyalar", "Matematik analiz", "AI uchun matematika"] },
    body: { n: "05 / BODY", t: "Mashg‘ulot va salomatlik", lead: "Tana tartibda bo‘lsa, bosh yaxshiroq ishlaydi.",
      text: "Kuch, chidamlilik, ovqatlanish va tiklanish. Odatlar motivatsion videolarga emas, bilimga asoslanadi — tez natija va’dalarisiz.",
      list: ["Kuch va funksional mashg‘ulotlar", "Haddan oshmasdan ovqatlanish", "Uyqu va tiklanish", "Saqlanib qoladigan odatlar"] },
  },
  en: {
    code: { n: "01 / CODE", t: "Programming", lead: "From the first line to a product people actually use.",
      text: "We start with logic: how a computer thinks and how to break a task into steps. Then a language, projects and the mistakes that teach more than any textbook. At the end, a digital product you’re proud to show.",
      list: ["Algorithmic thinking and the basics", "The web and your first projects", "AI tools for working with code", "A portfolio of real tasks"] },
    de: { n: "02 / DE", t: "German", lead: "A language for study, work and life in a German-speaking world.",
      text: "Germany, Austria, Switzerland mean universities, internships and jobs. German here isn’t about grades but about a clear goal: get admitted, get hired, move, or simply speak freely.",
      list: ["Grammar without fear", "Real spoken language", "German for study and work", "A pace that fits your goal"] },
    en: { n: "03 / EN", t: "English", lead: "The key to global knowledge and communication.",
      text: "Documentation, research, strong courses and AI news usually come out in English first. We teach it so you can use it — read, speak, write — not to pass a test for its own sake.",
      list: ["Reading professional texts", "Speaking practice", "English for IT and AI", "A path to international education"] },
    math: { n: "04 / MATH", t: "Mathematics", lead: "Rigorous thinking is the foundation for engineering, code and AI.",
      text: "Logic, algebra, analysis. No memorising formulas — understanding where they come from and where they’re useful: in programming, machine learning and engineering.",
      list: ["Logic and proofs", "Algebra and functions", "Calculus and analysis", "Maths for AI"] },
    body: { n: "05 / BODY", t: "Training & health", lead: "The mind works better when the body is in shape.",
      text: "Strength, endurance, nutrition and recovery. Habits built on knowledge, not motivational videos — and no promises of quick results.",
      list: ["Strength and functional training", "Nutrition without extremes", "Sleep and recovery", "Habits that stick"] },
  },
};

const RU = {};
let lang = "ru";

function captureRussian() {
  $$("[data-i18n]").forEach((el) => {
    const k = el.dataset.i18n;
    if (!(k in RU)) RU[k] = el.innerHTML;
  });
  RU.modal_note = "Состав программы ещё формируется.";
  RU.doc_title = document.title;
}

function t(key) {
  const dict = lang === "ru" ? RU : T[lang];
  return (dict && dict[key]) ?? RU[key] ?? "";
}

function applyLang(next) {
  lang = T[next] || next === "ru" ? next : "ru";
  document.documentElement.lang = lang;
  document.title = t("doc_title");
  $$("[data-i18n]").forEach((el) => {
    const v = t(el.dataset.i18n);
    if (v) el.innerHTML = v;
  });
  $$(".lang button").forEach((b) => b.setAttribute("aria-pressed", String(b.dataset.lang === lang)));
  try { localStorage.setItem("uknow-lang", lang); } catch (_) { /* private mode */ }
  if (openDir) fillModal(openDir);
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
  const list = $("#modal-list");
  list.replaceChildren(...d.list.map((x) => Object.assign(document.createElement("li"), { textContent: x })));
  let note = $("#modal-note");
  if (!note) {
    note = Object.assign(document.createElement("p"), { id: "modal-note", className: "note" });
    list.after(note);
  }
  note.textContent = t("modal_note");
  const img = $("#modal-img");
  img.src = `${key}.webp`;
  img.alt = d.t;
}

function openModal(key) {
  openDir = key;
  fillModal(key);
  if (typeof modal.showModal === "function") modal.showModal();
  else modal.setAttribute("open", "");
  document.body.style.overflow = "hidden";
}

function closeModal() {
  if (modal.open && typeof modal.close === "function") modal.close();
  else modal.removeAttribute("open");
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
  if (reduceMotion) {
    el.innerHTML = TERM_LINES.map(([a, b]) => `${a}<span class="${b === "ok" ? "ok" : "go"}">${b}</span>`).join("\n");
    return;
  }
  let line = 0, ch = 0, timer = 0;
  const done = [];
  const tick = () => {
    const [txt, tag] = TERM_LINES[line];
    ch++;
    const cur = txt.slice(0, ch);
    el.innerHTML = [...done, cur + (ch >= txt.length && tag ? `<span class="${tag === "ok" ? "ok" : "go"}">${tag}</span>` : "")].join("\n");
    if (ch < txt.length) { timer = setTimeout(tick, 28 + Math.random() * 40); return; }
    done.push(el.innerHTML.split("\n").pop());
    line++; ch = 0;
    if (line < TERM_LINES.length) timer = setTimeout(tick, 380);
    else timer = setTimeout(() => { done.length = 0; line = 0; tick(); }, 4200);
  };
  const io = new IntersectionObserver((es) => {
    es.forEach((e) => { if (e.isIntersecting && !timer) tick(); });
  }, { threshold: 0.3 });
  io.observe(el.closest(".term"));
}

/* ---------------- init ---------------- */
document.addEventListener("DOMContentLoaded", () => {
  captureRussian();
  let saved = null;
  try { saved = localStorage.getItem("uknow-lang"); } catch (_) { /* ignore */ }
  if (saved && saved !== "ru") applyLang(saved);

  $$(".lang button").forEach((b) => b.addEventListener("click", () => applyLang(b.dataset.lang)));
  $("#year").textContent = String(new Date().getFullYear());
  const term = $("#term");
  if (term) runTerminal(term);

  // hero intro
  requestAnimationFrame(() => requestAnimationFrame(() => document.body.classList.add("loaded")));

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
    }, { rootMargin: "0px 0px -8% 0px", threshold: 0.12 });
    reveals.forEach((el) => io.observe(el));
  } else {
    reveals.forEach((el) => el.classList.add("in"));
  }

  // active nav
  const links = $$(".nav a");
  const spy = new IntersectionObserver((entries) => {
    entries.forEach((e) => {
      if (!e.isIntersecting) return;
      links.forEach((a) => a.classList.toggle("is-active", a.getAttribute("href") === `#${e.target.id}`));
    });
  }, { rootMargin: "-45% 0px -50% 0px" });
  ["idea", "ai", "directions", "strategy", "founder"].forEach((id) => { const s = document.getElementById(id); if (s) spy.observe(s); });

  // menu
  const burger = $(".burger");
  const menu = $("#menu");
  const setMenu = (open) => {
    burger.setAttribute("aria-expanded", String(open));
    menu.hidden = !open;
    document.body.style.overflow = open ? "hidden" : "";
  };
  burger.addEventListener("click", () => setMenu(menu.hidden));
  $$("#menu a").forEach((a) => a.addEventListener("click", () => setMenu(false)));
  document.addEventListener("keydown", (e) => { if (e.key === "Escape" && !menu.hidden) { setMenu(false); burger.focus(); } });
  window.matchMedia("(min-width: 1101px)").addEventListener("change", (m) => { if (m.matches) setMenu(false); });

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
    if (r.bottom > 0 && r.top < innerHeight) {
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

