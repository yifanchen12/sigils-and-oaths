<p align="center"><strong>A personal project by a BUPT AI student</strong> · Follow for updates and collaboration</p>
<p align="center"><a href="README.md">简体中文</a> · <a href="README_EN.md">English</a></p>

<h1 align="center">Sigils &amp; Oaths · 纹章与誓约</h1>

<p align="center"><strong>Play your cards onto the battlefield. Make every deployment reshape the front line.</strong></p>
<p align="center">An original single-player card tactics game built with Godot. Summon beside friendly units and fight for position with unit counters, terrain, commanders and weather.</p>
<p align="center"><img alt="Godot 4.7.2" src="https://img.shields.io/badge/Godot-4.7.2-478CBF"> <img alt="Version 0.79.3-dev" src="https://img.shields.io/badge/version-0.79.3--dev-blue"> <img alt="Tested on Windows" src="https://img.shields.io/badge/tested-Windows-0078D4"> <img alt="License MIT" src="https://img.shields.io/badge/License-MIT-yellow"></p>

If you enjoy deckbuilding and tactical positioning, a ⭐ Star is welcome. Follow for future updates. This README does not display a star count.

Your hand determines what you can field; the board determines what those cards can achieve. Deploy a new unit in an empty, passable cell orthogonally adjacent to any friendly unit, including one you just summoned. Chain reinforcements, contest bridges and claim high ground while keeping your advancing force covered.

The design studies Hearthstone's mana curve and card pacing, Duel Links' concealed card play, and Langrisser's terrain, unit counters and commanders. Characters, card effects, illustrations and maps are original. This Chinese-language Windows game has an eighteen-chapter solo campaign, three endings, 248 collectible cards, twenty-three preset decks and six Blender-rendered skirmish boards. The library retains all 249 named cards and complete troop-art browsing.

**0.79.3-dev · Courier and Lancer** · [Gallery walkthrough](docs/release/v0793.md) · [Windows checks](docs/release/qa-v0793.json) · [Asset review sheet](docs/release/rights-v0793.csv)

Open the card library (军团牌库) and search for 西珀 or 芙缇. Both have revised full illustrations. The library detail panel now follows the same focal point as the corresponding card and armory preview.

![The courier and his rearing horse in the Windows gallery](docs/release/v0793/ridge_courier-full.png)

**0.79.2-dev · Field Aid** · [A two-post defense](docs/release/v0792.md) · [Windows checks](docs/release/qa-v0792.json) · [Asset review sheet](docs/release/rights-v0792.csv)

Press **T** and select a friendly post to see the support skills available right now. Pick a medic to heal the defender, an adjacent spear guard to intercept attacks or an infantry defender to raise a shield. Confirm on the highlighted square, or right-click to cancel without spending mana.

![Field aid on the southern bank](docs/release/steam/gameplay/65-first-aid.png)

**0.79.1-dev · First March** · [32 seconds of gameplay](docs/release/v0791-first-march.mp4) · [First turns and retry options](docs/release/v0791.md) · [Windows checks](docs/release/qa-v0791.json) · [Asset review sheet](docs/release/rights-v0791.csv)

On the road, spend your first mana on Lorn at F2. Next turn move him to F4 and deploy a spear guard beside him at F5. Your opening hint changes with the route, difficulty and visible hand. Selected defeats in chapters 8, 12 and 14 now offer optional loadout previews. Inspect each swap and save only if it fits your plan.

![Chapter fourteen loadout preview](docs/release/steam/gameplay/63-guard.png)

**0.79.0-dev · The Last Shield** · [25 seconds of gameplay](docs/release/v079-last-shield.mp4) · [Lesson eight and map fixes](docs/release/v079.md) · [Windows checks](docs/release/qa-v079.json)

Four mana, one hit point, one shot. Aim at F5 and the blast will reach your commander on F3. Spend one mana on a ward first and the same shot leaves you alive with two shield. The eighth drill teaches the order. In a regular battle you can cancel the risky move for free or commit to it.

![Lesson eight · a lethal blast reaches F3](docs/release/steam/gameplay/58-blast.png)

**0.78.1-dev · Measured Strike** · [Windows download](https://github.com/yifanchen12/sigils-and-oaths/releases/tag/v0.78.1-dev) · [Two decisions on the battlefield](docs/release/v0781.md) · [216 paired games](docs/release/v0781-paired.json) · [Build and save checks](docs/release/qa-v0781.json)

A wounded swordsman reaches F5. Should the Pyromancer spend a seven-mana spell on one target? The AI now considers a clean kill, the damage a defeated unit can deal, and whether spending its one-use mana boost would enable a useful commander action.

**0.78.0-dev · Field Council** · [42 s campaign clip](docs/release/v078-field-council.mp4) · [Windows download](https://github.com/yifanchen12/sigils-and-oaths/releases/tag/v0.78.0-dev) · [Battle previews and loadouts](docs/release/v078.md) · [Windows checks](docs/release/qa-v078.json) · [216 match records](docs/release/v078-matchups.json)

Select the medic in lesson seven. The gold mana crystals show the price of deployment, and the hand shows how much mana will remain. In Chapter 8, a defeat on the school route at Story difficulty opens an optional three-card loadout preview in the armory.

![A medic prepares to take the eastern bridge](docs/release/v078-reinforce.png)

**0.77.0-dev · Bridge Relief** · [Lesson and release notes](docs/release/v077.md) · [25 s gameplay clip](docs/release/v077-relief.mp4) · [Chapter 8 walkthrough and Story difficulty runs](docs/release/v077-story.md) · [Windows checks](docs/release/qa-v077.json) · [Release page](https://github.com/yifanchen12/sigils-and-oaths/releases/tag/v0.77.0-dev)

Your rider has one health left. Withdraw her to the south bank, then deploy a medic onto the bridge beside her. Both positions must stay occupied through the enemy turn. Select the seventh drill from the tutorial menu to try it without a timer. The game is in Simplified Chinese.

![Deploying a medic on the eastern bridge](docs/release/v077-reinforce.png)

**0.76.0-dev · Return by Moonlight** · [Windows downloads](https://github.com/yifanchen12/sigils-and-oaths/releases/tag/v0.76.0-dev) · [Release notes and tests](docs/release/v076.md) · [Bridge walkthrough in Chinese](docs/release/v076-guide.md) · [Paired matches](docs/release/v076-matchups.json)

With three health left and seven damage coming on the next empty draw, the Grove commander has one turn to act. Preview Moonlit Echo to see the allies it will heal and which fallen soldier will return to your hand. Save enough mana to deploy her. The Warden can heal and shield one ally, with both gains shown before you spend mana.

In Chapter 2, a rider on one health can retreat and make room for a medic on the same bridge. Our [five-round walkthrough](docs/release/v076-guide.md) shows both positions in the Windows build. The game is in Simplified Chinese. For an offline guide, open `Field-Guide.html` in the extracted [playtest archive](https://github.com/yifanchen12/sigils-and-oaths/releases/download/v0.76.0-dev/SigilsAndOaths-0.76.0-dev-Playtests.zip).

![Healing and a returning spear card at Rivergate](docs/release/v076-renewal.png)

**0.75.0-dev · A Place on the Boat** · [Windows downloads](https://github.com/yifanchen12/sigils-and-oaths/releases/tag/v0.75.0-dev) · [Chapter notes](docs/release/v075.md) · [Route checks](docs/release/qa-v075.json)

“Doctor, could you get seasick for me tonight?”

On his first visit to the harbor, Iser’s father has a boat ticket to give away and a shadow play to put on with a broken drum. Save any campaign ending and choose Miri (米芮) in either archive to play her story. Miri and Lorn have separate saves. In-game text is in Simplified Chinese.

![Miri aboard the night boat](docs/release/v075-miri.png)

**0.74.0-dev · South Bridge Relief** · [Windows downloads](https://github.com/yifanchen12/sigils-and-oaths/releases/tag/v0.74.0-dev) · [Notes and screenshots](docs/release/v074.md) · [Chapter four trial data](docs/release/qa-v074.json)

Hold G3 on the south bridge, deploy at H3, then reinforce I3 on the east bank to cover the crew’s escape. A rider can move on deployment in the following pump-house battle. Direct draws now preview fatigue and shield loss. A lethal order waits for confirmation before spending your card or mana. The game is in Simplified Chinese.

![Holding both ends of the south bridge](docs/release/v074-dock.png)

**0.73.2-dev · Hold the Line** · [Windows downloads](https://github.com/yifanchen12/sigils-and-oaths/releases/tag/v0.73.2-dev) · [Changes and screenshots](docs/release/v0732.md) · [Three routes](docs/release/qa-v0732.json)

See the low-cost units in your opening hand at the bridge. Press **T** to check which positions need defenders this round. If the deadline slips away, use the enemy portrait to find their commander. Close older versions before continuing so stale windows cannot overwrite progress.

![The last chance to hold both platforms](docs/release/v0732-last-stand.png)

**0.73.1-dev · Read the Dispatches** · [Windows downloads](https://github.com/yifanchen12/sigils-and-oaths/releases/tag/v0.73.1-dev) · [Release details](docs/release/v0731.md) · [Three completed histories](docs/release/qa-v0731.json)

Press **Ctrl+F** in read history to find a name or a line. Press Enter again to move forward, or jump to an unlocked chapter. Dialogue now retains the original words even when an object shares its name with a former card. [In-game search](docs/release/v0731-school-history.png)

**0.73.0-dev · Field Orders** · [Download for Windows](https://github.com/yifanchen12/sigils-and-oaths/releases/tag/v0.73.0-dev) · [Notes](docs/release/v073.md) · [Checks](docs/release/qa-v073.json)

In Chapter 8, Lorn can step north from H4 to hold H5. You can also spend one mana to deploy a second defender from your hand and leave Lorn in place. Press **T** to compare the options. Pick a unit or card, then confirm on the board. The turn clock pauses while you read.

![Two ways to secure H5 in Chapter 8](docs/release/v073-field-guide.png)

Click a coordinate to find a station. Completed relay stations stay checked when you move on. The after-action map shows where the line broke. All 17 campaign opponents now have distinct battle portraits. [Night relay](docs/release/v073-field-relay.png) · [Stretcher escort](docs/release/v073-field-escort.png)

**0.72.0-dev · Six Decks at Dawn** · [Windows downloads](https://github.com/yifanchen12/sigils-and-oaths/releases/tag/v0.72.0-dev) · [Release notes](docs/release/v072.md) · [Validation](docs/release/qa-v072.json) · [Match and story checks](docs/release/v072-followup.md)

Use the deck workshop to name your first list. Click an expensive card in the right-hand column to remove a copy, then add an infantry unit to contest a bridge early. Save as a new deck to compare the two openings without losing the original.

![Selecting a deck before a skirmish](docs/release/v072-deck-shelf.png)

Keep up to six 30-card decks. Each cover features a unit from the list, its average mana cost and a breakdown of card types. Existing decks load in the first slot. After writing the new format, keep using this or a newer build. Pick a deck and an opponent preset independently before a skirmish. Campaign battles keep their authored rosters.

**[Recruitment](docs/release/v0711.md)**

Open your three starting orders to choose a card. Every order reveals five cards and grants one seal. Copies beyond four give additional seals. After the third reveal, jump straight to missing cards, search, and confirm your pick for three seals.

Earn three orders per new chapter and one per skirmish win. Unfinished reveals resume from disk. [Harbor Muster](docs/release/v071.md) saves receive the seals for past orders, including a pending reveal. After saving, open the collection with the updated game.

Collection builds use only the copies you own. Free deckbuilding still includes all 248 legal cards. Both editors share six named slots. Press F10 for the frame cap, background mute, reading size and reduced motion settings.

![Harbor home](docs/release/v071-home.png)

![Five revealed cards](docs/release/v0711-reveal.png)

**0.70.0-dev** adds Lorn's first playable personal chapter, *A Goal beneath the Eaves*. Returning to repair a cargo shed becomes two consequential choices: a high roof or a room deposit, then staying to help or returning to his unit early. It adds 4,835 Chinese narrative characters and a dedicated shed background, with dialogue and aftermath inherited from the actual campaign ending, harbor accommodation and companion choices. [Release details](docs/release/v070.md) · [0.70 Windows downloads](https://github.com/yifanchen12/sigils-and-oaths/releases/tag/v0.70.0-dev)

After completing and saving the main ending, choose Lorn in Profiles or Character Memories. This chapter uses a separate save with mid-chapter continuation, ending review and confirmed rereading. Persistence, separate-process resume and native UI flows were checked; main and replay saves remain independent. Other personal chapters, external reading feedback and long-term balance remain outstanding. [Validation and known limits](docs/release/qa-v070.json)

![0.70 Lorn's chapter and the roof decision](docs/release/v070-choice.png)

<details>
<summary>0.69 — Oathbound Camp</summary>

**0.69.0-dev** rebuilds the home composition and hierarchy: a sunset camp and full commander illustration occupy the left, while a light paper campaign order leads the right-side illustrated destinations. The campaign panel is reduced from 60% to 30% of screen height. Bundled Source Han Serif display type and consistent plum/bronze button states complete the new presentation. [Release details](docs/release/v069.md) · [0.69 Windows downloads](https://github.com/yifanchen12/sigils-and-oaths/releases/tag/v0.69.0-dev)

Real saves still determine Start, Continue and Ending Review. Long objectives scroll while the main action stays fixed. Native checks cover the 1008×672 minimum, ultrawide, all three commanders, real Tab navigation, reduced motion and returning to opening-hand preparation. The previous mulligan flow remains; personal chapters and free recruitment are still outstanding. [Design references and production](docs/release/home-design-v069.md) · [Source checks](docs/release/qa-v069.json)

![0.69 Oathbound Camp with character stage and illustrated destinations](docs/release/v069-home.png)

</details>

<details>
<summary>0.68 — Opening Hand Preparation</summary>

**0.68.0-dev** adds opening-hand preparation. Inspect your real cards, mark replacements or keep everything, then confirm once for free. Campaign supplies stay fixed and armory reservations keep their promised draw positions. The confirmed hand flies into play with a skip option; preparation and the opening deal do not consume the 90-second action timer. [Release details](docs/release/v068.md) · [0.68 Windows downloads](https://github.com/yifanchen12/sigils-and-oaths/releases/tag/v0.68.0-dev)

Campaign saves retain hands, confirmation and RNG, including partially confirmed openings. Failed writes can be retried without rerolling. Older battles resume as already started and tutorials retain their scripted hands. The illustrated camp lobby and Character Memories remain available. Personal chapters, free recruitment and independent playtesting are still outstanding. [Development directive](docs/development-directive.md) · [Content disclosure](docs/release/steam/content-disclosure.md)

![0.68 opening preparation with card selection, rules and confirmation](docs/release/v068-opening.png)

</details>

<details>
<summary>0.67 — Illustrated Camp Lobby</summary>

**0.67.0-dev** rebuilds the home as a camp lobby: a panoramic riverside castle terrace, a full commander illustration and a chapter action panel. Character Memories, Card Library, Deck Preparation and Skirmish sit along the lower edge, each with a distinct crest and angled frame. Tutorials, settings and battle return move to the header. The chapter panel still reads the actual main save; changing the displayed commander updates the matching name and portrait. [Release details](docs/release/v067.md) · [0.67 Windows downloads](https://github.com/yifanchen12/sigils-and-oaths/releases/tag/v0.67.0-dev)

The new environment was made during development with the native image-generation tool. It is combined with existing original character art and live Godot text, crests, buttons, hover states and keyboard focus. The design studies the sense of place and navigation hierarchy of established games; no commercial game images are included. Card rules, AI, narrative prose and save formats remain unchanged. Mulligan, personal character chapters and out-of-battle recruitment remain future work. [Development directive](docs/development-directive.md) · [Content disclosure](docs/release/steam/content-disclosure.md)

![0.67 camp lobby with a riverside terrace, commander and campaign entry](docs/release/v067-home.png)

</details>

<details>
<summary>0.66 — campaign home and character memories</summary>

**0.66.0-dev** reorganizes the campaign home around the actual main-save chapter, objective and next action, with a separate skirmish page. Character Memories follows the nine principal characters through scenes you have already read, preserving speaker attribution and revealing no unvisited branches. The home now uses full character illustrations. [Release details](docs/release/v066.md) · [Historical downloads](https://github.com/yifanchen12/sigils-and-oaths/releases/tag/v0.66.0-dev)

This is the first home-and-story navigation increment. Personal character chapters, mulligan and recruitment are still subsequent work. The [continuing development directive](docs/development-directive.md) records priorities and acceptance criteria; [source checks](docs/release/qa-v066.json) distinguish automated evidence from player experience.

![Campaign home](docs/release/v066-home.png)

</details>

<details>
<summary>0.65 — card search and campaign refinements</summary>

**0.65.0-dev** adds card search by displayed name, effect, unit class and inherited active skill. Space-separated words must all match; searches combine with the source and mana filters. The library searches all 249 cards, while the deck editor searches the 248 collectible cards and adds an included-cards filter, clear controls and a match count. Campaign screens show the actual scenario objective. Read history across eighteen chapters retains chapter titles, speaker attribution and current card names. The opponent now prioritizes certain short finishes before spending the required mana on minor healing. [Changes and verification scope](docs/release/v065.md) · [Windows downloads and release files](https://github.com/yifanchen12/sigils-and-oaths/releases/tag/v0.65.0-dev)

In the Chinese UI, search for `枪兵 援护` to find spearmen with the inherited guard skill. In the deck editor, select `仅看已编入` to inspect the current deck, then use `清除筛选` to return to all cards. Read history reorganizes pages already read; it does not unlock unchosen story branches.

Current source and native UI verification completed **3,618 check executions with no failures**. Three Standard-difficulty routes were also rerun from New Campaign with the current opponent and reached the three endings: 85 battles and 21,739 legal actions, retaining all 37 defeats and retries. The dialogue and end pages actually reached contain 107,558 Chinese characters after deduplication across routes. These are source-tree runs controlled by test policies. [Source checks](docs/release/qa-v065.json) · [Current campaign routes](docs/campaign-routes-v065.json)

Native package checks and shipped-resource provenance are recorded separately in Release attachments `release-verification-v065.json` and `packed-sources-v065.json`; verify downloads with `SHA256SUMS.txt`. This is a development preview, without a claim that all twenty-three presets are balanced or that the game has passed Steam review.

</details>

<details>
<summary>0.64 — anatomy corrections, draw animation and interface record</summary>

**0.64.0-dev** corrects extra arms in two full illustrations and one chibi figure, adds opening-hand and in-battle draw animations, and gives the battlefield, library and cards a shared navy, paper and gold interface. All 81 troop cards receive individual portrait framing so faces remain visible in compact hands. Eight-card hands and an already-open library window now reflow when the window shrinks. [Historical changes and source verification](docs/release/v064.md) · [0.64 downloads and release files](https://github.com/yifanchen12/sigils-and-oaths/releases/tag/v0.64.0-dev)

![Opening-hand animation after starting through the normal battle menu, captured in 42 rendered frames](docs/release/draw-v064.gif)

Friendly cards leave the deck, turn face up and settle into their actual hand slots. Overflow cards travel to the discard pile; enemy draws show only card backs. Cards remain available for immediate selection or play during the animation. Reduced motion replaces travel with a brief stationary cue.

![0.64 before and after: two adult illustrations and one chibi figure corrected](docs/release/anatomy-v064.webp)

All 84 adult illustrations and 84 matching chibi figures were reviewed individually. The visible appearance of the other 82 full illustrations is unchanged; cleanup removes residual colors only from fully transparent pixels. [All 84 character pairs](docs/release/cast-v064.webp) · [All 81 compact card portraits](docs/release/card-framing-v064.webp) · [Source verification record](docs/release/qa-v064.json)

Source checks and release-package checks are recorded separately. See the Release attachments `release-verification-v064.json` and `packed-sources-v064.json` for native Windows package verification and the sources of the resources actually shipped. Check downloaded files against `SHA256SUMS.txt`.

</details>

## In-game screenshots

These native 0.65 interface captures show name search, deck-filter controls and read history. They are not counted as new 1920×1080 Steam store screenshots.

![0.65 library name search for 绯璃 returns 花烬·绯璃](docs/release/v065-library.png)

![0.65 deck editor showing all 248 collectible cards and the new filter controls](docs/release/v065-deck.png)

![0.65 chapter-one read history with speaker attribution in a small window at 130 percent text size](docs/release/v065-history.png)

<details>
<summary>0.64 captures — battlefield, card framing and opening draw</summary>

These captures show the actual 0.64 rendering. The battle was advanced through 65 legal actions; the library shows that version's card framing and filters.

![0.64 battlefield and hand after 65 legal actions](docs/release/steam/gameplay/32-battle-ui.png)

![0.64 card library with revised portraits, mana and source filters](docs/release/steam/gameplay/33-card-library-ui.png)

![0.64 opening cards turn face up before settling into their hand slots](docs/release/steam/gameplay/34-opening-draw.png)

</details>

<details>
<summary>0.63 captures — full illustration viewer and character identities</summary>

![White-feather medic deployed on E1](docs/release/steam/gameplay/27-white-feather-medic.png)

![Crimson-parasol mage deployed on E1](docs/release/steam/gameplay/28-crimson-parasol-mage.png)

![Renamed card library](docs/release/steam/gameplay/29-renamed-card-library.png)

![Full illustration viewer](docs/release/steam/gameplay/30-parasol-full-art.png)

</details>

<details>
<summary>Earlier versions — artwork and card names have since changed</summary>

![The Ferryman Pikeman covering G1, with his original card on the left](docs/release/steam/gameplay/24-ferry-pikeman.png)

![On turn nine the archer on H3 is within the enemy rider's move-and-attack range](docs/release/steam/gameplay/23-rivergate-threat.png)

![Hollow Hammer descends after the rider is snared on G6](docs/release/steam/gameplay/21-hollow-hammer.png)

![Lantern Night played from hand on Citadel](docs/release/steam/gameplay/17-lantern-weather.png)

![Starfire Bolt lands in an actual Ridgepass battle](docs/release/steam/gameplay/12-cast-impact.png)

![The Story difficulty briefing in a 1008×700 window at 130% text size](docs/screenshots/v052-story-briefing-small.png)

![The two western bridge positions are marked on the Story difficulty battlefield](docs/screenshots/v052-story-battle-small.png)

![The in-game library filters the new Stone Ridge March cards](docs/screenshots/v051-pilgrim-library.png)

![A live combo restores movement and the preview highlights its column](docs/screenshots/v051-pilgrim-combo.png)

![Three chosen armory cards in the chapter-eight briefing at the minimum window width](docs/screenshots/v050-campaign-armory-small.png)

![An armory trap set from hand after the second ordinary draw](docs/screenshots/v050-campaign-armory-trap.png)

![The game library shows the three ten-mana Mooring Oaths cards](docs/screenshots/v049-moorings-ten-mana.png)

![An eight-mana spell shows its horizontal reach and shield-breaking damage](docs/screenshots/v049-moorings-row-preview.png)

![The chapter-six briefing previews a ten-mana requisition at 130% reading size](docs/screenshots/v048-requisition-selected-small.png)

![The two ten-mana Levee Orders cards in the game library](docs/screenshots/v047-levee-ten-mana.png)

![The Dawn Weir order marks its thirteen-cell area](docs/screenshots/v047-levee-marked-order.png)

The gold frame marks the stretcher crew. The teal square marks the kiln evacuation point.

![Saltcloth Lane, the stretcher crew's movement range, and the kiln exit](docs/screenshots/v046-saltlane-battle.png)

![The dyeworks story scene at 1008×700](docs/screenshots/v046-saltlane-story-small.png)

![Fortification footprint and friendly shield preview](docs/screenshots/v045-tidegate-fortification.png)

![The four ten-mana Tidegate Reserves cards](docs/screenshots/v045-tidegate-ten-mana.png)

![The fourth drill outlines the splash from a ten-mana spell and the archer's escape tiles](docs/screenshots/v044-counterplay-drill.png)

![The new Afterglow cards alongside set and mana filters](docs/screenshots/v043-afterglow-library.png)

![The interception drill shows a hand trap and its intended ally](docs/release/steam/gameplay/04-guard-drill.png)

![The Warfront filter and the rules for Last Hearth](docs/screenshots/v041-warfront-library.png)

![Hovering Last Hearth shows its thirteen-cell battlefield footprint](docs/screenshots/v041-warfront-cast.png)

![Three Lamps relief battlefield and numbered checkpoints](docs/screenshots/v041-lamplanding.png)

![The Quiet Reservoir ending at 1008x700](docs/screenshots/v041-hold-ending-small.png)

![Original chapter-sixteen East Bridge battlefield](docs/screenshots/v040-eastbridge-map.png)

![Chapter-sixteen water-cart scene at a small window size](docs/screenshots/v040-bridge-queue-small.png)

![Original chapter-fifteen mill-morning StoryView](docs/screenshots/v039-mill-morning-small.png)

![Original chapter-fifteen valve-hall StoryView](docs/screenshots/v039-tower-valve-small.png)

![Original chapter-fourteen spillway battlefield](docs/screenshots/v038-spillway-map.png)

![A bridge kit creating a central river crossing](docs/screenshots/v038-spillway-bridge.png)

![Chapter-thirteen north-bank mill and story UI](docs/screenshots/v037-northbank-mill-small.png)

![Chapter-twelve original north-bank depot battlefield](docs/screenshots/v036-northbank-map.png)

![Chapter-eleven old ferry landing](docs/screenshots/v035-c11-riverbank-01.png)

![Chapter-ten original two-bridge tower gate battlefield](docs/screenshots/v034-towergate-map.png)

[Scene states, small-window choices, backlog and verification](docs/narrative-art-v020.md).

![A local spell preview in the modeled Greenwood frontier](docs/release/steam/gameplay/01-local-spell.png)
![A healer on Harbor's southern drawbridge takes aim at the eastern quay](docs/release/steam/gameplay/08-harbor-crossing.png)

<details>
<summary>Preparation screen and more maps</summary>

![Commander, map and deck selection](docs/screenshots/war-council.png)
![Desert ruins](docs/screenshots/painted-sunspire.png)
![Mountain pass](docs/screenshots/painted-ridgepass.png)
![Citadel courtyard](docs/screenshots/painted-citadel.png)

</details>

</details>

## What you can play

| Tactical choice | Implemented |
| --- | --- |
| Reinforce from cards | 248 collectible cards, one generated card, twenty-three 30-card presets, and a saved custom deck. Adjacent deployment can extend from newly summoned units |
| Sequence cards and trade troops | Play one card to prime a combo. Refund mana on confirmed kills with flanking spells, or let a fallen guard retaliate against nearby enemies |
| Set traps and counter them | Set snares, mines, attack traps and spell wards from hand. Each side has two slots, enemies see only the count, and reconnaissance can remove concealed traps |
| Cover different unit roles | Infantry beats spears, spears beat cavalry, cavalry beats infantry; archers, mages and healers have distinct ranges and roles |
| Use active unit skills | Six one-mana abilities: shielding, interception, extra movement, a precise shot, fire damage and healing; once per unit per turn |
| Contest useful ground | Six selectable 12×10 maps, a 14×12 gate and five 16×12 campaign maps. Build crossings and use forests, hills and forts for defense |
| Open an evacuation route | In chapter seventeen, reach the shelter, stone bridge and upper street in order. Each player turn can secure one checkpoint |
| Lead with a commander | Ailin protects the front, Velo strengthens fire, and Sera supports healing and woodland recovery; each has active and passive abilities |
| Change the next exchange | Rain, fog, sun, snow, tailwind and lantern weather affect both sides. Replace or dispel weather, build roads and forts, push, root or reposition units |
| Act under a clock | 90-second action turns; targeted spells require a friendly unit within 3 cells, or a mage within 4; weather is global |
| Learn and adjust | Eight untimed drills. F10 opens display, reading size, motion, music and effects settings |

## 0.61 · Bridgewatch

Inspect any tile to see the attacking unit and a reachable firing position. Hover over an enemy to isolate its range. The drill’s medic finishes at full health on C4 or at three health on D5, where it can bring the next reinforcement onto D6. [Release notes and encounter records](docs/release/v061.md) · [Field drill](docs/release/steam/gameplay/22-bridge-reinforcement.png)

## 0.60 · Rivergate Evening

Use F10 to set music and effects separately and read the two Kevin MacLeod credits. Place the eight-mana order at G5, then spend the last two mana on a hand trap. F6 leaves the rider at eight health and one shield. At G6 the hammer strips the remaining shield and leaves three health. [Try the drill](docs/release/v060.md) · [Music credits](assets/audio/MUSIC-CREDITS.txt)

## 0.59 · Weather on the board

A weather card gives the battlefield its own light and sound. Clear Skies disperses the previous weather. Roadworks pick out the rebuilt tiles. A snare snaps when the moving piece reaches it, even when a rider continues through.  [Gameplay reel](https://github.com/yifanchen12/sigils-and-oaths/releases/download/v0.59.0-dev/SigilsAndOaths-0.59.0-dev-Weather-and-Orders.mp4) · [The hammer lands](docs/release/steam/gameplay/18-hammer-order.png) · [Chapter archive](docs/release/steam/gameplay/19-chapter-chronicle.png) · [Release notes](docs/release/v059.md)

## 0.58 · Hoof tracks, bowstrings and frost

The rider’s trail follows the legal route around a corner. A precision shot can hit a guarding spearman. Starfire travels across the board, healing leaves rise from friendly pieces, and ice grows out of the target’s tile. The settings include a stationary cue for each effect. [Gameplay reel](https://github.com/yifanchen12/sigils-and-oaths/releases/download/v0.58.0-dev/SigilsAndOaths-0.58.0-dev-Field-Arts.mp4) · [Frostbind on Harbor](docs/release/steam/gameplay/15-field-frost.png)

Before deploying, inspect objectives and terrain, or reopen the last attempt to see who fell or which posts were lost. The map uses the selected difficulty and your actual opening hand. [After-action map](docs/release/steam/gameplay/16-channel-review.png) · [Release notes](docs/release/v058.md)

## 0.57 · Commander casts and holding the bridge

The Warden raises a three-plate sluice shield, the Pyromancer lands a diagonal fire strike, and the Grove commander sends willow light to nearby allies. Each has an original sound. A newly deployed Gate Veteran draws a spear-and-shield link to the allies he can protect. Tile traps close around an intruder, while reactive wards flare on the defender. Reduced motion keeps static markers at the same cells. [Gameplay reel](https://github.com/yifanchen12/sigils-and-oaths/releases/download/v0.57.0-dev/SigilsAndOaths-0.57.0-dev-River-Signatures.mp4) · [Fire Verdict in play](docs/release/steam/gameplay/14-river-signatures.png)

Frost Engine can deploy a three-mana Gate Veteran to guard a nearby caster or archer. A seven-mana Breakwater Guard shields the front line while the deck waits for its finishing spells. The opponent accounts for occupied cast centers, rows, columns and terrain restrictions when deciding where to move or deploy. Frost won 17 of 36 held-out games against Twin-Tide Orders, up from 3 under the previous build. [Rivergate screenshot](docs/release/steam/gameplay/13-frost-front.png) · [Release notes and match records](docs/release/v057.md)

## 0.56 · Battlefields and casting effects

All six skirmish boards now use full-map Blender renders on the flat tactical grid. Follow the slate ridges through Ridgepass, defend the stepped gates at Sunspire, or push past the compass mosaic in the Citadel court.

A spearman’s shields reach adjacent allies. Healing, binding and fire use distinct cast and impact artwork. Unit skills, commander abilities and high-cost public cards show a brief portrait and name. Reduced motion keeps a stationary target cue. Twin-Tide Orders trades its two copies of Starfire Bolt for Anchor Snare and Frostbind. [Gameplay clip](https://github.com/yifanchen12/sigils-and-oaths/releases/download/v0.56.0-dev/SigilsAndOaths-0.56.0-dev-Casts.mp4) · [Release details](docs/release/v056.md)

## 0.55 · Greenwood and Harbor

Greenwood's roads skirt the groves and meet the central high ground, where archers gain an extra tile of range. Harbor's stone bridge and wooden drawbridge link the quays. Zoom in to see the moored boats, freight cranes and market stalls. Both battlefields use flat images rendered from complete Blender models. Build out from shore with bridge cards to open a third route. A berth that receives a bridge now shows the water beneath the deck. [In-game checks and editable models](docs/release/v055.md)

## 0.54 · Rivergate and the Windows installer

Open the Simplified Chinese MSI to install for the current Windows account, then launch from the Start menu. The portable ZIP still opens directly from the extracted EXE. Both use the same campaign saves, custom deck and preferences. Uninstall removes the program and shortcut while preserving player data. [Installer and verification](docs/release/v054.md)

Rivergate's bridges, groves, shallows and slopes were modeled in Blender and rendered into a 2160×1800 battlefield image. Play still uses the original flat 12×10 board. [Rivergate in game](docs/release/steam/gameplay/07-glassroad-dual-order.png)

## 0.53 · Glassroad Orders

The set adds five cards at each cost from 1 to 8 and four at each of 9 and 10. Dual orders switch between friendly and enemy effects according to the unit you target. Reserve musters take matching troops from your deck and place them on the chosen tile and adjacent open spaces. Some cheap cards upgrade once your maximum mana reaches their threshold.

Four new 30-card presets cover early position, reserves, bridge defense, and late-game orders. Campaign armory slots can equip every new card in its appropriate cost bracket. [Card list and verification](docs/release/v053.md)

![Three predicted landings for a Glassroad Orders reserve muster](docs/screenshots/v053-glassroad-muster.png)

## 0.52 · Campaign difficulty

Choose Standard or Story in a campaign briefing. Story opens with two extra mana and two extra commander shields. Timed missions gain three rounds and several encounters offer alternate positions to hold. The campaign remembers your choice and lets you switch before a retry. Each action turn lasts ninety seconds. [Rules, screenshots and campaign runs](docs/release/v052.md)

## 0.51 · Stone Ridge March

Chalkline Vanguard takes ground with cheap troops and follow-up movement. Cairn Watch relies on guard intercepts, hand-set traps, and retaliation when troops fall. Bellfoundry Column uses flanking to refund mana and opens room for expensive area effects. All 36 cards are available through the campaign armory as well. [Full card list, screenshots and match data](docs/release/v051.md)

## 0.50 · Campaign armory

Finish chapters two, four, and seven to unlock slots for 1–3, 4–6, and 7–10 mana. Equip one card in each unlocked slot before battle. The chosen cards enter the thirty-card deck at the second, fifth, and eighth ordinary draw after the opening hand. The campaign keeps your choices between battles. Opening requisitions and rewards can be used alongside armory cards. [Rules, native screenshots and match data](docs/release/v050.md)

## 0.49 · Mooring Oaths and chapter replay

Breakwater Line opens with inexpensive scouts and uses row and column effects to split enemy formations. Ember Quarter holds with guards and traps, then brings spent resources back into hand. At ten mana, Sunken Weir marks a cross and gives the enemy one turn to move. Unbroken Ember can return a spell, an environment card, and a trap from discard.

Open Chapter Replay at the War Council or from the finale. Begin an already completed chapter with the choices made before it intact. The branch has its own save. [Full card list and playtest records](docs/release/v049.md)

## 0.48 · Campaign requisitions

Keep the standard formation or choose one of three cards to replace a specific card in your opening hand. Dawn Weir and the Levee Surgeon can join the chapter-six court encounter. Saltcloth Lane and the lantern evacuation offer options for protection or mobility. Requisitions are saved with the encounter and can be reconsidered on a retry. [Rules and matched scenario results](docs/release/v048.md)

## 0.47 · Levee Orders

Dawn Weir marks up to thirteen cells and resolves after the opponent's turn. The Levee Surgeon heals, shields, and removes roots on deployment. Lower-cost cards find specific reinforcements and let troops gain bonuses from roads, bridges, or high ground. Play Weir Breakers and Levee Relief directly in skirmishes. [Rules and match results](docs/release/v047.md)

## 0.46 · Saltcloth Lane escort

Answer a call for help from the dyeworks in chapter seven. The stretcher crew can move and heal. It wins the battle by reaching the marked exit. Choose the west bridge to receive a rescue card in chapter eight, or the east bridge to start chapter eight with three shield points on your commander. A defeat lets you retry or return to the main campaign.

Two complete campaign runs took the escort routes and won sixteen battles each. A third run skipped the escort and won fifteen. All three reached Shared Lantern. [Encounter rules, screenshots and verification](docs/release/v046.md)

## 0.45 · Tidegate Reserves

The set adds 36 illustrated cards. There are twelve units, twelve spells, eight hand traps and four weather cards, with at least three additions at each mana cost from one to ten. Thirteen additions cost seven mana or more. Use a vanguard's first move to set up a flanking spell, pull a wounded unit back toward its commander, or redeploy an eligible fallen unit into an open reinforcement tile.

The two new presets play at different speeds. Tideline Raiders use early movement and flank spells to contest ground. The Reserve Company uses casualty recovery, retreats and traps to hold a line. Select either preset for either side in the War Council, or browse Tidegate Reserves in the Deck Workshop. [Card rules and verification](docs/release/v045.md)

## 0.44 · Counterplay and positioning

In the fourth drill, set a spell ward, move the archer out of splash range, and watch the opposing caster play Last Hearth. Recall the surviving spearman and redeploy him in a safe position. Pick any drill in the War Council and leave when you want to resume your game.

Frost Engine still has both an eight-mana and a ten-mana spell. Scouting and bridge construction open new routes for its casters. Lantern Convoy now balances healing with another crossing and closer support for troops around its commander. Ongoing 0.43 battles restore the decklists and card order recorded at the time. [Match records](docs/balance-v044.json)

The comparison recorded 66,421 legal actions across 264 automated games. Frost Engine went from 56 wins in 72 games to 32 in the same match conditions. Its eight- and ten-mana spells were played 114 times with the new list. Lantern Convoy won 35 of 60 games and still has an edge against Relay Watch in the sample. [Seeds and results](docs/balance-v044.json)

## 0.43 · Afterglow

Afterglow adds twelve units, ten spells, four hand-played traps and two environment cards, with at least two additions at every cost from one to ten. Low-cost cards recall allies, clear traps or catch enemy units on a mana-draining wire. Mid-cost cards pay off when troops fall, exploit existing shields or immobilize troops on crossings. The ten-mana Bell damages and roots enemies while shielding allies in the same area.

Relay Watch advances through scouts and redeployment. Hearth Compact uses fallen units, defensive traps and group recovery to hold position. Choose each side's preset in the War Council and filter cards by set and mana cost in the compendium and Deck Workshop.

Across 72 mirrored AI matches on three maps, all 28 additions were played in 20,115 legal actions. The two new ten-mana cards were played 67 times. Relay Watch went 7–5 and Hearth Compact 5–7 against the Balanced Host. Lantern Convoy and Frost Engine retained a clear advantage. [Match records](docs/afterglow-playtest-v043.json)

[Gameplay trailer](https://github.com/yifanchen12/sigils-and-oaths/releases/download/v0.43.0-dev/SigilsAndOaths-0.43.0-dev-Gameplay.mp4) · [Ten-mana Bell targeting preview](docs/screenshots/v043-afterglow-bell.png)

## 0.42 · War Council drills

The War Council offers three guided exercises for deployment, class counters, interception, setting traps from hand and local splash spells. Replaying or leaving a drill keeps the suspended battle. Settings are available from the menu, battle or story. They include windowed and fullscreen mode, 100%, 115% and 130% story text, reduced battle motion, and independent volume for two original music loops and nine event sounds.

The native Windows run completed the drills and verified fullscreen, audio playback, settings reload and preservation of the prior battle and campaign save. Four store images, four library images, two icons, five 1920×1080 game captures and disclosure copy are prepared for review. Human balance and Steam review are pending. [Steam materials](docs/release/steam/README.md)

The 235,484,635-byte Windows x64 preview was built from `390b1e7`. The executable launched natively from a fresh extraction directory. The public download matches the local build. SHA-256 is `210c093859f73294ed7cc22a11c6cf99d2e4b8bd1a0102a54cf2514dbbb6d592`. [Download the 0.42 Windows development preview](https://github.com/yifanchen12/sigils-and-oaths/releases/tag/v0.42.0-dev)

## 0.41 · Warfront cards and Three Lamps

Warfront adds eight units, ten spells, three hand-played traps, and three environment cards across mana costs 1–10. Low-cost cards draw, set snares, or release rooted units. Mid-cost cards break shields, heal groups, or build roads. Seven-mana Second Watch refreshes local attacks, nine-mana Bronze Watch intercepts attacks on deployment, and ten-mana Last Hearth can hit enemies across thirteen cells. Commanders take reduced damage from Last Hearth. Friendly units still determine where targeted spells can be centered.

Skirmish players can select Reed Legion, Frost Engine or Lantern Convoy in the war council. The compendium can filter to the 24 additions, and the Deck Workshop can copy any new preset to a custom deck. Hovering over the battlefield displays the footprint and predicted damage or shielding. [Native mana curve screenshot](docs/screenshots/v041-warfront-curve.png)

Across 36 mirrored AI matches on three maps, all 24 additions were played in 7,705 legal actions. Last Hearth was cast 19 times. Reed Legion and Lantern Convoy each went 3–3 against the Balanced Host. Frost Engine went 22–2 across four opposing presets. Human balance and the strength of Frost Engine need further playtesting. [Match records](docs/warfront-matchups-v041.json)

Evacuate the flooded streets via three checkpoints, starting with either a movement order or a ward. The relay allows sixteen complete rounds. The final choice determines who runs the waterworks, how repairs are paid for and who can return home. The two chapters add 163 story body pages and two original environment paintings.

Both relay openings have wins using legal actions. The checks cover a deadline loss and retry, battle saves, and reaching and reloading all three endings. The campaign and archive contain **113,485 distinct reachable Han characters**. A complete route contains **85,599–86,721** characters, plus 5,558 in the separately readable archive. The verified Shared Lantern route contains 85,866 characters. [Validation notes and screenshots](docs/narrative/finale-review.md)

The 234,471,935-byte Windows x64 preview was built from commit `1aeed08`. ZIP CRC, all 316 packaged resources and standalone startup were checked. The anonymous download matches the local build. Keep the EXE and PCK together in the extracted directory and open the EXE. SHA-256 is `84c212841eedca0d860514527ca8f37c25a5a639efe36ae0ac9767c8dcf03722`. [Download the 0.41 Windows development preview](https://github.com/yifanchen12/sigils-and-oaths/releases/tag/v0.41.0-dev)

## 0.40: Empty buckets on the bridge

Chapter sixteen follows the recast or removable-sleeve decision. Water carts and repair supplies are stopped at East Bridge under an old escort contract. A new original 16×12 battlefield hosts the convoy fight. Victory clears passage, while responsibility for a removed wheel pin, an arrow and unpaid wages remains subject to separate inquiry. After the battle, dismiss the armed escort from bridge duty or allow one unarmed volunteer to carry buckets for pay. Neither outcome certifies the water tower; carts continue on both routes.

Two previously earned chapter-fifteen endings each won the encounter through 472 legal timed actions and a midbattle save/reload, reaching different endings. The earned matches passed 1,038 checks, chapter continuation 576, native story pages 474, and map UI 7. [Chapter-sixteen review](docs/narrative/chapter-16-review.md) · [match results](docs/chapter16-earned-results.json). Sixteen chapters plus the archive contain **102,769 distinct reachable Han characters across all branches**. Summing the shortest route of each chapter gives about 78,098; a complete ending and a 100,000-character single route remain unfinished.

[Download the 0.40 Windows x64 development preview](https://github.com/yifanchen12/sigils-and-oaths/releases/tag/v0.40.0-dev). The anonymous public download is 224,590,114 bytes, SHA-256 `048ab98369bf5ea839a7b5fdd90c28ff74dd649bbb8fedcf91b8170cf54762cf`, matching the local build from source commit `f048460`. ZIP CRC, 304 PCK entries and standalone startup passed. Keep the EXE and PCK in the same extracted directory; a directly launchable copy is also kept locally.

## 0.39: Water beneath the valve

Chapter fifteen follows both water orders on the next morning. The mill, the east street and the tower still need the same scarce water. The borrowed or retained shaft and three governance choices change the worksite dialogue. A new casting sample fails inspection, and a second pressure step reveals a leak at the old inner valve. Choose a two-day recast or a removable sleeve with a next-day low-pressure retest that delays the north-bank replacement by one night. Water carts continue under both choices; the tower has not passed high-pressure acceptance.

Two new original scene paintings extend this project's mill and workshop art. Twelve structural continuations and two separately earned channel-win endings passed 3,242 checks; all 104 body pages rendered in native Godot UI with 1,005 checks passing. [Chapter-fifteen review](docs/narrative/chapter-15-review.md). The fifteen chapters and archive contain **100,313 distinct Chinese body-text Han characters across all reachable branches**. A single playable route is much shorter, and the story conclusion and human balance remain unfinished.

[Download the 0.39 Windows x64 development preview](https://github.com/yifanchen12/sigils-and-oaths/releases/tag/v0.39.0-dev). Anonymous public download: 223,264,389 bytes, SHA-256 `9ba02bea78371d5f0cc1678180a8338361bd77278b522b8db44c98810000f6a4`, matching the local build from source commit `0c1d6b5`. ZIP CRC, 301 PCK entries and standalone startup passed. Keep the EXE and PCK in the same extracted directory and open the EXE.

## 0.38: The spillway

Chapter fourteen follows both night-watch discoveries. The upstream choice starts with a bridge kit; the tower choice starts with a countercurrent ward. A new original 16×12 waterworks map has two existing stone bridges, while hand-played bridge cards can form a third route across the open central river. The ward protects one friendly unit from the next enemy damage spell or skill, but does not trigger on an ordinary attack. Protect the south measuring site and capture the north intake site through two consecutive player-turn checks. After combat, choose between sealing the leak to preserve the mill or sending metered water to the city while compensating the villages; the order persists in campaign saves.

Two chapter-thirteen earned saves won the new battle with legal actions against production AI on turns 37 and 33, with exact midbattle reloads. All 58 body pages rendered in native Godot UI with 597 checks passing. These are specified winning openings, not evidence of human balance, broad seed coverage or one continuous fourteen-chapter run. [Chapter-fourteen review](docs/narrative/chapter-14-review.md) · [Earned game records](docs/chapter14-earned-results.json).

The fourteen chapters and archive contain **93,428 distinct Chinese body-text Han characters**, 6,572 below the aggregate target; a single route is shorter.

[Download the 0.38 Windows x64 development preview](https://github.com/yifanchen12/sigils-and-oaths/releases/tag/v0.38.0-dev). The anonymous public download is 218,960,277 bytes, SHA-256 `311111ca3740d95ed96afef9a5613b2ee9390050d5ad45783d8ccf6334050913`, and matches the local build from source commit `2c1c9e5`. ZIP CRC, 296 PCK entries and standalone startup were checked.

## 0.37: The night trial

Chapter thirteen shows the cost of the shaft decision. Borrowing it stops the village mill until food and a replacement arrive; leaving it allows the mill to run while the city casts, cools and tests a new part. Neither route treats a low-pressure trial as a completed repair. A night assignment sends the available scouts upstream to find a leaking stone seam or keeps them at the tower to find a faulty rivet. The other site remains unchecked. The original mill painting is now in the game. This is an aftermath chapter without a new battle.

Three saves earned by actual depot victories each continue through both night assignments: six routes, 990 checks passed. All 95 dialogue paragraphs, two endings and the choice rendered in native Godot UI with 916 checks passed; a small-window capture was visually reviewed. [Chapter-thirteen review](docs/narrative/chapter-13-review.md).

The thirteen chapters and archive now contain **90,046 distinct Chinese body-text characters**, still 9,954 short of the aggregate target. A single route is shorter.

[Download the 0.37 Windows x64 development preview](https://github.com/yifanchen12/sigils-and-oaths/releases/tag/v0.37.0-dev). The anonymous public download is 212,509,505 bytes, SHA-256 `3c4599d4c46882d9be6305dc81cf74ca43a67804f79f99223e070aa85417c169`, and matches the local build from source commit `18245e0`. ZIP CRC, 289 PCK entries and standalone startup were checked.

## 0.36: Who holds the spare shaft

Chapter twelve adds an original 16×12 north-bank depot map. Hold the F9 measuring slab and K9 loading apron across two player-turn checks, or drive off the opposing commander, before the crew can open the crate. Measurement finds a usable but unfinished spare that still needs a sleeve and pressure testing. After the battle, choose whether to borrow the shaft for the city with food, replacement and return obligations to three villages, or leave it at the depot and cast a new one for the city. The three governance plans change commander, deck and deadline; the defender pays for traps from its hand.

The twelve chapters and archive contain **85,371 distinct authored Chinese body-text characters**, below the 100,000 target. All 68 chapter-twelve body paragraphs rendered in native Godot UI, passing 840 checks; 48 inherited model routes passed 29,881 checks. Three previously earned saves each won the new battle through legal actions, reloaded mid-battle and reached a custody ending, passing 624 checks. They do not establish one continuous twelve-win run, human difficulty or win rates across every branch. [Chapter-twelve review](docs/narrative/chapter-12-review.md) · [Earned battle results](docs/chapter12-earned-results.json).

[Download the 0.36 Windows x64 development preview](https://github.com/yifanchen12/sigils-and-oaths/releases/tag/v0.36.0-dev). The anonymous public download is 210,297,517 bytes and matches the local build from source commit `0138600`. SHA-256: `2c2b287adca83d2596cadd397973b5c1190955c581548c030b78a3ae85e82088`. ZIP CRC, 286 PCK entries and standalone startup were checked.

## 0.35: The north-bank reply

Chapter eleven adds original red-roof house and old ferry landing scenes. Two firsthand witnesses tell Ailin what happened during her father's last rescue and where he was buried. The family retains the choice of whether to read a returned letter and when to restore his name to the memorial. The cracked inner valve and north-bank spare remain practical objectives for later chapters. Earlier companion and governance choices change the dialogue.

Eleven chapters plus the archive contain **81,355 distinct authored Chinese body-text characters**. All 119 chapter-eleven paragraphs rendered in native Godot UI with 1,361 checks passing. Each of three governance plans entered from an actual prior gate-win save, read 112 pages and resumed its ending in a separate process. A model check covered 24 inherited routes and 12,627 assertions. The fixed eleven-battle route used 2,500 legal actions and read 1,110 dialogue IDs, 16 choices and 60,044 Han characters. This establishes one specified route, not human difficulty or all branch win rates. [Chapter-eleven review](docs/narrative/chapter-11-review.md) · [Continuous campaign summary](docs/continuous-v035.json).

[Download the 0.35 Windows x64 development preview](https://github.com/yifanchen12/sigils-and-oaths/releases/tag/v0.35.0-dev). The anonymous public download is 207,515,562 bytes and matches the local build from source commit `c9e1d75`; SHA-256: `ac8067c69dabdc6a90958a58880134258909ca563c96e6c49f6f276efdc32563`. ZIP CRC, 283 packaged resources and standalone startup were checked.

## 0.34: The two-bridge tower gate

The chapter-nine choice among joint rotation, a staged bypass and a season-long reservoir seal now determines the chapter-ten commander, deck and round limit. An original 14×12 map has two crossings. Hold D9 and K9 through two consecutive own-turn-start checks, or defeat the gate captain, to secure the outer valve. Prior pressure control, shipyard material ownership and the forest community's mandate change dialogue. Victory secures only the bridges and outer valve; the cracked inner valve, water costs and Ailin's father's transfer record remain unresolved.

Ten chapters plus the archive contain **74,422 distinct authored Chinese body-text characters**. All 88 chapter-ten body paragraphs rendered in native Godot UI, passing 1,050 checks. Each governance plan entered from a real prior ten-win save, won the new native battle in 213, 98 or 165 pointer actions, and resumed its earned ending in an independent process; 1,516 checks passed. One fixed New Campaign model route won eleven battles through 2,500 legal actions and read 998 dialogue IDs, 16 choices and 53,561 Chinese characters. These are specified winning openings, not evidence of human difficulty or all branch win rates. [Chapter-ten design and verification](docs/narrative/chapter-10-review.md) · [Eleven-battle summary](docs/continuous-v034.json).

[Download the 0.34 Windows x64 development preview](https://github.com/yifanchen12/sigils-and-oaths/releases/tag/v0.34.0-dev). The anonymous public download is 202,462,792 bytes and matches the local build from source commit `bd53bd3`; SHA-256: `05bdd696cf3de7b652078117abca123618d93bef4999af9ece915e75e09dbf12`.

![Joint-rotation gate victory in the native client](docs/screenshots/v034-joint-gate-victory.png)

## 0.33: Three chapter-nine governance plans

After the eighth night, residents first account for housing, wages and water readings. Delegates arrive later. The player chooses a joint local and three-party rotation, separately controlled bypass pipes, or sealing the main reservoir for one season. Each plan names its supply limits, delays and costs. Earlier isolation or buffering, Vero's debt and Syla's mandate alter the dialogue. One original terrace background was added. In the 0.33 release, the chapter ended at a conflict over control of the tower gate, before the next battle was implemented.

Nine chapters plus the archive contain **69,452 distinct authored Chinese body-text characters**. All 158 chapter-nine conditional body paragraphs rendered in Godot StoryView with 1,442 checks passing. A copy of the separately verified actual ten-win save entered each of the three plans, reached the chapter-nine end page and resumed in an independent process. The fixed ten-battle model route reached the current chapter-nine end after 924 dialogue IDs, 16 choices and 2,287 legal battle actions; it reads about 49,401 Chinese characters. Three encounters use declared public-information diagnostic player policies. Human full-playthrough and other battle-path win rates remain unverified. [Chapter-nine design and evidence](docs/narrative/chapter-09-review.md).

[Download the 0.33 Windows x64 development preview](https://github.com/yifanchen12/sigils-and-oaths/releases/tag/v0.33.0-dev). The anonymous public download is 199,831,800 bytes and matches the local build from source commit `f0a18ea`; SHA-256: `414a0c7c5d6aad51a2ea0081ce34e1af5aa8485f7adc4ce59b2bc8caf0c0cd06`.

![The three chapter-nine plans at the minimum supported width](docs/screenshots/v033-governance-small.png)

## 0.32: One continuous route through the then-current eight chapters

The road, relief and Sunspire-isolation choices led from the actual New Campaign button through ten consecutive wins to the existing chapter-eight end page. Native Godot input clicked 799 distinct dialogue pages, 15 choices and 2,287 battle actions; a separate process reloaded the same end page. The two processes passed 5,548 checks with no failures. The pump room, nursery and court used existing player policies that read only visible battlefield information; the player side elsewhere and every opponent used production AI. This establishes a legal route, not human difficulty or win rates across other branches.

The Sunspire isolation encounter still requires holding two points within 12 rounds; its opposing preset changed from Bastion to Balanced. Already-started old battles remain resumable, while a retry uses the current setup. This route read 42,598 Chinese ideographs in dialogue. The eighth chapter leaves the reservoir dispute open; chapters nine and ten are still outlines. [Per-battle record, policies and screenshots](docs/continuous-campaign.md).

[Download the 0.32 Windows x64 development preview](https://github.com/yifanchen12/sigils-and-oaths/releases/tag/v0.32.0-dev). The anonymous public download is 197,615,362 bytes and matches the local build from commit `35ac83a`; SHA-256: `3fe558c27013be1cff4b665c7211f47139c80524011e76e11d04c6a136c5589d`.

![Current chapter-eight end page](docs/screenshots/v032-continuous-ending.png)

## 0.31: Both chapter-two routes reach chapter four

The relief bridge now fields a Balanced opposing deck while retaining its 12-round, two-point hold objective. The dispatch encounter now fields a Bastion player deck. Already-started battles retain their old decks; a retry uses the revised setup. Fixed-opening comparisons and save-compatibility checks cover both changes.

From the actual New Campaign button, the native relief route read 262 distinct dialogue pages, made nine choices, and performed 1,858 visible actions across seven battles. It won six and lost the seventh at the chapter-four pump room. Two independent native processes passed 4,517 checks, including a reload and retry after defeat. The seed-priority branch also reached the pump-room loss in a model-only continuous run; it has no seven-battle native verification. A focused diagnostic player can win the pump encounter in isolation, which is not a continuous-campaign clear. [Route, limits and per-battle evidence](docs/continuous-campaign.md).

[Download the 0.31 Windows x64 development preview](https://github.com/yifanchen12/sigils-and-oaths/releases/tag/v0.31.0-dev). The 197,614,678-byte public anonymous download matches the local build from commit `1c38a28`; SHA-256: `595efbc09432f3afc9b7ac52a2ef94f45abb090f6013bea4322fe9e222b725e3`.

![Actual relief bridge control victory](docs/screenshots/v031-continuous-c02_relief_bridge-victory.png)

## 0.30: A continuous chapter-one route

The bridge encounter now fields a balanced opposing deck and gives practical bridge, healer and archer guidance. Two public-information diagnostic strategies lost to the old Bastion setup and won against this revised fixed encounter, though the battles still took roughly 25–31 full rounds. An already-started Bastion battle remains resumable; retrying uses the revised setup.

Starting from the actual New Campaign button, a native Godot run advanced through 82 distinct dialogue pages, four choices and 755 visible battle actions. The first two encounters won, leading into chapter two; the relief-bridge control battle lost at its deadline. Two independent native processes passed 1,801 checks, including a disk reload and retry without duplicate rewards. A separate model run of the seed-priority branch reached a fourth encounter before defeat; its four-battle native route has not been verified. [Continuous route and failure evidence](docs/continuous-campaign.md).

[Download the 0.30 Windows x64 development preview](https://github.com/yifanchen12/sigils-and-oaths/releases/tag/v0.30.0-dev). The public ZIP's SHA-256 matches the local build from commit `17b0aa3`.

![Real chapter-one bridge victory in a continuous new campaign](docs/screenshots/v030-continuous-c01_bridge-victory.png)

## 0.29: Play traps from hand and contest the front

The expansion adds **four spells, one terrain card and three traps**. Anchor Snare interrupts an enemy's voluntary movement, Ember Mine deals weather-sensitive fire damage, and Oath Ward grants a shield before its protected unit actually takes a normal attack. Pay the card's cost from hand to arm it; it remains in the trap zone until consumed. Placement uses the existing three-cell friendly casting range, extended to four by mages. Opponents cannot see the trap's identity or position.

The other cards break shields before dealing fire damage, heal a cross-shaped area, cleanse roots, search for hidden traps, or turn a local tile into forest. Select the new **誓痕伏阵** preset in skirmish mode or add these cards to a custom deck; authored campaign encounters retain their assigned armies. New illustrations were generated with native image_gen, with provenance retained.

All 125 expansion rule checks passed. Twenty-one distinct automated openings completed without illegal actions or reaching the action cap: the new preset won 5 of 18 matchups against older presets, with three mirror matches recorded separately. These verify execution, while balance still needs tuning and human playtesting. Authored prose remains at 60,703 Chinese characters, and continuous campaign completion is pending. [Cards, trigger order and verification scope](docs/card-expansion.md) · [0.29 Windows development preview](https://github.com/yifanchen12/sigils-and-oaths/releases/tag/v0.29.0-dev).

The native interface fixture passed 55 checks. A full skirmish from unmodified 30-card decks completed 173 real input actions across 27 side turns (round 14 in the UI), passing 458 checks. These screenshots show the actual deck editor and that match's terminal screen.

![Trap filter and three playable trap cards](docs/screenshots/v029-trap-deck-editor.png)
![Terminal screen of one native new-versus-old preset skirmish](docs/screenshots/v029-expansion-match-result.png)

See the [historical 0.28 verification](docs/defensive-decisions.md) for defensive AI changes and the dock's native continuation test.

## Historical 0.26: Both Sunspire routes completed

The isolation route reaches two-point control; the cooling-pool route defeats the enemy commander. Both now have native victories from authored starting resources, including exit, restart and postbattle saves. Briefings put victory conditions first and expand the reading area in small windows.

The two encounters contain 374 legal actions and passed 1080 native continuation checks. All four earlier losses remain public. These prove two legal winning routes, while overall balance and a continuous ten-encounter campaign remain unverified. [Native evidence and scope](docs/sunspire-playthrough.md).

![Actual Sunspire control victory](docs/screenshots/v026-c08_isolate-victory.png)

## Chapter 8: The Eighth Night

A fallen lamp stops the work crew. Iser discovers they are using a drawing he signed, while Velo meets someone who knew his master. Choose between removing new pipes and rationing pump shifts, or sacrificing stored molds to use the cooling pool. Both choices carry losses into the aftermath.

This chapter adds **8,079 Chinese body-text characters**, two original backgrounds and two encounter routes. Eight chapters plus the archive contain **60,703 authored characters**; all 1,031 chapter paragraphs have native rendering checks. There are 49,152 cumulative choice paths, each with ten encounters. The four 0.25 losses remain recorded; 0.26 adds native victories using a central-formation player policy. Overall difficulty still needs evaluation. Continuous ordinary-difficulty completion, external reading and the full 100,000-character script are still pending. [Chapter-8 editorial, art and verification](docs/narrative/chapter-08-review.md).

![Two water-supply choices in the native UI](docs/screenshots/v025-pressure-small.png)

See [Chapter 7](docs/narrative/chapter-07-review.md) for the residents’ move, three camp stories and day/night scenes.

## 0.23: Position after moving

AI now evaluates vacated cells and newly blocked routes. All outcomes from 13 fixed-seed diagnostics are retained; 927 related regression checks and 15,189 independent replay checks passed. The current-policy seed bridge completed 88 legal actions across two native processes, with save/exit, reload, victory and story handoff verified in 268 checks. Long games and a roughly 0.52-second peak decision remain; this is not human balance or continuous campaign proof. [Changes and native evidence](docs/ai-occupancy.md).

## Historical objective and continuation evidence

AI captures and holds control points, using knockback, spells and guard to contest progress. It now weighs recruit exposure and prioritizes meaningful healing over chip damage. Both chapter-2 bridge routes have native victories from original resources: exit during an enemy turn, relaunch, resume AI, complete control, then enter and save the corresponding postbattle story.

![Actual chapter-2 relief-route control victory](docs/screenshots/v018-c02_relief_bridge-victory.png)

A test-only player strategy now wins the chapter-1 bridge by concentrating on the left crossing: 260 legal actions against unchanged production AI and original resources/card order, also verified through two native processes with exit/relaunch. Earlier encounters are still skipped by narrative fixtures, so this is not continuous campaign completion. All previous losing records remain available; ordinary battles still include long games. [Chapter-1 bridge evidence](docs/bridge-playthrough.md) · [Chapter-2 controls and historical diagnostics](docs/tactical-survival.md).

## Chapter 6: Old Seals of the Court

Eileen finally meets her teacher and sees her father's original suspension order. Roser explains his old decision while facing responsibility for the current water orders. Players choose immediate disclosure or a witnessed review with a next-morning deadline; both branches actually release their findings. Her father's private letter presents a different choice: read alone or ask her companions to stay.

![Eileen reading her father's letter with the new noncombat portrait](docs/screenshots/v022-family-letter.png)

At the 0.22 milestone, this chapter added **7,109 Chinese body-text characters**. Six chapters plus the archive totaled **42,481 authored characters**, with 8,192 cumulative choice paths and nine encounters per path. All 623 chapter paragraphs have native rendering checks; continuous ordinary-difficulty accessibility is still pending. This milestone passed 83,576 related model checks and 6,562 native checks. The new court diagnostic loses from normal resources; its complete trace is retained and passes 420 independent replay checks. [Chapter-6 editorial, art and verification notes](docs/narrative/chapter-06-review.md).

The 0.22.0-dev chapter-5 channel route also has a native victory from original resources, exit/relaunch continuation and postbattle handoff, with 421 checks across two independent processes. [Native channel encounter evidence](docs/channel-playthrough.md).

## Chapter 5: Where the Water Comes From

Syla returns to find her banner taken down. Preserving the hillside nursery requires another night of water hauling downstream; clearing the channel first costs damaged hillside crops. Her mother will not decide for her, and winning the canal encounter does not automatically restore her mandate. She can accept a limited term with local co-signatures or return the seal and travel as a witness.

![Chapter-5 water choice in a 1008×700 native window](docs/screenshots/v021-water-small.png)

The chapter adds **7,290 Chinese body-text characters**, with 5,784–5,839 per route, two decisions and one branching encounter. The 0.21 milestone has five chapters and 2,048 cumulative choice paths and eight encounters per path; authored prose including the archive totals **35,372 characters**. All 493 chapter paragraphs have native rendering checks, but continuous ordinary-difficulty access remains pending and the conservative accepted count stays at 5,558. Related models passed 21,730 checks and native UI passed 4,716. Both new fixed-seed diagnostic traces are retained: one win and one loss, 252 legal actions independently replayed. These are not balance or full-campaign evidence. [Chapter-5 editorial and verification notes](docs/narrative/chapter-05-review.md).

## Unit skills and combat animation

Select a friendly troop and press **Q**, or click its skill button above the board. Targeted skills highlight legal cells; right-click/Esc cancels. Every skill costs one mana and is limited to once per unit per turn. New summons cannot use skills.

| Unit | Active skill |
| --- | --- |
| Infantry | Raise its shield to at least 3, without stacking |
| Spear guard | Intercept initiating normal attacks on orthogonally adjacent allies, including commanders, until its next turn |
| Cavalry | After moving but before attacking, move again for at most two terrain-cost points; keep the attack |
| Archer | A normal attack with +1 damage, obeying range, fog, interception and retaliation |
| Mage | Deal 3 fire damage within two cells; weather applies, armor is ignored, shields still absorb damage |
| Healer | Restore 3 health to a wounded friendly within two cells, capped at maximum health |

All skills except cavalry's extra movement end movement and attack for that unit. Root prevents extra movement and guard interception. Interception does not stop spells or retaliation and cannot chain; the earliest deployed eligible guard is chosen. Defense uses the guard's own terrain, retaliation uses its original position and range, and lethal damage does not spill into the protected ally.

Forecasts identify the actual defender. Combat includes melee lunges and slashes, arrows and magic projectiles, interception, impact, advantage labels and retaliation. Rules resolve once; animation does not move rule positions or deal damage again. All six troop types and three commanders now have three original preparation, action and recovery poses. Guards brace, retaliation has separate timing, and local spells animate an eligible friendly caster while weather uses the commander. Full walking cycles and a separate full-screen battle scene are not implemented.

![Nine melee poses at enlarged and board scale](docs/screenshots/melee-pose-gallery.png)

[Watch melee poses, attacks in both directions and interception](docs/screenshots/melee-poses.mp4)

![Actual forecast showing a spear guard intercepting a precise shot](docs/screenshots/spear-guard-forecast.png)

[Watch the in-game skills and combat demo](docs/screenshots/unit-skills-combat.mp4)

Hover a legal target for a mage, healer or supported numeric spell to preview remaining health and shields. Healing respects maximum health and adds a green preview segment to the health bar; area spells list actual enemies by board coordinate. Weather, the commander's fire-card passive and shield absorption are included. Spells bypass guard interception and do not provoke normal retaliation.

Healing uses green trails and a cross, protection uses a shield shape, and area fire marks its actual five-cell cross. The final hit and defeat effect finish before the result panel appears; restarting clears the previous presentation.

[Watch the approximately 20-second spell preview and final-hit demo](docs/screenshots/spell-feedback.mp4)

<details>
<summary>Healing and area-spell previews</summary>

![Capped healing and a green health-bar preview](docs/screenshots/healing-target-preview.png)
![Area damage listed by board coordinate](docs/screenshots/area-spell-preview.png)

</details>

## World archive and campaign development

Open the archive from the war council to read profiles for three commanders and six troop captains, six battlefield histories, and the background of the oaths and the Long Day disaster. The reader reuses the original portraits and full-body artwork, pauses local combat and returns to the menu with Escape.

![Ailin's in-game character archive](docs/screenshots/lore-warden.png)

The archive contains 18 entries and 52 paragraphs: **5,558 distinct Chinese body-text characters**, excluding headings, summaries, UI, design documents and prompts. The planned game is an ensemble war story with relationships and optional romance, targeting at least 100,000 accessible Chinese characters.

Chapter 1 contains **5,820 body-text characters**, three decisions and eight route combinations. The road and riverside routes recover different evidence, with two encounters per route. Only victory grants its story facts; defeats retain a retry point. One route contains 4,065–4,197 characters. New/continue campaign, dialogue, choices, backlog and saving are wired into the UI. **Version 0.16.0-dev checks native pages, new-campaign/backlog/choice controls and chapter transitions. Victory fixtures reach later chapters; normal-difficulty playthroughs remain pending.** Chapter text stays separate from fully verified delivery totals.

Chapter 2 contains 4,914 Chinese body-text characters and carries the eight prior fact combinations into two new decisions: shipment priority and receipt inspection. Its 32 cumulative routes each contain two encounters. Relief priority uses Sera and the defensive deck; seed priority uses Ailin and the balanced deck. Hold both D5 and I5 at two consecutive player-turn starts within 12 full rounds, or defeat the opposing commander. Velo leads the dispatch-office encounter. Chapter transitions retain prior reading history and facts, and only commit after saving succeeds. Stable dialogue IDs survive inserted or reordered earlier lines. **Native chapter pages and transitions are checked. Both chapter-2 bridge routes now have actual victories, saving and postbattle continuation; the chapter-1 bridge and continuous campaign completion remain pending.**

Campaign autosaves now include **complete battle state**: board, card order, skills/guard/root, weather, resources, clock and RNG, alongside dialogue and choices. Completed actions are saved immediately; the active clock is saved every five seconds. Menu entry and normal exit are wired to save too. Cross-process recovery and continued actions pass pure-logic checks. Version 0.17.0-dev additionally exits during the vent encounter, loads it in a new native process, resumes enemy AI and plays through to victory and the saved postbattle dialogue. Failed writes preserve the previous save and report an error. Newer or incompatible rules versions are protected. The current v3 format accepts v1 story checkpoints and v2 full battles; files without a board resume at the briefing.

Switching to a skirmish retains the ongoing campaign battle. An unexpected termination may lose the latest unsaved clock interval; backups and flushing cannot guarantee the newest write survives a sudden power loss. Enemy guards still use separate names and temporary fort icons with existing rules classes; dedicated NPC artwork remains pending.

0.15.1-dev rewrites both chapters using the `chinese-novelist` editorial workflow: distinct motives, strained cooperation, old debts and an imperfect witness replace repeated procedural exposition. All 189 text IDs and branch mechanics remain stable. Chapter prose shrank from 13,321 to 10,734 Chinese characters; that revision brought authored prose including the archive to 16,292. Saves still resume, but backlog text uses the revision; existing readers should reread chapter 1. [Reading sample](docs/narrative/reading-sample.md) · [Editorial record](docs/narrative/editorial-review.md).

Chapter 3, “Wind over the Broken Ridge”, follows Frey’s mine-rescue history and Lishi’s letter to her sister. Preserve the upper maintenance passage by holding E6/H5 twice within ten full rounds with the defensive deck, or seal it and defeat the convoy commander with the assault deck. Both routes record distinct supply consequences. The chapter adds 5,766 Chinese body-text characters (4,805–4,851 per route). Three chapters now have 128 cumulative choice paths, five battles per path, and 22,058 authored characters including the archive.

![Chapter 3 native dialogue](docs/screenshots/chapter3-frey.png)

![Ridge control progress check](docs/screenshots/chapter3-control-progress.png)

Version 0.16.0-dev passes 1,520 relevant model checks and 2,264 native UI checks, covering all 261 dialogue paragraphs and three endings. It fixes collapsed toolbar buttons and missing progress in the actually drawn HUD. Troops in the objective screenshot were placed by a test fixture; **this is not a normal-difficulty victory capture**. Playthroughs, balance, external editorial feedback and the full 100,000-character campaign remain incomplete. [Chapter 3 editorial and validation record](docs/narrative/chapter-03-review.md).

[Text audit](docs/narrative-audit.json) · [Narrative direction](docs/narrative-direction.md) · [Campaign acceptance plan](docs/plans/steam-campaign.md) · [Steam readiness](docs/release/steam-readiness.md)

![Ranged troop poses](docs/screenshots/ranged-pose-gallery.png)
![Commander poses](docs/screenshots/hero-pose-gallery.png)

Chapter 4 adds **6,024 Chinese body-text characters**, two harbor encounters and separate choices about crew accommodation and unpaid wages. The crew leaves the locked ship, the old foundry pattern gets a concrete origin, and Velo must surrender assets or income while installment debts remain explicit. A chapter-4 route contains 5,147–5,258 characters. Four chapters have 512 cumulative choice paths with seven encounters per path; that milestone contained **28,082 authored characters** including the archive, with 360 chapter paragraphs / 22,524 characters rendered natively.

![Chapter 4: after the crew leaves the ship](docs/screenshots/v020-harbor-open.png)

The chapter and related model suite passed 6,325 checks; native pages and controls passed 3,085. Harbor deployment is checked, but ordinary-resource harbor victories are still pending. Version 0.20.0-dev adds seven dedicated scenes, with 3,455 native page checks and 5,667 related model checks passing. NPC portraits, noncombat companion poses and dedicated backgrounds for chapters 1–3 remain pending. [Chapter-4 editorial and verification notes](docs/narrative/chapter-04-review.md).

## Quick start

Use **Godot 4.7.2 Standard**, without .NET. Engine binaries, exported executables and local caches are not included.

```bash
git clone https://github.com/yifanchen12/sigils-and-oaths.git
cd sigils-and-oaths
```

1. Get Godot from the [official download page](https://godotengine.org/download/windows/). The exact tested version and official archive URL are recorded in [`docs/engine-download.json`](docs/engine-download.json).
2. Import the root `project.godot` in Godot's project manager and wait for resource import.
3. Press **F5** to run the project. Select a commander, map and deck, then start the battle.

Alternatively, with your Godot executable available as `godot`:

```bash
godot --editor --path . --import
godot --path .
```

On Windows, you may place the official archive's GUI and console executables in `.tools/godot/`, keeping the filenames `Godot_v4.7.2-stable_win64.exe` and `Godot_v4.7.2-stable_win64_console.exe`. Then double-click `play.cmd`; `edit.cmd` opens the editor. These scripts do not download the engine automatically.

## Your first match

1. Choose a unit card and click an empty cyan-highlighted cell orthogonally adjacent to a friendly. Each side has at most six ordinary units, plus its commander.
2. New summons act on your next turn. Select a ready unit: blue dots mark movement and red frames mark attack targets. Normally you can move once and attack once; attacking ends movement.
3. Hover an attackable enemy to preview damage, retaliation and both units' remaining health. A surviving target retaliates once if the attacker is in range.
4. Maximum mana increases and refills each turn, up to ten. Use spells and commander skills to support your front within the 90-second limit.
5. Defeat the opposing 20-health commander to win. Commanders cannot move normally, but can be swapped. Drawing from an empty deck causes escalating fatigue damage.

Full rules are available in the game's rules panel. The deck editor saves one local custom deck: 30 cards, at most four copies of a card and at least one unit. Custom decks face the balanced AI preset.

| Action | Input |
| --- | --- |
| Cards, units and targets | Left-click; 1–8 select a card |
| Cancel | Right-click / Esc |
| End turn | Space / button |
| Zoom | Wheel / + / − |
| Pan | Middle mouse / Alt + left mouse |
| Fit map | Home |
| Exact terrain grid | G |
| Selected troop's active skill | Q / skill button |
| Toggle battlefield layout | Tab |
| Keyboard board navigation | Arrow keys / Enter |

The card library, rules and preparation menu pause the local clock and AI. Changing the map, commander or deck during a match starts a new one.

## Six battlefields

| Map | Main terrain |
| --- | --- |
| Greenwood frontier | Forests, winding roads, rocky blockers, hills and healing ruins |
| River crossing | A horizontal river with two bridge routes |
| Sunspire ruins | Sand, terraces, sparse groves and ruined fortifications |
| Ridge pass | Rocky barriers, narrow openings and pine groves |
| Citadel courtyard | Stone paths, bastions, garden terraces and ruins |
| Tidal harbor | A central canal, two bridges, shorelines and port forts |

Map paintings are separate from the rule grid. Rules and highlights define exact passability, range and selection; road-building and fortification cards update the corresponding terrain artwork. Position guides and visual review notes are in [`docs/map-art-audit.md`](docs/map-art-audit.md) (Chinese).

## Development and validation

All rules go through `scripts/battle.gd`; the UI and AI submit the same action format. Cards, commanders, decks and maps use Godot Resources. Rendering does not alter rules. The AI uses the public board and its own hand, without reading the opponent's hidden cards or deck order.

```text
data/          Card, map, commander and deck resources
scripts/       Rules, AI, UI and presentation
scenes/        Godot main scene
assets/art/    Character, card and map sources with provenance
tests/         Rules, full AI matches and actual-window interactions
tools/         Map-guide, audit-image and diagnostic utilities
docs/          Screenshots, validation and development records
```

Verified locally with **Godot 4.7.2 / Windows / Compatibility** for version 0.13.0: 274 melee-pose, 363 ranged/casting-pose, 122 archive-UI, 257 existing-UI, 56 feedback, 134 effect-forecast and 28 casting/clock checks passed (1,234 total). Unit rules, full AI matches and map-art results retain their actual validation versions in [`docs/validation.md`](docs/validation.md). These checks do not constitute a complete campaign playthrough or Steam approval.

0.14.0-dev adds headless checks for the chapter graph, storage, cross-process recovery and coordination with the real battle resolver, plus unit-skill, effect-forecast and clock regressions. Short fixture battles validate transitions, not normal-difficulty completion or balance. New UI verification is pending.

0.14.1-dev passes 485 new and related full-save checks: snapshot 190, storage 31, session 204, migration/mid-battle 41, and two independent processes with 2+17 checks. Subsequent draws, an AI decision and future RNG samples match an independent baseline. No new graphical or full AI balance validation is claimed. See the [full battle save plan](docs/plans/battle-save.md).

0.15.0-dev passes 1,533 windowless checks for story cursors, chapter continuity, objectives and related rules/saving, including two independent-process pairs. Main is parsed only. The two chapters contain 173 candidate prose paragraphs; native interaction and ordinary playthroughs remain pending. See the [chapter 2 acceptance scope](docs/plans/second-chapter.md).

```bash
godot --headless --path . --editor --quit
godot --headless --path . --script res://tests/test_battle.gd
godot --headless --path . --script res://tests/test_unit_skills.gd
godot --headless --path . --script res://tests/test_effect_forecast.gd
godot --headless --path . --script res://tests/test_story_runner.gd
godot --headless --path . --script res://tests/test_story_cursor.gd
godot --headless --path . --script res://tests/test_campaign_chapters.gd
godot --headless --path . --script res://tests/test_control_objective.gd
godot --headless --path . --script res://tests/test_chapter_resume.gd -- --write
godot --headless --path . --script res://tests/test_chapter_resume.gd -- --read
godot --headless --path . --script res://tests/test_campaign_store.gd
godot --headless --path . --script res://tests/test_campaign_store.gd -- --write
godot --headless --path . --script res://tests/test_campaign_store.gd -- --read
godot --headless --path . --script res://tests/test_campaign_session.gd
godot --headless --path . --script res://tests/test_battle_snapshot.gd
godot --headless --path . --script res://tests/test_battle_save.gd
godot --headless --path . --script res://tests/test_battle_save.gd -- --write
godot --headless --path . --script res://tests/test_battle_save.gd -- --read
godot --path . --script res://tests/test_ui.gd --resolution 1440x1000 --audio-driver Dummy
godot --path . --script res://tests/test_forecast.gd --resolution 1440x1000 --audio-driver Dummy
godot --path . --script res://tests/test_map_art.gd --resolution 1440x1000 --audio-driver Dummy -- --complete
godot --path . --script res://tests/test_unit_skills_ui.gd --resolution 1440x1000 --audio-driver Dummy
godot --path . --script res://tests/test_feedback_polish.gd --resolution 1440x1000 --audio-driver Dummy
godot --path . --script res://tests/test_action_poses.gd --resolution 1440x1000 --audio-driver Dummy
godot --path . --script res://tests/test_cast_poses.gd --resolution 1440x1000 --audio-driver Dummy
godot --path . --script res://tests/test_lore_book.gd --resolution 1440x1000 --audio-driver Dummy
python tools/audit_narrative.py
```

UI, forecast, map-art and skill-window checks require a graphical window. Earlier commands and rules are in [`docs/development.md`](docs/development.md) (Chinese); use this page and the in-game help for the new skills.

## Current limits and artwork

- Single-player development build for Windows x64. Open the MSI to install or extract the portable ZIP and keep its EXE and PCK together. [Windows downloads and release files](https://github.com/yifanchen12/sigils-and-oaths/releases/tag/v0.77.0-dev)
- Ranged attacks and spells currently do not check line of sight. AI diagnostics are not a substitute for competitive human playtesting.
- One custom deck is saved locally at Godot's `user://custom_deck.json`; player data is not included in this repository.
- One campaign autosave and a last-good backup use `user://campaign_autosave.json`. Starting over asks for in-game confirmation before replacing progress; these files are not published.
- Development uses AI-assisted coding, original image generation and narrative writing. Narrative content is fixed during development; the game does not call a live generation service. The cel-shaded characters are all adults. Artwork sources, full prompts and generation provenance are recorded in [`assets/art/manifest.json`](assets/art/manifest.json). Source PNGs remain intact; Godot draws text, values, grids and highlights.
- Issues with reproduction steps, window size, map and commander are welcome. Do not attach credentials or unrelated personal files.

## License

Project code is licensed under MIT. Kevin MacLeod’s two recordings use CC BY 4.0. Windows downloads include the Godot notices and music credits. [Project license](LICENSE) · [Music credits](assets/audio/MUSIC-CREDITS.txt) · [Godot license](https://godotengine.org/license/)
