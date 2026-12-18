<!--
CurseForge Project ID: 1743389
CurseForge title: BayzUI Fishing - One-Button Fishing, Auto Lure & Pool Map
CurseForge slug: bayzui-fishing
CurseForge categories: Professions, Fishing, Map & Minimap
CurseForge summary (EN): One-key fishing with automatic lure & rod swap, catch journal, session stats and guild-shared fish pool map markers.
CurseForge summary (KO): 원버튼 낚시, 자동 미끼·낚싯대 착용, 세션 통계, 어종 도감, 세계지도 낚시 포인트·물고기 떼 공유.
-->
# BayzUI - Fishing

**English** · [한국어](#한국어)

An all-in-one fishing helper for WoW Forever. With a pole equipped, one key (Space by default) casts and the same key reels in when the bobber splashes. It applies lures for you, swaps between your pole and weapons, makes the splash easy to hear, keeps a log and journal of your catches, and shows fishing spots, fish schools and catch chances on the World Map.

![Fishing journal and settings](https://raw.githubusercontent.com/BayzUI/BayzUI-Fishing/main/docs/images/ui_en.png)

![Settings window](https://raw.githubusercontent.com/BayzUI/BayzUI-Fishing/main/docs/images/settings_en.png)

*In-game screenshots with the addon set to English. The game client is Korean, so game text such as zone, item and spell names stays Korean. Character and player names and chat text are blurred.*

## Features

### One-button fishing
- With a pole equipped, press the key to cast; when the bobber splashes, press it again to reel in (the bobber is detected automatically).
- If the bobber is not detected, put the mouse over it and press the key.
- The key is only taken over while a pole is equipped and you stand still, so Space still jumps while moving.
- Choose Space, F, G, R, T, V, middle mouse or mouse 4/5 in the settings, or any key with `/bzfish key KEY`.
- Auto loot, and a wider bobber detection range and angle (your own settings come back when you take the pole off).

### Lures and gear
- If there is no lure on the pole, the best lure in your bags that your skill allows is applied first.
- One click equips your best pole and puts your weapons back when you are done; chat tells you in one short line what was swapped (this can be turned off in the options).
- Swap to weapons when combat starts and back to the pole when it ends.

### Session HUD and fishing sound
- A small panel while a pole is equipped: your skill (with gear bonus) against the zone's recommended skill, lure timer, time, catches, success rate, catches per hour and your last catch.
- **Fishing sound**: sound effects get louder only while your line is out, so the splash is easy to hear. Set 10–200% with +/- (above 100% the master volume goes up too); your volume comes back when fishing ends. Music and ambience can be muted while fishing (off by default).
- **Mini games** button: a small game while you wait for a bite. The window takes no keys, so the one-button key keeps fishing.
- **Stop fishing** ends the session and puts your weapons back on.

### Log and journal (`/bzfish`)
- **Session**: time, casts, caught, missed, success, per hour and the share of each fish.
- **Log**: recent catches with place and time; click to see the spot on the map.
- **Journal**: every fish you have caught, with the first date, place and count. New fish are announced.
- **Zone**: fish and expected chances where you stand, with the recommended skill.

### World Map
- A button at the bottom-left of the World Map opens the fish legend. One panel shows every open-water fish of the zone with chances, recommended skill and your catch count, fish from other spots on the map, the fish schools, a pin toggle and settings (scroll with the wheel when long).
- Click a fish to see only its spots; on continent maps it ranks the best zones for that fish and links to other continents.
- Zone maps mark the water where fish are caught with chance pins: the chosen fish's spots, or the most likely fish at each spot.
- As your own and shared catches add up, the chances follow what is really caught.
- Pins for your catch spots (icon of the most-caught fish), built-in fish school spawn points (blue rim) and spots shared by others (gold rim).

### Tooltips
- Fish tooltips list the three best zones with chances, zones with fish schools, and how many you have caught.

### Sharing
- Share catch spots with other players of the BayzUI addons (guild, party and the shared server channel), receive theirs, and show them on the map.
- Send all your records at once, or clear this zone, shared records or everything (asks to confirm).

## Working with other BayzUI addons
- The mini games are the same as in **BayzUI - Flight Map**.
- When **BayzUI - Tooltip** already shows where an item comes from, the fish tooltip only adds your catch count.

## Gamepad
- With the gamepad UI on, BayzUI windows work with a gamepad: D-pad to move, A (✕) to press, X (□) for right-click, LB/RB to scroll, B (○) to close. A key guide in your pad's button style shows under the window.
- With no game window open, press **View (Back) / Create** to move to the BayzUI frames on screen. Press it again or B to go back.
- On the World Map, View / Create moves to the BayzUI icons at the bottom left.
- To use another button: Key Bindings > AddOns > BayzUI > "Gamepad: move to / leave the BayzUI frames" (with BayzUI-MapFinder installed).

## Record sharing
- Shared by all BayzUI addons and **on by default**: quest NPCs, rare monster sightings, item drops and gathering spots you have seen yourself are shared with other BayzUI users.
- `/bzshare on` / `off`, `/bzshare channel on` / `off`, `/bzshare status`

## Commands
- `/bzfish` or `/스마트낚시` — fishing log & journal
- `/bzfish config` — settings
- `/bzfish pole` — equip the best pole / go back to weapons
- `/bzfish key KEY` — change the one-button key (e.g. `/bzfish key F`)
- `/bzfish onebutton` · `/bzfish lure` · `/bzfish pins` · `/bzfish hud` — toggle one-button fishing, auto lure, map pins, session HUD
- `/bzfish session` — start a new session
- `/bzfish reset` · `/bzfish reset all` — clear spots in this zone · clear all spots
- `/bzfish lang auto|ko|en|de|fr|es|ru|cn|tw` — change the language

Minimap button: left-click swaps pole/weapons, right-click opens the settings, drag to move.

Languages: English, 한국어, Deutsch, Français, Español, Русский, 简体中文, 繁體中文.

---

## 한국어

WoW Forever용 올인원 낚시 애드온입니다. 낚싯대를 들고 키 하나(기본 스페이스)로 던지고, 찌가 물면 같은 키로 건져 올립니다. 미끼를 알아서 바르고, 낚싯대와 무기를 바꿔 주고, 찌 소리를 잘 들리게 하며, 낚시 일지와 도감을 남기고, 세계지도에 낚시 지점 · 물고기 떼 · 어종 확률을 보여 줍니다.

![낚시 도감과 설정창](https://raw.githubusercontent.com/BayzUI/BayzUI-Fishing/main/docs/images/ui_ko.png)

![설정창](https://raw.githubusercontent.com/BayzUI/BayzUI-Fishing/main/docs/images/settings_ko.png)

*실제 게임 화면입니다(WoW Forever, 한국어 클라이언트). 캐릭터 · 다른 플레이어 이름과 채팅 내용은 가렸습니다.*

## 기능

### 원버튼 낚시
- 낚싯대를 든 채 키를 누르면 던지고, 찌가 물면 다시 눌러 건져 올립니다(찌 자동 인식).
- 찌가 인식되지 않으면 마우스를 찌에 올리고 키를 누르세요.
- 키는 낚싯대를 들고 멈춰 서 있을 때만 바뀌므로, 이동 중에는 스페이스로 그대로 점프합니다.
- 설정에서 스페이스 · F · G · R · T · V · 마우스 휠 클릭 · 마우스 4/5번을 고르거나, `/bzfish key 키`로 아무 키나 지정합니다.
- 자동 획득, 찌 인식 거리 · 각도 넓히기(낚싯대를 벗으면 원래 설정으로 돌아갑니다).

### 미끼와 장비
- 낚싯대에 미끼가 없으면 내 숙련으로 쓸 수 있는 가방 속 가장 좋은 미끼를 먼저 바릅니다.
- 클릭 한 번으로 가장 좋은 낚싯대를 들고, 끝나면 원래 무기로 돌아갑니다. 무엇을 바꿨는지 채팅에 한 줄로 알려 줍니다(설정에서 끌 수 있음).
- 전투가 시작되면 무기로, 끝나면 다시 낚싯대로 바꿉니다.

### 세션 HUD와 낚시 소리
- 낚싯대를 들면 작은 창이 나옵니다: 내 숙련(장비 보너스 포함)과 지역 권장 숙련, 미끼 남은 시간, 시간 · 낚은 수 · 성공률 · 시간당, 마지막으로 낚은 물고기.
- **낚시 소리**: 낚시를 던져 기다리는 동안만 효과음을 키워 찌 소리가 잘 들립니다. +/-로 10~200%(100%를 넘기면 주 음량까지 올림), 낚시가 끝나면 원래 음량으로 돌아갑니다. 낚시하는 동안 배경음악 · 주변 소리를 끌 수도 있습니다(기본 꺼짐).
- **미니게임** 버튼: 찌를 기다리는 동안 가볍게 한 판. 창이 키를 받지 않아 원버튼 키는 그대로 낚시에 쓰입니다.
- **낚시 종료**: 세션을 마치고 원래 무기로 돌아갑니다.

### 낚시 일지와 도감 (`/bzfish`)
- **세션**: 시간 · 던짐 · 낚음 · 놓침 · 성공률 · 시간당과 어종별 비율.
- **기록**: 최근에 낚은 물고기와 장소 · 시각. 클릭하면 지도에서 그 지점을 봅니다.
- **도감**: 낚은 모든 물고기의 처음 낚은 날 · 장소 · 마리 수. 새 물고기를 낚으면 알려 줍니다.
- **지역**: 지금 있는 지역의 어종과 기대 확률, 권장 숙련.

### 세계지도
- 세계지도 왼쪽 아래 버튼으로 어종 범례를 펼칩니다. 한 창에서 지역의 일반 낚시 어종 전체와 확률 · 권장 숙련 · 내 기록 수, 이 지도의 다른 곳에서 나오는 어종, 물고기 떼, 핀 숨김, 설정을 봅니다(길면 휠로 넘김).
- 물고기를 누르면 그 물고기의 지점만 보여 줍니다. 대륙 지도에서는 그 물고기가 잘 잡히는 지역 순위와 다른 대륙 바로가기를 보여 줍니다.
- 지역 지도에는 물고기가 잡히는 물가마다 확률 핀을 찍습니다: 고른 물고기가 나오는 곳, 또는 물가마다 가장 잘 나오는 물고기.
- 내 기록과 공유받은 기록이 쌓이면 확률이 실제 낚은 결과를 반영합니다.
- 내가 낚은 지점(가장 많이 낚은 어종 아이콘), 내장된 물고기 떼 출현 지점(파란 테두리), 공유받은 지점(금색 테두리)을 핀으로 표시합니다.

### 툴팁
- 물고기 툴팁에 잘 잡히는 지역 3곳과 확률, 물고기 떼가 나오는 지역, 내가 낚은 수를 표시합니다.

### 공유
- BayzUI 애드온을 쓰는 다른 사용자(길드 · 파티 · 서버 공유 채널)와 낚은 위치를 주고받아 지도에 표시합니다.
- 내 기록 전체 보내기, 현재 지역 · 공유받은 기록 · 전체 기록 지우기(확인 창이 뜹니다).

## 다른 BayzUI 애드온과 함께 쓰기
- 미니게임은 **BayzUI - Flight Map**의 미니게임과 같습니다.
- **BayzUI - Tooltip**이 아이템 출처를 이미 보여 주면, 물고기 툴팁에는 내가 낚은 수만 덧붙입니다.

## 게임패드
- 게임패드 UI를 켜면 BayzUI 창을 패드로 다룰 수 있습니다. 방향키로 이동, A(✕)로 누르기, X(□)로 오른쪽 클릭, LB/RB로 스크롤, B(○)로 닫기입니다. 창 아래에 연결된 패드 모양으로 키 안내가 나옵니다.
- 블리자드 창이 열려 있지 않을 때 **보기(Back) / Create 버튼**을 누르면 화면의 BayzUI 프레임으로 이동합니다. 다시 누르거나 B를 누르면 돌아갑니다.
- 세계지도에서는 보기 / Create 버튼으로 왼쪽 아래 BayzUI 아이콘에 갑니다.
- 다른 버튼을 쓰려면: 설정 > 단축키 > 애드온 > BayzUI > "게임패드: BayzUI 창으로 이동/돌아가기" (BayzUI-MapFinder 설치 시)

## 기록 공유
- 모든 BayzUI 애드온이 함께 쓰며 **기본으로 켜져 있습니다**. 직접 확인한 퀘스트 NPC, 희귀 몬스터 목격, 아이템 드롭, 채집 위치를 다른 BayzUI 사용자와 나눕니다.
- `/bzshare on` / `off` (또는 `/공유`), `/bzshare channel on` / `off`, `/bzshare status`

## 명령어
- `/bzfish` 또는 `/스마트낚시` — 낚시 기록 · 도감 창
- `/bzfish config` (`설정`) — 설정창
- `/bzfish pole` (`장비`) — 가장 좋은 낚싯대 들기 / 원래 무기로
- `/bzfish key 키` — 원버튼 키 변경 (예: `/bzfish key F`)
- `/bzfish onebutton` · `/bzfish lure` · `/bzfish pins` · `/bzfish hud` — 원버튼 낚시 · 자동 미끼 · 지도 핀 · 세션 HUD 켜기/끄기
- `/bzfish session` (`세션`) — 새 세션 시작
- `/bzfish reset` · `/bzfish reset all` — 현재 지역 낚시 지점 지우기 · 모든 지점 지우기
- `/bzfish lang auto|ko|en|de|fr|es|ru|cn|tw` — 언어 변경

미니맵 버튼: 좌클릭 낚싯대/무기 교체 · 우클릭 설정 · 드래그 이동

지원 언어: English, 한국어, Deutsch, Français, Español, Русский, 简体中文, 繁體中文.

---

**Support:** If you find this addon useful, you can support its development. [Buy Me a Coffee ☕](https://buymeacoffee.com/qqhrqqhr2)

**후원:** 애드온이 도움이 되셨다면 개발 후원으로 응원해 주세요. [Buy Me a Coffee ☕](https://buymeacoffee.com/qqhrqqhr2)

---

**Data credits:** Open-water catch chances and recommended fishing skills come from **Classic-DB** of the CMaNGOS project ([cmangos/classic-db](https://github.com/cmangos/classic-db), GNU GPL v3). Its license ships with the addon (`LICENSE-DATA.md`).

**데이터 출처:** 일반 낚시 어종 확률과 권장 숙련은 CMaNGOS 프로젝트의 **Classic-DB**([cmangos/classic-db](https://github.com/cmangos/classic-db), GNU GPL v3)에서 가져왔습니다. 라이선스 파일(`LICENSE-DATA.md`)을 애드온에 함께 넣었습니다.

---

## Part of the BayzUI Suite (19 Modular Addons)

All **BayzUI** addons share a unified look, combat-safe architecture, gamepad navigation, and optional cross-addon integrations:

| Addon | Focus | Slash |
|---|---|---|
| [BayzUI - Bags](https://www.curseforge.com/wow/addons/bayzui-bags) | Categorized bags & empty bag groups, alt bank viewer, AH price history, gold ledger & quick junk bar for WoW Forever. | `/bzbags, /bzb` |
| [BayzUI - Best Gear](https://www.curseforge.com/wow/addons/bayzui-best-gear) | Find BiS & instant gear upgrades for DPS/Tank/Heal with drop sources, crafting, quests, wishlist & 3-color bag arrows. | `/bzgear, /bzbis, /내템` |
| [BayzUI - Buff & Dispel](https://www.curseforge.com/wow/addons/bayzui-buff-dispel) | Compact party & raid grid for one-click class buffs and instant poison/disease/curse/magic dispels, combat-safe. | `/bzbd, /버프해제` |
| [BayzUI - Data](https://www.curseforge.com/wow/addons/bayzui-data) | Shared offline database for the BayzUI suite: items, Forever drops, raids, dungeons, quests, recipes & NPC spots. | `/bzdata` |
| [BayzUI - Druid Forms](https://www.curseforge.com/wow/addons/bayzui-druid-forms) | Smart one-button druid shapeshift automatically choosing aquatic, travel, cat, bear or indoor form with zero taint. | `/bzdf, /드루이드` |
| [BayzUI - Dungeon Guide](https://www.curseforge.com/wow/addons/bayzui-dungeon-guide) | WoW Forever 2D/3D dungeon & raid routes with live in-dungeon position tracking, shortest-path nav, loot & LFG search. | `/bzdg, /bzdrg, /던전` |
| [BayzUI - Error Catcher](https://www.curseforge.com/wow/addons/bayzui-error-catcher) | Lightweight Lua error, taint & blocked-action catcher with clean stack traces and one-click copy for WoW Forever. | `/bzerr, /오류` |
| [BayzUI - Fishing](https://www.curseforge.com/wow/addons/bayzui-fishing) **(this addon)** | One-key fishing with automatic lure & rod swap, catch journal, session stats and guild-shared fish pool map markers. | `/bzfish, /낚시` |
| [BayzUI - Flight Map](https://www.curseforge.com/wow/addons/bayzui-flight-map) | Clean dedicated flight master map displaying taxi points, travel times and flight costs without world map icon clutter. | `/bzfl, /bzflight` |
| [BayzUI - Font Changer](https://www.curseforge.com/wow/addons/bayzui-font-changer) | Customize fonts and scaling independently for game UI, chat frames, floating combat numbers and nameplates (CJK ready). | `/bzfont, /글꼴` |
| [BayzUI - Frame Mover](https://www.curseforge.com/wow/addons/bayzui-frame-mover) | Drag, Ctrl+Wheel resize and permanently save positions for default WoW UI frames with combat-safe layout restoration. | `/bzmv, /bzmove, /창이동` |
| [BayzUI - Group Finder](https://www.curseforge.com/wow/addons/bayzui-group-finder) | Auto-sorted LFG dungeon chat board, easy recruitment poster, watch/ignore player notes & 100% silent addon layer swap. | `/bzgf, /파티찾기` |
| [BayzUI - Map Finder](https://www.curseforge.com/wow/addons/bayzui-map-finder) | Offline world map database for NPCs, mobs, quests, hunter pets, herb/ore heatmaps, road routing & 3D waypoint arrow. | `/bzmf, /bzmap` |
| [BayzUI - Professions](https://www.curseforge.com/wow/addons/bayzui-professions) | Browse learned & unlearned profession recipes in one tabbed window, track alt crafters and inspect reagent usage tooltips. | `/bzpr, /전문기술, /제조법` |
| [BayzUI - Quest](https://www.curseforge.com/wow/addons/bayzui-quest) | All-in-one Forever quest tracker, map pins, auto accept/turn-in, Tier 0.5/1 & Undermine tracker, PvP Hub & XP summary. | `/bzq, /bzquest` |
| [BayzUI - Tooltip](https://www.curseforge.com/wow/addons/bayzui-tooltip) | Modern unified tooltips with live auction prices, 7-day trends, gear score, unit inspect, guild info & alt bag counts. | `/bzt, /bztip, /툴팁` |
| [BayzUI - Translator](https://www.curseforge.com/wow/addons/bayzui-chat-translator) | Real-time 9-language chat translator (EN/KO/ZH/JA/RU/DE/FR/ES) with WoW terms, gamer slang dictionary & spam filter. | `/bztr, /번역` |
| [BayzUI - Unit Frames](https://www.curseforge.com/wow/addons/bayzui-unit-frames) | Sleek player, target, focus, pet, party & raid unit frames with threat glow, castbars, heal prediction & raid readiness. | `/bzuf, /유닛프레임` |
| [BayzUI - Utility Bar](https://www.curseforge.com/wow/addons/bayzui-utility-bar) | Auto-grouped utility action bar for potions, food, hearthstone, class buffs, professions & cooldowns with clean styling. | `/bzub, /bzbar` |

## BayzUI 통합 애드온 시리즈 (19종)

모든 **BayzUI** 애드온은 통일된 디자인·전투 안전 구조·게임패드 조작 및 상호 연동을 지원합니다:

| 애드온 | 주요 기능 | 명령어 |
|---|---|---|
| [BayzUI - Bags](https://www.curseforge.com/wow/addons/bayzui-bags) | 분류별 통합 가방·가방 종류별 빈 칸 분류, 부캐 가방·은행, 경매장 시세 그래프·장바구니, 골드 원장, 잡템 빠른 삭제. | `/bzbags, /bzb` |
| [BayzUI - Best Gear](https://www.curseforge.com/wow/addons/bayzui-best-gear) | 직업·레벨별 BiS 및 즉시 업그레이드 장비 탐색, 던전·제작·퀘스트 출처 안내, 위시리스트, 가방 3색 업그레이드 화살표. | `/bzgear, /bzbis, /내템` |
| [BayzUI - Buff & Dispel](https://www.curseforge.com/wow/addons/bayzui-buff-dispel) | 파티·공격대 직업 버프와 독·질병·저주·마법 디버프 해제를 클릭 한 번으로 시전하는 전투 안전 보조 그리드. | `/bzbd, /버프해제` |
| [BayzUI - Data](https://www.curseforge.com/wow/addons/bayzui-data) | BayzUI 애드온들이 함께 쓰는 오프라인 게임 자료 (아이템, Forever 드롭, 던전·레이드, 제조법, 퀘스트, NPC 위치). | `/bzdata` |
| [BayzUI - Druid Forms](https://www.curseforge.com/wow/addons/bayzui-druid-forms) | 단축키 하나로 물속·야외·실내·전투 상황에 맞는 드루이드 변신을 자동 선택하는 전투 안전 원버튼 변신 애드온. | `/bzdf, /드루이드` |
| [BayzUI - Dungeon Guide](https://www.curseforge.com/wow/addons/bayzui-dungeon-guide) | WoW Forever 2D/3D 던전·레이드 공략 경로, 던전 내 실시간 위치 추정·최단 경로 내비게이션, 드롭 필터, LFG 바로가기. | `/bzdg, /bzdrg, /던전` |
| [BayzUI - Error Catcher](https://www.curseforge.com/wow/addons/bayzui-error-catcher) | Lua 오류·애드온 차단·경고를 깔끔한 창에 모아 원클릭으로 복사할 수 있는 경량 오류 수집기. | `/bzerr, /오류` |
| [BayzUI - Fishing](https://www.curseforge.com/wow/addons/bayzui-fishing) **(현재 애드온)** | 원버튼 낚시, 자동 미끼·낚싯대 착용, 세션 통계, 어종 도감, 세계지도 낚시 포인트·물고기 떼 공유. | `/bzfish, /낚시` |
| [BayzUI - Flight Map](https://www.curseforge.com/wow/addons/bayzui-flight-map) | 비행 조련사 대화 시 다른 애드온 아이콘 없이 목적지·요금·예상 비행 시간만 깔끔하게 보여주는 전용 비행 지도. | `/bzfl, /bzflight` |
| [BayzUI - Font Changer](https://www.curseforge.com/wow/addons/bayzui-font-changer) | 게임 UI·채팅창·전투 숫자·이름표의 글꼴과 크기를 각각 자유롭게 바꾸는 다국어(한글/CJK 완벽 대응) 글꼴 변경기. | `/bzfont, /글꼴` |
| [BayzUI - Frame Mover](https://www.curseforge.com/wow/addons/bayzui-frame-mover) | 기본 게임 UI 창을 드래그로 자유롭게 이동·저장하고 Ctrl+마우스 휠로 크기를 조절하는 전투 안전 창 이동기. | `/bzmv, /bzmove, /창이동` |
| [BayzUI - Group Finder](https://www.curseforge.com/wow/addons/bayzui-group-finder) | 채팅 파티 모집 글 던전별 자동 정리, 모집 글 작성기, 관심·차단 플레이어 메모, 채팅 도배 없는 100% 무음 위상 이동. | `/bzgf, /파티찾기` |
| [BayzUI - Map Finder](https://www.curseforge.com/wow/addons/bayzui-map-finder) | 오프라인 월드맵 몬스터·NPC·퀘스트·사냥꾼 야수 검색, 서식지 히트맵, 도로 경로 안내, 시체 웨이포인트 화살표. | `/bzmf, /bzmap` |
| [BayzUI - Professions](https://www.curseforge.com/wow/addons/bayzui-professions) | 전문 기술 창 옆에 배우지 않은 전문 기술 탭을 추가해 전체 제조법·획득처·재료 용도·부캐 보유 기술을 한눈에 확인. | `/bzpr, /전문기술, /제조법` |
| [BayzUI - Quest](https://www.curseforge.com/wow/addons/bayzui-quest) | 퀘스트 추적기·지도 핀·자동 수락/완료(호위 보호), Forever Tier 0.5/1·언더마인 일일·PvP 허브·레벨업 성장 요약. | `/bzq, /bzquest` |
| [BayzUI - Tooltip](https://www.curseforge.com/wow/addons/bayzui-tooltip) | 캐릭터·NPC·아이템·주문·퀘스트 통합 스타일 툴팁, 경매장 시세·7일 추세, 장비 점수·살펴보기, 부캐 보유 수량. | `/bzt, /bztip, /툴팁` |
| [BayzUI - Translator](https://www.curseforge.com/wow/addons/bayzui-chat-translator) | 9개 언어(한·영·중·일·러·독·불·스) 실시간 채팅 번역, 와우 용어·게임 은어 사전 내장, 스팸 필터 지원. | `/bztr, /번역` |
| [BayzUI - Unit Frames](https://www.curseforge.com/wow/addons/bayzui-unit-frames) | 내 캐릭터·대상·대상의 대상·주시·소환수·파티·공격대 통합 유닛프레임, 시전바, 위협 강조, 공격대 준비 점검 창. | `/bzuf, /유닛프레임` |
| [BayzUI - Utility Bar](https://www.curseforge.com/wow/addons/bayzui-utility-bar) | 물약·음식·귀환석·전문기술·직업 보조 스킬을 자동 분류해 보여주는 깔끔한 전투 안전 유틸리티 단축바. | `/bzub, /bzbar` |
