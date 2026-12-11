# EarthWalk · СВАО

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

Геометрия машин, людей, деревьев, фонарей, фасады и звук двигателя для Godot созданы программно в проекте. Сторонние модели, записи и фото не включены.

## Движки

Godot Engine 4.8, © Godot Engine contributors, MIT, https://godotengine.org/license/ . Полный текст лицензии и список компонентов Godot добавляются в credits.txt на сайте и в архиве для Windows.

Классический клиент использует Three.js r160 (MIT), MapLibre GL JS 5.6.1 (BSD-3-Clause), @mapbox/vector-tile 1.3.1 и pbf 3.2.1 (BSD). Тексты лицензий пакетов и их зависимостей поставляются в vendor/licenses и встроены в классический автономный HTML. Внешние сервисы старого клиента с пользовательскими ключами в сборке Godot не используются.
