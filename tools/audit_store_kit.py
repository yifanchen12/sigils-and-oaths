"""Check real image files and write a SHA-256 inventory for the Steam materials."""
import hashlib
import json
import re
from pathlib import Path

from PIL import Image


PROJECT = Path(__file__).resolve().parents[1]
KIT = PROJECT / "docs" / "release" / "steam"
GRAPHICS = {
    "store-header.jpg": (920, 430),
    "store-small.jpg": (462, 174),
    "store-main.jpg": (1232, 706),
    "store-vertical.jpg": (748, 896),
    "library-capsule.jpg": (600, 900),
    "library-header.jpg": (920, 430),
    "library-hero.jpg": (3840, 1240),
    "library-logo.png": (1280, 390),
    "app-icon.jpg": (184, 184),
    "shortcut-icon.png": (512, 512),
}
SCREENSHOTS = {
    "55-east-watch.png": "0.78.1 Windows PCK, lesson seven after the rider retreats and the medic deploys at I5. The hold counter stays at 1/2 until the next friendly turn.",
    "56-fire-target.png": "0.78.1 Windows PCK, Sunspire, seed 4793, both sides using Glassroad Vanguard. After 116 legal actions the commander previews a strike at F5 on round 12.",
    "57-measured-strike.png": "0.78.1 Windows PCK, same position as 56. The chosen commander skill is committed on F5 through the game UI. Native combat feedback after 15 steps of 1/30 s, map zoom 116%.",
    "58-blast.png": "0.79.0 Windows PCK, lesson eight. With one HP at F3, the commander would die to the blast from the unit at F5. The coral outline shows the cross-shaped footprint.",
    "59-shield.png": "0.79.0 Windows PCK, lesson eight after playing the ward. Hovering the same target shows three shield dropping to two, leaving one HP.",
    "64-support.png": "0.79.2 Windows PCK, chapter fourteen tower route. The occupied F6 post offers a legal heal from the medic on G6.",
    "65-first-aid.png": "0.79.2 Windows PCK, the player confirms field aid at F6. The defender recovers from seven to ten HP while the other post is contested.",
    "66-hold.png": "0.79.2 Windows PCK, the same chapter fourteen battle with friendly units at F6 and K9 after one successful check.",
    "61-march.png": "0.79.1 Windows PCK, the road opening in standard difficulty. The hint explains how Lorn can move up to F4 and make room for a spear deployment at F5.",
    "62-counterline.png": "0.79.1 Windows PCK, previewing three optional swaps after a chapter eight defeat. The original formation remains intact until saved.",
    "63-guard.png": "0.79.1 Windows PCK, chapter fourteen tower route. Two guards and a shield breaker in the armory preview with the same portrait framing as their cards.",
    "60-paving.png": "0.79.0 Windows PCK, Citadel seed 4793 after 111 legal actions. G7 has become a road while F7 is still a fort. Fire Verdict is aimed at F4 before committing the attack.",
    "53-council.png": "0.78.0 Windows PCK, exercise seven. Selecting the medic highlights the three mana required and the single deployment cell.",
    "54-platforms.png": "0.78.0 Windows PCK, Chapter 8. The player holds two platforms during a recorded campaign replay.",
    "51-relief.png": "0.77.0 Windows PCK, guided exercise seven. The rider is south of I5 and the player has selected the medic for deployment.",
    "52-held.png": "0.77.0 Windows PCK, guided exercise seven. The second objective check has passed on round six after the medic survived the spear attack.",
    "49-renewal.png": "0.76.0 Windows PCK, Rivergate at side turn 59 after 426 actions, seed 83. Opening the commander preview shows the wounded commander and the fallen spear card that will return to hand.",
    "50-blessing.png": "0.76.0 Windows PCK, Greenwood at side turn 17 after 93 actions, seed 307. Hovering a friendly unit previews two points each of healing and shield.",
    "47-miri-archive.png": "0.75.0 Windows PCK, an isolated completed campaign and a partly read Lorn chapter. The player has opened Miri's profile.",
    "48-blue-tide.png": "0.75.0 Windows PCK, Miri's night boat route after the boatwoman calls. Dialogue pm01.boat.13 with animated water.",
    "45-east-bank.png": "0.74.0 Windows PCK, standard c04_dock, seed 4317. After 50 legal actions, a lancer can deploy on I3 from H3.",
    "46-defend-bridge.png": "0.74.0 Windows PCK, same match after 69 actions. Both positions held once. Cavalry attack preview at J4.",
    "40-bridge-opening.png": "0.73.2 Windows PCK, frame 258. Bridge defense after the mulligan.",
    "41-outer-platform.png": "0.73.2 Windows PCK, frame 342. Engagement on the outer platform.",
    "42-shield-deployment.png": "0.73.2 Windows PCK, frame 540. Adjacent reinforcements on H5.",
    "43-lantern-relay.png": "0.73.2 Windows PCK, frame 1107. Lancer deployment at the third station.",
    "44-school-exit.png": "0.73.2 Windows PCK, frame 1298. Stretcher team at the canal exit.",
    "37-field-guide.png": "0.73: Chapter eight, a legal choice between movement and deployment on H5. Native Windows PCK viewport.",
    "38-field-relay.png": "0.73: Chapter seventeen, choosing a lancer from hand to cover the third station at L8. Native Windows PCK viewport.",
    "39-field-escort.png": "0.73: Chapter seven, the stretcher team can reach the C3 exit. Native Windows PCK viewport.",
    "35-deck-shelf.png": "0.72: Four example decks and two empty slots. The test saved four named presets through the in-game store. Viewport captured from the Windows PCK.",
    "36-deck-editor.png": "0.72: The first saved deck, its mana distribution and controls for removing cards in cost order. Viewport captured from the Windows PCK.",
    "32-battle-ui.png": "0.64: Rivergate skirmish after 65 legal actions, with the updated card frames, real deck/discard piles, HUD and highlighted end-turn control. The original illustrated card identities and matching chibi figures remain in the production scene.",
    "33-card-library-ui.png": "0.64: The native library with full-width card portraits, role and cost hierarchy, themed window border and full-illustration action. Captured after verifying all 249 card details and 81 troop full illustrations.",
    "34-opening-draw.png": "0.64: The actual opening deal of a normal Rivergate Balanced vs Balanced skirmish entered through the council, seed 1. The native animation is captured at 0.50 seconds; its visual clock is paused for reproducibility, without altering the dealt cards or RNG.",
    "27-white-feather-medic.png": "0.63: Guiyu Xiluo (shore_medic) deployed by a legal card action in Rivergate, fifth round; the adult card illustration and separately drawn matching chibi figure are visible.",
    "28-crimson-parasol-mage.png": "0.63: Huajin Feili (ash_notary) deployed by a legal card action in Rivergate, seventh round; the adult parasol portrait and matching chibi figure are visible.",
    "29-renamed-card-library.png": "0.63: The native library shows renamed cards, redesigned adult portraits, current costs and rules, and the full-illustration button. All 249 card details and 81 troop illustrations were exercised in this scene.",
    "30-parasol-full-art.png": "0.63: The complete original parasol illustration, selected through the library's full-art button, with its current card name and no portrait crop.",
    "01-local-spell.png": "Normal Frost Engine vs Balanced Host skirmish on the Blender-rendered Greenwood, seed 4107, before a legal ten-mana cast on side turn 21.",
    "02-bridge-engagement.png": "Normal Reed Legion vs Balanced Host skirmish, Rivergate seed 4186, attack preview on side turn 13.",
    "03-rivergate-story.png": "The opening chapter's actual c01.a03 dialogue page reached by reading from New Campaign.",
    "04-guard-drill.png": "The playable second tutorial, with the hand trap selected on the actual training board.",
    "05-three-lamps-mission.png": "The authored c17_runner objective and opening cards loaded in the production battlefield scene.",
    "06-glassroad-muster.png": "Salt Road Reserves vs Twin-Tide Orders, Greenwood seed 5423. Two legal reserve landings on side turn 21 after 108 legal actions.",
    "07-glassroad-dual-order.png": "Twin-Tide Orders vs Bell Ambush on the Blender-rendered Rivergate map, seed 5479. Enemy branch of Glassroad Treaty on side turn 19 after 94 legal actions.",
    "08-harbor-crossing.png": "Reed Legion vs Balanced Host on Harbor, seed 5501, side turn 13 after 57 legal actions. A healer on the southern drawbridge previews an attack on a spearman on the east bank.",
    "09-ridgepass.png": "Reed Legion vs Balanced Host, Ridgepass seed 56037. Mountain pass attack preview on side turn 23 after 145 legal actions.",
    "10-sunspire.png": "Reed Legion vs Balanced Host, Sunspire seed 56037. Attack preview on side turn 15 after 73 legal actions.",
    "11-citadel.png": "Twin-Tide Orders vs Balanced Host, Citadel seed 56037. An Anchor Snare hand trap targets G6 on side turn 35 after 203 legal actions.",
    "12-cast-impact.png": "Balanced Host mirror on Ridgepass, seed 56037. Fire impact sampled half a second after a legal Starfire Bolt, on side turn 27 after 170 preceding actions.",
    "13-frost-front.png": "Frost Engine vs Twin-Tide Orders on Rivergate, seed 57023, after 78 legal actions. On side turn 17 the player deploys a Gate Veteran from hand at I6, immediately guarding the archer at I5.",
    "14-river-signatures.png": "Pyromancer casts Fire Verdict on Sunspire on side turn 31. Balanced Host mirror, seed 56037, after 186 legal actions. Native frame sampled 0.50 s after casting.",
    "15-field-frost.png": "Frostbind played from hand on Harbor. Twin-Tide Orders against Balanced Host, seed 56037, side turn 45 after 275 preceding legal actions, at 0.50 seconds after casting.",
    "16-channel-review.png": "Campaign chapter 14 after-action map loaded from an authentic 0.57 save. Third standard attempt, both commanders alive, F6 and K9 held by the enemy at the 22-round deadline.",
    "17-lantern-weather.png": "Night Muster played from the Lantern Convoy hand on Citadel, seed 56037, side turn 9 after 28 legal actions. Native frame 0.50 seconds after casting.",
    "18-hammer-order.png": "Hollow Hammer marked on Citadel F5 on side turn 15 and resolved at the start of turn 17, seed 56377. The cross covers nine cells and one enemy takes the hit. Native frame 5/24 seconds after resolution.",
    "19-chapter-chronicle.png": "Chapter archive opened from the standard river, relief and school campaign ending. The archive displays the chosen split covenant and its reached epilogue.",
    "20-snare-training.png": "The fifth native tutorial on Citadel. Hollow Hammer marks G5 and the selected two-mana hand trap can stop the announced E6 to H6 rider at F6 or G6.",
    "21-hollow-hammer.png": "Second attempt in the fifth tutorial, seed 4215. The rider actually stopped at G6 after hitting the hand trap. The original bronze drop hammer descends over G5 and reaches one enemy.",
    "22-bridge-reinforcement.png": "Sixth drill on Rivergate, seed 4216. A three-mana medic is selected in hand. C4 and D5 both extend the D4 spearman's formation. The enemy archer can reach the bridge at D5 after moving.",
    "23-rivergate-threat.png": "Standard first-chapter bridge encounter, seed 1319. On side turn nine, the archer on H3 is in the red cavalry's move-and-attack range. On the next turn that rider moves from I6 to G3 and attacks H3.",
    "24-ferry-pikeman.png": "Rivergate skirmish, seed 6205. After nine legal actions, the Relay Watch deploys its Ferryman Pikeman to G1. His illustrated card, bearded figure and cover status appear together.",
    "25-ferryman-strike.png": "The same deployed ferryman attacks from H2 to I2 after 41 legal actions. Native frame at 0.23 seconds, with his copper armor, grey beard and curved boat hook.",
    "26-ferryman-moving.png": "The same ferryman moves from G1 to H1 after 16 legal actions in the Rivergate match. The native movement tween is captured before reaching the destination.",
}


def verify(relative: str, expected: tuple[int, int], alpha: bool = False, scene: str = "") -> dict:
    file = KIT / relative
    with Image.open(file) as image:
        actual = image.size
        mode = image.mode
        kind = image.format
        if actual != expected:
            raise ValueError(f"{relative}: expected {expected}, read {actual}")
        if alpha:
            if mode != "RGBA" or image.getchannel("A").getextrema() != (0, 255):
                raise ValueError(f"{relative}: transparent and opaque pixels are both required")
        image.load()
    item = {"path": relative, "pixels": list(actual), "format": kind, "mode": mode,
            "bytes": file.stat().st_size, "sha256": hashlib.sha256(file.read_bytes()).hexdigest()}
    if scene:
        item["capture"] = scene
    return item


def audit() -> None:
    assets = [verify("key-art-v1.png", (1672, 941))]
    for name, size in GRAPHICS.items():
        assets.append(verify("graphics/" + name, size, alpha=name.endswith(".png")))
    for name, capture in SCREENSHOTS.items():
        assets.append(verify("gameplay/" + name, (1920, 1080), scene=capture))
    with Image.open(PROJECT / "assets" / "art" / "lantern-windows.ico") as icon:
        if icon.ico.sizes() != {(n, n) for n in (16, 32, 48, 64, 128, 256)}:
            raise ValueError("Unexpected Windows executable icon sizes")
    version = re.search(r'^config/version="([^"]+)"$', (PROJECT / "project.godot").read_text(encoding="utf-8"), re.MULTILINE)
    if version is None:
        raise ValueError("Godot project is missing its release version")
    release = version.group(1)
    copy = (KIT / "README.md").read_text(encoding="utf-8")
    disclosure = (KIT / "content-disclosure.md").read_text(encoding="utf-8")
    if f"当前 Windows 预览为 {release}。" not in copy or f"面向 Windows {release}，" not in disclosure:
        raise ValueError("Store copy and content disclosure must describe the current Windows build")
    if not any(f"/releases/download/v{release}/packed-sources-" in row and row.startswith("|") for row in disclosure.splitlines()):
        raise ValueError("Missing source reconciliation link for the current build")
    current = sum(note.startswith(f"{release.split('-')[0]} Windows PCK,") for note in SCREENSHOTS.values())
    if f"| {len(SCREENSHOTS)} 张游戏画面（本版 {current} 张，" not in copy:
        raise ValueError("Store copy does not match the screenshot inventory")
    inventory = {"version": version.group(1), "images": assets, "viewport_screenshots": len(SCREENSHOTS),
                 "store_and_library_graphics_including_icons": len(GRAPHICS)}
    (KIT / "inventory.json").write_text(json.dumps(inventory, ensure_ascii=False, indent=2) + "\n", encoding="utf-8")
    print(f"{len(assets)} decoded images, {len(SCREENSHOTS)} real gameplay viewports, six Windows executable icon sizes")


if __name__ == "__main__":
    audit()
