# OTRADES · СВАО

## Карта и высоты

© OpenStreetMap contributors, https://www.openstreetmap.org/copyright, ODbL 1.0.
Снимок Москвы от BBBike https://download.bbbike.org/osm/bbbike/Moscow/ обрабатывается Planetiler 0.9.1 по схеме © OpenMapTiles https://openmaptiles.org/ (CC BY 4.0). Граница соответствует OSM relation 1252558. Координаты natural=tree берутся отдельно. Высота без тега оценивается. Дополнительные деревья и кусты генерируются по маске местности.

Изменённая база OSM доступна под ODbL 1.0 в составе https://septimath.github.io/GG/EarthWalk-SVAO.html (window.EW_PACK, Base64 и опционально gzip) и по https://septimath.github.io/GG/world/manifest.json с файлами world/vector/{z}/{x}/{y}.pbf, world/trees/{x}/{y}.json и world/svao.geojson. Способ преобразования опубликован в https://github.com/septimath/GG/tree/main/scripts . Полигональные здания и вода упрощены, дороги превращены в полосы условной ширины, карта растеризована. Внешний вид фасадов, движение и уличное оборудование моделируются приблизительно.

Mapzen Terrain Tiles, Terrarium, https://registry.opendata.aws/terrain-tiles/ .
Данные z13 сглаживаются взвешенным фильтром в девяти точках с шагом 36 м и интерполируются на сетку 16 м. Хранение в сантиметрах не означает геодезическую точность. Исходные права поставщиков приведены в https://github.com/tilezen/joerd/blob/master/docs/attribution.md . Общий перечень поставщиков сервиса не означает, что каждый источник покрывает Москву.

* ArcticDEM terrain data DEM(s) were created from DigitalGlobe, Inc., imagery and
  funded under National Science Foundation awards 1043681, 1559691, and 1542736;
* Australia terrain data © Commonwealth of Australia (Geoscience Australia) 2017;
* Austria terrain data © offene Daten Österreichs – Digitales Geländemodell (DGM)
  Österreich;
* Canada terrain data contains information licensed under the Open Government
  Licence – Canada;
* Europe terrain data produced using Copernicus data and information funded by the
  European Union - EU-DEM layers;
* Global ETOPO1 terrain data U.S. National Oceanic and Atmospheric Administration
* Mexico terrain data source: INEGI, Continental relief, 2016;
* New Zealand terrain data Copyright 2011 Crown copyright (c) Land Information New
  Zealand and the New Zealand Government (All rights reserved);
* Norway terrain data © Kartverket;
* United Kingdom terrain data © Environment Agency copyright and/or database right
  2015. All rights reserved;
* United States 3DEP (formerly NED) and global GMTED2010 and SRTM terrain data
  courtesy of the U.S. Geological Survey.

## Материалы и модели

Poly Haven, CC0 1.0, https://polyhaven.com/license . Источники JPEG 1K загружаются только во время сборки. Для Godot карты уменьшены до 512×512, в шейдере меняются оттенки, масштаб и шероховатость. При отсутствии карт используется цвет материала.

- Charlotte Baglioni, Leafy Grass, https://polyhaven.com/a/leafy_grass
- eye-candy.xyz, Asphalt Floor, https://polyhaven.com/a/asphalt_floor
- Rob Tuytel, Dirty Concrete, https://polyhaven.com/a/dirty_concrete

Геометрия машин, деревьев, фонарей, фасады и звук двигателя для Godot созданы программно в проекте.

### Персонажи

Восемь одетых взрослых персонажей созданы на основе данных MakeHuman Community, выпущенных под [CC0 1.0](https://creativecommons.org/publicdomain/zero/1.0/). В исходных файлах указаны Data Collection AB, Joel Palmius и Jonas Hauquier. Источники — [базовая сетка, веса и формы MPFB2](https://github.com/makehumancommunity/mpfb2/tree/0bf1118c5918b60c6f86c7ad7f05fa3cf1012613/src/mpfb/data), [одежда, обувь, волосы, глаза и материалы MakeHuman System Assets](https://static.makehumancommunity.org/assets/assetpacks/makehuman_system_assets.html) и [условия использования данных](https://static.makehumancommunity.org/mpfb/faq/build_other_chargen.html).

В OTRADES изменены пропорции и позы, подогнана одежда, добавлены рюкзак, очки, часы и сумки, запечены затенение и атласы, собраны три уровня детализации. Описание сборки находится в [scripts/people](scripts/people/README.md). Для уменьшения сетки используется meshoptimizer, для компоновки текстур — sharp. Эти инструменты работают при подготовке ресурсов.

## Отрадное

- Геометрия и положение домов, улиц и точек интереса берутся из той же локальной выгрузки OpenStreetMap. Скрипт scripts/city.py сохраняет в пятом массиве квартала объекты благоустройства. У остановок и выходов метро координаты корректируются с учётом игровой ширины улицы. Оборудование площадок условное, его размеры и ориентация в исходных точках не заданы.
- Модели улицы и парка собраны в game/art/street.gd и game/world/district.gd. Высоты ТЦ и некоторых зданий на Хачатуряна, детали входов и сцены, рисунки фасадов, расположение полос, сигналов, парковочных мест, рисунок мощения и посадки вдоль аллеи заданы вручную. Это художественные оценки. Отдельная модель FORT объединяет по высоте две части контура на границе тайлов.
- Маски листвы и поле облаков генерирует scripts/foliage.py из фиксированных начальных значений. Авторы моделей и материалов — проект EarthWalk. Текстовые названия объектов служат для ориентации в игре. Фотографии, карты Google и сторонние файлы логотипов в игру не включены.

- Для ЖК «Римского-Корсакова, 11» сохранены контуры и высоты из OSM. Три группы фасадов моделируют светлый клинкер с цветными ступенями, тёмное остекление и входные порталы. Раскладка окон, точные оттенки и расположение входов являются художественной реконструкцией, не обмером.
- Визуальные ориентиры для ЖК: [описание клинкерной облицовки, PERFEKTA](https://www.perfekta.ru/references/zhk-rimskogo-korsakova-11), [фото корпуса 11к8, ЦИАН](https://www.cian.ru/sale/flat/297191084/) и [панорамы стройки, Новострой-М](https://www.novostroy-m.ru/panoramy_novostroek/jk_rimskogokorsakova_11). Фото не включены в игровой пакет.

Поадресные визуальные источники, даты и ограничения для Хачатуряна, 12к1 и сквера «Отрадное» собраны в [журнале сверки](docs/otradnoye-survey.md). Фотографии использованы только как ориентиры для произведённых вручную моделей, не как игровые ассеты.

Визуальные ориентиры для сравнения

- Google Street View, [Хачатуряна](https://www.google.com/maps/@?api=1&map_action=pano&viewpoint=55.857993,37.595357&heading=270), [Декабристов](https://www.google.com/maps/@?api=1&map_action=pano&viewpoint=55.864289,37.603905&heading=229), включая архивные панорамы. Изображения не используются как текстуры или источник картографических данных.
- Уточнения [12к1 и 12к2](docs/scale-titanic.md), [FORT](docs/fort-detail.md) и [детских площадок](docs/park-detail.md): OSM для привязки, фото и панорамы для визуальной сверки, оригинальная игровая геометрия без панорамных растров.
- [Место встречи Байконур](https://baikonur.mestovstrechi.ru/way) и [ФОРТ Отрадное](https://sm-centre.ru/projects/montazh-protivopozharnykh-sistem/torgovo-razvlekatelnyy-kompleks-fort-otradnoe/) для сравнения облицовки входов после реконструкции.
- [Узнай Москву](https://um.mos.ru/places/park-otradnoe/) и [Наше Отрадное](https://gazeta-otradnoe.ru/glava-upravy-otradnogo-provyol-komissionnyj-obhod-territorii-parka/) для сравнения аллеи и назначения площадок парка.

## Движки

Godot Engine 4.8, © Godot Engine contributors, MIT, https://godotengine.org/license/ . Полный текст лицензии и список компонентов Godot добавляются в credits.txt на сайте и в архиве для Windows.

Классический клиент использует Three.js r160 (MIT), MapLibre GL JS 5.6.1 (BSD-3-Clause), @mapbox/vector-tile 1.3.1 и pbf 3.2.1 (BSD). Тексты лицензий пакетов и их зависимостей поставляются в vendor/licenses и встроены в классический автономный HTML. Внешние сервисы старого клиента с пользовательскими ключами в сборке Godot не используются.

Граница Отрадного для обработки низких зданий: [OpenStreetMap relation 445282](https://www.openstreetmap.org/relation/445282), © OpenStreetMap contributors, ODbL 1.0. Адресная сверка и допущения — в [журнале малых зданий](docs/otradnoye-lowrise.md).

Пестеля, 5 и 9А и Декабристов, 26А: контуры OSM, заново сделанная геометрия фасадов и дворов. Адресные снимки служат для сверки, не входят в игровые данные. Ссылки, даты и границы точности в [журнале школ](docs/otradnoye-schools.md).

Озеленение Отрадного: [панорамная сверка](docs/otradnoye-greens.md) описывает визуальные ориентиры. Посадки и геометрия оригинальные; панорамы и спутниковые снимки в игру не включены.

Каргопольская, 11к1: фото и панорамы внешнего вида не входят в ресурсы игры. Дневной ход солнца и цвета неба вычисляются игровым шейдером.

## Интерьер FORT, персонажи и дворы

[Планировка, источники и допущения](docs/fort-interior.md) · [Зелёные полосы](docs/otradnoye-greens.md) · [Площадки сквера](docs/park-detail.md).

Названия на вывесках взяты из каталога FORT. Геометрия помещений, оборудование, движения персонажей и шейдеры созданы для игры. Происхождение моделей людей указано выше. Изображения из панорам и фирменная графика в проект не перенесены. Для типовых многоэтажек Отрадного использованы повторяемые детали подъездов, труб и кондиционеров. Положение этих элементов на конкретном доме оценочное.

- Внешние фото использованы только для сверки [ВДНХ и телебашни](docs/vdnh-landmarks.md), [ЖК Green Park](docs/greenpark.md), [входа в сквер](docs/otradnoye-park.md) и [террас у Байконура](docs/northern-terrace.md). Все новые игровые меши и материалы оригинальные.

- Яндекс Панорамы использованы как референсы для [фасадов Green Park](docs/greenpark.md), [фонтана](docs/greenpark-fountain.md), [храма Успения](docs/dormition-green-park.md) и [Хачатуряна, 7](docs/khachaturyana-7.md). Панорамы и изображения вывесок не входят в игру; знаки, геометрия и материалы в сцене построены заново.

- Авиационная техника: оригинальные сетки, процедурные материалы и анимации OTRADES. [Ракурс общего силуэта самолёта](https://3.bp.blogspot.com/-vano6tnqNfA/WBQAJ5_uvUI/AAAAAAABH4E/5NJ-QLv7yjE1ABlAL6hK63heqzdED03JACLcB/s1600/Su-27%2Bin%2BLipetsk%2BAir%2BBase%2B1.jpg) и [галерея внешнего вида гражданского вертолёта](https://www.helikopterrundflug.ch/en/docs/show/39/helicopter-ecureuil-as-350-h-125) служили только визуальными ориентирами; файлы не включены.

### Дополнение к выпуску с прогулками по Отрадному

- [Golos Text](https://github.com/google/fonts/tree/main/ofl/golostext) — неизменённый вариативный шрифт из Google Fonts. [SIL Open Font License 1.1](game/ui/golos/OFL.txt) поставляется со шрифтом, на сайте приложена к credits.txt. Из него локально собирается текстура отдельных знаков для надписей на зданиях.
- Положение домов, подъездов, ограждений и точек переходов основано на данных © [OpenStreetMap contributors](https://www.openstreetmap.org/copyright), лицензия ODbL. Дополнительные атрибуты для сайта извлекаются из того же файла Moscow.osm.pbf, что используется для карты. Отдельный поток district.bin содержит производные данные карты. Подробнее в [журнале сверки](docs/otradnoye-panorama-notes.md).
- Уличные надписи набраны шрифтом. В составе игры отсутствуют фотографии, фрагменты панорам или исходные изображения товарных знаков. Ландшафт, силуэт на стартовом экране, дворовые объекты и приборы созданы в коде.

### OTRADES · декабрь 2026

Болид, самосвал, раллийный хэтчбек, доработки исходных четырёх машин, парашют, рука от первого лица, обломки и материалы созданы процедурно для игры. Новых внешних моделей, текстур или звуков не добавлено. Корректировки ремней используют те же модели и атласы людей, перечисленные выше.

## Превью транспорта и оформление интерфейса

Файлы game/ui/garage/0.webp–9.webp — прозрачные рендеры собственных игровых моделей из vehicle_pack.gd, biplane.gd и aircraft_pack.gd. Подготовлены в Godot 4.8 в отдельной сцене. Сторонние изображения машин и самолётов не используются.

Для проверки композиции интерфейса использованы рекомендации [unslop](https://github.com/heydamir/unslop) Дамира Соколовского (Damir Sokolovsky, @heydamir), [CC BY 4.0](https://creativecommons.org/licenses/by/4.0/). В игру не включены код или иллюстрации из этого набора.

## Кабинет географии на Санникова, 3к3

Мебель, учебные плакаты и коридор воссозданы по фотографиям пользователя. Исходные фотографии и изображения людей не включены. Для карт и глобусов в `game/art/geography.webp` использованы общедоступные векторные данные [Natural Earth](https://www.naturalearthdata.com/about/terms-of-use/) (контуры стран из [world-atlas](https://github.com/topojson/world-atlas), [озёра и реки](https://github.com/nvkelso/natural-earth-vector/tree/master/geojson)) и шрифт Golos Text. Цветовые пояса, рельеф, флаг и экраны нарисованы специально для игры. Схемы на плакатах стилизованы.
