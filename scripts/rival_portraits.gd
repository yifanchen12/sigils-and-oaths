extends RefCounted
## Enemy save files identify a garrison by its name and the legacy fort token.
## Resolve the illustration only for display. Never rename the saved commander.

const NAMES := [
	"护运队长白祁", "掌运官杜骞", "守机管事阮衡",
	"北岸联防队长鲁苇", "塔门值守长尹纾", "暗渠守闸长孟绫",
	"城巡队长裴照", "晒场管事石简", "渠首管事岑槐",
	"留守队长陶因", "河门守备官", "渡口督卫",
	"承包社护运队长", "军道扣车队长", "泵房守机队长",
	"北坞雇卫长", "交接所桥路督卫"
]
const PREFIX := "rival_v073_"
const SHEETS := ["res://assets/art/rivals-a-v073.png", "res://assets/art/rivals-b-v073.png"]

static func resolve(hero: Dictionary) -> String:
	if hero.portrait != "terrain_fort": return hero.portrait
	var index := NAMES.find(hero.name)
	return PREFIX + str(index if index >= 0 else NAMES.size())

static func texture(id: String) -> ImageTexture:
	var number := id.trim_prefix(PREFIX)
	if not number.is_valid_int(): return null
	var index := int(number)
	if index < 0 or index > NAMES.size(): return null
	var sheet: Texture2D = load(SHEETS[index / 9])
	var source := sheet.get_image()
	if source.is_compressed() and source.decompress() != OK: return null
	var slot := index % 9
	var tile := source.get_size() / 3
	var origin := Vector2i(slot % 3, slot / 3) * tile
	# A polygon texture samples the entire atlas. Cache a standalone face instead.
	var face := source.get_region(Rect2i(origin, tile).grow(-4))
	face.generate_mipmaps()
	var result := ImageTexture.create_from_image(face)
	result.set_meta("rival_bust", true)
	return result
