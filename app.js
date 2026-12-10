/* YouKnow — interactive experience, RU/UZ/EN i18n, cosmic cursor & accessible modal. */
const FORM_ENDPOINT = ""; // Optional: https://formspree.io/f/your-id

document.body.classList.add("has-js");
const $ = (selector, root = document) => root.querySelector(selector);
const $$ = (selector, root = document) => [...root.querySelectorAll(selector)];

const COURSE_ORDER = ["ai", "coding", "german", "english", "health", "math"];

const translations = {
  ru: {
    nav_about: "О проекте",
    nav_programs: "Направления",
    nav_vision: "Стратегия",
    nav_founder: "Основатель",
    nav_cta: "Связаться",
    menu_open: "Меню",
    menu_close: "Закрыть",
    hero_eyebrow: "ОБРАЗОВАНИЕ · ТЕХНОЛОГИИ · МЫШЛЕНИЕ",
    hero_overline: "ОТ УЗБЕКИСТАНА — К БУДУЩЕМУ ОБРАЗОВАНИЯ",
    hero_title: "Знать больше.<br>Думать глубже.<br><em>Создавать своё.</em>",
    hero_lead:
      "YouKnow объединяет фундаментальные знания и навыки, которые меняют мир: от искусственного интеллекта и математики до программирования, языков и дисциплины тела.",
    hero_primary: "Исследовать направления",
    hero_secondary: "Идея проекта",
    hero_meta_one: "Флагман — YouKnow AI",
    hero_meta_two: "Дополнительных направлений",
    hero_meta_three: "Траектории развития",
    hero_image_title: "01 \u00A0 Разум — главный инструмент будущего.",
    hero_image_subtitle: "Классическая форма. Современное мышление.",
    hero_bottom_center: "МЫСЛИТЬ · УЧИТЬСЯ · СОЗДАВАТЬ \u00A0/\u00A0 ЛИСТАЙТЕ НИЖЕ ↓",
    manifesto_text:
      "«Образование должно давать не только <em>информацию</em>, но и способность превращать её в <em>действие.</em>»",
    about_eyebrow: "02 / ЗАЧЕМ МЫ СОЗДАЁМ ЭТО",
    about_title: "Не просто учиться.<br><em>Уметь больше.</em>",
    about_intro:
      "YouKnow задуман как персонализированная образовательная среда, в которой человек может осваивать востребованные знания в удобном формате и связывать обучение с реальными задачами.",
    about_story_title: "Образование, которое развивается вместе с человеком.",
    about_story_p1:
      "Мы строим не набор разрозненных курсов, а основу будущей образовательной экосистемы. Её задача — сделать сложные и важные области знаний понятными, доступными и применимыми.",
    about_story_p2:
      "В центре — ученик: его цель, темп, уровень подготовки и интересы. Технологии помогают персонализировать путь, а практика превращает знания в навык.",
    about_story_link: "Посмотреть направления",
    format_offline_title: "Очно в Узбекистане",
    format_offline_text:
      "Живое обучение, практические занятия и работа с преподавателем там, где доступен очный формат.",
    format_online_title: "Онлайн по СНГ",
    format_online_text:
      "Доступ к обучению из Узбекистана и других стран СНГ — без привязки к одному городу.",
    format_personal_title: "Персональная траектория",
    format_personal_text:
      "Содержание, сложность и темп обучения должны учитывать задачу конкретного человека.",
    ai_eyebrow: "03 / ФЛАГМАНСКОЕ НАПРАВЛЕНИЕ",
    ai_lead:
      "Искусственный интеллект — не просто тема для изучения. Это новый рабочий инструмент. Мы учим понимать его возможности, правильно ставить задачи и создавать с его помощью реальные решения.",
    ai_topic_one: "Нейросети и AI-инструменты",
    ai_topic_two: "Промпт-инжиниринг",
    ai_topic_three: "AI-разработка и автоматизация",
    ai_status: "РАЗВИТИЕ ПРОГРАММЫ",
    ai_cta: "Узнать о программе",
    programs_eyebrow: "04 / ПЯТЬ ОБЛАСТЕЙ РОСТА",
    programs_title: "Разные дисциплины.<br><em>Общий вектор.</em>",
    programs_intro:
      "Каждое направление — отдельная траектория, но все они объединены общей идеей: дать человеку инструменты для самостоятельного развития и уверенного движения вперёд.",
    coding_title: "Программирование",
    coding_text:
      "От логики и первых строк кода до разработки цифровых продуктов, которыми действительно пользуются.",
    german_title: "Немецкий язык",
    german_text:
      "Язык для образования, профессиональных возможностей и общения в немецкоязычной среде.",
    english_title: "Английский язык",
    english_text:
      "Коммуникация, международное образование и свободный доступ к глобальным знаниям.",
    health_title: "Тренировки и здоровье",
    health_text:
      "Сила, выносливость, питание, восстановление и устойчивые привычки на основе знаний.",
    math_title: "Математика",
    math_text:
      "Логика, алгебра, анализ и строгое мышление — фундамент для инженерии, кода и AI.",
    program_explore: "О направлении",
    programs_note:
      "Содержание программ формируется. Нажмите на любое направление, чтобы изучить структуру и оставить заявку.",
    philosophy_eyebrow: "05 / ПРИНЦИПЫ И ФИЛОСОФИЯ",
    philosophy_title: "Вечная ценность знания.<br><em>Новая сила действия.</em>",
    philosophy_p1:
      "Античная философия напоминает: развитие начинается с вопроса, сомнения и стремления понять. Современные технологии дают новые инструменты, но не заменяют любознательность, дисциплину и ответственность человека.",
    philosophy_p2:
      "Философия YouKnow — соединить фундаментальное мышление с практическими навыками. Не обещать лёгкий путь, а помогать строить собственную траекторию развития.",
    philosophy_photo_caption: "ОРБИТА И ЧЕЛОВЕК",
    philosophy_quote: "«Знание обретает силу, когда становится действием.»",
    philosophy_quote_source: "— ПРИНЦИП YOUKNOW",
    founder_eyebrow: "06 / ЧЕЛОВЕК ЗА ИДЕЕЙ",
    founder_title: "Большая идея начинается<br><em>с личной ответственности.</em>",
    founder_intro:
      "YouKnow создаёт Тимур Исмаилов, известный как Larinum — студент Ферганского государственного технического университета и предприниматель, который хочет внести собственный вклад в развитие образования Узбекистана и Центральной Азии.",
    founder_role: "Основатель YouKnow · Larinum",
    founder_statement:
      "«Я хочу создать не очередной курс, а собственную образовательную экосистему — ресурс, который помогает человеку учиться, расти и создавать новое».",
    founder_text:
      "Мой подход строится на трёх вещах: мышлении, дисциплине и созидании. Идея YouKnow выросла из стремления сделать актуальные знания доступнее и связать обучение с реальными возможностями — от первых шагов до сложных профессиональных задач.",
    vision_eyebrow: "07 / СТРАТЕГИЯ И МАСШТАБ",
    vision_title: "От локального старта —<br><em>к единой экосистеме.</em>",
    vision_intro:
      "Цель YouKnow — построить целостную образовательную экосистему и ресурс для студентов и обычных людей. Метод — уверенный старт в Узбекистане и последовательный выход на всю Центральную Азию.",
    roadmap_now: "МЕТОД · ТОЧКА СТАРТА",
    roadmap_uz_title: "Узбекистан",
    roadmap_uz_text:
      "Развитие бренда, запуск первых образовательных продуктов и проверка форматов обучения внутри страны.",
    roadmap_next: "МЕТОД · РАСШИРЕНИЕ",
    roadmap_ca_title: "Центральная Азия",
    roadmap_ca_text:
      "Последовательный выход на рынок всего региона, масштабирование онлайн-обучения и адаптация программ для новых аудиторий.",
    roadmap_future: "РЕЗУЛЬТАТ СТРАТЕГИИ · ГЛАВНАЯ ЦЕЛЬ",
    roadmap_future_title: "Образовательная экосистема YouKnow",
    roadmap_future_text:
      "Не третий шаг в списке, а итоговый вектор всей стратегии: доступная и гибкая образовательная среда для студентов и обычных людей — с перспективой интеграции в школы, колледжи, университеты и магистратуру.",
    pillar_one: "01 · Студенты и самоучки",
    pillar_two: "02 · Школы и колледжи",
    pillar_three: "03 · Университеты и магистратура",
    vision_note:
      "Стратегия отражает долгосрочное видение проекта. Этапы и сроки будут уточняться по мере развития.",
    contact_eyebrow: "08 / СЛЕДУЮЩИЙ ШАГ И КОНТАКТЫ",
    contact_title: "Любое большое развитие<br><em>начинается с вопроса.</em>",
    contact_text:
      "Расскажите, какое направление вам интересно. Мы сможем сообщить о развитии программы и следующих возможностях.",
    contact_button: "Оставить заявку",
    contact_telegram: "Написать в Telegram: @YouKnow_AI",
    footer_tagline: "Знания, которые становятся действием.",
    footer_explore: "ИССЛЕДОВАТЬ",
    footer_connect: "СВЯЗАТЬСЯ",
    footer_location: "Основано в Узбекистане · Вектор — Центральная Азия",
    back_top: "НАВЕРХ ↑",
    modal_eyebrow: "ПРЕДВАРИТЕЛЬНАЯ ЗАЯВКА",
    modal_topics_label: "ЧТО ВНУТРИ НАПРАВЛЕНИЯ",
    modal_status:
      "Программа находится в разработке. Заявка не является оплатой или подтверждением места.",
    form_course_label: "Направление",
    form_name: "Ваше имя",
    form_name_placeholder: "Имя",
    form_contact: "Telegram или e-mail",
    form_contact_placeholder: "@username или name@mail.com",
    form_consent: "Согласен(на) на связь по оставленному контакту.",
    form_submit: "Отправить интерес",
    form_note:
      "До подключения сервиса приёма заявок текст будет подготовлен для отправки в Telegram.",
    application_title: "Заявка YouKnow",
    application_course: "Направление",
    application_name: "Имя",
    application_contact: "Контакт",
    form_copied: "Текст заявки подготовлен и скопирован. Отправьте его в Telegram YouKnow:",
    form_copy_fallback: "Скопируйте текст ниже и отправьте его в Telegram YouKnow:",
    form_success: "Заявка отправлена. Спасибо!",
    form_error:
      "Не удалось отправить заявку. Попробуйте ещё раз или напишите нам в Telegram.",
    courses: {
      ai: {
        title: "YouKnow AI",
        desc: "Нейросети, промпт-инжиниринг и AI-разработка. Осваивайте инструменты искусственного интеллекта и учитесь применять их в учёбе, работе и создании цифровых продуктов.",
        topics: [
          "Практическая работа с современными AI-инструментами",
          "Создание эффективных запросов и рабочих процессов",
          "Основы AI-разработки и автоматизации",
        ],
      },
      coding: {
        title: "Программирование",
        desc: "Изучение принципов программирования через практику: от логики и базового кода до собственных цифровых проектов.",
        topics: [
          "Алгоритмическое мышление и основы кода",
          "Языки и инструменты разработки — по программе курса",
          "Создание и развитие собственных проектов",
        ],
      },
      german: {
        title: "Немецкий язык",
        desc: "Последовательное развитие языковых навыков для обучения, профессиональных задач и общения.",
        topics: [
          "Грамматика и активный словарный запас",
          "Практика аудирования и разговорной речи",
          "Чтение, письмо и подготовка к учебным целям",
        ],
      },
      english: {
        title: "Английский язык",
        desc: "Практический английский для повседневного общения, доступа к международным знаниям и профессионального роста.",
        topics: [
          "Разговорная практика и понимание речи",
          "Грамматика в контексте реальных задач",
          "Чтение, письмо и профессиональная лексика",
        ],
      },
      health: {
        title: "Тренировки и здоровье",
        desc: "Системный подход к физической форме: тренировки, питание, восстановление и дисциплина без обещаний быстрых результатов.",
        topics: [
          "Основы силовой и общей физической подготовки",
          "Питание, сон и восстановление",
          "Формирование устойчивых привычек",
        ],
      },
      math: {
        title: "Математика",
        desc: "Развитие строгого логического мышления и прочной математической базы для программирования, науки и искусственного интеллекта.",
        topics: [
          "Логика, доказательства и математическое мышление",
          "Алгебра, функции и основы математического анализа",
          "Математика для алгоритмов, кода и AI",
        ],
      },
    },
  },
  uz: {
    nav_about: "Loyiha haqida",
    nav_programs: "Yo‘nalishlar",
    nav_vision: "Strategiya",
    nav_founder: "Asoschi",
    nav_cta: "Bog‘lanish",
    menu_open: "Menyu",
    menu_close: "Yopish",
    hero_eyebrow: "TA’LIM · TEXNOLOGIYA · TAFAKKUR",
    hero_overline: "O‘ZBEKISTONDAN — TA’LIM KELAJAGI SARI",
    hero_title: "Ko‘proq bil.<br>Chuqurroq o‘yla.<br><em>O‘z yo‘lingni yarat.</em>",
    hero_lead:
      "YouKnow sun’iy intellekt va matematikadan tortib dasturlash, tillar hamda tana intizomigacha bo‘lgan zamonaviy ko‘nikmalarni fundamental bilimlar bilan birlashtiradi.",
    hero_primary: "Yo‘nalishlarni ko‘rish",
    hero_secondary: "Loyiha g‘oyasi",
    hero_meta_one: "Asosiy yo‘nalish — YouKnow AI",
    hero_meta_two: "Qo‘shimcha yo‘nalish",
    hero_meta_three: "Rivojlanish yo‘llari",
    hero_image_title: "01 \u00A0 Aql — kelajakning asosiy vositasi.",
    hero_image_subtitle: "Klassik shakl. Zamonaviy tafakkur.",
    hero_bottom_center: "FIKRLA · O‘RGAN · YARAT \u00A0/\u00A0 PASTGA O‘TING ↓",
    manifesto_text:
      "«Ta’lim faqat <em>ma’lumot</em> berish bilan cheklanmasligi, balki uni <em>amalga</em> aylantirishni o‘rgatishi kerak.»",
    about_eyebrow: "02 / LOYIHA MAQSADI",
    about_title: "Shunchaki o‘rganish emas.<br><em>Ko‘proq qila olish.</em>",
    about_intro:
      "YouKnow — inson talab yuqori bo‘lgan bilimlarni qulay shaklda o‘zlashtirishi va o‘qishni amaliy vazifalar bilan bog‘lashi uchun yaratilayotgan shaxsiylashtirilgan ta’lim muhiti.",
    about_story_title: "Inson bilan birga rivojlanadigan ta’lim.",
    about_story_p1:
      "Biz alohida kurslar to‘plamini emas, kelajakdagi ta’lim ekotizimining asosini qurmoqdamiz. Maqsad — murakkab va muhim bilim sohalarini tushunarli, qulay va amalda qo‘llash mumkin qilish.",
    about_story_p2:
      "Markazda o‘quvchi turadi: uning maqsadi, sur’ati, tayyorgarligi va qiziqishlari. Texnologiyalar individual yo‘lni shakllantirishga, amaliyot esa bilimni ko‘nikmaga aylantirishga yordam beradi.",
    about_story_link: "Yo‘nalishlarni ko‘rish",
    format_offline_title: "O‘zbekistonda oflayn",
    format_offline_text:
      "Oflayn format mavjud bo‘lgan joylarda jonli darslar, amaliy mashg‘ulotlar va o‘qituvchi bilan ishlash.",
    format_online_title: "MDH bo‘ylab onlayn",
    format_online_text:
      "O‘zbekiston va MDHning boshqa mamlakatlaridan, bitta shaharga bog‘lanmasdan ta’lim olish.",
    format_personal_title: "Shaxsiy o‘quv yo‘li",
    format_personal_text:
      "Ta’lim mazmuni, murakkabligi va sur’ati insonning aniq maqsadini hisobga olishi kerak.",
    ai_eyebrow: "03 / ASOSIY YO‘NALISH",
    ai_lead:
      "Sun’iy intellekt — shunchaki o‘rganiladigan mavzu emas. Bu yangi ish vositasi. Biz uning imkoniyatlarini tushunish, to‘g‘ri vazifa qo‘yish va real yechimlar yaratishda foydalanishni o‘rgatamiz.",
    ai_topic_one: "Neyron tarmoqlar va AI vositalari",
    ai_topic_two: "Prompt injiniring",
    ai_topic_three: "AI dasturlash va avtomatlashtirish",
    ai_status: "DASTUR RIVOJLANMOQDA",
    ai_cta: "Dastur haqida bilish",
    programs_eyebrow: "04 / RIVOJLANISHNING BESH SOHASI",
    programs_title: "Turli fanlar.<br><em>Yagona yo‘nalish.</em>",
    programs_intro:
      "Har bir yo‘nalish alohida o‘quv yo‘lidir, ammo barchasini umumiy g‘oya birlashtiradi: insonning mustaqil rivojlanishi va oldinga ishonch bilan harakatlanishi uchun vositalar berish.",
    coding_title: "Dasturlash",
    coding_text:
      "Mantiq va dastlabki kod satrlaridan tortib, odamlar foydalanadigan raqamli mahsulotlarni yaratishgacha.",
    german_title: "Nemis tili",
    german_text:
      "Ta’lim, kasbiy imkoniyatlar va nemis tilidagi muhitda muloqot qilish uchun til.",
    english_title: "Ingliz tili",
    english_text:
      "Muloqot, xalqaro ta’lim va global bilimlardan erkin foydalanish.",
    health_title: "Mashg‘ulot va salomatlik",
    health_text:
      "Kuch, chidamlilik, ovqatlanish, tiklanish va bilimga asoslangan barqaror odatlar.",
    math_title: "Matematika",
    math_text:
      "Mantiq, algebra, tahlil va qat’iy tafakkur — muhandislik, kod va AI uchun poydevor.",
    program_explore: "Yo‘nalish haqida",
    programs_note:
      "Dasturlar mazmuni shakllantirilmoqda. Tuzilmani ko‘rish va ariza qoldirish uchun istalgan yo‘nalishni bosing.",
    philosophy_eyebrow: "05 / TAMOYILLAR VA FALSAFA",
    philosophy_title: "Bilimning abadiy qadri.<br><em>Harakatning yangi kuchi.</em>",
    philosophy_p1:
      "Antik falsafa rivojlanish savol berish, shubha va tushunishga intilishdan boshlanishini eslatadi. Zamonaviy texnologiyalar yangi vositalar beradi, ammo insonning qiziquvchanligi, intizomi va mas’uliyatini almashtirmaydi.",
    philosophy_p2:
      "YouKnow falsafasi — fundamental tafakkurni amaliy ko‘nikmalar bilan birlashtirish. Oson yo‘lni va’da qilmasdan, insonning o‘z rivojlanish yo‘lini qurishiga yordam berish.",
    philosophy_photo_caption: "SHAKL VA TAFAKKUR",
    philosophy_quote: "«Bilim harakatga aylanganda kuchga ega bo‘ladi.»",
    philosophy_quote_source: "— YOUKNOW TAMOYILI",
    founder_eyebrow: "06 / G‘OYA ORTIDAGI INSON",
    founder_title: "Katta g‘oya<br><em>shaxsiy mas’uliyatdan boshlanadi.</em>",
    founder_intro:
      "YouKnow loyihasini Larinum nomi bilan tanilgan Timur Ismoilov — Farg‘ona davlat texnika universiteti talabasi va O‘zbekiston hamda Markaziy Osiyo ta’limiga o‘z hissasini qo‘shmoqchi bo‘lgan tadbirkor yaratmoqda.",
    founder_role: "YouKnow asoschisi · Larinum",
    founder_statement:
      "«Men navbatdagi kursni emas, inson o‘rganishi, rivojlanishi va yangilik yaratishiga yordam beradigan o‘z ta’lim ekotizimimni yaratmoqchiman».",
    founder_text:
      "Mening yondashuvim uch narsaga asoslanadi: tafakkur, intizom va yaratuvchanlik. YouKnow g‘oyasi zamonaviy bilimlarni qulayroq qilish va ta’limni real imkoniyatlar bilan bog‘lash istagidan tug‘ildi.",
    vision_eyebrow: "07 / STRATEGIYA VA KO‘LAM",
    vision_title: "Mahalliy boshlanishdan —<br><em>yagona ekotizim sari.</em>",
    vision_intro:
      "YouKnow’ning maqsadi — talabalar va oddiy insonlar uchun yaxlit ta’lim ekotizimi hamda resurs yaratish. Usul — O‘zbekistonda boshlab, butun Markaziy Osiyo bo‘ylab kengayish.",
    roadmap_now: "USUL · BOSHLANISH NUQTASI",
    roadmap_uz_title: "O‘zbekiston",
    roadmap_uz_text:
      "Brendni rivojlantirish, ilk ta’lim mahsulotlarini ishga tushirish va o‘qitish formatlarini sinash.",
    roadmap_next: "USUL · KENGAYISH",
    roadmap_ca_title: "Markaziy Osiyo",
    roadmap_ca_text:
      "Mintaqa bo‘ylab chiqish, onlayn ta’limni kengaytirish va dasturlarni yangi auditoriyalarga moslashtirish.",
    roadmap_future: "STRATEGIYA NATIJASI · ASOSIY MAQSAD",
    roadmap_future_title: "YouKnow ta’lim ekotizimi",
    roadmap_future_text:
      "Ro‘yxatdagi uchinchi band emas, balki butun strategiyaning yakuniy natijasi: talabalar va barcha o‘rganuvchilar uchun qulay muhit, kelajakda maktab, kollej, universitet va magistratura uchun moslashuvchan infratuzilma.",
    pillar_one: "01 · Talabalar va mustaqil o‘rganuvchilar",
    pillar_two: "02 · Maktablar va kollejlar",
    pillar_three: "03 · Universitetlar va magistratura",
    vision_note:
      "Strategiya loyihaning uzoq muddatli qarashini ifodalaydi. Bosqichlar rivojlanish jarayonida aniqlashtiriladi.",
    contact_eyebrow: "08 / KEYINGI QADAM",
    contact_title: "Har qanday katta rivojlanish<br><em>savoldan boshlanadi.</em>",
    contact_text:
      "Sizni qaysi yo‘nalish qiziqtirishini yozing. Dastur va keyingi imkoniyatlar haqida xabar beramiz.",
    contact_button: "Ariza qoldirish",
    contact_telegram: "Telegramda yozish: @YouKnow_AI",
    footer_tagline: "Harakatga aylanadigan bilimlar.",
    footer_explore: "KO‘RIB CHIQISH",
    footer_connect: "BOG‘LANISH",
    footer_location: "O‘zbekistonda asos solingan · Markaziy Osiyo sari",
    back_top: "YUQORIGA ↑",
    modal_eyebrow: "DASTLABKI ARIZA",
    modal_topics_label: "YO‘NALISH MAZMUNI",
    modal_status:
      "Dastur ishlab chiqilmoqda. Ariza to‘lov yoki joy tasdig‘i hisoblanmaydi.",
    form_course_label: "Yo‘nalish",
    form_name: "Ismingiz",
    form_name_placeholder: "Ism",
    form_contact: "Telegram yoki email",
    form_contact_placeholder: "@username yoki name@mail.com",
    form_consent: "Qoldirilgan kontakt orqali bog‘lanishga roziman.",
    form_submit: "Qiziqish bildirish",
    form_note:
      "Arizalarni qabul qilish xizmati ulanmaguncha matn Telegramga yuborish uchun tayyorlanadi.",
    application_title: "YouKnow arizasi",
    application_course: "Yo‘nalish",
    application_name: "Ism",
    application_contact: "Kontakt",
    form_copied: "Ariza matni tayyorlandi va nusxalandi. Uni YouKnow Telegramiga yuboring:",
    form_copy_fallback: "Quyidagi matnni nusxalab, YouKnow Telegramiga yuboring:",
    form_success: "Ariza yuborildi. Rahmat!",
    form_error:
      "Arizani yuborib bo‘lmadi. Qayta urinib ko‘ring yoki Telegram orqali yozing.",
    courses: {
      ai: {
        title: "YouKnow AI",
        desc: "Neyron tarmoqlar, prompt injiniring va AI dasturlash. Sun’iy intellekt vositalarini o‘rganing va ularni ta’lim, ish hamda raqamli mahsulotlar yaratishda qo‘llang.",
        topics: [
          "Zamonaviy AI vositalari bilan amaliy ishlash",
          "Samarali so‘rovlar va ish jarayonlarini yaratish",
          "AI dasturlash va avtomatlashtirish asoslari",
        ],
      },
      coding: {
        title: "Dasturlash",
        desc: "Amaliyot orqali dasturlash tamoyillarini o‘rganish: mantiq va asosiy koddan o‘z raqamli loyihalaringizgacha.",
        topics: [
          "Algoritmik fikrlash va kod asoslari",
          "Kurs dasturiga muvofiq dasturlash tillari va vositalari",
          "Shaxsiy loyihalarni yaratish va rivojlantirish",
        ],
      },
      german: {
        title: "Nemis tili",
        desc: "Ta’lim, kasbiy vazifalar va muloqot uchun til ko‘nikmalarini bosqichma-bosqich rivojlantirish.",
        topics: [
          "Grammatika va faol lug‘at",
          "Tinglab tushunish va gapirish amaliyoti",
          "O‘qish, yozish va ta’lim maqsadlariga tayyorgarlik",
        ],
      },
      english: {
        title: "Ingliz tili",
        desc: "Kundalik muloqot, xalqaro bilimlarga kirish va kasbiy rivojlanish uchun amaliy ingliz tili.",
        topics: [
          "Gapirish va eshitib tushunish amaliyoti",
          "Haqiqiy vaziyatlarda grammatika",
          "O‘qish, yozish va kasbiy leksika",
        ],
      },
      health: {
        title: "Mashg‘ulot va salomatlik",
        desc: "Jismoniy holatga tizimli yondashuv: mashg‘ulot, ovqatlanish, tiklanish va intizom.",
        topics: [
          "Kuch va umumiy jismoniy tayyorgarlik asoslari",
          "Ovqatlanish, uyqu va tiklanish",
          "Barqaror odatlarni shakllantirish",
        ],
      },
      math: {
        title: "Matematika",
        desc: "Dasturlash, fan va sun’iy intellekt uchun qat’iy mantiqiy tafakkur va mustahkam matematik poydevorni rivojlantirish.",
        topics: [
          "Mantiq, isbotlar va matematik fikrlash",
          "Algebra, funksiyalar va tahlil asoslari",
          "Algoritmlar, kod va AI uchun matematika",
        ],
      },
    },
  },
  en: {
    nav_about: "About",
    nav_programs: "Programs",
    nav_vision: "Strategy",
    nav_founder: "Founder",
    nav_cta: "Contact",
    menu_open: "Menu",
    menu_close: "Close",
    hero_eyebrow: "EDUCATION · TECHNOLOGY · THINKING",
    hero_overline: "FROM UZBEKISTAN — TOWARDS THE FUTURE OF EDUCATION",
    hero_title: "Know more.<br>Think deeper.<br><em>Create your own.</em>",
    hero_lead:
      "YouKnow unites foundational knowledge with skills shaping the world — from artificial intelligence and mathematics to programming, languages, and physical discipline.",
    hero_primary: "Explore programs",
    hero_secondary: "The idea",
    hero_meta_one: "Flagship — YouKnow AI",
    hero_meta_two: "Additional fields",
    hero_meta_three: "Paths of growth",
    hero_image_title: "01 \u00A0 The mind is the key tool of the future.",
    hero_image_subtitle: "Classical form. Modern thinking.",
    hero_bottom_center: "THINK · LEARN · CREATE \u00A0/\u00A0 SCROLL TO EXPLORE ↓",
    manifesto_text:
      "“Education should provide more than <em>information</em>; it should build the ability to turn it into <em>action.</em>”",
    about_eyebrow: "02 / WHY WE ARE BUILDING THIS",
    about_title: "Not just learning.<br><em>Becoming capable.</em>",
    about_intro:
      "YouKnow is envisioned as a personalised learning environment where people can gain relevant knowledge in a convenient format and connect learning to practical goals.",
    about_story_title: "Education that grows with the individual.",
    about_story_p1:
      "We are not building a collection of unrelated courses, but the foundation of a future educational ecosystem. Its purpose is to make complex and important fields understandable, accessible, and useful.",
    about_story_p2:
      "The learner is at the centre: their goals, pace, preparation, and interests. Technology can personalise the path; practice turns knowledge into capability.",
    about_story_link: "Explore programs",
    format_offline_title: "In person in Uzbekistan",
    format_offline_text:
      "Face-to-face learning, practical sessions, and teacher support wherever an in-person format is available.",
    format_online_title: "Online across the CIS",
    format_online_text:
      "Access learning from Uzbekistan and other CIS countries without being tied to one city.",
    format_personal_title: "A personal learning path",
    format_personal_text:
      "Content, difficulty, and pace should reflect the learner’s specific goals.",
    ai_eyebrow: "03 / FLAGSHIP PROGRAM",
    ai_lead:
      "Artificial intelligence is more than a subject to study. It is a new working tool. We aim to help learners understand its capabilities, give it clear instructions, and build practical solutions with it.",
    ai_topic_one: "Neural networks and AI tools",
    ai_topic_two: "Prompt engineering",
    ai_topic_three: "AI development and automation",
    ai_status: "PROGRAM IN DEVELOPMENT",
    ai_cta: "Explore the program",
    programs_eyebrow: "04 / FIVE FIELDS OF GROWTH",
    programs_title: "Different disciplines.<br><em>One direction.</em>",
    programs_intro:
      "Each field is its own learning path, yet all share one idea: giving people tools for independent growth and confident progress.",
    coding_title: "Programming",
    coding_text:
      "From logic and the first lines of code to building digital products people can actually use.",
    german_title: "German",
    german_text:
      "A language for education, professional opportunities, and communication in German-speaking environments.",
    english_title: "English",
    english_text:
      "Communication, international education, and direct access to global knowledge.",
    health_title: "Training and health",
    health_text:
      "Strength, endurance, nutrition, recovery, and sustainable habits grounded in knowledge.",
    math_title: "Mathematics",
    math_text:
      "Logic, algebra, calculus, and rigorous thinking — the foundation for engineering, code, and AI.",
    program_explore: "Explore field",
    programs_note:
      "Program content is being developed. Click any field to inspect its structure and register early interest.",
    philosophy_eyebrow: "05 / PRINCIPLES & PHILOSOPHY",
    philosophy_title: "The enduring value of knowledge.<br><em>A new power to act.</em>",
    philosophy_p1:
      "Ancient philosophy reminds us that growth begins with questions, doubt, and the desire to understand. Modern technology offers new tools, but it cannot replace curiosity, discipline, or personal responsibility.",
    philosophy_p2:
      "The YouKnow philosophy is to connect foundational thinking with practical skills. Not to promise an easy path, but to help people build their own path of development.",
    philosophy_photo_caption: "FORM AND THOUGHT",
    philosophy_quote: "“Knowledge gains strength when it becomes action.”",
    philosophy_quote_source: "— THE YOUKNOW PRINCIPLE",
    founder_eyebrow: "06 / THE PERSON BEHIND THE IDEA",
    founder_title: "A big idea begins<br><em>with personal responsibility.</em>",
    founder_intro:
      "YouKnow is being created by Timur Ismailov, known as Larinum — a student at Fergana State Technical University and an entrepreneur who wants to contribute to the development of education in Uzbekistan and Central Asia.",
    founder_role: "Founder of YouKnow · Larinum",
    founder_statement:
      "“I want to build more than another course: an educational ecosystem that helps people learn, grow, and create something new.”",
    founder_text:
      "My approach is built on three things: thinking, discipline, and creation. YouKnow grew from a desire to make relevant knowledge more accessible and connect learning with real opportunities — from first steps to complex professional tasks.",
    vision_eyebrow: "07 / STRATEGY & SCALE",
    vision_title: "From a local beginning —<br><em>to a unified ecosystem.</em>",
    vision_intro:
      "YouKnow’s goal is to build an accessible educational ecosystem and resource for students and everyday learners. Our method: start with focus in Uzbekistan and expand across Central Asia.",
    roadmap_now: "METHOD · STARTING POINT",
    roadmap_uz_title: "Uzbekistan",
    roadmap_uz_text:
      "Developing the brand, launching initial learning products, and validating learning formats locally.",
    roadmap_next: "METHOD · EXPANSION",
    roadmap_ca_title: "Central Asia",
    roadmap_ca_text:
      "Expanding across the region, scaling online education, and adapting programs for new audiences.",
    roadmap_future: "STRATEGIC OUTCOME · CORE GOAL",
    roadmap_future_title: "The YouKnow Educational Ecosystem",
    roadmap_future_text:
      "Not a third separate step, but the destination of the entire strategy: an accessible, flexible resource for students and everyday people — designed to scale toward schools, colleges, universities, and graduate programs.",
    pillar_one: "01 · Students & self-learners",
    pillar_two: "02 · Schools & colleges",
    pillar_three: "03 · Universities & graduate study",
    vision_note:
      "This strategy represents the project’s long-term vision. Stages and timelines will be refined as the project develops.",
    contact_eyebrow: "08 / THE NEXT STEP",
    contact_title: "Every meaningful journey<br><em>begins with a question.</em>",
    contact_text:
      "Tell us which field interests you. We can share updates about program development and future opportunities.",
    contact_button: "Register interest",
    contact_telegram: "Message on Telegram: @YouKnow_AI",
    footer_tagline: "Knowledge that turns into action.",
    footer_explore: "EXPLORE",
    footer_connect: "CONNECT",
    footer_location: "Founded in Uzbekistan · Looking towards Central Asia",
    back_top: "BACK TO TOP ↑",
    modal_eyebrow: "EARLY INTEREST FORM",
    modal_topics_label: "WHAT THE PROGRAM COVERS",
    modal_status:
      "The program is in development. This form is not a payment or confirmation of a place.",
    form_course_label: "Program",
    form_name: "Your name",
    form_name_placeholder: "Name",
    form_contact: "Telegram or e-mail",
    form_contact_placeholder: "@username or name@mail.com",
    form_consent: "I agree to be contacted using the details provided.",
    form_submit: "Register interest",
    form_note:
      "Until a submission service is connected, the application text will be prepared for Telegram.",
    application_title: "YouKnow application",
    application_course: "Program",
    application_name: "Name",
    application_contact: "Contact",
    form_copied: "Your application text is ready and copied. Send it to YouKnow on Telegram:",
    form_copy_fallback: "Copy the text below and send it to YouKnow on Telegram:",
    form_success: "Your application has been sent. Thank you!",
    form_error:
      "The application could not be sent. Please try again or contact us on Telegram.",
    courses: {
      ai: {
        title: "YouKnow AI",
        desc: "Neural networks, prompt engineering, and AI development. Learn to work with AI tools and apply them to study, work, and digital product creation.",
        topics: [
          "Practical work with modern AI tools",
          "Creating effective prompts and workflows",
          "Foundations of AI development and automation",
        ],
      },
      coding: {
        title: "Programming",
        desc: "Learn programming through practice: from logic and basic code to building your own digital projects.",
        topics: [
          "Algorithmic thinking and coding fundamentals",
          "Languages and development tools defined by the curriculum",
          "Building and improving personal projects",
        ],
      },
      german: {
        title: "German",
        desc: "Build language skills step by step for education, professional goals, and communication.",
        topics: [
          "Grammar and active vocabulary",
          "Listening and speaking practice",
          "Reading, writing, and preparation for learning goals",
        ],
      },
      english: {
        title: "English",
        desc: "Practical English for everyday communication, international knowledge, and professional growth.",
        topics: [
          "Speaking practice and listening comprehension",
          "Grammar in real-life contexts",
          "Reading, writing, and professional vocabulary",
        ],
      },
      health: {
        title: "Training and health",
        desc: "A structured approach to physical wellbeing: training, nutrition, recovery, and discipline without promises of quick results.",
        topics: [
          "Strength and general fitness fundamentals",
          "Nutrition, sleep, and recovery",
          "Building sustainable habits",
        ],
      },
      math: {
        title: "Mathematics",
        desc: "Build rigorous logical thinking and a strong mathematical foundation for programming, science, and artificial intelligence.",
        topics: [
          "Logic, proof, and mathematical reasoning",
          "Algebra, functions, and calculus foundations",
          "Mathematics for algorithms, code, and AI",
        ],
      },
    },
  },
};

let currentLanguage = "ru";
let activeCourse = "ai";
let previousFocus = null;

const modalBackdrop = $("#course-modal");
const courseSelect = $("#selected-course");

function t(key) {
  return translations[currentLanguage][key] ?? translations.ru[key] ?? key;
}

function syncCourseSelectOptions() {
  const courses = translations[currentLanguage].courses || translations.ru.courses;
  COURSE_ORDER.forEach((id) => {
    const opt = courseSelect.querySelector(`option[value="${id}"]`);
    if (opt && courses[id]) opt.textContent = courses[id].title;
  });
}

function applyLanguage(language) {
  if (!translations[language]) return;
  currentLanguage = language;
  document.documentElement.lang = language;

  $$("[data-i18n]").forEach((el) => {
    const val = t(el.dataset.i18n);
    if (val !== undefined) el.textContent = val;
  });

  $$("[data-i18n-html]").forEach((el) => {
    const val = t(el.dataset.i18nHtml);
    if (val !== undefined) el.innerHTML = val;
  });

  $$("[data-lang]").forEach((button) => {
    const active = button.dataset.lang === language;
    button.classList.toggle("is-active", active);
    button.setAttribute("aria-pressed", String(active));
  });

  $("#lead-name").placeholder = t("form_name_placeholder");
  $("#lead-contact").placeholder = t("form_contact_placeholder");
  syncCourseSelectOptions();

  const isMenuOpen = $("#menu-toggle").getAttribute("aria-expanded") === "true";
  $("#menu-toggle").setAttribute("aria-label", isMenuOpen ? t("menu_close") : t("menu_open"));
  const menuSpan = $("#menu-toggle span");
  if (menuSpan) menuSpan.textContent = isMenuOpen ? t("menu_close") : t("menu_open");

  if (!modalBackdrop.hidden) renderCourse(activeCourse);
}

function renderCourse(courseId) {
  const courses = translations[currentLanguage].courses || translations.ru.courses;
  const course = courses[courseId] || courses.ai;
  if (!course) return;
  activeCourse = courses[courseId] ? courseId : "ai";
  courseSelect.value = activeCourse;
  const idx = COURSE_ORDER.indexOf(activeCourse) + 1;
  $("#modal-index").textContent = `YOUKNOW / ${String(idx).padStart(2, "0")}`;
  $("#modal-title").textContent = course.title;
  $("#modal-description").textContent = course.desc;
  $("#modal-topics").replaceChildren(
    ...course.topics.map((topic) => {
      const li = document.createElement("li");
      li.textContent = topic;
      return li;
    })
  );
  const feedback = $("#form-feedback");
  feedback.hidden = true;
  feedback.textContent = "";
}

function openModal(courseId) {
  previousFocus = document.activeElement;
  renderCourse(courseId || "ai");
  modalBackdrop.hidden = false;
  modalBackdrop.setAttribute("aria-hidden", "false");
  document.body.classList.add("modal-open");
  setTimeout(() => $("#lead-name").focus(), 50);
}

function closeModal() {
  modalBackdrop.hidden = true;
  modalBackdrop.setAttribute("aria-hidden", "true");
  document.body.classList.remove("modal-open");
  if (previousFocus && typeof previousFocus.focus === "function") previousFocus.focus();
}

/* Language & Modal Triggers */
$$("[data-lang]").forEach((btn) =>
  btn.addEventListener("click", () => applyLanguage(btn.dataset.lang))
);

$$("[data-open-course]").forEach((btn) =>
  btn.addEventListener("click", () => openModal(btn.dataset.openCourse))
);

$$("[data-close-modal]").forEach((btn) => btn.addEventListener("click", closeModal));

modalBackdrop.addEventListener("mousedown", (event) => {
  if (event.target === modalBackdrop) closeModal();
});

courseSelect.addEventListener("change", (event) => {
  renderCourse(event.target.value);
});

document.addEventListener("keydown", (event) => {
  if (event.key === "Escape") {
    if (!modalBackdrop.hidden) {
      closeModal();
      return;
    }
    if (!$("#mobile-menu").hidden) closeMobileMenu();
  }
  if (event.key === "Tab" && !modalBackdrop.hidden) {
    const dialog = modalBackdrop.querySelector(".modal");
    const focusables = $$(
      'button:not([disabled]), input:not([disabled]), select:not([disabled]), a[href]',
      dialog
    ).filter((el) => el.offsetParent !== null);
    if (!focusables.length) return;
    const first = focusables[0];
    const last = focusables[focusables.length - 1];
    if (event.shiftKey && document.activeElement === first) {
      event.preventDefault();
      last.focus();
    } else if (!event.shiftKey && document.activeElement === last) {
      event.preventDefault();
      first.focus();
    }
  }
});

/* Mobile Menu */
const menuToggle = $("#menu-toggle");
const mobileMenu = $("#mobile-menu");

function closeMobileMenu() {
  mobileMenu.hidden = true;
  menuToggle.setAttribute("aria-expanded", "false");
  menuToggle.setAttribute("aria-label", t("menu_open"));
  const span = $("span", menuToggle);
  if (span) span.textContent = t("menu_open");
}

menuToggle.addEventListener("click", () => {
  const willOpen = mobileMenu.hidden;
  mobileMenu.hidden = !willOpen;
  menuToggle.setAttribute("aria-expanded", String(willOpen));
  menuToggle.setAttribute("aria-label", willOpen ? t("menu_close") : t("menu_open"));
  const span = $("span", menuToggle);
  if (span) span.textContent = willOpen ? t("menu_close") : t("menu_open");
});

$$("#mobile-menu a, #mobile-menu button").forEach((el) =>
  el.addEventListener("click", closeMobileMenu)
);

/* Scroll Progress & Header State */
const header = $("#header");
const progressBar = $("#progress-bar");
let scrollTicking = false;

function updateScrollUI() {
  const maxScroll = document.documentElement.scrollHeight - window.innerHeight;
  const progress = maxScroll > 0 ? (window.scrollY / maxScroll) * 100 : 0;
  progressBar.style.width = `${Math.min(100, Math.max(0, progress))}%`;
  header.classList.toggle("is-scrolled", window.scrollY > 12);
  scrollTicking = false;
}

window.addEventListener(
  "scroll",
  () => {
    if (!scrollTicking) {
      window.requestAnimationFrame(updateScrollUI);
      scrollTicking = true;
    }
  },
  { passive: true }
);
updateScrollUI();

/* Scroll Reveal with subtle grid stagger */
const revealEls = $$(".reveal");
revealEls.forEach((el) => {
  const parent = el.parentElement;
  if (
    parent &&
    (parent.classList.contains("direction-grid") ||
      parent.classList.contains("stats") ||
      parent.classList.contains("strategy-methods"))
  ) {
    const index = [...parent.children].indexOf(el);
    if (index > 0) el.style.transitionDelay = `${Math.min(index * 70, 280)}ms`;
  }
});

if (
  "IntersectionObserver" in window &&
  !window.matchMedia("(prefers-reduced-motion: reduce)").matches
) {
  const observer = new IntersectionObserver(
    (entries, obs) => {
      entries.forEach((entry) => {
        if (entry.isIntersecting) {
          entry.target.classList.add("is-visible");
          obs.unobserve(entry.target);
        }
      });
    },
    { threshold: 0.1, rootMargin: "0px 0px -30px 0px" }
  );
  revealEls.forEach((el) => observer.observe(el));
} else {
  revealEls.forEach((el) => el.classList.add("is-visible"));
}

/* Honest Application Form */
const leadForm = $("#lead-form");
leadForm.addEventListener("submit", async (event) => {
  event.preventDefault();
  if (!leadForm.reportValidity()) return;

  const data = new FormData(leadForm);
  const selectedId = String(data.get("course") || activeCourse);
  const courseTitle =
    translations[currentLanguage].courses[selectedId]?.title ||
    translations.ru.courses.ai.title;
  const details = [
    t("application_title"),
    `${t("application_course")}: ${courseTitle}`,
    `${t("application_name")}: ${String(data.get("name")).trim()}`,
    `${t("application_contact")}: ${String(data.get("contact")).trim()}`,
    `Language: ${currentLanguage.toUpperCase()}`,
  ].join("\n");

  const submitBtn = $(".modal__submit", leadForm);
  const feedback = $("#form-feedback");
  submitBtn.disabled = true;
  submitBtn.setAttribute("aria-busy", "true");

  try {
    if (FORM_ENDPOINT.trim()) {
      const res = await fetch(FORM_ENDPOINT, {
        method: "POST",
        headers: { Accept: "application/json" },
        body: data,
      });
      if (!res.ok) throw new Error(`HTTP ${res.status}`);
      feedback.textContent = t("form_success");
      feedback.hidden = false;
      leadForm.reset();
      courseSelect.value = selectedId;
    } else {
      let copied = false;
      try {
        await navigator.clipboard.writeText(details);
        copied = true;
      } catch {
        copied = false;
      }

      feedback.replaceChildren();
      const msg = document.createElement("p");
      msg.textContent = copied ? t("form_copied") : t("form_copy_fallback");
      const tg = document.createElement("a");
      tg.href = "https://t.me/YouKnow_AI";
      tg.target = "_blank";
      tg.rel = "noopener noreferrer";
      tg.textContent = "@YouKnow_AI ↗";
      feedback.append(msg, tg);

      if (!copied) {
        const area = document.createElement("textarea");
        area.value = details;
        area.readOnly = true;
        area.setAttribute("aria-label", t("application_title"));
        area.style.cssText =
          "width:100%;min-height:92px;margin-top:10px;padding:10px;border:1px solid rgba(255,255,255,.22);border-radius:8px;color:#f8f7f2;background:#1b1822;font:12px monospace";
        feedback.append(area);
        area.focus();
        area.select();
      }
      feedback.hidden = false;
    }
  } catch {
    feedback.textContent = t("form_error");
    feedback.hidden = false;
  } finally {
    submitBtn.disabled = false;
    submitBtn.removeAttribute("aria-busy");
  }
});

/* Spotlight Hover Tracking on Buttons & Cards */
const supportsFinePointer =
  window.matchMedia("(pointer: fine)").matches &&
  !window.matchMedia("(prefers-reduced-motion: reduce)").matches;

if (supportsFinePointer) {
  document.addEventListener(
    "pointermove",
    (event) => {
      const target = event.target.closest(".spotlight-surface, .button");
      if (!target) return;
      const rect = target.getBoundingClientRect();
      target.style.setProperty("--mx", `${event.clientX - rect.left}px`);
      target.style.setProperty("--my", `${event.clientY - rect.top}px`);
    },
    { passive: true }
  );

  /* Cosmic Cursor Trail + Precision Halo */
  const canvas = $("#cosmic-cursor");
  const halo = $("#cursor-halo");
  const ctx = canvas ? canvas.getContext("2d") : null;

  if (canvas && ctx && halo) {
    const PALETTE = ["#9AD9D2", "#E9FD3E", "#CBB78D", "#B28DFF"];
    const particles = [];
    let dpr = Math.min(window.devicePixelRatio || 1, 2);
    let width = window.innerWidth;
    let height = window.innerHeight;
    let mouseX = -100;
    let mouseY = -100;
    let haloX = -100;
    let haloY = -100;
    let lastSpawnX = -100;
    let lastSpawnY = -100;
    let rafId = null;
    let haloVisible = false;

    function resizeCanvas() {
      dpr = Math.min(window.devicePixelRatio || 1, 2);
      width = window.innerWidth;
      height = window.innerHeight;
      canvas.width = Math.floor(width * dpr);
      canvas.height = Math.floor(height * dpr);
      ctx.setTransform(dpr, 0, 0, dpr, 0, 0);
    }
    resizeCanvas();
    window.addEventListener("resize", resizeCanvas, { passive: true });

    function spawnParticles(x, y, vx, vy, count) {
      for (let i = 0; i < count; i++) {
        if (particles.length > 90) particles.shift();
        const angle = Math.random() * Math.PI * 2;
        const spread = Math.random() * 0.65;
        particles.push({
          x: x + (Math.random() - 0.5) * 4,
          y: y + (Math.random() - 0.5) * 4,
          vx: vx * 0.08 + Math.cos(angle) * spread,
          vy: vy * 0.08 + Math.sin(angle) * spread - 0.15,
          radius: 1.2 + Math.random() * 2.1,
          life: 1,
          decay: 0.022 + Math.random() * 0.02,
          color: PALETTE[Math.floor(Math.random() * PALETTE.length)],
        });
      }
    }

    function animateCursor() {
      ctx.clearRect(0, 0, width, height);

      haloX += (mouseX - haloX) * 0.24;
      haloY += (mouseY - haloY) * 0.24;
      halo.style.setProperty("--hx", `${haloX}px`);
      halo.style.setProperty("--hy", `${haloY}px`);
      if (!halo.classList.contains("is-hover")) {
        halo.style.transform = `translate3d(${haloX}px, ${haloY}px, 0) scale(1)`;
      } else {
        halo.style.transform = `translate3d(${haloX}px, ${haloY}px, 0) scale(1.65)`;
      }

      for (let i = particles.length - 1; i >= 0; i--) {
        const p = particles[i];
        p.x += p.vx;
        p.y += p.vy;
        p.vx *= 0.96;
        p.vy *= 0.96;
        p.life -= p.decay;

        if (p.life <= 0) {
          particles.splice(i, 1);
          continue;
        }

        ctx.save();
        ctx.globalAlpha = p.life * 0.85;
        ctx.fillStyle = p.color;
        ctx.shadowColor = p.color;
        ctx.shadowBlur = 10;
        ctx.beginPath();
        ctx.arc(p.x, p.y, p.radius * (0.4 + p.life * 0.6), 0, Math.PI * 2);
        ctx.fill();
        ctx.restore();
      }

      const settled =
        particles.length === 0 &&
        Math.abs(mouseX - haloX) < 0.2 &&
        Math.abs(mouseY - haloY) < 0.2;

      if (!settled) {
        rafId = window.requestAnimationFrame(animateCursor);
      } else {
        rafId = null;
      }
    }

    function ensureAnimating() {
      if (!rafId) rafId = window.requestAnimationFrame(animateCursor);
    }

    window.addEventListener(
      "pointermove",
      (event) => {
        if (event.pointerType && event.pointerType !== "mouse") return;
        const dx = event.clientX - lastSpawnX;
        const dy = event.clientY - lastSpawnY;
        mouseX = event.clientX;
        mouseY = event.clientY;

        if (!haloVisible) {
          haloX = mouseX;
          haloY = mouseY;
          haloVisible = true;
          halo.classList.add("is-visible");
        }

        const dist = Math.hypot(dx, dy);
        if (dist > 4) {
          spawnParticles(mouseX, mouseY, dx, dy, dist > 26 ? 3 : 2);
          lastSpawnX = mouseX;
          lastSpawnY = mouseY;
        }

        const overInteractive = Boolean(
          event.target.closest("a, button, .direction-card, .roadmap-card, .stat, .idea-card")
        );
        halo.classList.toggle("is-hover", overInteractive);

        ensureAnimating();
      },
      { passive: true }
    );

    document.addEventListener("mouseleave", () => {
      haloVisible = false;
      halo.classList.remove("is-visible", "is-hover");
    });
  }
}

$("#year").textContent = new Date().getFullYear();
syncCourseSelectOptions();
