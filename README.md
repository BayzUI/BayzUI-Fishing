# BayzUI - Fishing (`BayzUI-Fishing`)

## CurseForge

- **Project ID / 프로젝트 ID:** `1743389`
- **Project page / 프로젝트 페이지:** [BayzUI-Fishing](https://www.curseforge.com/wow/addons/wowsmartfishing)

**[한국어](#한국어) · [English](#english)**

WoW Forever (`Interface: 16001`) · `/bzfish`

---

## 한국어

### 개요

낚시를 편하게 해 주는 올인원 애드온입니다. 낚싯대를 들고 **키 하나(기본 스페이스)**로 던지고, 찌가 물면 같은 키로 건져 올립니다. 미끼 자동 사용, 낚싯대 ↔ 평소 무기 원클릭 교체, 실시간 세션 HUD와 찌 소리를 키우는 낚시 소리 패널, 기다리는 동안 즐기는 미니게임, 낚시 일지 · 어종 도감, 월드맵 낚시 지점 · 물고기 떼 · 지역별 어종 확률, 물고기 툴팁, 파티·길드 기록 공유까지 제공합니다.

### 화면 미리보기

![낚시 도감과 설정창](docs/images/ui_ko.png)

![설정창](docs/images/settings_ko.png)

> 실제 게임 화면입니다(WoW Forever, 한국어 클라이언트). 캐릭터 · 다른 플레이어 이름과 채팅 내용은 가렸습니다.

### 설치

1. `BayzUI-Fishing` 폴더를 `Interface/AddOns/` 폴더에 넣습니다.
2. 캐릭터 선택 화면의 **애드온** 목록에서 켭니다.
3. 미니맵 버튼 **좌클릭**(또는 `/bzfish pole`)으로 낚싯대를 들고, 물가에서 **스페이스**를 누르세요.

### 사용법

| 번호 | 부분 | 설명 |
|---|---|---|
| ① | 세션 HUD | 낚싯대를 들면 나타납니다. **현재 숙련(장비 보너스 포함) · 지역 권장 숙련**, 미끼 남은 시간, 세션 시간 · 낚은 수 · 성공률 · 시간당 어획량, 마지막으로 낚은 물고기를 보여 줍니다. 클릭: 기록 창 · 우클릭: 설정 · 드래그: 이동. |
| ② | 미니게임 · 낚시 종료 | **미니게임**: 찌를 기다리는 동안 미니게임 창(지뢰찾기 · 짝 맞추기 · 퍼즐 맞추기 · 솔리테어 · 스도쿠)을 엽니다. **낚시 종료**: 세션을 마치고 원래 주무기·보조무기로 돌아갑니다. |
| ③ | 낚시 소리 패널 | 낚시를 던져 기다리는 동안만 효과음을 키웁니다. `+`/`-`로 크기, 스피커 버튼으로 켜기/끄기. |
| ④ | 기록 창 탭 (`/bzfish`) | **세션**(이번 세션 통계) · **기록**(최근에 낚은 물고기와 장소 · 시각, 클릭하면 지도에서 보기) · **도감**(처음 낚은 날 · 장소 · 마리 수) · **지역**(현재 지역 어종과 기대 확률, 권장 숙련, “지도 열기”) |
| ⑤ | 세션 통계 | 시간 · 던짐 · 낚음 · 놓침 · 성공률 · 시간당과 어종별 비율. **새 세션**으로 다시 시작합니다. |
| ⑥ | 물고기 툴팁 | 잘 잡히는 지역 3곳과 확률(권장 숙련), 물고기 떼가 나오는 지역, 내가 낚은 수. |
| ⑦ | 월드맵 어종 범례 | 세계지도 왼쪽 아래 **도킹 버튼**으로 펼칩니다. 한 창에서 현재 지역의 일반 낚시 어종 전체와 확률 · 권장 숙련 · 내 기록 수, 이 지도의 다른 곳에서 나오는 어종, 물고기 떼, **핀 숨김** · **설정** 버튼을 봅니다(길면 휠로 넘김). 물고기를 누르면 그 물고기의 지점만 보이고, 대륙 지도에서는 그 물고기가 나오는 **모든 지역과 확률**, 다른 대륙 바로가기가 나옵니다. 지역 지도에는 물고기가 잡히는 물가마다 확률 핀을 찍습니다. 확률은 내 기록과 공유받은 기록이 쌓이면 실제 낚은 결과를 반영합니다. |
| ⑧ | 지도 핀 | 내가 물고기를 낚은 지점(가장 많이 낚은 어종 아이콘), 내장된 **물고기 떼 출현 지점**(파란 테두리), 공유받은 지점(금색 테두리). |

#### 원버튼 낚시 동작

1. 낚싯대를 든 상태에서 원버튼 키를 누르면 **낚시를 던집니다**.
2. 찌가 물면 같은 키를 눌러 **건져 올립니다**(찌 자동 인식). 인식이 안 되면 마우스를 찌에 올리고 키를 누르세요.
3. **자동 획득**이 켜져 있으면 전리품을 자동으로 줍습니다.
4. 미끼 효과가 없거나 끝나면 가방에서 **가장 좋은 미끼**를 찾아 자동으로 바릅니다.
5. **조개**(작은 조개 · 큰 조개 · 큰입조개)를 낚으면 바로 열고, 안에 든 조개살과 진주를 전리품 창 없이 가방에 넣습니다. 전투 중이 아니고 가방 빈칸이 2칸 이상일 때 엽니다. 게임이 바로 열지 못하게 하면 원버튼 키를 누를 때마다 하나씩 엽니다.

- 원버튼 키는 낚싯대를 들고 **멈춰 서 있을 때만** 바뀝니다. 이동 중이나 평소에는 스페이스(점프)가 그대로 동작합니다(던진 뒤 건져 올리기는 그대로 됩니다).
- 미끼는 내 낚시 숙련으로 쓸 수 있는 것만 고릅니다.
- 전투가 시작되면 무기로, 끝나면 다시 낚싯대로 자동 교체할 수 있습니다.
- 물고기 아이템 툴팁에는 주요 서식 지역과 확률이 나옵니다.

#### 낚시 소리 · 미니게임

- **낚시 소리 패널**(세션 HUD 오른쪽): 낚시를 던져 기다리는 동안만 효과음을 키워 찌 소리가 잘 들리게 합니다. `+`/`-`로 크기(10~200%, 100%를 넘기면 주 음량까지 올림), 스피커 버튼으로 켜기/끄기. 낚시가 끝나면 원래 음량으로 돌아갑니다.
- **음악·주변 소리 줄이기**(설정, 기본 꺼짐): 켜면 낚시하는 동안 배경음악과 주변 소리를 끕니다.
- **미니게임** 버튼(세션 HUD): 찌를 기다리는 동안 미니게임 창을 엽니다. 창은 키를 받지 않으므로 원버튼 키는 그대로 낚시에 쓰입니다.
- **기록** 버튼(세션 HUD, `/bzfish log`): 낚시 기록 창을 엽니다. **최근 3일 동안 낚은 물고기가 모두**(시각 · 장소) 남고, **낚시하는 동안**에는 전투(시각 · 걸린 시간 · 생명력 최저 · 나를 노린 적 · 사망)와 **주 이름이나 보조 이름이 나온 채팅 · 귓속말 · 나에게 한 감정 표현**도 남습니다. **전체 · 물고기 · 전투 · 채팅**으로 나눠 보고, 한 쪽에 100줄씩 넘겨 봅니다. 기록은 최근 3일 치만 이 PC의 애드온 저장 파일에 남고(그보다 오래된 줄은 지워짐) 다른 사람과 공유하지 않습니다. (게임 전투 기록은 애드온이 읽을 수 없어서, 적 이름은 이름표가 보이거나 대상으로 잡은 적만 남습니다.)

### 설정창 (`/bzfish config`)

| 번호 | 항목 | 기본값 |
|---|---|---|
| ① | 언어 (자동 + 8개 언어, 목록에서 선택) | 자동 |
| ① | 원버튼 낚시 · 자동 획득 · 미끼 자동 사용 · 찌 자동 인식 · 찌 인식 범위 넓히기 | 모두 켬 |
| ② | 원버튼 키: 스페이스 · F · G · R · T · V · 마우스 휠 클릭 · 마우스 4번 · 마우스 5번 (클릭: 목록, 우클릭: 다음 키, 그 밖의 키는 `/bzfish key 키`) | 스페이스 |
| ③ | 낚시 중 소리 키우기 · 음악·주변 소리 줄이기 | 켬 · 끔 |
| ③ | 낚은 조개 바로 열기 | 켬 |
| ④ | 전투가 시작되면 무기로 교체 · 전투가 끝나면 낚싯대 다시 들기 | 켬 · 켬 |
| ④ | 장비를 바꿀 때 채팅 알림 (끄면 교체·찌 인식 설정 알림을 채팅에 띄우지 않음) | 켬 |
| ④ | 버튼: 낚싯대 / 평소 무기 (바꾸기) · 낚시 기록 창 (/bzfish) | - |
| ⑤ | 낚싯대를 들면 세션 창 표시 · 지도에 낚시 지점 표시 | 켬 |
| ⑤ | 세계지도에 물고기 선택 버튼 표시 · 세계지도 버튼 좌하단 자동 정렬 | 켬 |
| ⑤ | 아이템 툴팁에 잡히는 곳 표시 · 미니맵 버튼 표시 | 켬 |
| ⑤ | 세계지도에 일반 낚시 어종 목록 표시 · 물고기 떼 출현 지점 표시 | 켬 |
| ⑤ | 물고기가 나오는 지역과 확률 표시 · 처음 낚은 물고기 알림 | 켬 |
| ⑥ | 세션 창 크기 70~150% · 지도 핀 크기 60~160% | 100% · 100% |
| ⑦ | 낚은 위치를 다른 사용자와 공유 · 다른 플레이어의 공유 받기 · 공유받은 위치 지도에 표시 | 켬 |
| ⑦ | 내 낚시 기록 전체 보내기 / 현재 지역 낚시 지점 지우기 / 공유받은 기록 지우기 / 모든 낚시 기록 전부 지우기 (확인 창이 뜹니다) | - |
| ⑧ | 세계지도 버튼 위치 · 아이콘 처음 위치로 · 후원하기 | - |

### 명령어 (`/bzfish`, `/스마트낚시`)

| 명령어 | 설명 |
|---|---|
| `/bzfish` | 낚시 기록 · 도감 창 |
| `/bzfish config` (`설정`) | 설정창 |
| `/bzfish onebutton` (`원버튼`) | 원버튼 낚시 켜기/끄기 |
| `/bzfish key 키` (`키`) | 원버튼 키 변경 (예: `/bzfish key F`) |
| `/bzfish lure` (`미끼`) · `/bzfish pins` (`핀`) · `/bzfish hud` | 자동 미끼 · 지도 핀 · 세션 HUD 켜기/끄기 |
| `/bzfish clam` (`조개`) | 낚은 조개 바로 열기 켜기/끄기 |
| `/bzfish pole` (`gear`, `장비`) | 가장 좋은 낚싯대 들기 / 원래 무기로 복귀 |
| `/bzfish session` (`세션`) | 세션 통계 새로 시작 |
| `/bzfish log` (`기록`) | 낚시 기록(물고기 · 전투 · 채팅) 창 |
| `/bzfish reset` · `/bzfish reset all` | 현재 지역 낚시 지점 지우기 · 모든 지역 낚시 지점 지우기 |
| `/bzfish lang <auto\|ko\|en\|de\|fr\|es\|ru\|cn\|tw>` | 표시 언어 변경 |
| `/bzfish donate` (`후원`) | 후원 안내 |

미니맵 버튼: **좌클릭** 낚싯대/무기 교체 · **우클릭** 설정 · **드래그** 이동

### 저장 데이터

- `BayzUI_FishingDB`: 설정, 낚시 지점, 기록, 도감, 세션, 공유받은 기록.

<!-- bayzui-pad-share -->
### 게임패드
- 게임패드 UI를 켜면 BayzUI 창을 패드로 다룰 수 있습니다. 방향키로 이동, A(✕)로 누르기, X(□)로 오른쪽 클릭, LB/RB로 스크롤, B(○)로 닫기입니다. 창 아래에 연결된 패드 모양으로 키 안내가 나옵니다.
- 블리자드 창이 열려 있지 않을 때 **보기(Back) / Create 버튼**을 누르면 화면의 BayzUI 프레임(유틸리티 바, 퀘스트 목록 등)으로 이동합니다. 다시 누르거나 B를 누르면 돌아갑니다.
- 세계지도에서는 보기 / Create 버튼으로 왼쪽 아래 BayzUI 아이콘에 갑니다.
- 다른 버튼을 쓰려면 설정 > 단축키 > 애드온 > BayzUI > "게임패드: BayzUI 창으로 이동/돌아가기"에 지정합니다(BayzUI-MapFinder가 설치돼 있을 때).

### 기록 공유
- 모든 BayzUI 애드온이 함께 쓰는 기록 공유가 **기본으로 켜져 있습니다**. 직접 확인한 퀘스트 NPC, 희귀 몬스터 목격, 아이템 드롭, 채집 위치를 다른 BayzUI 사용자와 나눕니다.
- `/bzshare` 또는 `/공유`: `on` / `off` 켜기·끄기, `channel on` / `channel off` 서버 채널 사용, `status` 현재 상태와 기록 수.
- 같은 기록을 되풀이해 보내지 않고, 상대에게 없는 기록만 주고받습니다. `/bzshare` 창의 사람 탭에서 상대가 쓰는 공유 버전과 BayzUI 애드온 버전을 볼 수 있습니다.

---

## English

### Overview

An all-in-one fishing helper. With a pole equipped, **one key (Space by default)** casts, and the same key reels in when the bobber splashes. It also auto-applies lures, swaps pole ↔ weapons in one click, shows a live session HUD with a fishing sound panel that makes the splash easy to hear, offers mini games while you wait, keeps a fishing log and journal, marks fishing spots, fish schools and per-zone catch chances on the World Map, adds catch zones to fish tooltips, and shares catches with your party and guild.

### Screenshots

![Fishing journal and settings](docs/images/ui_en.png)

![Settings window](docs/images/settings_en.png)

> In-game screenshots with the addon set to English. The game client is Korean, so game text such as zone, item and spell names stays Korean. Character and player names and chat text are blurred.

### Installation

1. Copy the `BayzUI-Fishing` folder into `Interface/AddOns/`.
2. Enable it in the **AddOns** list on the character select screen.
3. **Left-click** the minimap button (or `/bzfish pole`) to equip your pole, stand by water and press **Space**.

### How to use

| No. | Part | Description |
|---|---|---|
| ① | Session HUD | Appears when you equip a pole: **your skill (with gear bonus) vs. the zone's recommended skill**, lure timer, session time, catches, success rate, catches per hour and your last catch. Click: log · right-click: settings · drag: move. |
| ② | Mini games · Stop fishing | **Mini games**: opens the mini games (Minesweeper, Memory, Sliding Puzzle, Solitaire, Sudoku) while you wait for a bite. **Stop fishing**: ends the session and puts your main/off-hand weapons back on. |
| ③ | Fishing sound panel | Turns sound effects up only while your line is out. `+`/`-` set the level, the speaker button toggles it. |
| ④ | Log tabs (`/bzfish`) | **Session** (this session) · **Log** (recent catches with place and time; click to see it on the map) · **Journal** (first catch date, place, count) · **Zone** (fish and expected chances here, recommended skill, “Open map”) |
| ⑤ | Session stats | Time, casts, caught, missed, success, per hour and share per fish. **New session** restarts. |
| ⑥ | Fish tooltip | The three best zones with chances (and recommended skill), zones with fish schools, and how many you have caught. |
| ⑦ | World Map fish legend | Opened from the **dock button** at the bottom-left of the World Map. One panel shows every open-water fish of the zone with chances, recommended skill and your catch count, fish from other spots on the map, the fish schools, and **Hide pins** / **Settings** buttons (scroll with the wheel when long). Click a fish to show only its spots; on continent maps it lists **every zone and chance** for that fish and links to other continents. Zone maps mark the water where fish are caught with chance pins. As your own and shared catches add up, the chances follow what is really caught. |
| ⑧ | Map pins | Your catch spots (icon of the most-caught fish), built-in **fish school spawn points** (blue rim) and shared spots (gold rim). |

#### How one-button fishing works

1. With a pole equipped, press the key to **cast**.
2. When the bobber splashes, press the same key to **reel in** (bobber auto-detect). If it is not detected, put the mouse over the bobber and press the key.
3. With **Auto loot** on, loot is picked up automatically.
4. If there is no lure (or it ran out), the **best lure** in your bags is applied.
5. **Clams** you catch (Small Barnacled, Thick-shelled and Big-mouth) are opened right away, and the meat and pearls go into your bags without the loot window. This happens out of combat with at least 2 free bag slots. If the game does not allow it, each press of the one-button key opens one clam.

- The key is only rebound while a pole is equipped **and you are standing still**, so Space still jumps while moving and otherwise (reeling in after a cast still works).
- Only lures your fishing skill allows are picked.
- You can swap to weapons when combat starts and back to the pole afterwards.
- Fish item tooltips list their main zones and chances.

#### Fishing sound & mini games

- **Fishing sound panel** (right of the session HUD): turns sound effects up only while your line is out so the splash is easy to hear. `+`/`-` set the level (10–200%; above 100% the master volume goes up too), the speaker button toggles it. Your volume returns when fishing ends.
- **Mute music & ambience** (settings, off by default): when on, music and ambience are muted while fishing.
- **Mini games** button (session HUD): opens the mini games while you wait for a bite. The window takes no keys, so the one-button key keeps fishing.
- **Log** button (session HUD, `/bzfish log`): opens the fishing log. **Every fish you catch in the last 3 days** is kept with its time and place; **while you fish** it also keeps fights (time, length, lowest health, enemies targeting you, death) and **chat lines with your name or family name, whispers and emotes done at you**. View them as **All · Fish · Fights · Chat**, 100 lines a page. Only the last 3 days are kept (older lines are dropped), in this PC's saved data only, never shared. (Addons can't read the game's combat log, so only enemies with a visible name plate or your target are named.)

### Settings window (`/bzfish config`)

| No. | Option | Default |
|---|---|---|
| ① | Language (Auto + 8 languages, picked from a list) | Auto |
| ① | One-button fishing · Auto loot · Auto apply lure · Auto-detect bobber · Widen bobber detection | All on |
| ② | One-button key: Space · F · G · R · T · V · middle mouse · mouse 4 · mouse 5 (click: list, right-click: next key, any other key with `/bzfish key KEY`) | Space |
| ③ | Louder sound while fishing · Mute music & ambience | On · Off |
| ③ | Open caught clams | On |
| ④ | Swap to weapons when combat starts · Re-equip pole after combat | On · On |
| ④ | Chat notes on gear swaps (off: no chat notes for swaps and interact settings) | On |
| ④ | Buttons: Fishing pole / weapons (Swap) · Fishing log (/bzfish) | - |
| ⑤ | Show session panel when a pole is equipped · Show fishing spots on the map | On |
| ⑤ | Show fish picker button on the world map · Auto-align world map button (bottom-left) | On |
| ⑤ | Show where to catch in item tooltips · Show minimap button | On |
| ⑤ | Show open-water fish list on the world map · Show fish school spawn points | On |
| ⑤ | Show zones and chances for a fish · Alert for new fish | On |
| ⑥ | Session panel size 70–150% · Map pin size 60–160% | 100% · 100% |
| ⑦ | Share catches with other players · Receive shared catches · Show shared spots on the map | On |
| ⑦ | Send all my records / Clear spots in this zone / Clear shared records / Clear all fishing data (asks to confirm) | - |
| ⑧ | Reset world map button & icon position · Support | - |

### Slash commands (`/bzfish`, `/스마트낚시`)

| Command | Description |
|---|---|
| `/bzfish` | Fishing log & journal |
| `/bzfish config` | Settings |
| `/bzfish onebutton` | Toggle one-button fishing |
| `/bzfish key KEY` | Change the one-button key (e.g. `/bzfish key F`) |
| `/bzfish lure` · `/bzfish pins` · `/bzfish hud` | Toggle auto lure · map pins · session HUD |
| `/bzfish clam` | Toggle opening caught clams |
| `/bzfish pole` (`gear`) | Equip the best pole / go back to weapons |
| `/bzfish session` | Start a new session |
| `/bzfish log` | Fishing log window (fish, fights, chat) |
| `/bzfish reset` · `/bzfish reset all` | Clear spots in this zone · clear spots in all zones |
| `/bzfish lang <auto\|ko\|en\|de\|fr\|es\|ru\|cn\|tw>` | Change display language |
| `/bzfish donate` | Support info |

Minimap button: **left-click** swap pole/weapons · **right-click** settings · **drag** move

### Saved data

- `BayzUI_FishingDB`: settings, fishing spots, log, journal, sessions and shared records.

### Gamepad
- With the gamepad UI on, BayzUI windows work with a gamepad: D-pad to move, A (✕) to press, X (□) for right-click, LB/RB to scroll, B (○) to close. A key guide in your pad's button style shows under the window.
- With no game window open, press **View (Back) / Create** to move to the BayzUI frames on screen (Utility Bar, quest list and more). Press it again or B to go back.
- On the World Map, View / Create moves to the BayzUI icons at the bottom left.
- To use another button, set Key Bindings > AddOns > BayzUI > "Gamepad: move to / leave the BayzUI frames" (with BayzUI-MapFinder installed).

### Record sharing
- Record sharing, used by all BayzUI addons, is **on by default**. Quest NPCs, rare monster sightings, item drops and gathering spots you have seen yourself are shared with other BayzUI users.
- `/bzshare`: `on` / `off` to turn it on or off, `channel on` / `channel off` for the server channel, `status` for the current state and record counts.
- Records are not sent again and again: players exchange only what the other side does not have yet. The Players tab of the `/bzshare` window shows each player's sharing version and BayzUI addon versions.

---

## Data credits / 데이터 출처

- Open-water catch chances and recommended fishing skills come from **Classic-DB** of the CMaNGOS project ([cmangos/classic-db](https://github.com/cmangos/classic-db), GNU GPL v3). See `LICENSE-DATA.md` and `LICENSE-DATA-NOTICE.md`.
- 일반 낚시 어종 확률과 권장 숙련은 CMaNGOS 프로젝트의 **Classic-DB**([cmangos/classic-db](https://github.com/cmangos/classic-db), GNU GPL v3)에서 가져왔습니다. `LICENSE-DATA.md`, `LICENSE-DATA-NOTICE.md`를 참고하세요.

---

## Support / 후원

If you find this addon useful, you can support its development.

애드온이 도움이 되셨다면 개발 후원으로 응원해 주세요.

[Buy Me a Coffee ☕](https://buymeacoffee.com/qqhrqqhr2)

<a href="https://buymeacoffee.com/qqhrqqhr2"><img src="docs/images/bmc_qr.png" alt="Buy Me a Coffee 후원 QR 코드" width="220" /></a>

---

## License / 라이선스

- **Code:** GNU General Public License v3.0 (`LICENSE.txt`). Bundled Classic-DB data is also licensed under **GNU GPL v3.0** (`LICENSE-DATA.md`, `LICENSE-DATA-NOTICE.md`).
- **코드:** GNU General Public License v3.0 (`LICENSE.txt`). 포함된 Classic-DB 데이터 역시 **GNU GPL v3.0**(`LICENSE-DATA.md`, `LICENSE-DATA-NOTICE.md`)을 따릅니다.
- **Notice:** World of Warcraft content and materials are trademarks and copyrights of Blizzard Entertainment. This addon is not affiliated with Blizzard Entertainment.
- **고지:** World of Warcraft의 콘텐츠와 자료는 Blizzard Entertainment의 상표 및 저작물이며, 이 애드온은 Blizzard Entertainment와 무관합니다.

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
