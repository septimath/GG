#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
godot="${GODOT:-$PWD/build/godot/godot}"
prefix="ew-${GITHUB_SHA:-local}"
if (( $# > 1 )) || [[ -n ${1:-} && $1 != --windows ]]; then
  echo "Usage: $0 [--windows]" >&2
  exit 2
fi
mkdir -p build site
rm -f site/EarthWalk-Windows.zip
cp index.html site/classic.html
cat ASSETS.md game/ui/golos/OFL.txt > site/credits.txt
for license in LICENSE.txt COPYRIGHT.txt; do
  curl -fsSL --retry 3 "https://raw.githubusercontent.com/godotengine/godot/4.8-stable/$license" >> site/credits.txt
done
"$godot" --headless --path game --import
python scripts/verify_footways.py
python scripts/verify_clearance.py
python scripts/verify_sector_report.py
python scripts/otradnoye_audit.py
python scripts/sector_report.py
for spec in 'housing_detail:EW HOUSING OK' 'severny_towers:EW SEVERNY TOWERS OK' 'plant_mesh:EW PLANT MESH OK' 'lawn_stream:EW LAWN STREAM OK' 'street_assets:STREET ASSETS OK' 'flower_beds:EW FLOWERS OK' 'yakushkina_forecourt:EW YAK FORECOURT OK'; do
  test_name="${spec%%:*}"
  timeout 120 "$godot" --headless --path game --script "$PWD/scripts/verify_$test_name.gd" 2>&1 | tee "build/$test_name.log"
  grep -q "${spec#*:}" "build/$test_name.log"
  if grep -q 'ERROR:' "build/$test_name.log"; then exit 1; fi
done
timeout 120 "$godot" --headless --path game --script res://test.gd 2>&1 | tee build/test.log
grep -q 'EW TEST OK' build/test.log
if grep -q 'ERROR:' build/test.log; then exit 1; fi
timeout 90 "$godot" --headless --path game --script res://tests/fort.gd 2>&1 | tee build/fort-test.log
grep -q "EW FORT TEST OK" build/fort-test.log
if grep -q "ERROR:" build/fort-test.log; then exit 1; fi
timeout 90 "$godot" --headless --path game --script res://tests/driving.gd 2>&1 | tee build/driving-test.log
grep -q 'EW DRIVE OK' build/driving-test.log
timeout 90 "$godot" --headless --path game --script res://flight_test.gd 2>&1 | tee build/flight-test.log
grep -q 'EW PLANE TEST OK' build/flight-test.log
timeout 90 "$godot" --headless --path game --script res://tests/aircraft_crash.gd 2>&1 | tee build/aircraft-crash-test.log
grep -q 'EW AIRCRAFT CRASH OK' build/aircraft-crash-test.log
timeout 90 "$godot" --headless --path game --script res://tests/online_scene.gd 2>&1 | tee build/online-scene-test.log
grep -q 'EW ONLINE SCENE OK' build/online-scene-test.log
timeout 90 "$godot" --headless --path game --script "$PWD/scripts/verify_vehicle_pack.gd" 2>&1 | tee build/vehicle-test.log
grep -q 'EW CAR TEST OK' build/vehicle-test.log
timeout 90 "$godot" --headless --path game --script "$PWD/scripts/verify_people.gd" 2>&1 | tee build/people-test.log
grep -q 'EW PEOPLE OK' build/people-test.log
if grep -q 'ERROR:' build/people-test.log; then exit 1; fi
timeout 90 "$godot" --headless --path game --script "$PWD/scripts/verify_sky.gd" 2>&1 | tee build/sky-test.log
grep -q 'EW SKY TEST OK' build/sky-test.log
timeout 90 "$godot" --headless --path game --script "$PWD/scripts/verify_building_seams.gd" 2>&1 | tee build/building-seams-test.log
grep -q 'EW BUILDING SEAMS OK' build/building-seams-test.log
timeout 90 "$godot" --headless --path game --script "$PWD/scripts/verify_titanic_lod.gd" 2>&1 | tee build/titanic-lod-test.log
grep -q 'EW TITANIC LOD OK' build/titanic-lod-test.log
timeout 90 "$godot" --headless --path game --script "$PWD/scripts/verify_vdnh.gd" 2>&1 | tee build/vdnh-test.log
grep -q 'EW VDNH TEST OK' build/vdnh-test.log
timeout 90 "$godot" --headless --path game --script "$PWD/scripts/verify_greenpark.gd" 2>&1 | tee build/greenpark-test.log
grep -q 'EW GREEN PARK OK' build/greenpark-test.log
timeout 90 "$godot" --headless --path game --script "$PWD/scripts/verify_khachaturyana_18b.gd" 2>&1 | tee build/khach18b-test.log
grep -q 'EW KHACH18B OK' build/khach18b-test.log
if grep -q 'ERROR:' build/khach18b-test.log; then exit 1; fi
timeout 90 "$godot" --headless --path game --script "$PWD/scripts/verify_khachaturyana_18s1.gd" 2>&1 | tee build/khach18s1-test.log
grep -q 'EW KHACH18S1 OK' build/khach18s1-test.log
if grep -q 'ERROR:' build/khach18s1-test.log; then exit 1; fi
timeout 90 "$godot" --headless --path game --script "$PWD/scripts/verify_dekabristov_court_paving.gd" 2>&1 | tee build/dek-paving-test.log
grep -q 'EW DEK PAVING OK' build/dek-paving-test.log
if grep -q 'ERROR:' build/dek-paving-test.log; then exit 1; fi
timeout 90 "$godot" --headless --path game --script "$PWD/scripts/verify_dekabristov_24as1.gd" 2>&1 | tee build/dek24as1-test.log
grep -q 'EW DEK24AS1 OK' build/dek24as1-test.log
if grep -q 'ERROR:' build/dek24as1-test.log; then exit 1; fi
timeout 90 "$godot" --headless --path game --script "$PWD/scripts/verify_dekabristov_20k2.gd" 2>&1 | tee build/dek20k2-test.log
grep -q 'EW DEK20K2 OK' build/dek20k2-test.log
if grep -q 'ERROR:' build/dek20k2-test.log; then exit 1; fi
timeout 90 "$godot" --headless --path game --script "$PWD/scripts/verify_dekabristov_vl22.gd" 2>&1 | tee build/dek-vl22-test.log
grep -q 'EW DEK VL22 OK' build/dek-vl22-test.log
if grep -q 'ERROR:' build/dek-vl22-test.log; then exit 1; fi
timeout 90 "$godot" --headless --path game --script "$PWD/scripts/verify_dekabristov_20a.gd" 2>&1 | tee build/dek20a-test.log
grep -q 'EW DEK20A OK' build/dek20a-test.log
if grep -q 'ERROR:' build/dek20a-test.log; then exit 1; fi
timeout 90 "$godot" --headless --path game --script "$PWD/scripts/verify_dekabristov_26b.gd" 2>&1 | tee build/dek26b-test.log
grep -q 'EW DEK26B OK' build/dek26b-test.log
if grep -q 'ERROR:' build/dek26b-test.log; then exit 1; fi
timeout 90 "$godot" --headless --path game --script "$PWD/scripts/verify_metro7_fort.gd" 2>&1 | tee build/metro7-fort-test.log
grep -q 'EW METRO7 OK' build/metro7-fort-test.log
if grep -q 'ERROR:' build/metro7-fort-test.log; then exit 1; fi
timeout 90 "$godot" --headless --path game --script "$PWD/scripts/verify_khachaturyana_7.gd" 2>&1 | tee build/khach7-test.log
grep -q 'EW KHACH7 OK' build/khach7-test.log
timeout 90 "$godot" --headless --path game --script "$PWD/scripts/verify_dormition.gd" 2>&1 | tee build/dormition-test.log
grep -q 'EW DORMITION OK' build/dormition-test.log
timeout 90 "$godot" --headless --path game --script "$PWD/scripts/verify_aircraft_pack.gd" 2>&1 | tee build/airframes-test.log
grep -q 'EW AIRFRAMES OK' build/airframes-test.log
timeout 90 "$godot" --headless --path game --script "$PWD/scripts/verify_flight_pads.gd" 2>&1 | tee build/flight-pads-test.log
grep -q 'EW FLIGHT PADS OK' build/flight-pads-test.log
timeout 90 "$godot" --headless --path game --script "$PWD/scripts/verify_malevich.gd" 2>&1 | tee build/malevich-test.log
grep -q 'EW MALEVICH OK' build/malevich-test.log
timeout 90 "$godot" --headless --path game --script "$PWD/scripts/verify_p44.gd" 2>&1 | tee build/p44-test.log
grep -q 'EW P44 OK' build/p44-test.log
if grep -q 'ERROR:' build/p44-test.log; then exit 1; fi
timeout 60 "$godot" --headless --path game --script "$PWD/scripts/verify_photo_distance.gd" 2>&1 | tee build/photo-distance-test.log
grep -q 'EW PHOTO DISTANCE OK' build/photo-distance-test.log
if grep -q 'ERROR:' build/photo-distance-test.log; then exit 1; fi
timeout 65 "$godot" --headless --path game --script "$PWD/scripts/verify_otradnoye_palette.gd" 2>&1 | tee build/otradnoye-palette-test.log
grep -q 'EW OTRADNOYE PALETTE OK' build/otradnoye-palette-test.log
if grep -q 'ERROR:' build/otradnoye-palette-test.log; then exit 1; fi
timeout 55 "$godot" --headless --path game --script "$PWD/scripts/verify_school950.gd" 2>&1 | tee build/school950-test.log
grep -q 'EW SCHOOL950 OK' build/school950-test.log
if grep -q 'ERROR:' build/school950-test.log; then exit 1; fi
timeout 55 "$godot" --headless --path game --script "$PWD/scripts/verify_school956.gd" 2>&1 | tee build/school956-test.log
grep -q 'EW SCHOOL956 OK' build/school956-test.log
if grep -q 'ERROR:' build/school956-test.log; then exit 1; fi
timeout 55 "$godot" --headless --path game --script "$PWD/scripts/verify_school950_1a.gd" 2>&1 | tee build/school950-1a-test.log
grep -q 'EW SCHOOL950 1A OK' build/school950-1a-test.log
if grep -q 'ERROR:' build/school950-1a-test.log; then exit 1; fi
timeout 55 "$godot" --headless --path game --script "$PWD/scripts/verify_school_address_pass.gd" 2>&1 | tee build/school-address-pass.log
grep -q 'EW SCHOOL ADDRESS OK' build/school-address-pass.log
if grep -q 'ERROR:' build/school-address-pass.log; then exit 1; fi
timeout 55 "$godot" --headless --path game --script "$PWD/scripts/verify_school_wide.gd" 2>&1 | tee build/school-wide-test.log
grep -q 'EW WIDE OK' build/school-wide-test.log
if grep -q 'ERROR:' build/school-wide-test.log; then exit 1; fi
timeout 55 "$godot" --headless --path game --script "$PWD/scripts/verify_school_venda.gd" 2>&1 | tee build/school-venda-test.log
grep -q 'EW VENDA OK' build/school-venda-test.log
if grep -q 'ERROR:' build/school-venda-test.log; then exit 1; fi
timeout 55 "$godot" --headless --path game --script "$PWD/scripts/verify_school_penaty.gd" 2>&1 | tee build/school-penaty-test.log
grep -q 'EW PENATY OK' build/school-penaty-test.log
if grep -q 'ERROR:' build/school-penaty-test.log; then exit 1; fi
timeout 55 "$godot" --headless --path game --script "$PWD/scripts/verify_clinic_khach3.gd" 2>&1 | tee build/clinic-khach3-test.log
grep -q 'EW KHACH3 CLINIC OK' build/clinic-khach3-test.log
if grep -q 'ERROR:' build/clinic-khach3-test.log; then exit 1; fi
timeout 55 "$godot" --headless --path game --script "$PWD/scripts/verify_church_nikola.gd" 2>&1 | tee build/church-nikola-test.log
grep -q 'EW NIKOLA CHURCH OK' build/church-nikola-test.log
if grep -q 'ERROR:' build/church-nikola-test.log; then exit 1; fi
timeout 55 "$godot" --headless --path game --script "$PWD/scripts/verify_chapel_panteleimon.gd" 2>&1 | tee build/chapel-panteleimon-test.log
grep -q 'EW PANTELEIMON CHAPEL OK' build/chapel-panteleimon-test.log
if grep -q 'ERROR:' build/chapel-panteleimon-test.log; then exit 1; fi
timeout 55 "$godot" --headless --path game --script "$PWD/scripts/verify_mosque_yardyam.gd" 2>&1 | tee build/mosque-yardyam-test.log
grep -q 'EW YARDYAM OK' build/mosque-yardyam-test.log
if grep -q 'ERROR:' build/mosque-yardyam-test.log; then exit 1; fi
timeout 55 "$godot" --headless --path game --script "$PWD/scripts/verify_school962_west.gd" 2>&1 | tee build/school962-west-test.log
grep -q 'EW WEST SCHOOLS OK' build/school962-west-test.log
if grep -q 'ERROR:' build/school962-west-test.log; then exit 1; fi
timeout 55 "$godot" --headless --path game --script "$PWD/scripts/verify_school1554_lower.gd" 2>&1 | tee build/school1554-lower-test.log
grep -q 'EW LOW SCHOOLS OK' build/school1554-lower-test.log
if grep -q 'ERROR:' build/school1554-lower-test.log; then exit 1; fi
timeout 55 "$godot" --headless --path game --script "$PWD/scripts/verify_school1554.gd" 2>&1 | tee build/school1554-test.log
grep -q "EW SCHOOL 1554 OK" build/school1554-test.log
if grep -q "ERROR:" build/school1554-test.log; then exit 1; fi
if grep -q 'ERROR:' build/{driving,flight,aircraft-crash,online-scene,vehicle,sky,building-seams,titanic-lod,vdnh,greenpark,khach7,dormition,airframes,flight-pads,malevich}-test.log; then exit 1; fi
timeout 70 "$godot" --headless --path game --script "$PWD/scripts/verify_school950_dek40.gd" 2>&1 | tee build/school-dek40-test.log
grep -q 'EW DEK40 OK' build/school-dek40-test.log
if grep -q 'ERROR:' build/school-dek40-test.log; then exit 1; fi
timeout 70 "$godot" --headless --path game --script "$PWD/scripts/verify_school950_ber15b.gd" 2>&1 | tee build/school-ber15b-test.log
grep -q 'EW BER15B OK' build/school-ber15b-test.log
if grep -q 'ERROR:' build/school-ber15b-test.log; then exit 1; fi
timeout 70 "$godot" --headless --path game --script "$PWD/scripts/verify_otradnoye_market.gd" 2>&1 | tee build/market-otradnoye-test.log
grep -q 'EW OTRADNOYE MARKET OK' build/market-otradnoye-test.log
if grep -q 'ERROR:' build/market-otradnoye-test.log; then exit 1; fi
for spec in "otradnaya_1b:OTRADNAYA1B" "dekabristov_health:DEK12 HEALTH" "khachaturyana_16_gallery:KHACH16 GALLERY" "khachaturyana_16_shop:KHACH16 SHOP" "park_rental:PARK RENTAL" "park_chess:PARK CHESS" "khachaturyana_20g:KHACH20G" "khachaturyana_22b:KHACH22B" "khachaturyana_20a:KHACH20A" "khachaturyana_18a:KHACH18A" "yakushkina_7:YAK7" "yakushkina_10:YAK10" "olonetskaya_13:OLON13" "yurlov_park_buildings:YURLOV PARK" "yurlov_6_ice:YURLOV6ICE" "olonetskaya_15a:OLON15A" "altufyevsky_8_mall:ALT8 MALL" "korsakova_8_post:RK8 POST" "school962_alt12a:ALT12A" "olonetskaya_21b:OLON21B" "dekabristov_15_spar:SPAR15" "nativity_vladykino:NATIVITY VLADYKINO" "icebird:ICEBIRD" "dekabristov_15b_mal:MAL15B" "bestuzhevykh_2b:BEST2B" "bestuzhevykh_14a:BEST14A" "bestuzhevykh_11a:BEST11A" "khachaturyana_2:KHACH 2" "khachaturyana_4:KHACH 4" "khachaturyana_5:KHACH 5" "khachaturyana_18:KHACH 18" "synagogue_darkey:DARKEY SHALOM" "severny_9a:SEVER9A" "bestuzhevykh_3s2:BEST3S2" "severny_7gs1:SEVER7GS1" "bestuzhevykh_7k1:BEST7K1" "clinic_bestuzhevykh_15:BEST15" "severny_7gs2:SEVER7GS2" "clinic_dekabristov_24:GP107" "severny_7b:SEVER7B" "dekabristov_22a:DEK22A" "pestelya_6g:PEST6G" "severny_17a:SEVER17A" "severny_17b:SEVER17B" "yurlovskiy_13:YURLOV13" "yurlovskiy_5:YURLOV5" "otradnaya_17:OTRADNAYA17" "yurlovskiy_17b:YURLOV17B" "pestelya_1a:PESTELYA1A" "musorgskiy_1b:MUSORG1B" "khachaturyana_8_office:KHACH8 OFFICE" "kargopolskaya_7:KARG7" "kargopolskaya_14k2:KARG14K2" "kargopolskaya_18s1:KARG18S1" "kargopolskaya_13a:KARG13A" "kargopolskaya_9:KARG9" "kargopolskaya_9a:KARG9A" "severny_10:SEVER10" "altufyevskoye_14a:ALT14A" "school962_sannikova:SANNIKOVA SCHOOL"; do
  test_name="${spec%%:*}"
  timeout 70 "$godot" --headless --path game --script "$PWD/scripts/verify_$test_name.gd" 2>&1 | tee "build/$test_name-test.log"
  grep -q "EW ${spec#*:} OK" "build/$test_name-test.log"
  if grep -q 'ERROR:' "build/$test_name-test.log"; then exit 1; fi
done
timeout 90 "$godot" --headless --path game --script res://tests/glass.gd 2>&1 | tee build/glass-test.log
grep -q 'EW GLASS OK' build/glass-test.log
if grep -q 'ERROR:' build/glass-test.log; then exit 1; fi
for spec in "public_world:PUBLIC WORLD" "server_catalogue:SERVER CATALOGUE" "pause_menu:PAUSE MENU" "dashboard:DASHBOARD" "map_sidebar:MAP SIDEBAR"; do
  test_name="${spec%%:*}"
  timeout 90 "$godot" --headless --path game --script "res://tests/$test_name.gd" 2>&1 | tee "build/$test_name-test.log"
  grep -q "EW ${spec#*:} OK" "build/$test_name-test.log"
  if grep -q 'ERROR:' "build/$test_name-test.log"; then exit 1; fi
done
"$godot" --headless --path game --export-release Web "$PWD/site/$prefix.html"
# Optional public URL (not credentials). Repository variable takes precedence.
if [[ -z "${EW_HOSTED_RELAY:-}" && -s scripts/online/hosted-url.txt ]]; then
  export EW_HOSTED_RELAY="$(tr -d '\r\n' < scripts/online/hosted-url.txt)"
fi
python scripts/web_shell.py "$prefix"

# Optional local native build; never add it to the Pages bundle.
if [[ ${1:-} == --windows ]]; then
  mkdir -p build/pc
  cp site/credits.txt build/pc/
  "$godot" --headless --path game --export-release Windows "$PWD/build/pc/EarthWalk.exe"
  test -s build/pc/EarthWalk.pck
  (cd build/pc && zip -q ../EarthWalk-Windows.zip EarthWalk.exe EarthWalk.pck credits.txt)
fi
