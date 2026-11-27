# ArtiCore

Helper library for Don't Starve Together character mods. Paths are relative to the mod root.

## Setup

Put this at the top of `modmain.lua` (and `modclientmain.lua` if you have one):

```lua
modimport("articore/articore_api")
```

This also loads `articore_defines.lua`. That file makes game globals (`TheSim`, `STRINGS`, `TUNING`, ...) usable without `GLOBAL.` and sets `_G = GLOBAL`.

Most `Add*` functions append to `Assets` / `PrefabFiles`, so declare those tables **before** calling them (or let ArtiCore create them). If you write `Assets = { ... }` *after* calling the helpers, you'll wipe what they added.

```lua
Assets = { Asset("IMAGE", "images/colour_cubes/wiku_cc.tex") }
AddAnim("wiku_leek")          -- appends to the Assets above
```

To print every imported asset to the log, set this before your calls:

```lua
ARTICORE_DEBUG = true
```

---

## Characters

### AddCharacter

Registers a character: prefab, portraits, map icon, names, speech file, and ghost skin mode.

```lua
-- positional (original form)
AddCharacter(
	"wiku",                          -- character prefab
	"Wiku Hatsune",                  -- name
	"female",                        -- gender
	"The Virtual Singer",            -- title
	"Oo ee oo",                      -- quote (quotes are added for you)
	"Wiku's Fascinating Appearance", -- default skin description
	"wiku",                          -- map (unused)
	"wiku",                          -- speech -> require("speech_wiku")
	"slim",                          -- survivability
	false,                           -- addprefabs: also add "wiku_none"
	true,                            -- hasvoidclothface: anim/wiku_voidclothhat.zip
	true                             -- hasskins: also add "wiku_skins"
)

-- named fields (same names, any order, skip what you don't need)
AddCharacter({
	character = "wiku",
	name = "Wiku Hatsune",
	gender = "female",
	title = "The Virtual Singer",
	quote = "Oo ee oo",
	skindesc = "Wiku's Fascinating Appearance",
	speech = "wiku",        -- defaults to the character name
	survivability = "slim",
	hasvoidclothface = true,
	hasskins = true,
})
```

Files it expects:

| Asset | Path |
|---|---|
| Save slot portrait | `images/saveslot_portraits/<char>.tex/.xml` |
| Select screen portrait + silhouette | `images/selectscreen_portraits/<char>.xml`, `<char>_silho.xml` |
| Big portraits | `bigportraits/<char>.xml`, `<char>_none.xml` |
| Map icon | `images/map_icons/<char>.xml` |
| Avatars | `images/avatars/avatar_<char>.xml`, `avatar_ghost_<char>.xml`, `self_inspect_<char>.xml` |
| Name plates | `images/names_<char>.xml`, `images/names_gold_<char>.xml` |
| Speech | `scripts/speech_<speech>.lua` |

### CharacterAbillity / CharacterAbility

Sets the character select description. Accepts any number of lines and skips empty ones.

```lua
CharacterAbility("wiku", "Is Miku", "Brings her trusty leek", "Sings")
```

`CharacterAbillity` (the old spelling) still works.

### AddAboutMe

```lua
AddAboutMe("wiku", "She came from the empty spaces between the signals.")
```

### AddCharacterStats

Sets `TUNING.<PREFAB>_<STAT>`. The value comes from the mod config option with the same name, and falls back to the default you give.

```lua
AddCharacterStats("wiku", { health = 150, hunger = 150, sanity = 200 })
-- TUNING.WIKU_HEALTH = GetModConfigData("WIKU_HEALTH") or 150
-- TUNING.WIKU_HUNGER = GetModConfigData("WIKU_HUNGER") or 150
-- TUNING.WIKU_SANITY = GetModConfigData("WIKU_SANITY") or 200

AddCharacterStats("wiku")  -- health/hunger/sanity from config only, no defaults
```

Any key works, e.g. `{ beam_damage = 100 }` sets `TUNING.WIKU_BEAM_DAMAGE`.

### AddCharFont

Loads `fonts/talkingfont_<prefab>.zip` and makes it the character's speech font.

```lua
AddCharFont("wiku")
```

- The zip must contain `font.fnt` and `font.tex`.
- Also sets the global `TALKINGFONT_WIKU = "talkingfont_wiku"` for use in your own widgets.
- The font loads in-game only, not on menu screens. It is skipped on dedicated servers.

### AddScorebBadge / AddScoreboardBadge

Custom scoreboard (Tab menu) badge per skin mode state.

```lua
AddScoreboardBadge("wiku", "powerup", "transformed", nil)
```

---

## Skins

### AddCharacterSkin

```lua
AddCharacterSkin(
	"wiku",              -- base character
	"ms_teto_kasane",    -- skin id
	"The Virtual Idol",  -- name
	"Perfect singer...", -- description
	"The drills don't spin!", -- quote
	true,                -- modded: use the skin id as-is (false -> "wiku_ms_teto_kasane")
	false,               -- dynamicskin: anim/dynamic/<skin>.zip + .dyn instead of anim/<skin>.zip
	false                -- addprefabs: add the skin prefab file
)
```

Expects `bigportraits/<skin>.xml`. It's safe to call from both `modmain` and `modclientmain`; the skin is only registered once.

### AddSkinMode

Adds a skin mode (e.g. a transformation) to a character.

```lua
AddSkinMode("wiku", "powerup", true)  -- true = clothing shows on this mode
```

### AddSkinCollection

```lua
AddSkinCollection("vocaloid", "Vocaloid Collection")
```

---

## Prefabs

### AddPrefab / AddPrefabs

```lua
AddPrefab("wiku_wifi", "Wifi Router", "Wiku can pop out of any router you have placed.")
AddPrefab("wiku_pipebomb")  -- name is "Thingamabob" unless one is already set

AddPrefabs("wiku_beam_fx", "wiku_microphone", "wiku_golden_leek")
AddPrefabs({ "wiku_buffs", "wiku_phonograph" })
```

Adding the same prefab twice is ignored. A name or recipe description that's already set isn't overwritten unless you pass a new one.

### AddUpgradeType / AddRepairType

```lua
AddUpgradeType("leek_upgrade", "wiku_golden_leek")  -- gives the material an upgrader
AddRepairType("leek", "wiku_golden_leek")           -- gives the material a repairer
```

---

## Assets

| Function | Adds |
|---|---|
| `AddAnim(name, subfolder?)` | `anim/[subfolder/]name.zip` |
| `AddDynamic(name, dyn?, subfolder?)` | `anim/dynamic/[subfolder/]name.zip` + `.dyn` |
| `AddSoundBank(name, subfolder?)` | `sound/[subfolder/]name.fsb` |
| `AddEventBank(name, subfolder?)` | `sound/[subfolder/]name.fev` |
| `AddTex(tex, atlas?, inv?, subfolder?)` | `images/[inventoryimages/][subfolder/]tex.tex` + atlas `.xml` (dynamic, works on menus) |

Bulk versions take a list or one table:

```lua
AddAnims("wiku_pipebomb", "wiku_pipebomb_ground", "status_wiku")
AddSoundBanks("wiku_music", "wiku_voice", "wiku_sfx")
AddEventBanks("wiku")
```

---

## Inventory & scrapbook images

### AddInventoryAtlas

Registers a whole inventory atlas.

- Adds the `IMAGE`, `ATLAS` and `ATLAS_BUILD` (256) assets. `ATLAS_BUILD` is what lets drawable minisigns show your items.
- Every image inside the atlas is found automatically, so you don't need one `RegisterInventoryItemAtlas` per item.

```lua
AddInventoryAtlas("welina_items")
AddInventoryAtlas("welina_dyes")

-- also show these images in the scrapbook
AddInventoryAtlas("welina_scrapbookitems", { scrapbook = true })

-- explicitly register some images as well (.tex optional)
AddInventoryAtlas("wiku_items", { "wiku_leek", "record_wiku.tex" })

-- atlas in a subfolder: images/inventoryimages/songs/wiku_songs.xml
AddInventoryAtlas("wiku_songs", { subfolder = "songs" })
```

This replaces hand-written `GetInventoryItemAtlas_Internal` / `GetScrapbookIconAtlas_Internal` hooks.

### AddScrapbookAtlas

Same as above, but for scrapbook icons only.

```lua
AddScrapbookAtlas("welina_scrapbookitems")
```

### AddScrapbookItem

Named fields (recommended):

```lua
AddScrapbookItem({
	prefab = "wiku_leek",          -- must be in PrefabFiles (skipcheck = true to ignore)
	category = "item",             -- creature | item | food | giant | thing | POI (default item)
	subcat = "weapon",             -- created in STRINGS if the game lacks it (subcatname = "Weapons")
	description = "A trusty leek.",
	bank = "wiku_leek", build = "wiku_leek", anim = "idle",
	atlas = "wiku_items",          -- images/inventoryimages/<atlas>.xml (defaults to prefab)
	tex = "wiku_leek.tex",         -- defaults to <prefab>.tex
	weapondamage = 51,             -- or damage = 51
	weaponrange = 1,
	fuel = TUNING.MED_FUEL,        -- makes it burnable
	hide = { "swap_object" },      -- symbols to hide
	scale = 1,
	offset = { x = 0, y = 0 },     -- or { 0, 0 }
	deps = { "leeks" },
	food = { hunger = 25, health = 3, sanity = 5, foodtype = "VEGGIE", perish = TUNING.PERISH_MED, stacksize = 40 },
	data = { finiteuses = 100 },   -- any other raw scrapbook fields
})
```

Returns the entry table, so you can edit it afterwards. The positional form still works:

```lua
AddScrapbookItem(prefab, category, subcat, description, fuel, bank, build, anim, atlas,
                 hide, scale, damage, offset, deps, weaponrange, food)
```

### AddScrapbookEntries

Registers a table of ready-made entries (the `SCRAPBOOK_ITEMS` pattern):

```lua
AddScrapbookEntries({
	welina_catnip = { name = "welina_catnip", type = "item", tex = "welina_catnip.tex", ... },
})
```

---

## Crafting & trading

### AddRecipeFilter_2

Adds a crafting menu tab.

```lua
--                atlas         id             icon tex       label             images/<subfolder>/
AddRecipeFilter_2("wiku_items", "wikurecords", "record_wiku", "Wiku's Records", "inventoryimages")
```

### RegisterTraderItem

Sells an item at the Wandering Trader.

```lua
RegisterTraderItem({
	recipe_name = "wanderingtradershop_pipebomb",
	product = "wiku_pipebomb",
	ingredients = { Ingredient("goldnugget", 10) },
	min = 2, max = 50, limit = 8,
})

-- blueprint version
RegisterTraderItem({
	recipe_name = "wanderingtradershop_leek",
	product = "wiku_leek_blueprint",
	isblueprint = true,
	israre = true,           -- rare blueprint icon
	builder_tag = "wiku",    -- only this character can buy it
	recipestring = "Wiku has brought her leek but forgotten how to make one.",
	ingredients = { Ingredient("alterguardianhatshard", 1) },
})
```

Optional fields: `tech`, `islimited` (default `true`), `actionstr`, `sg_state`, `atlas`, `image`.

---

## Sounds & music

### AddPickupSound / AddPickupSounds

```lua
AddPickupSound("welina_catnip", fmodtable.sfx.item_pickup.catnip)

AddPickupSounds({
	welina_paintcan = fmodtable.sfx.item_pickup.paintcan,
	welina_dogtags  = fmodtable.sfx.item_pickup.dogtags,
	welina_collar   = fmodtable.sfx.item_pickup.collar,
	welina_cattoy   = fmodtable.sfx.item_pickup.cattoy,
})
```

### AddCharLobbyMusic

Plays music while the character is selected in the lobby.

```lua
AddCharLobbyMusic(fmodtable.characters.wiku.lobby, "wiku", true, 1)  -- music, prefab, (unused), volume

-- the "fade" parameter goes to 0.149 once the character is picked, and "isteto" goes to 0.149 when
-- the Teto skin is the one picked (or was the skin used last time while you only hover the character).
-- Backing out of the loadout panel ends the music.
AddCharLobbyMusic(fmodtable.characters.wiku.lobby, "wiku", true, 1, {
	picked = 0.149,
	skins = { ms_teto_kasane = "isteto" },
})
```

---

## Strings

### AddLocalizedStrings

Merges the player's language into `STRINGS` and falls back to `en`. Keyed tables merge; lists (like bios) are replaced.

```lua
AddLocalizedStrings({
	en = {
		CHARACTER_ABOUTME = { wiku = "WIKU" },
		CHARACTER_BIOS = {
			wiku = {
				{ title = "Birthday", desc = "August 31" },
			},
		},
	},
	zh = {
		CHARACTER_ABOUTME = { wiku = "WIKU" },
		CHARACTER_BIOS = { wiku = { { title = "生日", desc = "保密" } } },
	},
})
```

### Name / RecipeDesc

```lua
Name("wiku_leek", "Leek")
RecipeDesc("wiku_leek", "A trusty leek.")
```

### Describe / AddDescriptions

What characters say when they inspect something. `wilson`/`generic`, `maxwell`, `wigfrid` and `wx` map to the right speech tables.

```lua
Describe("wilson", "wiku_leek", "A leek. Obviously.")

-- one prefab, many characters (player prefabs use the GENERIC/ATTACKER/... table)
AddDescriptions("welina", {
	GENERIC = { GENERIC = "A weird phenomenon...", ATTACKER = "I'm starting to doubt you, %s." },
	WEBBER  = { GENERIC = "I hope you don't hate us, Ms.%s!" },
	willow  = { GENERIC = "Damn %s, you've got some style." },
})
```

---

## Sanity aura

### SetSanityAura

Adds or configures a sanity aura whose radius actually matters. You can use it in **prefab files**, because ArtiCore publishes it to GLOBAL.

```lua
SetSanityAura(inst, TUNING.SANITYAURA_TINY, 7.5)                 -- full strength inside 7.5 units
SetSanityAura(inst, -TUNING.SANITYAURA_MED, 10, "linear")        -- drains, fading out towards the edge
SetSanityAura(inst, TUNING.SANITYAURA_SMALL, nil, "inverse_square") -- the game's default behaviour
SetSanityAura(inst, function(inst, observer) return ... end, 8)  -- dynamic aura
```

| Falloff | Strength at distance d |
|---|---|
| `"flat"` (default) | 100% inside the radius, 0 outside |
| `"linear"` | 100% at the centre, fading to ~0 at the edge |
| `"inverse_square"` | aura / d², the game's default. About 11% at 3 units and 2% at 7.5, so a radius barely matters. |
| function | your own `fallofffn(inst, observer, distsq)`. The aura is divided by what it returns. |

The radius is clamped to 20, because the game only looks for auras within `TUNING.SANITY_AURA_SEACH_RANGE`.

---

## Starting items

```lua
-- modmain
AddStartingItems("welina", { "trinket_22" })
AddStartingItems("wiku", { "wiku_leek" }, { wiku_leek = "wiku_items" })  -- + select-screen icon atlas

-- scripts/prefabs/welina.lua
local start_inv = GetStartingInventory("welina")
```

Prefab files run in the global environment, so most ArtiCore functions aren't visible there. `GetStartingInventory` is the exception: ArtiCore publishes it to GLOBAL for you. `AddStartingItems` has to run in modmain, which runs before prefab files load.

---

## World & prefabs extras

| Function | What it does |
|---|---|
| `AddMapIcon(prefab, tex?, atlas?)` | Minimap icon from `images/map_icons/<tex>.tex`. |
| `AddPrefabLoot(prefab, item, chance?)` | Extra chance drop on any prefab with a lootdropper. |
| `AddCookerRecipes(foods, opts?)` | Adds a preparedfoods-style table to cookpot, portable and archive cookpot. `{ spiced = true }` also makes spiced versions; `cookers = {...}` picks the cookers. |

```lua
AddMapIcon("wiku_wifi")
AddPrefabLoot("catcoon", "welina_catnip", 0.1)
AddCookerRecipes(require("wiku_foods"), { spiced = true })
```

### AddDishes

Like `AddCookerRecipes`, but it first fills in names, cook pot art, cookbook icons and the other repeated fields.
Stats can come from one `{ HEALTH, HUNGER, SANITY, PERISH }` table.

```lua
AddDishes(require("wiku_foods"), {
    atlas = "wiku_fooditems", build = "wiku_cook_pot_food", flag = "wikufoods_moddish", spiced = true,
})
```

A dish in the food file:

```lua
wiku_burger = {
    recipe = {
        items = { goatmilk = 1 },              -- exact amounts of these prefabs
        tags = { meat = 2, veggie = 1 },       -- exact amounts of these food values
        atleast = { dairy = 1 },               -- this much of a food value or more
        without = { "monster", "inedible" },   -- none of these (food values or prefabs)
    },
    priority = 10, foodtype = FOODTYPE.MEAT, stats = TUNING.WIKU.BURGER,
    eatsound = "path/to/sound", eatsoundchance = 0.15,
    stacksize = 3,                             -- one cooking makes 3, like Jellybeans (default 1)
    cooktime = 40,                             -- seconds in a Crock Pot (default 10)
},
```

With `AddDishes`, `cooktime` is in **seconds** for a normal Crock Pot (the game's own multiplier form is
worked out for you). The Portable Crock Pot takes 0.8x as long, and spiced versions always use the game's
short spicing time. `AddCookerRecipes` still takes the game's multiplier.

`oneatenfn` and `eatsound` can be used together: your function runs first, then the sound. A spiced version of
a dish always comes out as 1, as in the base game.

Give a list of recipes (`recipe = { { ... }, { ... } }`) when there is more than one way to make a dish.
Use `test = function(cooker, names, tags) ... end` instead of `recipe` for anything the lists cannot say.

---

## Fonts & colours

```lua
AddFont("WIKU_TITLEFONT", "fonts/wiku_title.zip")  -- UI font, use as WIKU_TITLEFONT
HEX("#39C5BB")      -- { r, g, b, 1 }
HEX("#39C5BB80")    -- alpha from the hex
HEX("39C5BB", 0.5)  -- alpha override
```

## More assets

| Function | Adds |
|---|---|
| `AddSound(name, fev?, subfolder?)` | `.fsb` + `.fev` with the same name |
| `AddAtlasBuild(xml, res?)` | `ATLAS_BUILD` for minisigns (default 256) |

## Mod checks

```lua
if IsModEnabled(2812783478) then ... end   -- or "workshop-2812783478" / folder name
```

## Aliases

These names from the Welina copy of ArtiCore also work: `AddSoundPackage` (= `AddEventBank`), `AddDynamicAnim` (= `AddDynamic`), `AddScoreBadge` (= `AddScorebBadge`).

---

## UI & misc

| Function | What it does |
|---|---|
| `RGBA(r, g, b, a?)` | 0–255 colour to `{ r, g, b, a }` (0–1). Alpha defaults to 1. |
| `UIAnim_Talk(widget)` | Plays `dial_loop` on a UIAnim for 2–5 s, then `idle_loop`. |
| `HideMenuPanel()` | Hides the main menu MOTD background and banner. |
| `ShowRenderingAPI()` | Appends `(DX9)` / `(Vulkan)` to the build string (Windows only). |
| `GetRenderingAPI()` | Returns `"DX9"`, `"Vulkan"`, or `nil`. |
| `IsConsole()` | `true` on PS4 / Xbox One. |

## Debug

| Function | What it does |
|---|---|
| `ARTICORE_DEBUG = true` | Log every imported asset. |
| `ArticoreLog(...)` | Your own logging that respects `ARTICORE_DEBUG`. |
| `GetCurrentAnimation(ent?)` | Current animation of `ent` (default: entity under mouse, else player). Use from the console. |
| `DebugCharacters()` | Removes vanilla characters from selection for whitelisted user IDs. |

### c_switch: GTA V style character switch

Type this in the console (in **local** mode, not Remote):

```lua
c_switch("wilson")
c_switch("welina")   -- mod characters work too
```

The camera jumps up into the sky in three steps and the character swaps while the camera is up. It then drops back down onto the new character. The swap is the game's own seamless swap (the one Wonkey uses), so inventory, position, health, hunger and sanity carry over. The new character uses its own speech, like a fresh pick.

- **Admins only:** the server checks permissions. Clients can't use it on a server where they aren't admin.
- **Dedicated server console:** it swaps instantly with no camera. `c_switch("wilson", "PlayerName")` picks who to switch.
- **If the server never answers:** after a timeout the camera comes back down to your current character.

Tweak the effect in modmain:

```lua
ARTICORE_SWITCH.steps = {
	{ dist = 60, pitch = 55 },
	{ dist = 130, pitch = 72 },
	{ dist = 240, pitch = 88 },  -- top: straight down
}
ARTICORE_SWITCH.move_time = 0.35  -- seconds per jump
ARTICORE_SWITCH.hold_time = 0.3   -- pause between jumps
ARTICORE_SWITCH.sound = "dontstarve/..."  -- optional FMOD event played on each jump
```

---

## Full example

```lua
modimport("articore/articore_api")

Assets = {}
PrefabFiles = {}

AddCharacter({
	character = "wiku", name = "Wiku Hatsune", gender = "female",
	title = "The Virtual Singer", quote = "Oo ee oo",
	skindesc = "Wiku's Fascinating Appearance", survivability = "slim",
	hasvoidclothface = true, hasskins = true,
})
CharacterAbility("wiku", "Is Miku", "Brings her trusty leek")
AddCharacterStats("wiku", { health = 150, hunger = 150, sanity = 200 })
AddCharFont("wiku")

AddPrefabs("wiku_leek", "wiku_pipebomb", "wiku_microphone")
AddAnims("wiku_leek", "wiku_pipebomb", "wiku_pipebomb_ground")
AddSoundBanks("wiku_voice", "wiku_sfx")
AddEventBanks("wiku")

AddInventoryAtlas("wiku_items", { scrapbook = true })

AddCharacterSkin("wiku", "ms_teto_kasane", "The Virtual Idol", "...", "The drills don't spin!", true, false, false)
AddSkinCollection("vocaloid", "Vocaloid Collection")
```
