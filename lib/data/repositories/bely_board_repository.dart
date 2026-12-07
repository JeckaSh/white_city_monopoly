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
          'Город Белый впервые упомянут в летописях в 1359 году. Светлые известковые берега реки Обши дали имя старинному порубежному городу. Получите 200 ₽ за каждый круг.',
    ),
    BoardTile(
      index: 1,
      name: 'Берег реки Начи',
      shortName: 'Река Нача',
      type: TileType.street,
      group: DistrictGroup.brown,
      price: 60,
      houseCost: 50,
      rents: <int>[2, 10, 30, 90, 160, 250],
      historyNote:
          'Живописный лесной приток Обши в Бельском крае, славящийся тихими плёсами, грибными борами и сенокосными лугами.',
    ),
    BoardTile(
      index: 2,
      name: 'Купеческая казна',
      shortName: 'Казна',
      type: TileType.chest,
      historyNote:
          'Сундук бельского купеческого общества: меценатские премии, подряды и сборы на благоустройство уезда.',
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
          'Старинное северное направление города, ведущее из Белого в сторону древнего Торопца и лесных угодий Тверской земли.',
    ),
    BoardTile(
      index: 4,
      name: 'Ярмарочный сбор',
      shortName: 'Сбор 200 ₽',
      type: TileType.tax,
      taxAmount: 200,
      historyNote:
          'Торговая пошлина за право ставить лавки и склады с лесом, льном и пенькой на бельской ярмарке.',
    ),
    BoardTile(
      index: 5,
      name: 'Автостанция «Белый»',
      shortName: 'Автостанция',
      type: TileType.transport,
      price: 200,
      rents: <int>[25, 50, 100, 200],
      historyNote:
          'Главные дорожные ворота самого южного города Тверской области, связывающие Белый с Тверью, Ржевом, Нелидовом и Смоленщиной.',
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
          'Уютная зелёная улица Белого, сохранившая размеренный ритм старинного русского уездного городка.',
    ),
    BoardTile(
      index: 7,
      name: 'Бельский вестник',
      shortName: 'Вестник',
      type: TileType.chance,
      historyNote:
          'Свежий выпуск районных известий: неожиданные находки краеведов, новости речной навигации и городские события.',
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
          'Названа в честь Героя Советского Союза Фрица Шменкеля — легендарного антифашиста, сражавшегося в партизанском отряде «Смерть фашизму!» в бельских лесах.',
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
          'Бывшая Складская улица с памятным обелиском генерал-майору А. Д. Березину, заместителю командующего 22-й армией, павшему под Белым летом 1942 года.',
    ),
    BoardTile(
      index: 10,
      name: 'Уездная гауптвахта',
      shortName: 'ГАУПТВАХТА',
      type: TileType.jail,
      historyNote:
          'Старинный караульный острог. Если вы просто проходите мимо — это безопасная прогулка.',
    ),
    BoardTile(
      index: 11,
      name: 'Ул. Кирова (Б. Смоленская)',
      shortName: 'ул. Кирова',
      type: TileType.street,
      group: DistrictGroup.pink,
      price: 140,
      houseCost: 100,
      rents: <int>[10, 50, 150, 450, 625, 750],
      historyNote:
          'Историческая Большая Смоленская улица — главная деловая и учебная магистраль дореволюционного Белого, где расположена городская школа.',
    ),
    BoardTile(
      index: 12,
      name: 'Бельский леспромхоз',
      shortName: 'Леспромхоз',
      type: TileType.utility,
      price: 150,
      historyNote:
          'Заготовка и обработка отборного тверского леса — вековая опора экономики Бельского края.',
    ),
    BoardTile(
      index: 13,
      name: 'Женская гимназия',
      shortName: 'Гимназия',
      type: TileType.street,
      group: DistrictGroup.pink,
      price: 140,
      houseCost: 100,
      rents: <int>[10, 50, 150, 450, 625, 750],
      historyNote:
          'Историческое кирпичное здание рубежа XIX–XX веков — памятник богатых просветительских традиций Бельского уезда.',
    ),
    BoardTile(
      index: 14,
      name: 'Дом купцов Богомоловых',
      shortName: 'Дом купцов',
      type: TileType.street,
      group: DistrictGroup.pink,
      price: 160,
      houseCost: 100,
      rents: <int>[12, 60, 180, 500, 700, 900],
      historyNote:
          'Особняк знаменитой династии бельских купцов и благотворителей Богомоловых, поддерживавших училища и храмы города.',
    ),
    BoardTile(
      index: 15,
      name: 'Мост Патона через Обшу',
      shortName: 'Мост Патона',
      type: TileType.transport,
      price: 200,
      rents: <int>[25, 50, 100, 200],
      historyNote:
          'Знаменитая историческая переправа через реку Обшу, связанная с инженерным проектом выдающегося академика Е. О. Патона.',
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
          'Одна из старейших улиц центральной части Белого, на которой уцелели редкие образцы купеческой застройки конца XIX века.',
    ),
    BoardTile(
      index: 17,
      name: 'Купеческая казна',
      shortName: 'Казна',
      type: TileType.chest,
      historyNote:
          'Общественная касса города Белый: гранты на реставрацию памятников и купеческие расчёты.',
    ),
    BoardTile(
      index: 18,
      name: 'Бельский Дом культуры',
      shortName: 'Дом культуры',
      type: TileType.street,
      group: DistrictGroup.orange,
      price: 180,
      houseCost: 100,
      rents: <int>[14, 70, 200, 550, 750, 950],
      historyNote:
          'Центр культурной жизни бельчан: театральные вечера, выставки народных мастеров и празднования Дня города.',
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
          'Зелёный парк отдыха с липовыми аллеями и свежим речным воздухом над берегом Обши.',
    ),
    BoardTile(
      index: 20,
      name: 'Сквер на Валу (Отдых)',
      shortName: 'ОТДЫХ',
      type: TileType.freeParking,
      historyNote:
          'Тихая смотровая площадка с видом на излучину Обши и заречные дали. Здесь можно спокойно перевести дух.',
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
          'Центральная площадь города Белый, где проходят главные торжества и установлен памятник святителю Николаю Японскому.',
    ),
    BoardTile(
      index: 22,
      name: 'Бельский вестник',
      shortName: 'Вестник',
      type: TileType.chance,
      historyNote:
          'Экстренный номер местной хроники: проверьте, какую весть принёс сегодняшний день.',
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
          'Главная улица современного Белого с редкой достопримечательностью напротив дома № 21 — памятником Ленину в высоких сапогах.',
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
          'Бельский краеведческий музей (ул. Ленина, 27), основанный в 1919 году, бережно хранит летопись древней крепости, купеческого быта и операции «Марс».',
    ),
    BoardTile(
      index: 25,
      name: 'Смоленский тракт',
      shortName: 'Смоленский тр.',
      type: TileType.transport,
      price: 200,
      rents: <int>[25, 50, 100, 200],
      historyNote:
          'Древний торговый и почтовый тракт, веками соединявший Бельский уезд со Смоленском, Вязьмой и Москвой.',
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
          'Монумент равноапостольному святителю Николаю Японскому (Ивану Касаткину) — великому миссионеру и переводчику, уроженцу Бельского уезда.',
    ),
    BoardTile(
      index: 27,
      name: 'Петропавловский мемориал',
      shortName: 'Петропавловск.',
      type: TileType.street,
      group: DistrictGroup.yellow,
      price: 260,
      houseCost: 150,
      rents: <int>[22, 110, 330, 800, 975, 1150],
      historyNote:
          'Историческое и мемориальное место Белого, хранящее память о поколениях горожан и защитниках Отечества.',
    ),
    BoardTile(
      index: 28,
      name: 'Водоканал на Обше',
      shortName: 'Водоканал',
      type: TileType.utility,
      price: 150,
      historyNote:
          'Городское водоснабжение у чистых родниковых и известковых берегов реки Обши.',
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
          'Главный действующий православный храм города Белый (освящён в 1817 году), возрождённый после суровых испытаний XX века.',
    ),
    BoardTile(
      index: 30,
      name: 'Патруль: на Гауптвахту!',
      shortName: 'В ОСТРОГ',
      type: TileType.goToJail,
      historyNote:
          'Нарушение ярмарочного устава! Немедленно отправляйтесь на Уездную гауптвахту без получения 200 ₽.',
    ),
    BoardTile(
      index: 31,
      name: 'Обелиск воинам-землякам',
      shortName: 'Обелиск Славы',
      type: TileType.street,
      group: DistrictGroup.green,
      price: 300,
      houseCost: 200,
      rents: <int>[26, 130, 390, 900, 1100, 1275],
      historyNote:
          'Памятник жителям Бельского края и партизанам, отстоявшим свободу родной земли в годы Великой Отечественной войны.',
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
          'Подлинный боевой танк Великой Отечественной войны, поднятый со дна болота у деревни Клемятино и установленный на постаменте в Белом.',
    ),
    BoardTile(
      index: 33,
      name: 'Купеческая казна',
      shortName: 'Казна',
      type: TileType.chest,
      historyNote:
          'Решения городской управы и купеческого собрания Белого.',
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
          'Величественный мемориальный комплекс у д. Плоское в память о более чем 12,5 тысячах воинов-сибиряков 6-го добровольческого корпуса.',
    ),
    BoardTile(
      index: 35,
      name: 'Пристань на реке Обше',
      shortName: 'Пристань Обши',
      type: TileType.transport,
      price: 200,
      rents: <int>[25, 50, 100, 200],
      historyNote:
          'В XVIII–XIX веках каждую весну от бельских пристаней по Обше и Меже в Западную Двину уходили десятки барок с товарами в Рижский порт.',
    ),
    BoardTile(
      index: 36,
      name: 'Бельский вестник',
      shortName: 'Вестник',
      type: TileType.chance,
      historyNote:
          'Срочная телеграмма с пристани и торговых рядов Белого.',
    ),
    BoardTile(
      index: 37,
      name: 'Соборная гора (Городской вал)',
      shortName: 'Городской вал',
      type: TileType.street,
      group: DistrictGroup.darkBlue,
      price: 350,
      houseCost: 200,
      rents: <int>[35, 175, 500, 1100, 1300, 1500],
      historyNote:
          'Древние крепостные земляные валы над рекой Обшей с памятным камнем 1359 года и лучшей панорамой города Белый.',
    ),
    BoardTile(
      index: 38,
      name: 'Взнос на реставрацию Вала',
      shortName: 'Взнос 100 ₽',
      type: TileType.tax,
      taxAmount: 100,
      historyNote:
          'Почётный вклад горожан в сохранение исторического ландшафта Бельского городища и набережной Обши.',
    ),
    BoardTile(
      index: 39,
      name: 'Бельская крепость',
      shortName: 'Бельская креп.',
      type: TileType.street,
      group: DistrictGroup.darkBlue,
      price: 400,
      houseCost: 200,
      rents: <int>[50, 200, 600, 1400, 1700, 2000],
      historyNote:
          'Главная святыня и символ города — неприступная крепость на высоком холме у Обши, прославившая Белый в веках.',
    ),
  ];

  static const List<EventCard> chanceCards = <EventCard>[
    EventCard(
      id: 'ch_1',
      deck: DeckType.chance,
      title: 'Весенний сплав по Обше',
      description:
          'Ваши барки успешно дошли от пристани по полноводной Обше. Отправляйтесь на «Пристань на реке Обше».',
      effectType: EventEffectType.moveToTile,
      targetTile: 35,
    ),
    EventCard(
      id: 'ch_2',
      deck: DeckType.chance,
      title: 'Экскурсия на Бельскую крепость',
      description:
          'Гости из Твери восхищены видами с вала! Направляйтесь прямо к «Бельской крепости».',
      effectType: EventEffectType.moveToTile,
      targetTile: 39,
    ),
    EventCard(
      id: 'ch_3',
      deck: DeckType.chance,
      title: 'Возвращение через въезд в город',
      description:
          'Пройдите к началу маршрута «Въезд в Белый (Старт)» и получите 200 ₽.',
      effectType: EventEffectType.moveToTile,
      targetTile: 0,
    ),
    EventCard(
      id: 'ch_4',
      deck: DeckType.chance,
      title: 'Архивная находка в музее',
      description:
          'Отправляйтесь в «Краеведческий музей» на улице Ленина. Если пройдёте Старт — получите 200 ₽.',
      effectType: EventEffectType.moveToTile,
      targetTile: 24,
    ),
    EventCard(
      id: 'ch_5',
      deck: DeckType.chance,
      title: 'Проверка на переправе',
      description:
          'Перейдите на «Мост Патона через Обшу». Если пройдёте Старт — получите 200 ₽.',
      effectType: EventEffectType.moveToTile,
      targetTile: 15,
    ),
    EventCard(
      id: 'ch_6',
      deck: DeckType.chance,
      title: 'Обход размытой дороги',
      description: 'Весенняя распутица задержала обоз — вернитесь на 3 клетки назад.',
      effectType: EventEffectType.moveRelative,
      amount: -3,
    ),
    EventCard(
      id: 'ch_7',
      deck: DeckType.chance,
      title: 'Премия за поставку бруса',
      description: 'Бельский лес высоко оценён заказчиками. Получите 150 ₽.',
      effectType: EventEffectType.cashDelta,
      amount: 150,
    ),
    EventCard(
      id: 'ch_8',
      deck: DeckType.chance,
      title: 'Грант Тверского края',
      description: 'Поддержка туристического маршрута по городу Белому: +100 ₽.',
      effectType: EventEffectType.cashDelta,
      amount: 100,
    ),
    EventCard(
      id: 'ch_9',
      deck: DeckType.chance,
      title: 'Штраф за стоянку обоза',
      description: 'Оплатите 40 ₽ в городскую управу за загромождение площади.',
      effectType: EventEffectType.cashDelta,
      amount: -40,
    ),
    EventCard(
      id: 'ch_10',
      deck: DeckType.chance,
      title: 'Обновление фасадов к Дню города',
      description:
          'Оплатите ремонт своих владений: 25 ₽ за каждую усадьбу и 100 ₽ за каждый гостиный двор.',
      effectType: EventEffectType.repairs,
      amount: 25,
      secondaryAmount: 100,
    ),
    EventCard(
      id: 'ch_11',
      deck: DeckType.chance,
      title: 'Поручительство воеводы',
      description:
          'Особая грамота: позволяет бесплатно выйти с Уездной гауптвахты. Сохраняется до использования.',
      effectType: EventEffectType.jailFreeCard,
    ),
    EventCard(
      id: 'ch_12',
      deck: DeckType.chance,
      title: 'Досмотр у заставы',
      description:
          'Ваш торговый патент просрочен. Отправляйтесь прямо на Уездную гауптвахту!',
      effectType: EventEffectType.goToJail,
    ),
  ];

  static const List<EventCard> chestCards = <EventCard>[
    EventCard(
      id: 'cc_1',
      deck: DeckType.chest,
      title: 'Наследие купцов Богомоловых',
      description:
          'Фонд меценатов премировал ваше дело за вклад в развитие Белого. Получите 200 ₽.',
      effectType: EventEffectType.cashDelta,
      amount: 200,
    ),
    EventCard(
      id: 'cc_2',
      deck: DeckType.chest,
      title: 'Успешная Покровская ярмарка',
      description: 'Торговые ряды принесли отличную выручку: +120 ₽.',
      effectType: EventEffectType.cashDelta,
      amount: 120,
    ),
    EventCard(
      id: 'cc_3',
      deck: DeckType.chest,
      title: 'Сбор даров бельских лесов',
      description:
          'Продажа боровиков, брусники и мёда на ярмарке принесла вам 80 ₽.',
      effectType: EventEffectType.cashDelta,
      amount: 80,
    ),
    EventCard(
      id: 'cc_4',
      deck: DeckType.chest,
      title: 'День города Белый!',
      description:
          'Вы организовали праздничное угощение — каждый активный соперник дарит вам по 30 ₽.',
      effectType: EventEffectType.collectFromEachPlayer,
      amount: 30,
    ),
    EventCard(
      id: 'cc_5',
      deck: DeckType.chest,
      title: 'Возврат дорожной пошлины',
      description: 'Казначейство вернуло переплату по Смоленскому тракту: +50 ₽.',
      effectType: EventEffectType.cashDelta,
      amount: 50,
    ),
    EventCard(
      id: 'cc_6',
      deck: DeckType.chest,
      title: 'Попечительский взнос в гимназию',
      description: 'Пожертвуйте 50 ₽ на книги и учебные классы города.',
      effectType: EventEffectType.cashDelta,
      amount: -50,
    ),
    EventCard(
      id: 'cc_7',
      deck: DeckType.chest,
      title: 'Укрепление берега Обши',
      description: 'Внесите 75 ₽ на работы по укреплению набережной после паводка.',
      effectType: EventEffectType.cashDelta,
      amount: -75,
    ),
    EventCard(
      id: 'cc_8',
      deck: DeckType.chest,
      title: 'Зимняя подготовка усадеб',
      description:
          'Заготовка дров и ремонт крыш: 40 ₽ за каждую усадьбу и 115 ₽ за каждый гостиный двор.',
      effectType: EventEffectType.repairs,
      amount: 40,
      secondaryAmount: 115,
    ),
    EventCard(
      id: 'cc_9',
      deck: DeckType.chest,
      title: 'Купеческая грамота освобождения',
      description:
          'Позволяет немедленно покинуть Уездную гауптвахту без уплаты залога.',
      effectType: EventEffectType.jailFreeCard,
    ),
    EventCard(
      id: 'cc_10',
      deck: DeckType.chest,
      title: 'Ночной караул у острога',
      description:
          'Вы задержаны до выяснения обстоятельств. Отправляйтесь на Уездную гауптвахту!',
      effectType: EventEffectType.goToJail,
    ),
    EventCard(
      id: 'cc_11',
      deck: DeckType.chest,
      title: 'Праздничный кортеж к Старту',
      description: 'Вернитесь ко «Въезду в Белый» и получите 200 ₽.',
      effectType: EventEffectType.moveToTile,
      targetTile: 0,
    ),
  ];

  List<BoardTile> tilesInGroup(DistrictGroup group) =>
      tiles.where((t) => t.group == group).toList(growable: false);
}
