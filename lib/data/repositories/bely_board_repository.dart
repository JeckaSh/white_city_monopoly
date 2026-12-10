import '../../domain/models/board_tile.dart';
import '../../domain/models/event_card.dart';

class BelyBoardRepository {
  const BelyBoardRepository();

  static const List<BoardTile> tiles = <BoardTile>[
    BoardTile(
      index: 0,
      name: 'Въезд в Белый (Старт)',
      shortName: 'СТАРТ',
      type: TileType.start,
      historyNote:
          'Стелла на въезде в современный Белый — административный центр Бельского муниципального округа на юге Тверской области. Получите 200 млн за каждый завершённый круг.',
    ),
    BoardTile(
      index: 1,
      name: 'Эко-пляж на реке Наче',
      shortName: 'Река Нача',
      type: TileType.street,
      group: DistrictGroup.brown,
      price: 60,
      houseCost: 50,
      rents: <int>[2, 10, 30, 90, 160, 250],
      historyNote:
          'Популярная загородная зона отдыха у чистого притока Обши: кемпинг, рыбалка и базы экотуризма Бельского округа.',
    ),
    BoardTile(
      index: 2,
      name: 'Администрация города',
      shortName: 'Администрация',
      type: TileType.chest,
      historyNote:
          'Администрация Бельского муниципального округа (пл. Карла Маркса, 4): программы развития, гранты малому бизнесу и городские тендеры.',
    ),
    BoardTile(
      index: 3,
      name: 'Торопецкая улица',
      shortName: 'ул. Торопецкая',
      type: TileType.street,
      group: DistrictGroup.brown,
      price: 60,
      houseCost: 50,
      rents: <int>[4, 20, 60, 180, 320, 450],
      historyNote:
          'Северное направление города с частной застройкой, автосервисами и выездом в сторону Нелидова и Торопца.',
    ),
    BoardTile(
      index: 4,
      name: 'Налог на бизнес',
      shortName: 'Налог 200 млн',
      type: TileType.tax,
      taxAmount: 200,
      historyNote:
          'Ежеквартальный налоговый платёж предпринимателя в бюджет Бельского муниципального округа.',
    ),
    BoardTile(
      index: 5,
      name: 'Автостанция «Белый»',
      shortName: 'Автостанция',
      type: TileType.transport,
      price: 200,
      rents: <int>[25, 50, 100, 200],
      historyNote:
          'Ключевой пассажирский узел города: регулярные междугородние рейсы связывают Белый с Тверью, Ржевом, Нелидовом и Смоленском.',
    ),
    BoardTile(
      index: 6,
      name: 'Улица Смирнова',
      shortName: 'ул. Смирнова',
      type: TileType.street,
      group: DistrictGroup.lightBlue,
      price: 100,
      houseCost: 50,
      rents: <int>[6, 30, 90, 270, 400, 550],
      historyNote:
          'Спокойная зелёная жилая улица Белого с уютными домами, магазинами у дома и пунктами выдачи заказов.',
    ),
    BoardTile(
      index: 7,
      name: 'Газета «Бельская правда»',
      shortName: 'Бельская правда',
      type: TileType.chance,
      historyNote:
          'Свежий выпуск районной газеты «Бельская правда»: репортажи о жизни округа, деловые объявления и городские события.',
    ),
    BoardTile(
      index: 8,
      name: 'Улица Шменкеля',
      shortName: 'ул. Шменкеля',
      type: TileType.street,
      group: DistrictGroup.lightBlue,
      price: 100,
      houseCost: 50,
      rents: <int>[6, 30, 90, 270, 400, 550],
      historyNote:
          'Благоустроенная жилая улица города, носящая имя Героя Советского Союза антифашиста Фрица Шменкеля.',
    ),
    BoardTile(
      index: 9,
      name: 'Улица Генерала Березина',
      shortName: 'ул. Березина',
      type: TileType.street,
      group: DistrictGroup.lightBlue,
      price: 120,
      houseCost: 50,
      rents: <int>[8, 40, 100, 300, 450, 600],
      historyNote:
          'Важная городская артерия с коммерческими складами, торговыми точками и мемориалом генералу А. Д. Березину.',
    ),
    BoardTile(
      index: 10,
      name: 'Отдел полиции',
      shortName: 'ПОЛИЦИЯ',
      type: TileType.jail,
      historyNote:
          'Дежурная часть полиции. Если вы зашли просто по делам — это обычный визит без штрафов и задержек.',
    ),
    BoardTile(
      index: 11,
      name: 'Улица Кирова',
      shortName: 'ул. Кирова',
      type: TileType.street,
      group: DistrictGroup.pink,
      price: 140,
      houseCost: 100,
      rents: <int>[10, 50, 150, 450, 625, 750],
      historyNote:
          'Оживлённая улица в центре Белого, где сосредоточены образовательные учреждения, аптеки и сервисные компании.',
    ),
    BoardTile(
      index: 12,
      name: 'Электросети и связь 4G',
      shortName: 'Связь и сети',
      type: TileType.utility,
      price: 150,
      historyNote:
          'Энергоснабжение и оптоволоконный интернет — базовая цифровая и энергетическая инфраструктура современного города.',
    ),
    BoardTile(
      index: 13,
      name: 'Бельская средняя школа',
      shortName: 'Школа и IT-куб',
      type: TileType.street,
      group: DistrictGroup.pink,
      price: 140,
      houseCost: 100,
      rents: <int>[10, 50, 150, 450, 625, 750],
      historyNote:
          'Современный образовательный центр города с компьютерными классами, точкой роста и спортивными секциями.',
    ),
    BoardTile(
      index: 14,
      name: 'Торговый центр на Советской',
      shortName: 'Торговый центр',
      type: TileType.street,
      group: DistrictGroup.pink,
      price: 160,
      houseCost: 100,
      rents: <int>[12, 60, 180, 500, 700, 900],
      historyNote:
          'Популярная точка современного ритейла в Белом: супермаркеты, кофейня, салоны связи и бытовые услуги.',
    ),
    BoardTile(
      index: 15,
      name: 'Мост Патона через Обшу',
      shortName: 'Мост Патона',
      type: TileType.transport,
      price: 200,
      rents: <int>[25, 50, 100, 200],
      historyNote:
          'Знаменитый инженерный мост через реку Обшу, связывающий берега города и транзитные автомобильные маршруты.',
    ),
    BoardTile(
      index: 16,
      name: 'Советская улица',
      shortName: 'ул. Советская',
      type: TileType.street,
      group: DistrictGroup.orange,
      price: 180,
      houseCost: 100,
      rents: <int>[14, 70, 200, 550, 750, 950],
      historyNote:
          'Центральная улица с обновлёнными фасадами, пекарней, магазинами и оживлённым пешеходным трафиком.',
    ),
    BoardTile(
      index: 17,
      name: 'Администрация города',
      shortName: 'Администрация',
      type: TileType.chest,
      historyNote:
          'Решения администрации города Белый: субсидии предпринимателям, благоустройство общественных пространств и налоговые льготы.',
    ),
    BoardTile(
      index: 18,
      name: 'Центр культуры и досуга',
      shortName: 'Центр культуры',
      type: TileType.street,
      group: DistrictGroup.orange,
      price: 180,
      houseCost: 100,
      rents: <int>[14, 70, 200, 550, 750, 950],
      historyNote:
          'Главная концертная и фестивальная площадка бельчан: кинопоказы, молодёжные форумы и празднование Дня города.',
    ),
    BoardTile(
      index: 19,
      name: 'Городской парк у Обши',
      shortName: 'Парк у Обши',
      type: TileType.street,
      group: DistrictGroup.orange,
      price: 200,
      houseCost: 100,
      rents: <int>[16, 80, 220, 600, 800, 1000],
      historyNote:
          'Благоустроенный зелёный парк с прогулочными дорожками, освещением, детскими площадками и летними кафе.',
    ),
    BoardTile(
      index: 20,
      name: 'Лаунж-сквер у набережной',
      shortName: 'ПАРК ОТДЫХА',
      type: TileType.freeParking,
      historyNote:
          'Современное общественное пространство со скамейками, Wi-Fi и панорамным видом на излучину Обши. Бесплатная парковка и отдых.',
    ),
    BoardTile(
      index: 21,
      name: 'Площадь Карла Маркса',
      shortName: 'пл. К. Маркса',
      type: TileType.street,
      group: DistrictGroup.red,
      price: 220,
      houseCost: 150,
      rents: <int>[18, 90, 250, 700, 875, 1050],
      historyNote:
          'Главная городская площадь Белого — место проведения ярмарок выходного дня, концертов и деловых встреч.',
    ),
    BoardTile(
      index: 22,
      name: 'Газета «Бельская правда»',
      shortName: 'Бельская правда',
      type: TileType.chance,
      historyNote:
          'Спецвыпуск газеты «Бельская правда»: узнайте, какие новости города и района повлияют на ваш бизнес сегодня.',
    ),
    BoardTile(
      index: 23,
      name: 'Улица Ленина',
      shortName: 'ул. Ленина',
      type: TileType.street,
      group: DistrictGroup.red,
      price: 220,
      houseCost: 150,
      rents: <int>[18, 90, 250, 700, 875, 1050],
      historyNote:
          'Главная деловая магистраль современного Белого с отделениями банков, администрацией, кафе и магазинами.',
    ),
    BoardTile(
      index: 24,
      name: 'Краеведческий музей',
      shortName: 'Музей',
      type: TileType.street,
      group: DistrictGroup.red,
      price: 240,
      houseCost: 150,
      rents: <int>[20, 100, 300, 750, 925, 1100],
      historyNote:
          'Бельский краеведческий музей на ул. Ленина, 27 — точка притяжения туристов с современными мультимедийными экскурсиями.',
    ),
    BoardTile(
      index: 25,
      name: 'Трасса Р-136 (Смоленское ш.)',
      shortName: 'Трасса Р-136',
      type: TileType.transport,
      price: 200,
      rents: <int>[25, 50, 100, 200],
      historyNote:
          'Региональная автодорога с АЗС и придорожным сервисом, обеспечивающая грузопоток между Тверской и Смоленской областями.',
    ),
    BoardTile(
      index: 26,
      name: 'Памятник Николаю Японскому',
      shortName: 'Николай Япон.',
      type: TileType.street,
      group: DistrictGroup.yellow,
      price: 260,
      houseCost: 150,
      rents: <int>[22, 110, 330, 800, 975, 1150],
      historyNote:
          'Благоустроенный сквер у памятника святителю Николаю Японскому — знаковая туристическая локация в самом сердце города.',
    ),
    BoardTile(
      index: 27,
      name: 'Спорткомплекс и стадион',
      shortName: 'Спорткомплекс',
      type: TileType.street,
      group: DistrictGroup.yellow,
      price: 260,
      houseCost: 150,
      rents: <int>[22, 110, 330, 800, 975, 1150],
      historyNote:
          'Центр активной жизни современного Белого: футбольные матчи, тренажёрный зал и районные спартакиады.',
    ),
    BoardTile(
      index: 28,
      name: 'Городской водоканал',
      shortName: 'Водоканал',
      type: TileType.utility,
      price: 150,
      historyNote:
          'Современный коммунальный комплекс очистки и подачи артезианской воды для жителей и предприятий города.',
    ),
    BoardTile(
      index: 29,
      name: 'Храм Петра и Павла',
      shortName: 'Храм Петра и П.',
      type: TileType.street,
      group: DistrictGroup.yellow,
      price: 280,
      houseCost: 150,
      rents: <int>[24, 120, 360, 850, 1025, 1200],
      historyNote:
          'Действующий архитектурный символ Белого с ухоженной территорией, привлекающий паломников и путешественников со всей России.',
    ),
    BoardTile(
      index: 30,
      name: 'Инспекция: в отдел полиции!',
      shortName: 'ПАТРУЛЬ ДПС',
      type: TileType.goToJail,
      historyNote:
          'Нарушение регламента и ПДД! Немедленно проследуйте в Отдел полиции без получения 200 млн за круг.',
    ),
    BoardTile(
      index: 31,
      name: 'Аллея Славы и Обелиск',
      shortName: 'Аллея Славы',
      type: TileType.street,
      group: DistrictGroup.green,
      price: 300,
      houseCost: 200,
      rents: <int>[26, 130, 390, 900, 1100, 1275],
      historyNote:
          'Ухоженный мемориальный сквер в честь воинов-земляков — важная часть патриотических и туристических маршрутов округа.',
    ),
    BoardTile(
      index: 32,
      name: 'Танк-памятник Т-34',
      shortName: 'Танк Т-34',
      type: TileType.street,
      group: DistrictGroup.green,
      price: 300,
      houseCost: 200,
      rents: <int>[26, 130, 390, 900, 1100, 1275],
      historyNote:
          'Легендарный подлинный танк Т-34 на постаменте — одна из самых узнаваемых фотолокаций на въезде в центр Белого.',
    ),
    BoardTile(
      index: 33,
      name: 'Администрация города',
      shortName: 'Администрация',
      type: TileType.chest,
      historyNote:
          'Постановления администрации Бельского муниципального округа и инвестиционного совета города.',
    ),
    BoardTile(
      index: 34,
      name: 'Мемориал Сибирякам (Плоское)',
      shortName: 'Мемориал Плоское',
      type: TileType.street,
      group: DistrictGroup.green,
      price: 320,
      houseCost: 200,
      rents: <int>[28, 150, 450, 1000, 1200, 1400],
      historyNote:
          'Масштабный федеральный мемориальный комплекс у д. Плоское, который ежегодно посещают тысячи гостей со всей страны.',
    ),
    BoardTile(
      index: 35,
      name: 'Лодочная станция на Обше',
      shortName: 'Станция на Обше',
      type: TileType.transport,
      price: 200,
      rents: <int>[25, 50, 100, 200],
      historyNote:
          'Современный прокат катеров, сапбордов и байдарок для водных прогулок по живописным излучинам реки Обши.',
    ),
    BoardTile(
      index: 36,
      name: 'Газета «Бельская правда»',
      shortName: 'Бельская правда',
      type: TileType.chance,
      historyNote:
          'Срочная колонка редакции «Бельской правды»: актуальные события города, новые контракты и неожиданные повороты.',
    ),
    BoardTile(
      index: 37,
      name: 'Соборная гора (Городской вал)',
      shortName: 'Соборная гора',
      type: TileType.street,
      group: DistrictGroup.darkBlue,
      price: 350,
      houseCost: 200,
      rents: <int>[35, 175, 500, 1100, 1300, 1500],
      historyNote:
          'Главная панорамная смотровая площадка современного Белого с благоустроенными лестницами, подсветкой и видом на реку Обшу.',
    ),
    BoardTile(
      index: 38,
      name: 'Сбор на благоустройство',
      shortName: 'Сбор 100 млн',
      type: TileType.tax,
      taxAmount: 100,
      historyNote:
          'Инвестиционный взнос бизнеса в развитие городской среды, паркового освещения и набережной Обши.',
    ),
    BoardTile(
      index: 39,
      name: 'Парк «Бельская крепость»',
      shortName: 'Бельская креп.',
      type: TileType.street,
      group: DistrictGroup.darkBlue,
      price: 400,
      houseCost: 200,
      rents: <int>[50, 200, 600, 1400, 1700, 2000],
      historyNote:
          'Премиальный туристический кластер города Белый с бутик-отелем, видовой террасой и культурным пространством над Обшей.',
    ),
  ];

  static const List<EventCard> chanceCards = <EventCard>[
    EventCard(
      id: 'ch_1',
      deck: DeckType.chance,
      title: 'Регата сапбордов на Обше',
      description:
          'Летний водный фестиваль собрал сотни гостей! Отправляйтесь на «Лодочную станцию на Обше».',
      effectType: EventEffectType.moveToTile,
      targetTile: 35,
    ),
    EventCard(
      id: 'ch_2',
      deck: DeckType.chance,
      title: 'Туристический уикенд в Белом',
      description:
          'Обзор блогеров привлёк поток путешественников из Твери и Москвы! Направляйтесь в «Парк „Бельская крепость“».',
      effectType: EventEffectType.moveToTile,
      targetTile: 39,
    ),
    EventCard(
      id: 'ch_3',
      deck: DeckType.chance,
      title: 'Новый бизнес-квартал с нуля',
      description:
          'Вернитесь к началу маршрута «Въезд в Белый (Старт)» и получите оборотные 200 млн.',
      effectType: EventEffectType.moveToTile,
      targetTile: 0,
    ),
    EventCard(
      id: 'ch_4',
      deck: DeckType.chance,
      title: 'Ночь музеев на ул. Ленина',
      description:
          'Отправляйтесь в «Краеведческий музей». Если пройдёте Старт — получите 200 млн.',
      effectType: EventEffectType.moveToTile,
      targetTile: 24,
    ),
    EventCard(
      id: 'ch_5',
      deck: DeckType.chance,
      title: 'Логистика через Обшу',
      description:
          'Перейдите на «Мост Патона через Обшу». Если пройдёте Старт — получите 200 млн.',
      effectType: EventEffectType.moveToTile,
      targetTile: 15,
    ),
    EventCard(
      id: 'ch_6',
      deck: DeckType.chance,
      title: 'Ремонт дорожного полотна',
      description:
          'Навигатор построил объезд из-за укладки нового асфальта — вернитесь на 3 клетки назад.',
      effectType: EventEffectType.moveRelative,
      amount: -3,
    ),
    EventCard(
      id: 'ch_7',
      deck: DeckType.chance,
      title: 'Крупный контракт на эко-брус',
      description:
          'Деревообрабатывающее производство Белого закрыло выгодную поставку. Получите 150 млн.',
      effectType: EventEffectType.cashDelta,
      amount: 150,
    ),
    EventCard(
      id: 'ch_8',
      deck: DeckType.chance,
      title: 'Региональный грант на туризм',
      description:
          'Субсидия Тверской области на развитие гостевого маршрута в г. Белый: +100 млн.',
      effectType: EventEffectType.cashDelta,
      amount: 100,
    ),
    EventCard(
      id: 'ch_9',
      deck: DeckType.chance,
      title: 'Штраф с камеры фиксации',
      description:
          'Оплатите 40 млн за нарушение правил парковки коммерческого транспорта в центре.',
      effectType: EventEffectType.cashDelta,
      amount: -40,
    ),
    EventCard(
      id: 'ch_10',
      deck: DeckType.chance,
      title: 'Модернизация дизайн-кода вывесок',
      description:
          'Обновите фасады коммерческих объектов: 25 млн за каждый филиал и 100 млн за каждый бизнес-центр.',
      effectType: EventEffectType.repairs,
      amount: 25,
      secondaryAmount: 100,
    ),
    EventCard(
      id: 'ch_11',
      deck: DeckType.chance,
      title: 'Визитка дежурного адвоката',
      description:
          'Юридическая защита: позволяет бесплатно покинуть Отдел полиции. Сохраняется до использования.',
      effectType: EventEffectType.jailFreeCard,
    ),
    EventCard(
      id: 'ch_12',
      deck: DeckType.chance,
      title: 'Внеплановая проверка документов',
      description:
          'Обнаружены нарушения в лицензии. Немедленно отправляйтесь в Отдел полиции!',
      effectType: EventEffectType.goToJail,
    ),
  ];

  static const List<EventCard> chestCards = <EventCard>[
    EventCard(
      id: 'cc_1',
      deck: DeckType.chest,
      title: 'Грант «Предприниматель Тверской области»',
      description:
          'Ваш проект победил в конкурсе развития малого бизнеса г. Белый. Получите 200 млн.',
      effectType: EventEffectType.cashDelta,
      amount: 200,
    ),
    EventCard(
      id: 'cc_2',
      deck: DeckType.chest,
      title: 'Рекордная выручка на выходных',
      description:
          'Высокий спрос в торговых точках и онлайн-доставке принёс вам +120 млн.',
      effectType: EventEffectType.cashDelta,
      amount: 120,
    ),
    EventCard(
      id: 'cc_3',
      deck: DeckType.chest,
      title: 'Фермерский маркет «Дары Белого»',
      description:
          'Продажа крафтового мёда, ягод и эко-продуктов округа принесла 80 млн чистой прибыли.',
      effectType: EventEffectType.cashDelta,
      amount: 80,
    ),
    EventCard(
      id: 'cc_4',
      deck: DeckType.chest,
      title: 'Фестиваль «День города Белый»!',
      description:
          'Вы выступили генеральным партнёром городского фестиваля — каждый соперник переводит вам по 30 млн за билеты и стенды.',
      effectType: EventEffectType.collectFromEachPlayer,
      amount: 30,
    ),
    EventCard(
      id: 'cc_5',
      deck: DeckType.chest,
      title: 'Налоговый кэшбэк и вычет',
      description: 'ФНС вернула переплату по декларации вашего бизнеса: +50 млн.',
      effectType: EventEffectType.cashDelta,
      amount: 50,
    ),
    EventCard(
      id: 'cc_6',
      deck: DeckType.chest,
      title: 'Спонсорство школьного IT-класса',
      description:
          'Инвестируйте 50 млн в закупку ноутбуков и робототехники для школы г. Белый.',
      effectType: EventEffectType.cashDelta,
      amount: -50,
    ),
    EventCard(
      id: 'cc_7',
      deck: DeckType.chest,
      title: 'Освещение набережной Обши',
      description:
          'Перечислите 75 млн на установку современных LED-фонарей и скамеек у реки.',
      effectType: EventEffectType.cashDelta,
      amount: -75,
    ),
    EventCard(
      id: 'cc_8',
      deck: DeckType.chest,
      title: 'Подготовка к отопительному сезону',
      description:
          'Сервисное обслуживание инженерных систем: 40 млн за каждый филиал и 115 млн за каждый бизнес-центр.',
      effectType: EventEffectType.repairs,
      amount: 40,
      secondaryAmount: 115,
    ),
    EventCard(
      id: 'cc_9',
      deck: DeckType.chest,
      title: 'Абонемент корпоративного юриста',
      description:
          'Позволяет сразу урегулировать вопросы в Отделе полиции без оплаты штрафа.',
      effectType: EventEffectType.jailFreeCard,
    ),
    EventCard(
      id: 'cc_10',
      deck: DeckType.chest,
      title: 'Рейд дорожного патруля',
      description:
          'Вы задержаны до выяснения обстоятельств. Отправляйтесь в Отдел полиции!',
      effectType: EventEffectType.goToJail,
    ),
    EventCard(
      id: 'cc_11',
      deck: DeckType.chest,
      title: 'Зелёная волна по главной улице',
      description: 'Промчитесь ко «Въезду в Белый» и получите 200 млн.',
      effectType: EventEffectType.moveToTile,
      targetTile: 0,
    ),
  ];

  List<BoardTile> tilesInGroup(DistrictGroup group) =>
      tiles.where((t) => t.group == group).toList(growable: false);
}
