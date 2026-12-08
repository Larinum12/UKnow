/* UKnow — vanilla JS interactions. Configure FORM_ENDPOINT before collecting leads. */
const FORM_ENDPOINT = ""; // Example: "https://formspree.io/f/your-form-id" or your own API endpoint.

const translations = {
  ru: {
    nav_directions: "Направления", nav_philosophy: "Философия", nav_founder: "Основатель", nav_about: "О проекте",
    hero_eyebrow: "ОБРАЗОВАТЕЛЬНАЯ ЭКОСИСТЕМА · 01", hero_title_a: "Знание — это", hero_title_b: "начало.", hero_title_c: "Действие — результат.",
    hero_description: "UKnow объединяет фундаментальные знания и навыки будущего. Изучай, создавай, развивайся — и превращай интеллект в реальные возможности.",
    hero_cta_primary: "Исследовать направления", hero_cta_secondary: "Узнать философию", fact_directions: "направлений", fact_philosophy: "общая философия", fact_opportunities: "возможностей",
    hero_image_caption: "МЫСЛИТЬ. СОЗДАВАТЬ. РАСТИ.", hero_floating_label: "Путь начинается<br>с вопроса", hero_bottom_left: "УЗБЕКИСТАН — ТОЧКА ОТСЧЁТА", scroll_label: "ПРОКРУТИ, ЧТОБЫ ИССЛЕДОВАТЬ",
    directions_eyebrow: "ОБЛАСТИ РАЗВИТИЯ · 02", directions_title: "Выбери свой <span>вектор.</span>", directions_intro: "Шесть направлений — от технологий до языков и физического развития. Выбери область, в которой хочешь перейти от интереса к навыку.",
    status_soon: "СКОРО ЗАПУСК УРОКОВ", ai_kicker: "ИНТЕЛЛЕКТУАЛЬНЫЕ ТЕХНОЛОГИИ", ai_short: "Нейросети, промпт-инжиниринг и AI-разработка. Учись превращать искусственный интеллект в практический инструмент.",
    coding_title: "Программирование", coding_short: "От первых строк кода до работающих цифровых продуктов.", health_title: "Тренировки и здоровье", health_short: "Физическая форма, питание, восстановление и дисциплина.",
    english_title: "Английский язык", english_short: "Уверенная коммуникация и доступ к международным возможностям.", german_title: "Немецкий язык", german_short: "Язык для образования, карьеры и общения в немецкоязычной среде.",
    russian_title: "Русский язык", russian_short: "Грамотная речь, ясное письмо и сильная коммуникация.", card_explore: "Изучить направление", directions_note: "Нажми на карточку, чтобы увидеть описание и оставить заявку.",
    philosophy_image_label: "ФОРМА И МЫСЛЬ", quote_text: "Знание обретает силу, когда становится действием.", quote_source: "ПРИНЦИП UKNOW",
    philosophy_eyebrow: "ПРИНЦИПЫ ПРОЕКТА · 03", philosophy_title: "Вечная мудрость.<br><span>Новый горизонт.</span>",
    philosophy_p1: "Технологии меняются. Способность думать, задавать вопросы и понимать мир остаётся фундаментом любого развития.",
    philosophy_p2: "UKnow соединяет классическое стремление к знаниям с практическими навыками современности. Наша цель — не просто передавать информацию, а помогать применять её в реальной жизни.",
    principle_1_title: "Фундаментальность", principle_1_text: "Понимать принципы, а не заучивать ответы.", principle_2_title: "Практика", principle_2_text: "Проверять знания действием и результатом.", principle_3_title: "Самостоятельность", principle_3_text: "Развивать способность учиться на протяжении жизни.",
    founder_eyebrow: "ОСНОВАТЕЛЬ И МАСШТАБ · 04", founder_title: "Идея, у которой<br><span>есть направление.</span>", founder_intro: "UKnow основан Тимуром Исмаиловым (Larinum). Проект начинается в Узбекистане и ориентирован на развитие доступного современного образования в Центральной Азии.",
    founder_label: "ОСНОВАТЕЛЬ UKNOW", founder_mission_index: "МИССИЯ ПРОЕКТА / 001", founder_statement: "Миссия UKnow — создать среду, в которой знания становятся инструментом для самостоятельной жизни, работы и созидания.", founder_mission_caption: "ИДЕЯ UKNOW",
    roadmap_title: "ВЕКТОР РАЗВИТИЯ", roadmap_start_tag: "ЭТАП 01 · СТАРТ", roadmap_start: "Узбекистан", roadmap_start_desc: "Создание и развитие проекта.", roadmap_future_tag: "ЭТАП 02 · МАСШТАБ", roadmap_future: "Центральная Азия", roadmap_future_desc: "Расширение образовательной экосистемы.",
    closing_eyebrow: "СЛЕДУЮЩИЙ ШАГ · 05", closing_title: "Начни с вопроса.<br><span>Продолжи действием.</span>", closing_text: "Выбери направление, которое поможет тебе двигаться дальше.", closing_button: "Найти своё направление",
    footer_tagline: "Знания, которые превращаются в возможности.", footer_explore: "ИССЛЕДОВАТЬ", footer_follow: "СЛЕДИТЬ", footer_rights: "ВСЕ ПРАВА ЗАЩИЩЕНЫ.",
    dialog_program: "ЧТО БУДЕТ В ПРОГРАММЕ", dialog_interest: "ЕСТЬ ИНТЕРЕС К НАПРАВЛЕНИЮ?", dialog_form_intro: "Оставь контакт — сообщим о старте и подробностях программы.", form_name: "Твоё имя", form_name_placeholder: "Имя", form_contact: "Telegram или email", form_contact_placeholder: "@username или email", form_consent: "Согласен(на) на связь по оставленным контактам.", form_submit: "Оставить заявку", form_note: "Форма подключается к серверу после настройки адреса приёма заявок. До этого текст заявки можно скопировать.",
    application_title: "Заявка в UKnow", application_course: "Направление", application_name: "Имя", application_contact: "Контакт", application_language: "Язык сайта",
    form_success_local: "Текст заявки скопирован. Отправка на сервер пока не настроена — передай этот текст команде проекта.", form_success_remote: "Заявка отправлена. Спасибо за интерес к UKnow.", form_error: "Не удалось отправить заявку. Проверь соединение или попробуй позже.", form_copy_error: "Не удалось автоматически скопировать текст. Попробуй ещё раз или скопируй данные вручную.",
    general_title: "Связаться с UKnow", general_description: "Оставь свои контакты, чтобы команда проекта могла связаться с тобой по поводу направлений и запуска занятий.", general_topics: ["Информация о направлениях", "Новости о запуске занятий", "Ответы на вопросы"]
  },
  uz: {
    nav_directions: "Yo‘nalishlar", nav_philosophy: "Falsafa", nav_founder: "Asoschi", nav_about: "Loyiha haqida",
    hero_eyebrow: "YANGI AVLOD TA’LIM EKOTIZIMI · 01", hero_title_a: "Bilim — bu", hero_title_b: "boshlanish.", hero_title_c: "Harakat — natija.",
    hero_description: "UKnow fundamental bilimlar va kelajak ko‘nikmalarini birlashtiradi. O‘rgan, yarat, rivojlan — va tafakkuringni haqiqiy imkoniyatlarga aylantir.",
    hero_cta_primary: "Yo‘nalishlarni ko‘rish", hero_cta_secondary: "Falsafa bilan tanishish", fact_directions: "yo‘nalish", fact_philosophy: "umumiy falsafa", fact_opportunities: "imkoniyat",
    hero_image_caption: "FIKRLA. YARAT. RIVOJLAN.", hero_floating_label: "Yo‘l savoldan<br>boshlanadi", hero_bottom_left: "O‘ZBEKISTON — BOSHLANISH NUQTASI", scroll_label: "KO‘RISH UCHUN PASTGA TUSH",
    directions_eyebrow: "RIVOJLANISH SOHALARI · 02", directions_title: "O‘z <span>yo‘nalishingni</span> tanla.", directions_intro: "Texnologiyalardan tillar va jismoniy rivojlanishgacha bo‘lgan olti yo‘nalish. Qiziqishni amaliy ko‘nikmaga aylantiradigan sohani tanla.",
    status_soon: "DARSLAR TEZ ORADA BOSHLANADI", ai_kicker: "INTELLEKTUAL TEXNOLOGIYALAR", ai_short: "Neyron tarmoqlar, prompt-injiring va AI-ishlanmalar. Sun’iy intellektni amaliy vositaga aylantirishni o‘rgan.",
    coding_title: "Dasturlash", coding_short: "Ilk kod satrlaridan ishlaydigan raqamli mahsulotlargacha.", health_title: "Mashg‘ulot va salomatlik", health_short: "Jismoniy forma, ovqatlanish, tiklanish va intizom.",
    english_title: "Ingliz tili", english_short: "Ishonchli muloqot va xalqaro imkoniyatlarga yo‘l.", german_title: "Nemis tili", german_short: "Ta’lim, karyera va nemis tilidagi muhitda muloqot uchun til.",
    russian_title: "Rus tili", russian_short: "Savodli nutq, ravon yozish va samarali muloqot.", card_explore: "Yo‘nalishni o‘rganish", directions_note: "Tavsifni ko‘rish va ariza qoldirish uchun kartani bosing.",
    philosophy_image_label: "SHAKL VA TAFAKKUR", quote_text: "Bilim amaliy harakatga aylanganda kuchga ega bo‘ladi.", quote_source: "UKNOW TAMOYILI",
    philosophy_eyebrow: "LOYIHA TAMOYILLARI · 03", philosophy_title: "Abadiy donolik.<br><span>Yangi ufq.</span>",
    philosophy_p1: "Texnologiyalar o‘zgaradi. Fikrlash, savol berish va dunyoni anglash qobiliyati esa har qanday rivojlanishning asosi bo‘lib qoladi.",
    philosophy_p2: "UKnow bilimga bo‘lgan klassik intilishni zamonaviy amaliy ko‘nikmalar bilan birlashtiradi. Maqsadimiz — shunchaki ma’lumot berish emas, balki uni hayotda qo‘llashga yordam berish.",
    principle_1_title: "Asosiy bilimlar", principle_1_text: "Javoblarni yodlash emas, tamoyillarni tushunish.", principle_2_title: "Amaliyot", principle_2_text: "Bilimni harakat va natija orqali tekshirish.", principle_3_title: "Mustaqillik", principle_3_text: "Umr davomida o‘rganish qobiliyatini rivojlantirish.",
    founder_eyebrow: "ASOSCHI VA KO‘LAM · 04", founder_title: "Yo‘nalishga ega<br><span>bo‘lgan g‘oya.</span>", founder_intro: "UKnow loyihasiga Timur Ismoilov (Larinum) asos solgan. Loyiha O‘zbekistonda boshlanadi va Markaziy Osiyoda zamonaviy ta’limni rivojlantirishni maqsad qiladi.",
    founder_label: "UKNOW ASOSCHISI", founder_mission_index: "LOYIHA MISSIYASI / 001", founder_statement: "UKnow missiyasi — bilim mustaqil hayot, mehnat va ijod uchun vositaga aylanadigan muhit yaratish.", founder_mission_caption: "UKNOW G‘OYASI",
    roadmap_title: "RIVOJLANISH YO‘NALISHI", roadmap_start_tag: "1-BOSQICH · START", roadmap_start: "O‘zbekiston", roadmap_start_desc: "Loyihani yaratish va rivojlantirish.", roadmap_future_tag: "2-BOSQICH · KENGAYISH", roadmap_future: "Markaziy Osiyo", roadmap_future_desc: "Ta’lim ekotizimini kengaytirish.",
    closing_eyebrow: "KEYINGI QADAM · 05", closing_title: "Savoldan boshla.<br><span>Harakat bilan davom et.</span>", closing_text: "Oldinga siljishingga yordam beradigan yo‘nalishni tanla.", closing_button: "O‘z yo‘nalishingni top",
    footer_tagline: "Imkoniyatlarga aylanadigan bilimlar.", footer_explore: "O‘RGANISH", footer_follow: "KUZATISH", footer_rights: "BARCHA HUQUQLAR HIMOYALANGAN.",
    dialog_program: "DASTURDA NIMALAR BO‘LADI", dialog_interest: "YO‘NALISH SIZNI QIZIQTIRADIMI?", dialog_form_intro: "Kontakt qoldiring — darslar boshlanishi va dastur haqida xabar beramiz.", form_name: "Ismingiz", form_name_placeholder: "Ism", form_contact: "Telegram yoki email", form_contact_placeholder: "@username yoki email", form_consent: "Qoldirilgan kontakt orqali bog‘lanishga roziman.", form_submit: "Ariza qoldirish", form_note: "Arizalarni qabul qilish manzili sozlangach, forma serverga ulanadi. Ungacha ariza matnini nusxalash mumkin.",
    application_title: "UKnow’ga ariza", application_course: "Yo‘nalish", application_name: "Ism", application_contact: "Kontakt", application_language: "Sayt tili",
    form_success_local: "Ariza matni nusxalandi. Serverga yuborish hali sozlanmagan — matnni loyiha jamoasiga yuboring.", form_success_remote: "Ariza yuborildi. UKnow’ga qiziqishingiz uchun rahmat.", form_error: "Arizani yuborib bo‘lmadi. Internetni tekshiring yoki keyinroq urinib ko‘ring.", form_copy_error: "Matnni avtomatik nusxalab bo‘lmadi. Ma’lumotlarni qo‘lda nusxalang.",
    general_title: "UKnow bilan bog‘lanish", general_description: "Yo‘nalishlar va darslar boshlanishi haqida bog‘lanishimiz uchun kontaktlaringizni qoldiring.", general_topics: ["Yo‘nalishlar haqida ma’lumot", "Darslar boshlanishi haqidagi yangiliklar", "Savollarga javoblar"]
  },
  en: {
    nav_directions: "Programs", nav_philosophy: "Philosophy", nav_founder: "Founder", nav_about: "About",
    hero_eyebrow: "NEXT-GENERATION LEARNING ECOSYSTEM · 01", hero_title_a: "Knowledge is the", hero_title_b: "beginning.", hero_title_c: "Action is the result.",
    hero_description: "UKnow brings fundamental knowledge together with future-ready skills. Learn, create, grow — and turn intelligence into real-world possibilities.",
    hero_cta_primary: "Explore programs", hero_cta_secondary: "Our philosophy", fact_directions: "programs", fact_philosophy: "shared philosophy", fact_opportunities: "possibilities",
    hero_image_caption: "THINK. CREATE. GROW.", hero_floating_label: "Every path starts<br>with a question", hero_bottom_left: "UZBEKISTAN — THE STARTING POINT", scroll_label: "SCROLL TO EXPLORE",
    directions_eyebrow: "FIELDS OF DEVELOPMENT · 02", directions_title: "Choose your <span>direction.</span>", directions_intro: "Six areas, from technology to languages and physical development. Choose where you want to turn curiosity into capability.",
    status_soon: "LESSONS COMING SOON", ai_kicker: "INTELLIGENT TECHNOLOGIES", ai_short: "Neural networks, prompt engineering and AI development. Learn to turn artificial intelligence into a practical tool.",
    coding_title: "Programming", coding_short: "From your first lines of code to working digital products.", health_title: "Training & health", health_short: "Fitness, nutrition, recovery and discipline.",
    english_title: "English", english_short: "Confident communication and access to global opportunities.", german_title: "German", german_short: "A language for education, careers and communication in German-speaking environments.",
    russian_title: "Russian", russian_short: "Clear speech, confident writing and effective communication.", card_explore: "Explore program", directions_note: "Select a card to read more and register your interest.",
    philosophy_image_label: "FORM AND THOUGHT", quote_text: "Knowledge becomes powerful when it turns into action.", quote_source: "THE UKNOW PRINCIPLE",
    philosophy_eyebrow: "OUR PRINCIPLES · 03", philosophy_title: "Timeless wisdom.<br><span>New horizons.</span>",
    philosophy_p1: "Technology changes. The ability to think, ask questions and understand the world remains the foundation of all progress.",
    philosophy_p2: "UKnow connects the classical pursuit of knowledge with practical skills for the modern world. Our goal is not simply to share information, but to help people use it in real life.",
    principle_1_title: "Strong foundations", principle_1_text: "Understand principles instead of memorising answers.", principle_2_title: "Practice", principle_2_text: "Test knowledge through action and results.", principle_3_title: "Independence", principle_3_text: "Build the ability to keep learning throughout life.",
    founder_eyebrow: "FOUNDER AND VISION · 04", founder_title: "An idea with<br><span>a direction.</span>", founder_intro: "UKnow was founded by Timur Ismailov (Larinum). The project starts in Uzbekistan, with a clear ambition to grow modern education across Central Asia.",
    founder_label: "FOUNDER OF UKNOW", founder_mission_index: "PROJECT MISSION / 001", founder_statement: "UKnow’s mission is to create an environment where knowledge becomes a tool for independent living, meaningful work and creation.", founder_mission_caption: "THE UKNOW IDEA",
    roadmap_title: "GROWTH ROADMAP", roadmap_start_tag: "STAGE 01 · START", roadmap_start: "Uzbekistan", roadmap_start_desc: "Building and developing the project.", roadmap_future_tag: "STAGE 02 · EXPANSION", roadmap_future: "Central Asia", roadmap_future_desc: "Expanding the learning ecosystem.",
    closing_eyebrow: "THE NEXT STEP · 05", closing_title: "Start with a question.<br><span>Continue with action.</span>", closing_text: "Choose the direction that helps you move forward.", closing_button: "Find your direction",
    footer_tagline: "Knowledge turned into possibility.", footer_explore: "EXPLORE", footer_follow: "FOLLOW", footer_rights: "ALL RIGHTS RESERVED.",
    dialog_program: "WHAT YOU WILL EXPLORE", dialog_interest: "INTERESTED IN THIS PROGRAM?", dialog_form_intro: "Leave your contact details and we’ll share launch updates and program information.", form_name: "Your name", form_name_placeholder: "Name", form_contact: "Telegram or email", form_contact_placeholder: "@username or email", form_consent: "I agree to be contacted using the details provided.", form_submit: "Register interest", form_note: "The form will send data once a submission endpoint is configured. Until then, you can copy the application text.",
    application_title: "UKnow application", application_course: "Program", application_name: "Name", application_contact: "Contact", application_language: "Site language",
    form_success_local: "Your application text has been copied. Server submission is not configured yet — share the text with the project team.", form_success_remote: "Your application has been sent. Thank you for your interest in UKnow.", form_error: "The application could not be sent. Check your connection or try again later.", form_copy_error: "Automatic copying failed. Please copy the information manually.",
    general_title: "Contact UKnow", general_description: "Leave your contact details so the team can reach you about programs and upcoming lessons.", general_topics: ["Program information", "Lesson launch updates", "Answers to your questions"]
  }
};

const courses = {
  ai: {
    kicker: { ru: "01 / ФЛАГМАНСКОЕ НАПРАВЛЕНИЕ", uz: "01 / ASOSIY YO‘NALISH", en: "01 / FLAGSHIP PROGRAM" },
    title: { ru: "YouKnow AI", uz: "YouKnow AI", en: "YouKnow AI" },
    description: {
      ru: "Практическое освоение искусственного интеллекта: от эффективной работы с нейросетями и промпт-инжиниринга до создания собственных AI-инструментов.",
      uz: "Sun’iy intellektdan amaliy foydalanish: neyron tarmoqlar va prompt-injiringdan tortib, o‘z AI-vositalaringizni yaratishgacha.",
      en: "A practical approach to artificial intelligence: from working effectively with neural networks and prompt engineering to building your own AI tools."
    },
    topics: {
      ru: ["Основы и возможности нейросетей", "Промпт-инжиниринг", "AI для учёбы и работы", "Создание AI-ассистентов и автоматизаций"],
      uz: ["Neyron tarmoqlar asoslari va imkoniyatlari", "Prompt-injiring", "O‘qish va ishda AI", "AI-assistentlar va avtomatlashtirish"],
      en: ["Neural network fundamentals", "Prompt engineering", "AI for study and work", "Building AI assistants and automations"]
    }
  },
  coding: {
    kicker: { ru: "02 / СОЗДАНИЕ ПРОДУКТОВ", uz: "02 / MAHSULOT YARATISH", en: "02 / BUILDING PRODUCTS" },
    title: { ru: "Программирование", uz: "Dasturlash", en: "Programming" },
    description: {
      ru: "Путь от логики и базовых конструкций к разработке сайтов, приложений и других цифровых продуктов.",
      uz: "Mantiq va dasturlash asoslaridan saytlar, ilovalar va boshqa raqamli mahsulotlarni yaratishgacha bo‘lgan yo‘l.",
      en: "A path from logic and core programming concepts to building websites, applications and other digital products."
    },
    topics: {
      ru: ["Логика и основы алгоритмов", "Основы веб-разработки", "Работа с кодом и инструментами", "Создание учебного проекта"],
      uz: ["Mantiq va algoritmlar asoslari", "Veb-dasturlash asoslari", "Kod va vositalar bilan ishlash", "O‘quv loyihasini yaratish"],
      en: ["Logic and algorithms", "Web development fundamentals", "Working with code and tools", "Building a learning project"]
    }
  },
  health: {
    kicker: { ru: "03 / ФИЗИЧЕСКОЕ РАЗВИТИЕ", uz: "03 / JISMONIY RIVOJLANISH", en: "03 / PHYSICAL DEVELOPMENT" },
    title: { ru: "Тренировки и здоровье", uz: "Mashg‘ulot va salomatlik", en: "Training & health" },
    description: {
      ru: "Системный подход к физической форме: грамотные тренировки, основы питания, восстановление и формирование устойчивой дисциплины.",
      uz: "Jismoniy holatga tizimli yondashuv: to‘g‘ri mashg‘ulot, ovqatlanish asoslari, tiklanish va barqaror intizom.",
      en: "A structured approach to fitness: effective training, nutrition fundamentals, recovery and sustainable discipline."
    },
    topics: {
      ru: ["Основы силовых и функциональных тренировок", "Питание и привычки", "Сон и восстановление", "Планирование нагрузки и прогресса"],
      uz: ["Kuch va funksional mashg‘ulotlar asoslari", "Ovqatlanish va odatlar", "Uyqu va tiklanish", "Yuklama va rivojlanishni rejalash"],
      en: ["Strength and functional training basics", "Nutrition and habits", "Sleep and recovery", "Planning training load and progress"]
    }
  },
  english: {
    kicker: { ru: "04 / МЕЖДУНАРОДНОЕ ОБЩЕНИЕ", uz: "04 / XALQARO MULOQOT", en: "04 / GLOBAL COMMUNICATION" },
    title: { ru: "Английский язык", uz: "Ingliz tili", en: "English" },
    description: {
      ru: "Развитие разговорных навыков, понимания речи, чтения и письма для учёбы, работы и общения в международной среде.",
      uz: "Ta’lim, ish va xalqaro muhitda muloqot qilish uchun gapirish, tinglab tushunish, o‘qish va yozish ko‘nikmalarini rivojlantirish.",
      en: "Develop speaking, listening, reading and writing skills for education, work and communication in international settings."
    },
    topics: {
      ru: ["Разговорная практика", "Грамматика в контексте", "Аудирование и произношение", "Письмо и словарный запас"],
      uz: ["Suhbat amaliyoti", "Kontekstda grammatika", "Tinglab tushunish va talaffuz", "Yozish va lug‘at boyligi"],
      en: ["Speaking practice", "Grammar in context", "Listening and pronunciation", "Writing and vocabulary"]
    }
  },
  german: {
    kicker: { ru: "05 / ЕВРОПЕЙСКИЕ ВОЗМОЖНОСТИ", uz: "05 / YEVROPA IMKONIYATLARI", en: "05 / EUROPEAN OPPORTUNITIES" },
    title: { ru: "Немецкий язык", uz: "Nemis tili", en: "German" },
    description: {
      ru: "Последовательное изучение немецкого языка для повседневного общения, образования и профессиональных перспектив.",
      uz: "Kundalik muloqot, ta’lim va kasbiy istiqbollar uchun nemis tilini bosqichma-bosqich o‘rganish.",
      en: "A structured German learning path for everyday communication, education and professional opportunities."
    },
    topics: {
      ru: ["Базовая грамматика и лексика", "Разговорные ситуации", "Чтение и аудирование", "Подготовка к следующим уровням"],
      uz: ["Asosiy grammatika va lug‘at", "Kundalik suhbat vaziyatlari", "O‘qish va tinglab tushunish", "Keyingi bosqichlarga tayyorgarlik"],
      en: ["Core grammar and vocabulary", "Everyday conversations", "Reading and listening", "Preparing for the next levels"]
    }
  },
  russian: {
    kicker: { ru: "06 / РЕЧЬ И КОММУНИКАЦИЯ", uz: "06 / NUTQ VA MULOQOT", en: "06 / SPEECH AND COMMUNICATION" },
    title: { ru: "Русский язык", uz: "Rus tili", en: "Russian" },
    description: {
      ru: "Работа над грамотной устной и письменной речью, ясным изложением мыслей и уверенностью в коммуникации.",
      uz: "Savodli og‘zaki va yozma nutq, fikrni aniq ifodalash hamda muloqotdagi ishonch ustida ishlash.",
      en: "Improve accurate speaking and writing, express ideas clearly and communicate with confidence."
    },
    topics: {
      ru: ["Орфография и пунктуация", "Грамматика и культура речи", "Устное выступление", "Тексты и деловая коммуникация"],
      uz: ["Imlo va tinish belgilari", "Grammatika va nutq madaniyati", "Og‘zaki chiqish", "Matnlar va ishbilarmonlik muloqoti"],
      en: ["Spelling and punctuation", "Grammar and speech culture", "Public speaking", "Writing and professional communication"]
    }
  }
};

let currentLanguage = "ru";
let activeCourse = "general";
const $ = (selector, root = document) => root.querySelector(selector);
const $$ = (selector, root = document) => [...root.querySelectorAll(selector)];

function getTranslation(key) {
  return translations[currentLanguage][key] ?? translations.ru[key] ?? key;
}

function applyLanguage(language) {
  if (!translations[language]) return;
  currentLanguage = language;
  document.documentElement.lang = language;
  $$('[data-i18n]').forEach((element) => {
    const value = getTranslation(element.dataset.i18n);
    if (typeof value === "string") element.innerHTML = value;
  });
  $$('[data-i18n-placeholder]').forEach((element) => {
    element.placeholder = getTranslation(element.dataset.i18nPlaceholder);
  });
  $$('[data-lang]').forEach((button) => {
    const selected = button.dataset.lang === language;
    button.classList.toggle("is-active", selected);
    button.setAttribute("aria-pressed", String(selected));
  });
  if ($('#course-dialog').open) renderDialog(activeCourse);
}

function renderDialog(courseId) {
  activeCourse = courseId;
  const course = courses[courseId];
  const isGeneral = !course;
  const title = isGeneral ? getTranslation("general_title") : course.title[currentLanguage];
  const description = isGeneral ? getTranslation("general_description") : course.description[currentLanguage];
  const kicker = isGeneral ? "UKNOW / CONTACT" : course.kicker[currentLanguage];
  const topics = isGeneral ? getTranslation("general_topics") : course.topics[currentLanguage];

  $('#dialog-kicker').textContent = kicker;
  $('#dialog-title').textContent = title;
  $('#dialog-description').textContent = description;
  $('#lead-course').value = courseId;
  $('#dialog-topics').replaceChildren(...topics.map((topic) => {
    const item = document.createElement('li');
    item.textContent = topic;
    return item;
  }));
  $('#form-feedback').textContent = "";
  $('#form-feedback').classList.remove('is-error');
}

function openDialog(courseId = "general") {
  const dialog = $('#course-dialog');
  renderDialog(courseId);
  if (!dialog.open) dialog.showModal();
  document.body.classList.add('dialog-open');
  $('#dialog-close').focus();
}

function closeDialog() {
  $('#course-dialog').close();
  document.body.classList.remove('dialog-open');
}

function buildLeadText(formData) {
  const selectedCourse = formData.get('course');
  const course = courses[selectedCourse];
  const courseName = course ? course.title[currentLanguage] : getTranslation('general_title');
  return [
    getTranslation('application_title'),
    `${getTranslation('application_course')}: ${courseName}`,
    `${getTranslation('application_name')}: ${formData.get('name')}`,
    `${getTranslation('application_contact')}: ${formData.get('contact')}`,
    `${getTranslation('application_language')}: ${currentLanguage.toUpperCase()}`
  ].join('\n');
}

async function copyText(text) {
  if (navigator.clipboard && window.isSecureContext) {
    await navigator.clipboard.writeText(text);
    return;
  }
  const temporary = document.createElement('textarea');
  temporary.value = text;
  temporary.style.position = 'fixed';
  temporary.style.opacity = '0';
  document.body.appendChild(temporary);
  temporary.select();
  const copied = document.execCommand('copy');
  temporary.remove();
  if (!copied) throw new Error('Clipboard unavailable');
}

async function handleLeadSubmit(event) {
  event.preventDefault();
  const form = event.currentTarget;
  const submitButton = $('.form-submit', form);
  const feedback = $('#form-feedback');
  const formData = new FormData(form);
  const applicationText = buildLeadText(formData);
  feedback.textContent = "";
  feedback.classList.remove('is-error');
  submitButton.disabled = true;
  submitButton.setAttribute('aria-busy', 'true');

  try {
    if (FORM_ENDPOINT.trim()) {
      const response = await fetch(FORM_ENDPOINT, {
        method: 'POST',
        body: formData,
        headers: { Accept: 'application/json' }
      });
      if (!response.ok) throw new Error(`Request failed: ${response.status}`);
      feedback.textContent = getTranslation('form_success_remote');
      form.reset();
    } else {
      await copyText(applicationText);
      feedback.textContent = getTranslation('form_success_local');
    }
  } catch (error) {
    console.error('UKnow lead form:', error);
    feedback.textContent = FORM_ENDPOINT.trim() ? getTranslation('form_error') : getTranslation('form_copy_error');
    feedback.classList.add('is-error');
  } finally {
    submitButton.disabled = false;
    submitButton.removeAttribute('aria-busy');
  }
}

// Language switcher
$$('[data-lang]').forEach((button) => button.addEventListener('click', () => applyLanguage(button.dataset.lang)));

// Course cards
$$('[data-course]').forEach((card) => card.addEventListener('click', () => openDialog(card.dataset.course)));
// Modal and form
$('#dialog-close').addEventListener('click', closeDialog);
$('#course-dialog').addEventListener('click', (event) => {
  if (event.target === $('#course-dialog')) closeDialog();
});
$('#course-dialog').addEventListener('close', () => document.body.classList.remove('dialog-open'));
$('#lead-form').addEventListener('submit', handleLeadSubmit);

// Mobile navigation
const menuToggle = $('#menu-toggle');
const mobileMenu = $('#mobile-menu');
menuToggle.addEventListener('click', () => {
  const isOpen = menuToggle.getAttribute('aria-expanded') === 'true';
  menuToggle.setAttribute('aria-expanded', String(!isOpen));
  menuToggle.setAttribute('aria-label', isOpen ? 'Открыть меню' : 'Закрыть меню');
  mobileMenu.hidden = isOpen;
});
$$('#mobile-menu a').forEach((link) => link.addEventListener('click', () => {
  mobileMenu.hidden = true;
  menuToggle.setAttribute('aria-expanded', 'false');
  menuToggle.setAttribute('aria-label', 'Открыть меню');
}));

// Header state and reading progress
const header = $('#site-header');
const progressBar = $('#page-progress-bar');
let ticking = false;
function updateScrollUI() {
  const scrollTop = window.scrollY;
  const scrollable = document.documentElement.scrollHeight - window.innerHeight;
  header.classList.toggle('is-scrolled', scrollTop > 24);
  progressBar.style.width = `${scrollable > 0 ? (scrollTop / scrollable) * 100 : 0}%`;
  ticking = false;
}
window.addEventListener('scroll', () => {
  if (!ticking) {
    window.requestAnimationFrame(updateScrollUI);
    ticking = true;
  }
}, { passive: true });
updateScrollUI();

// Reveal on scroll, with an accessible reduced-motion fallback
const revealElements = $$('.reveal');
if ('IntersectionObserver' in window && !window.matchMedia('(prefers-reduced-motion: reduce)').matches) {
  const revealObserver = new IntersectionObserver((entries, observer) => {
    entries.forEach((entry) => {
      if (entry.isIntersecting) {
        entry.target.classList.add('is-visible');
        observer.unobserve(entry.target);
      }
    });
  }, { threshold: 0.12, rootMargin: '0px 0px -35px 0px' });
  revealElements.forEach((element) => revealObserver.observe(element));
} else {
  revealElements.forEach((element) => element.classList.add('is-visible'));
}

// Cursor-following highlight on desktop cards
if (window.matchMedia('(pointer: fine)').matches) {
  $$('.course-card').forEach((card) => {
    card.addEventListener('pointermove', (event) => {
      const rect = card.getBoundingClientRect();
      card.style.setProperty('--mouse-x', `${event.clientX - rect.left}px`);
      card.style.setProperty('--mouse-y', `${event.clientY - rect.top}px`);
    });
  });
}

$('#current-year').textContent = new Date().getFullYear();
