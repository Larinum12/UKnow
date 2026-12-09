/* YouKnow — accessible interactions. Add a real endpoint to FORM_ENDPOINT before collecting leads. */
const FORM_ENDPOINT = ""; // Example: https://formspree.io/f/your-id

document.body.classList.add("has-js");
const $ = (selector, root = document) => root.querySelector(selector);
const $$ = (selector, root = document) => [...root.querySelectorAll(selector)];

const translations = {
  ru: {
    nav_about:"О проекте",nav_programs:"Направления",nav_vision:"Стратегия",nav_founder:"Основатель",nav_cta:"Связаться",
    hero_eyebrow:"ОБРАЗОВАНИЕ · ТЕХНОЛОГИИ · МЫШЛЕНИЕ",hero_overline:"ОТ УЗБЕКИСТАНА — К БУДУЩЕМУ ОБРАЗОВАНИЯ",hero_title:"Знать больше.<br><em>Думать глубже.</em><br>Создавать своё.",hero_lead:"YouKnow объединяет фундаментальные знания и навыки, которые меняют мир: от искусственного интеллекта и программирования до языков, здоровья и самостоятельного мышления.",hero_primary:"Исследовать направления",hero_secondary:"Идея проекта",hero_meta_one:"Флагман — YouKnow AI",hero_meta_two:"Дополнительных направлений",hero_meta_three:"Траектории развития",hero_image_title:"Разум — главный инструмент будущего.",hero_image_subtitle:"Классическая форма. Современное мышление.",hero_bottom_left:"МЫСЛИТЬ · УЧИТЬСЯ · СОЗДАВАТЬ",scroll_label:"ЛИСТАЙТЕ НИЖЕ",
    manifesto_text:"Образование должно давать не только <em>информацию</em>,<br>но и способность превращать её в <strong>действие.</strong>",
    about_eyebrow:"ЗАЧЕМ МЫ СОЗДАЁМ ЭТО · 02",about_title:"Не просто учиться.<br><em>Уметь больше.</em>",about_intro:"YouKnow задуман как персонализированная образовательная среда, в которой человек может осваивать востребованные знания в удобном формате и связывать обучение с реальными задачами.",about_story_title:"Образование, которое развивается вместе с человеком.",about_story_p1:"Мы строим не набор разрозненных курсов, а основу будущей образовательной экосистемы. Её задача — сделать сложные и важные области знаний понятными, доступными и применимыми.",about_story_p2:"В центре — ученик: его цель, темп, уровень подготовки и интересы. Технологии помогают персонализировать путь, а практика превращает знания в навык.",about_story_link:"Посмотреть направления",format_offline_title:"Очно в Узбекистане",format_offline_text:"Живое обучение, практические занятия и работа с преподавателем там, где доступен очный формат.",format_online_title:"Онлайн по СНГ",format_online_text:"Доступ к обучению из Узбекистана и других стран СНГ — без привязки к одному городу.",format_personal_title:"Персональная траектория",format_personal_text:"Содержание, сложность и темп обучения должны учитывать задачу конкретного человека.",
    ai_eyebrow:"ФЛАГМАНСКОЕ НАПРАВЛЕНИЕ · 03",ai_lead:"Искусственный интеллект — не просто тема для изучения. Это новый рабочий инструмент. Мы учим понимать его возможности, правильно ставить задачи и создавать с его помощью реальные решения.",ai_topic_one:"Нейросети и AI-инструменты",ai_topic_two:"Промпт-инжиниринг",ai_topic_three:"AI-разработка и автоматизация",ai_status:"Развитие программы",ai_cta:"Узнать о программе",
    programs_eyebrow:"ПЯТЬ ОБЛАСТЕЙ РОСТА · 04",programs_title:"Разные дисциплины.<br><em>Общий вектор.</em>",programs_intro:"Каждое направление — отдельная траектория, но все они объединены общей идеей: дать человеку инструменты для самостоятельного развития и уверенного движения вперёд.",coding_title:"Программирование",coding_text:"От логики и первых строк кода до разработки цифровых продуктов, которыми действительно пользуются.",german_title:"Немецкий язык",german_text:"Язык для образования, профессиональных возможностей и общения в немецкоязычной среде.",english_title:"Английский язык",english_text:"Коммуникация, международное образование и свободный доступ к глобальным знаниям.",health_title:"Тренировки и здоровье",health_text:"Сила, выносливость, питание, восстановление и устойчивые привычки на основе знаний.",russian_title:"Русский язык",russian_text:"Грамотная речь, ясное письмо, аргументация и уверенная коммуникация.",program_explore:"О направлении",programs_note:"Содержание программ формируется. Оставьте заявку, чтобы узнать о запуске выбранного направления.",
    philosophy_eyebrow:"ПРИНЦИПЫ · 05",philosophy_title:"Вечная ценность знания.<br><em>Новая сила действия.</em>",philosophy_p1:"Античная философия напоминает: развитие начинается с вопроса, сомнения и стремления понять. Современные технологии дают новые инструменты, но не заменяют любознательность, дисциплину и ответственность человека.",philosophy_p2:"Философия YouKnow — соединить фундаментальное мышление с практическими навыками. Не обещать лёгкий путь, а помогать строить собственную траекторию развития.",philosophy_quote:"Знание обретает силу, когда становится действием.",philosophy_quote_source:"ПРИНЦИП YOUKNOW",philosophy_photo_caption:"ФОРМА И МЫСЛЬ",
    founder_eyebrow:"ЧЕЛОВЕК ЗА ИДЕЕЙ · 06",founder_title:"Большая идея начинается<br><em>с личной ответственности.</em>",founder_intro:"YouKnow создаёт Тимур Исмаилов — студент Ферганского государственного технического университета и предприниматель, который хочет внести собственный вклад в развитие образования Узбекистана и Центральной Азии.",founder_role:"Основатель YouKnow",founder_statement:"«Я хочу создать не очередной курс, а собственную образовательную экосистему — ресурс, который помогает человеку учиться, расти и создавать новое». ",founder_text:"Мой подход строится на трёх вещах: мышлении, дисциплине и созидании. Идея YouKnow выросла из стремления сделать актуальные знания доступнее и связать обучение с реальными возможностями — от первых шагов до сложных профессиональных задач.",
    vision_eyebrow:"ВЕКТОР РАЗВИТИЯ · 07",vision_title:"От локального старта<br><em>к широкой системе.</em>",vision_intro:"Долгосрочная цель YouKnow — развить доступную и гибкую образовательную инфраструктуру, которую можно адаптировать для самостоятельного обучения и образовательных учреждений.",roadmap_now:"ТОЧКА СТАРТА",roadmap_uz_title:"Узбекистан",roadmap_uz_text:"Развитие бренда, первые образовательные продукты и проверка форматов обучения.",roadmap_next:"СЛЕДУЮЩИЙ ЭТАП",roadmap_ca_title:"Центральная Азия",roadmap_ca_text:"Масштабирование онлайн-обучения и адаптация программ для новых аудиторий.",roadmap_future:"ДОЛГОСРОЧНОЕ ВИДЕНИЕ",roadmap_future_title:"Образовательная экосистема",roadmap_future_text:"Инструменты и программы для учеников, школ, колледжей, университетов и магистратуры.",vision_note:"Дорожная карта отражает стратегическое видение проекта. Этапы и сроки будут уточняться по мере развития.",
    contact_eyebrow:"СЛЕДУЮЩИЙ ШАГ · 08",contact_title:"Любое большое развитие<br><em>начинается с вопроса.</em>",contact_text:"Расскажите, какое направление вам интересно. Мы сможем сообщить о развитии программы и следующих возможностях.",contact_button:"Оставить заявку",contact_telegram:"Или напишите нам в Telegram",footer_tagline:"Знания, которые становятся действием.",footer_explore:"ИССЛЕДОВАТЬ",footer_connect:"СВЯЗАТЬСЯ",footer_email_note:"(адрес заменить перед запуском)",footer_location:"Основано в Узбекистане · Вектор — Центральная Азия",back_top:"НАВЕРХ ↑",
    modal_eyebrow:"ПРЕДВАРИТЕЛЬНАЯ ЗАЯВКА",modal_topics_label:"ЧТО ВНУТРИ НАПРАВЛЕНИЯ",modal_status:"Программа находится в разработке. Заявка не является оплатой или подтверждением места.",form_name:"Ваше имя",form_name_placeholder:"Имя",form_contact:"Telegram или email",form_contact_placeholder:"@username или email",form_consent:"Согласен(на) на связь по оставленному контакту.",form_submit:"Отправить интерес",form_note:"До подключения сервиса приёма заявок текст будет подготовлен для отправки в Telegram.",application_title:"Заявка YouKnow",application_course:"Направление",application_name:"Имя",application_contact:"Контакт",form_copied:"Текст заявки подготовлен и скопирован. Отправьте его в Telegram YouKnow.",form_copy_fallback:"Скопируйте текст ниже и отправьте его в Telegram YouKnow.",form_success:"Заявка отправлена. Спасибо!",form_error:"Не удалось отправить заявку. Попробуйте ещё раз или напишите нам в Telegram.",
    courses:{ai:{title:"YouKnow AI",desc:"Нейросети, промпт-инжиниринг и AI-разработка. Осваивайте инструменты искусственного интеллекта и учитесь применять их в учёбе, работе и создании цифровых продуктов.",topics:["Практическая работа с современными AI-инструментами","Создание эффективных запросов и рабочих процессов","Основы AI-разработки и автоматизации"]},coding:{title:"Программирование",desc:"Изучение принципов программирования через практику: от логики и базового кода до собственных цифровых проектов.",topics:["Алгоритмическое мышление и основы кода","Языки и инструменты разработки — по программе курса","Создание и развитие собственных проектов"]},german:{title:"Немецкий язык",desc:"Последовательное развитие языковых навыков для обучения, профессиональных задач и общения.",topics:["Грамматика и активный словарный запас","Практика аудирования и разговорной речи","Чтение, письмо и подготовка к учебным целям"]},english:{title:"Английский язык",desc:"Практический английский для повседневного общения, доступа к международным знаниям и профессионального роста.",topics:["Разговорная практика и понимание речи","Грамматика в контексте реальных задач","Чтение, письмо и профессиональная лексика"]},health:{title:"Тренировки и здоровье",desc:"Системный подход к физической форме: тренировки, питание, восстановление и дисциплина без обещаний быстрых результатов.",topics:["Основы силовой и общей физической подготовки","Питание, сон и восстановление","Формирование устойчивых привычек"]},russian:{title:"Русский язык",desc:"Развитие грамотной речи и письма, умения ясно излагать мысли, аргументировать и общаться.",topics:["Орфография, пунктуация и грамматика","Работа с текстом и письменная речь","Устная коммуникация и аргументация"]}}
  },
  uz: {
    nav_about:"Loyiha haqida",nav_programs:"Yo‘nalishlar",nav_vision:"Strategiya",nav_founder:"Asoschi",nav_cta:"Bog‘lanish",
    hero_eyebrow:"TA’LIM · TEXNOLOGIYA · TAFAKKUR",hero_overline:"O‘ZBEKISTONDAN — TA’LIM KELAJAGI SARI",hero_title:"Ko‘proq bil.<br><em>Chuqurroq o‘yla.</em><br>O‘z yo‘lingni yarat.",hero_lead:"YouKnow sun’iy intellekt va dasturlashdan tortib tillar, salomatlik va mustaqil fikrlashgacha bo‘lgan zamonaviy ko‘nikmalarni fundamental bilimlar bilan birlashtiradi.",hero_primary:"Yo‘nalishlarni ko‘rish",hero_secondary:"Loyiha g‘oyasi",hero_meta_one:"Asosiy yo‘nalish — YouKnow AI",hero_meta_two:"Qo‘shimcha yo‘nalish",hero_meta_three:"Rivojlanish yo‘llari",hero_image_title:"Aql — kelajakning asosiy vositasi.",hero_image_subtitle:"Klassik shakl. Zamonaviy tafakkur.",hero_bottom_left:"FIKRLA · O‘RGAN · YARAT",scroll_label:"PASTGA O‘TING",
    manifesto_text:"Ta’lim faqat <em>ma’lumot</em> berish bilan cheklanmasligi,<br>balki uni <strong>amalga</strong> aylantirishni o‘rgatishi kerak.",
    about_eyebrow:"LOYIHA MAQSADI · 02",about_title:"Shunchaki o‘rganish emas.<br><em>Ko‘proq qila olish.</em>",about_intro:"YouKnow — inson talab yuqori bo‘lgan bilimlarni qulay shaklda o‘zlashtirishi va o‘qishni amaliy vazifalar bilan bog‘lashi uchun yaratilayotgan shaxsiylashtirilgan ta’lim muhiti.",about_story_title:"Inson bilan birga rivojlanadigan ta’lim.",about_story_p1:"Biz alohida kurslar to‘plamini emas, kelajakdagi ta’lim ekotizimining asosini qurmoqdamiz. Maqsad — murakkab va muhim bilim sohalarini tushunarli, qulay va amalda qo‘llash mumkin qilish.",about_story_p2:"Markazda o‘quvchi turadi: uning maqsadi, sur’ati, tayyorgarligi va qiziqishlari. Texnologiyalar individual yo‘lni shakllantirishga, amaliyot esa bilimni ko‘nikmaga aylantirishga yordam beradi.",about_story_link:"Yo‘nalishlarni ko‘rish",format_offline_title:"O‘zbekistonda oflayn",format_offline_text:"Oflayn format mavjud bo‘lgan joylarda jonli darslar, amaliy mashg‘ulotlar va o‘qituvchi bilan ishlash.",format_online_title:"MDH bo‘ylab onlayn",format_online_text:"O‘zbekiston va MDHning boshqa mamlakatlaridan, bitta shaharga bog‘lanmasdan ta’lim olish.",format_personal_title:"Shaxsiy o‘quv yo‘li",format_personal_text:"Ta’lim mazmuni, murakkabligi va sur’ati insonning aniq maqsadini hisobga olishi kerak.",
    ai_eyebrow:"ASOSIY YO‘NALISH · 03",ai_lead:"Sun’iy intellekt — shunchaki o‘rganiladigan mavzu emas. Bu yangi ish vositasi. Biz uning imkoniyatlarini tushunish, to‘g‘ri vazifa qo‘yish va real yechimlar yaratishda foydalanishni o‘rgatamiz.",ai_topic_one:"Neyron tarmoqlar va AI vositalari",ai_topic_two:"Prompt injiniring",ai_topic_three:"AI dasturlash va avtomatlashtirish",ai_status:"Dastur ishlab chiqilmoqda",ai_cta:"Dastur haqida bilish",
    programs_eyebrow:"RIVOJLANISHNING BESH SOHASI · 04",programs_title:"Turli fanlar.<br><em>Yagona yo‘nalish.</em>",programs_intro:"Har bir yo‘nalish alohida o‘quv yo‘lidir, ammo barchasini umumiy g‘oya birlashtiradi: insonning mustaqil rivojlanishi va oldinga ishonch bilan harakatlanishi uchun vositalar berish.",coding_title:"Dasturlash",coding_text:"Mantiq va dastlabki kod satrlaridan tortib, odamlar foydalanadigan raqamli mahsulotlarni yaratishgacha.",german_title:"Nemis tili",german_text:"Ta’lim, kasbiy imkoniyatlar va nemis tilidagi muhitda muloqot qilish uchun til.",english_title:"Ingliz tili",english_text:"Muloqot, xalqaro ta’lim va global bilimlardan erkin foydalanish.",health_title:"Mashg‘ulot va salomatlik",health_text:"Kuch, chidamlilik, ovqatlanish, tiklanish va bilimga asoslangan barqaror odatlar.",russian_title:"Rus tili",russian_text:"Savodli nutq, ravon yozish, fikrni asoslash va ishonchli muloqot.",program_explore:"Yo‘nalish haqida",programs_note:"Dasturlar mazmuni ishlab chiqilmoqda. Tanlangan yo‘nalishning boshlanishi haqida bilish uchun ariza qoldiring.",
    philosophy_eyebrow:"TAMOYILLAR · 05",philosophy_title:"Bilimning abadiy qadri.<br><em>Harakatning yangi kuchi.</em>",philosophy_p1:"Antik falsafa rivojlanish savol berish, shubha va tushunishga intilishdan boshlanishini eslatadi. Zamonaviy texnologiyalar yangi vositalar beradi, ammo insonning qiziquvchanligi, intizomi va mas’uliyatini almashtirmaydi.",philosophy_p2:"YouKnow falsafasi — fundamental tafakkurni amaliy ko‘nikmalar bilan birlashtirish. Oson yo‘lni va’da qilmasdan, insonning o‘z rivojlanish yo‘lini qurishiga yordam berish.",philosophy_quote:"Bilim harakatga aylanganda kuchga ega bo‘ladi.",philosophy_quote_source:"YOUKNOW TAMOYILI",philosophy_photo_caption:"SHAKL VA TAFAKKUR",
    founder_eyebrow:"G‘OYA ORTIDAGI INSON · 06",founder_title:"Katta g‘oya<br><em>shaxsiy mas’uliyatdan boshlanadi.</em>",founder_intro:"YouKnow loyihasini Farg‘ona davlat texnika universiteti talabasi va O‘zbekiston hamda Markaziy Osiyo ta’limiga o‘z hissasini qo‘shmoqchi bo‘lgan tadbirkor Timur Ismoilov yaratmoqda.",founder_role:"YouKnow asoschisi",founder_statement:"«Men navbatdagi kursni emas, inson o‘rganishi, rivojlanishi va yangilik yaratishiga yordam beradigan o‘z ta’lim ekotizimimni yaratmoqchiman». ",founder_text:"Mening yondashuvim uch narsaga asoslanadi: tafakkur, intizom va yaratuvchanlik. YouKnow g‘oyasi zamonaviy bilimlarni qulayroq qilish va ta’limni real imkoniyatlar bilan bog‘lash istagidan tug‘ildi.",
    vision_eyebrow:"RIVOJLANISH YO‘NALISHI · 07",vision_title:"Mahalliy boshlanishdan<br><em>keng tizim sari.</em>",vision_intro:"YouKnow’ning uzoq muddatli maqsadi — mustaqil ta’lim va ta’lim muassasalariga moslashtirish mumkin bo‘lgan qulay hamda moslashuvchan ta’lim infratuzilmasini rivojlantirish.",roadmap_now:"BOSHLANISH NUQTASI",roadmap_uz_title:"O‘zbekiston",roadmap_uz_text:"Brendni rivojlantirish, ilk ta’lim mahsulotlari va o‘qitish formatlarini sinovdan o‘tkazish.",roadmap_next:"KEYINGI BOSQICH",roadmap_ca_title:"Markaziy Osiyo",roadmap_ca_text:"Onlayn ta’limni kengaytirish va dasturlarni yangi auditoriyalarga moslashtirish.",roadmap_future:"UZOQ MUDDATLI MAQSAD",roadmap_future_title:"Ta’lim ekotizimi",roadmap_future_text:"Maktab o‘quvchilari, maktablar, kollejlar, universitetlar va magistratura uchun vosita va dasturlar.",vision_note:"Yo‘l xaritasi loyihaning strategik qarashini ifodalaydi. Bosqichlar va muddatlar rivojlanish jarayonida aniqlashtiriladi.",
    contact_eyebrow:"KEYINGI QADAM · 08",contact_title:"Har qanday katta rivojlanish<br><em>savoldan boshlanadi.</em>",contact_text:"Sizni qaysi yo‘nalish qiziqtirishini yozing. Dastur va keyingi imkoniyatlar haqida xabar beramiz.",contact_button:"Ariza qoldirish",contact_telegram:"Yoki Telegram orqali yozing",footer_tagline:"Harakatga aylanadigan bilimlar.",footer_explore:"KO‘RIB CHIQISH",footer_connect:"BOG‘LANISH",footer_email_note:"(ishga tushirishdan oldin almashtiring)",footer_location:"O‘zbekistonda asos solingan · Markaziy Osiyo sari",back_top:"YUQORIGA ↑",
    modal_eyebrow:"DASTLABKI ARIZA",modal_topics_label:"YO‘NALISH MAZMUNI",modal_status:"Dastur ishlab chiqilmoqda. Ariza to‘lov yoki joy tasdig‘i hisoblanmaydi.",form_name:"Ismingiz",form_name_placeholder:"Ism",form_contact:"Telegram yoki email",form_contact_placeholder:"@username yoki email",form_consent:"Qoldirilgan kontakt orqali bog‘lanishga roziman.",form_submit:"Qiziqish bildirish",form_note:"Arizalarni qabul qilish xizmati ulanmaguncha matn Telegramga yuborish uchun tayyorlanadi.",application_title:"YouKnow arizasi",application_course:"Yo‘nalish",application_name:"Ism",application_contact:"Kontakt",form_copied:"Ariza matni tayyorlandi va nusxalandi. Uni YouKnow Telegramiga yuboring.",form_copy_fallback:"Quyidagi matnni nusxalab, YouKnow Telegramiga yuboring.",form_success:"Ariza yuborildi. Rahmat!",form_error:"Arizani yuborib bo‘lmadi. Qayta urinib ko‘ring yoki Telegram orqali yozing.",
    courses:{ai:{title:"YouKnow AI",desc:"Neyron tarmoqlar, prompt injiniring va AI dasturlash. Sun’iy intellekt vositalarini o‘rganing va ularni ta’lim, ish hamda raqamli mahsulotlar yaratishda qo‘llang.",topics:["Zamonaviy AI vositalari bilan amaliy ishlash","Samarali so‘rovlar va ish jarayonlarini yaratish","AI dasturlash va avtomatlashtirish asoslari"]},coding:{title:"Dasturlash",desc:"Amaliyot orqali dasturlash tamoyillarini o‘rganish: mantiq va asosiy koddan o‘z raqamli loyihalaringizgacha.",topics:["Algoritmik fikrlash va kod asoslari","Kurs dasturiga muvofiq dasturlash tillari va vositalari","Shaxsiy loyihalarni yaratish va rivojlantirish"]},german:{title:"Nemis tili",desc:"Ta’lim, kasbiy vazifalar va muloqot uchun til ko‘nikmalarini bosqichma-bosqich rivojlantirish.",topics:["Grammatika va faol lug‘at","Tinglab tushunish va gapirish amaliyoti","O‘qish, yozish va ta’lim maqsadlariga tayyorgarlik"]},english:{title:"Ingliz tili",desc:"Kundalik muloqot, xalqaro bilimlarga kirish va kasbiy rivojlanish uchun amaliy ingliz tili.",topics:["Gapirish va eshitib tushunish amaliyoti","Haqiqiy vaziyatlarda grammatika","O‘qish, yozish va kasbiy leksika"]},health:{title:"Mashg‘ulot va salomatlik",desc:"Jismoniy holatga tizimli yondashuv: mashg‘ulot, ovqatlanish, tiklanish va intizom.",topics:["Kuch va umumiy jismoniy tayyorgarlik asoslari","Ovqatlanish, uyqu va tiklanish","Barqaror odatlarni shakllantirish"]},russian:{title:"Rus tili",desc:"Savodli nutq va yozuv, fikrni aniq ifodalash, dalillash va samarali muloqot ko‘nikmalarini rivojlantirish.",topics:["Imlo, tinish belgilari va grammatika","Matn bilan ishlash va yozma nutq","Og‘zaki muloqot va dalillash"]}}
  },
  en: {
    nav_about:"About",nav_programs:"Programs",nav_vision:"Vision",nav_founder:"Founder",nav_cta:"Contact",
    hero_eyebrow:"EDUCATION · TECHNOLOGY · THINKING",hero_overline:"FROM UZBEKISTAN — TOWARDS THE FUTURE OF EDUCATION",hero_title:"Know more.<br><em>Think deeper.</em><br>Create your own.",hero_lead:"YouKnow connects foundational knowledge with skills shaping the world — from artificial intelligence and programming to languages, health, and independent thinking.",hero_primary:"Explore programs",hero_secondary:"The idea",hero_meta_one:"Flagship — YouKnow AI",hero_meta_two:"Additional fields",hero_meta_three:"Paths of growth",hero_image_title:"The mind is the key tool of the future.",hero_image_subtitle:"Classical form. Modern thinking.",hero_bottom_left:"THINK · LEARN · CREATE",scroll_label:"SCROLL TO EXPLORE",
    manifesto_text:"Education should provide more than <em>information</em>;<br>it should build the ability to turn it into <strong>action.</strong>",
    about_eyebrow:"WHY WE ARE BUILDING THIS · 02",about_title:"Not just learning.<br><em>Becoming capable.</em>",about_intro:"YouKnow is envisioned as a personalised learning environment where people can gain relevant knowledge in a convenient format and connect learning to practical goals.",about_story_title:"Education that grows with the individual.",about_story_p1:"We are not building a collection of unrelated courses, but the foundation of a future educational ecosystem. Its purpose is to make complex and important fields understandable, accessible, and useful.",about_story_p2:"The learner is at the centre: their goals, pace, preparation, and interests. Technology can personalise the path; practice turns knowledge into capability.",about_story_link:"Explore programs",format_offline_title:"In person in Uzbekistan",format_offline_text:"Face-to-face learning, practical sessions, and teacher support wherever an in-person format is available.",format_online_title:"Online across the CIS",format_online_text:"Access learning from Uzbekistan and other CIS countries without being tied to one city.",format_personal_title:"A personal learning path",format_personal_text:"Content, difficulty, and pace should reflect the learner’s specific goals.",
    ai_eyebrow:"FLAGSHIP PROGRAM · 03",ai_lead:"Artificial intelligence is more than a subject to study. It is a new working tool. We aim to help learners understand its capabilities, give it clear instructions, and build practical solutions with it.",ai_topic_one:"Neural networks and AI tools",ai_topic_two:"Prompt engineering",ai_topic_three:"AI development and automation",ai_status:"Program in development",ai_cta:"Explore the program",
    programs_eyebrow:"FIVE FIELDS OF GROWTH · 04",programs_title:"Different disciplines.<br><em>One direction.</em>",programs_intro:"Each field is its own learning path, yet all share one idea: giving people tools for independent growth and confident progress.",coding_title:"Programming",coding_text:"From logic and the first lines of code to building digital products people can actually use.",german_title:"German",german_text:"A language for education, professional opportunities, and communication in German-speaking environments.",english_title:"English",english_text:"Communication, international education, and direct access to global knowledge.",health_title:"Training and health",health_text:"Strength, endurance, nutrition, recovery, and sustainable habits grounded in knowledge.",russian_title:"Russian",russian_text:"Clear speech, confident writing, sound argument, and effective communication.",program_explore:"Explore field",programs_note:"Program content is being developed. Register your interest to receive updates about the selected field.",
    philosophy_eyebrow:"PRINCIPLES · 05",philosophy_title:"The enduring value of knowledge.<br><em>A new power to act.</em>",philosophy_p1:"Ancient philosophy reminds us that growth begins with questions, doubt, and the desire to understand. Modern technology offers new tools, but it cannot replace curiosity, discipline, or personal responsibility.",philosophy_p2:"The YouKnow philosophy is to connect foundational thinking with practical skills. Not to promise an easy path, but to help people build their own path of development.",philosophy_quote:"Knowledge gains strength when it becomes action.",philosophy_quote_source:"THE YOUKNOW PRINCIPLE",philosophy_photo_caption:"FORM AND THOUGHT",
    founder_eyebrow:"THE PERSON BEHIND THE IDEA · 06",founder_title:"A big idea begins<br><em>with personal responsibility.</em>",founder_intro:"YouKnow is being created by Timur Ismailov — a student at Fergana State Technical University and an entrepreneur who wants to contribute to the development of education in Uzbekistan and Central Asia.",founder_role:"Founder of YouKnow",founder_statement:"“I want to build more than another course: an educational ecosystem that helps people learn, grow, and create something new.”",founder_text:"My approach is built on three things: thinking, discipline, and creation. YouKnow grew from a desire to make relevant knowledge more accessible and connect learning with real opportunities — from first steps to complex professional tasks.",
    vision_eyebrow:"DIRECTION OF GROWTH · 07",vision_title:"From a local beginning<br><em>to a wider system.</em>",vision_intro:"YouKnow’s long-term goal is to develop an accessible, flexible educational infrastructure that can support independent learning and be adapted for educational institutions.",roadmap_now:"STARTING POINT",roadmap_uz_title:"Uzbekistan",roadmap_uz_text:"Developing the brand, launching initial learning products, and validating learning formats.",roadmap_next:"NEXT STAGE",roadmap_ca_title:"Central Asia",roadmap_ca_text:"Expanding online learning and adapting programs for new audiences.",roadmap_future:"LONG-TERM VISION",roadmap_future_title:"An educational ecosystem",roadmap_future_text:"Tools and programs for learners, schools, colleges, universities, and postgraduate education.",vision_note:"This roadmap represents the project’s strategic vision. Stages and timelines will be refined as the project develops.",
    contact_eyebrow:"THE NEXT STEP · 08",contact_title:"Every meaningful journey<br><em>begins with a question.</em>",contact_text:"Tell us which field interests you. We can share updates about program development and future opportunities.",contact_button:"Register interest",contact_telegram:"Or message us on Telegram",footer_tagline:"Knowledge that turns into action.",footer_explore:"EXPLORE",footer_connect:"CONNECT",footer_email_note:"(replace before launch)",footer_location:"Founded in Uzbekistan · Looking towards Central Asia",back_top:"BACK TO TOP ↑",
    modal_eyebrow:"EARLY INTEREST FORM",modal_topics_label:"WHAT THE PROGRAM COVERS",modal_status:"The program is in development. This form is not a payment or confirmation of a place.",form_name:"Your name",form_name_placeholder:"Name",form_contact:"Telegram or email",form_contact_placeholder:"@username or email",form_consent:"I agree to be contacted using the details provided.",form_submit:"Register interest",form_note:"Until a submission service is connected, the application text will be prepared for Telegram.",application_title:"YouKnow application",application_course:"Program",application_name:"Name",application_contact:"Contact",form_copied:"Your application text is ready and copied. Send it to YouKnow on Telegram.",form_copy_fallback:"Copy the text below and send it to YouKnow on Telegram.",form_success:"Your application has been sent. Thank you!",form_error:"The application could not be sent. Please try again or contact us on Telegram.",
    courses:{ai:{title:"YouKnow AI",desc:"Neural networks, prompt engineering, and AI development. Learn to work with AI tools and apply them to study, work, and digital product creation.",topics:["Practical work with modern AI tools","Creating effective prompts and workflows","Foundations of AI development and automation"]},coding:{title:"Programming",desc:"Learn programming through practice: from logic and basic code to building your own digital projects.",topics:["Algorithmic thinking and coding fundamentals","Languages and development tools defined by the curriculum","Building and improving personal projects"]},german:{title:"German",desc:"Build language skills step by step for education, professional goals, and communication.",topics:["Grammar and active vocabulary","Listening and speaking practice","Reading, writing, and preparation for learning goals"]},english:{title:"English",desc:"Practical English for everyday communication, international knowledge, and professional growth.",topics:["Speaking practice and listening comprehension","Grammar in real-life contexts","Reading, writing, and professional vocabulary"]},health:{title:"Training and health",desc:"A structured approach to physical wellbeing: training, nutrition, recovery, and discipline without promises of quick results.",topics:["Strength and general fitness fundamentals","Nutrition, sleep, and recovery","Building sustainable habits"]},russian:{title:"Russian",desc:"Develop clear speech and writing, express ideas precisely, build arguments, and communicate with confidence.",topics:["Spelling, punctuation, and grammar","Working with texts and written communication","Speaking and argumentation"]}}
  }
};

let currentLanguage = "ru";
let activeCourse = "ai";
let previousFocus = null;
const modal = $("#course-modal");

function t(key) { return translations[currentLanguage][key] ?? translations.ru[key] ?? key; }
function applyLanguage(language) {
  if (!translations[language]) return;
  currentLanguage = language;
  document.documentElement.lang = language;
  $$('[data-i18n]').forEach((el) => { const value = t(el.dataset.i18n); if (value !== undefined) el.textContent = value; });
  $$('[data-i18n-html]').forEach((el) => { const value = t(el.dataset.i18nHtml); if (value !== undefined) el.innerHTML = value; });
  $$('[data-lang]').forEach((button) => {
    const active = button.dataset.lang === language;
    button.classList.toggle("is-active", active);
    button.setAttribute("aria-pressed", String(active));
  });
  $("#lead-name").placeholder = t("form_name_placeholder");
  $("#lead-contact").placeholder = t("form_contact_placeholder");
  if (modal.classList.contains("is-open")) renderCourse(activeCourse);
}

function renderCourse(courseId) {
  const course = translations[currentLanguage].courses[courseId] || translations.ru.courses[courseId];
  if (!course) return;
  activeCourse = courseId;
  $("#selected-course").value = courseId;
  $("#modal-index").textContent = `YOUKNOW / ${String(["ai","coding","german","english","health","russian"].indexOf(courseId) + 1).padStart(2,"0")}`;
  $("#modal-title").textContent = course.title;
  $("#modal-description").textContent = course.desc;
  $("#modal-topics").replaceChildren(...course.topics.map((topic) => { const li = document.createElement("li"); li.textContent = topic; return li; }));
  $("#form-feedback").hidden = true;
  $("#form-feedback").textContent = "";
}
function openModal(courseId) {
  previousFocus = document.activeElement;
  renderCourse(courseId || "ai");
  modal.classList.add("is-open");
  modal.setAttribute("aria-hidden", "false");
  document.body.classList.add("modal-open");
  setTimeout(() => $("#lead-name").focus(), 60);
}
function closeModal() {
  modal.classList.remove("is-open");
  modal.setAttribute("aria-hidden", "true");
  document.body.classList.remove("modal-open");
  if (previousFocus && typeof previousFocus.focus === "function") previousFocus.focus();
}

$$('[data-lang]').forEach((button) => button.addEventListener("click", () => applyLanguage(button.dataset.lang)));
$$('[data-open-course]').forEach((button) => button.addEventListener("click", () => openModal(button.dataset.openCourse)));
$$('[data-close-modal]').forEach((button) => button.addEventListener("click", closeModal));
document.addEventListener("keydown", (event) => {
  if (event.key === "Escape" && modal.classList.contains("is-open")) closeModal();
  if (event.key === "Tab" && modal.classList.contains("is-open")) {
    const focusables = $$('button:not([disabled]), input:not([disabled]), a[href]', modal.querySelector(".modal__dialog")).filter((el) => el.offsetParent !== null);
    if (!focusables.length) return;
    const first = focusables[0], last = focusables[focusables.length - 1];
    if (event.shiftKey && document.activeElement === first) { event.preventDefault(); last.focus(); }
    else if (!event.shiftKey && document.activeElement === last) { event.preventDefault(); first.focus(); }
  }
});

const menuToggle = $("#menu-toggle");
const mobileMenu = $("#mobile-menu");
menuToggle.addEventListener("click", () => {
  const open = menuToggle.getAttribute("aria-expanded") === "true";
  menuToggle.setAttribute("aria-expanded", String(!open));
  menuToggle.setAttribute("aria-label", open ? "Открыть меню" : "Закрыть меню");
  mobileMenu.hidden = open;
});
$$("#mobile-menu a").forEach((link) => link.addEventListener("click", () => {
  mobileMenu.hidden = true;
  menuToggle.setAttribute("aria-expanded", "false");
  menuToggle.setAttribute("aria-label", "Открыть меню");
}));

const header = $("#header");
const progressBar = $("#progress-bar");
let ticking = false;
function updateScrollUI() {
  const maxScroll = document.documentElement.scrollHeight - window.innerHeight;
  const progress = maxScroll > 0 ? (window.scrollY / maxScroll) * 100 : 0;
  progressBar.style.width = `${Math.min(100, Math.max(0, progress))}%`;
  header.classList.toggle("is-scrolled", window.scrollY > 12);
  ticking = false;
}
window.addEventListener("scroll", () => { if (!ticking) { window.requestAnimationFrame(updateScrollUI); ticking = true; } }, { passive: true });
updateScrollUI();

const revealObserver = "IntersectionObserver" in window ? new IntersectionObserver((entries, observer) => {
  entries.forEach((entry) => { if (entry.isIntersecting) { entry.target.classList.add("is-visible"); observer.unobserve(entry.target); } });
}, { threshold: 0.12, rootMargin: "0px 0px -35px 0px" }) : null;
if (revealObserver) $$(".reveal").forEach((el) => revealObserver.observe(el));
else $$(".reveal").forEach((el) => el.classList.add("is-visible"));

const leadForm = $("#lead-form");
leadForm.addEventListener("submit", async (event) => {
  event.preventDefault();
  if (!leadForm.reportValidity()) return;
  const data = new FormData(leadForm);
  const details = [
    `${t("application_title") || "YouKnow"}`,
    `${t("application_course") || "Program"}: ${translations[currentLanguage].courses[activeCourse].title}`,
    `${t("application_name") || t("form_name")}: ${String(data.get("name")).trim()}`,
    `${t("application_contact") || t("form_contact")}: ${String(data.get("contact")).trim()}`,
    `Language: ${currentLanguage.toUpperCase()}`
  ].join("\n");
  const submit = $(".button--submit", leadForm);
  const feedback = $("#form-feedback");
  submit.disabled = true;
  submit.setAttribute("aria-busy", "true");
  try {
    if (FORM_ENDPOINT.trim()) {
      const response = await fetch(FORM_ENDPOINT, { method: "POST", headers: { "Accept": "application/json" }, body: data });
      if (!response.ok) throw new Error(`HTTP ${response.status}`);
      feedback.textContent = t("form_success");
      feedback.hidden = false;
      leadForm.reset();
    } else {
      let copied = false;
      try { await navigator.clipboard.writeText(details); copied = true; } catch (_) { copied = false; }
      feedback.replaceChildren();
      const message = document.createElement("p");
      message.textContent = copied ? t("form_copied") : t("form_copy_fallback");
      const telegram = document.createElement("a");
      telegram.href = "https://t.me/YouKnow_AI";
      telegram.target = "_blank";
      telegram.rel = "noopener noreferrer";
      telegram.textContent = "@YouKnow_AI ↗";
      feedback.append(message, document.createElement("br"), telegram);
      feedback.hidden = false;
      if (!copied) {
        const copyArea = document.createElement("textarea");
        copyArea.value = details;
        copyArea.readOnly = true;
        copyArea.setAttribute("aria-label", "Текст заявки для копирования");
        copyArea.style.cssText = "width:100%;min-height:86px;margin-top:10px;padding:9px;border:1px solid rgba(255,255,255,.2);border-radius:8px;color:#edf2ef;background:#101819;font:11px monospace";
        feedback.append(copyArea);
        copyArea.focus(); copyArea.select();
      }
    }
  } catch (error) {
    feedback.textContent = t("form_error");
    feedback.hidden = false;
  } finally {
    submit.disabled = false;
    submit.removeAttribute("aria-busy");
  }
});

$("#year").textContent = new Date().getFullYear();
