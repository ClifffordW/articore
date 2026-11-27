modimport("articore/articore_defines")

--[[
	ArtiCore API

	Every public function keeps its original name, parameter order and defaults,
	so existing calls work unchanged. Misspelled names are kept and get correctly
	spelled aliases (CharacterAbility, AddScoreboardBadge).
]]

-- ########## INTERNAL HELPERS ##########

local function EnsureAssets()
	Assets = Assets or {}
	return Assets
end

local function InsertAsset(...)
	table.insert(EnsureAssets(), Asset(...))
end

--- Adds a .tex (PKGREF) + .xml (DYNAMIC_ATLAS) pair.
local function InsertDynamicAtlas(path_no_ext)
	InsertAsset("PKGREF", path_no_ext .. ".tex")
	InsertAsset("DYNAMIC_ATLAS", path_no_ext .. ".xml")
end

local function InsertUnique(tbl, value)
	for _, v in ipairs(tbl) do
		if v == value then
			return false
		end
	end
	table.insert(tbl, value)
	return true
end

local function Quote(text)
	return '"' .. tostring(text or "") .. '"'
end

--- Set ARTICORE_DEBUG = true (before the calls) to print every imported asset.
ARTICORE_DEBUG = ARTICORE_DEBUG or false

function ArticoreLog(...)
	if ARTICORE_DEBUG then
		print("[ArtiCore]", ...)
	end
end

--- Lets list helpers take either varargs or a single table.
local function ArgList(...)
	local first = ...
	if select("#", ...) == 1 and type(first) == "table" then
		return first
	end
	return { ... }
end

-- ########## CHARACTER MANAGEMENT ##########

--- Adds a character with attributes and prefab options
--- @param character (string) Character's prefab name
--- @param name (string) Display name of the character
--- @param gender (string) Gender of the character
--- @param title (string) Title displayed in selection screen
--- @param quote (string) Character's unique quote
--- @param skindesc (string) Description of the default skin
--- @param map (string) Map icon identifier (unused, kept for compatibility)
--- @param speech (string) Speech file suffix (speech_<speech>.lua)
--- @param survivability (string) Slim or grim survivability rating
--- @param addprefabs (boolean) Whether to add a "_none" prefab
--- @param hasvoidclothface (boolean) Whether to add voidcloth face animation
--- @param hasskins (boolean) Whether to add a "_skins" prefab
---
--- Also accepts one table with the same field names:
---   AddCharacter({ character = "wiku", name = "Wiku Hatsune", gender = "female", ... })
function AddCharacter(
	character,
	name,
	gender,
	title,
	quote,
	skindesc,
	map,
	speech,
	survivability,
	addprefabs,
	hasvoidclothface,
	hasskins
)
	if type(character) == "table" then
		local o = character
		return AddCharacter(
			o.character or o.prefab,
			o.name,
			o.gender,
			o.title,
			o.quote,
			o.skindesc,
			o.map,
			o.speech,
			o.survivability,
			o.addprefabs,
			o.hasvoidclothface,
			o.hasskins
		)
	end

	AddPrefab(character)
	if addprefabs then
		AddPrefab(character .. "_none")
	end
	if hasskins then
		AddPrefab(character .. "_skins")
	end

	local atlases = {
		"images/saveslot_portraits/" .. character,
		"images/selectscreen_portraits/" .. character,
		"images/selectscreen_portraits/" .. character .. "_silho",
		"bigportraits/" .. character,
		"bigportraits/" .. character .. "_none",
		"images/map_icons/" .. character,
		"images/avatars/avatar_" .. character,
		"images/avatars/avatar_ghost_" .. character,
		"images/avatars/self_inspect_" .. character,
		"images/names_" .. character,
		"images/names_gold_" .. character,
	}
	for _, path in ipairs(atlases) do
		InsertDynamicAtlas(path)
	end

	if hasvoidclothface then
		InsertAsset("ANIM", "anim/" .. character .. "_voidclothhat.zip")
	end

	local upper = string.upper(character)
	STRINGS.CHARACTER_NAMES[character] = name
	STRINGS.CHARACTER_TITLES[character] = title
	STRINGS.CHARACTER_QUOTES[character] = Quote(quote)
	STRINGS.SKIN_DESCRIPTIONS[character .. "_none"] = skindesc
	STRINGS.SKIN_NAMES[character .. "_none"] = name
	STRINGS.CHARACTER_SURVIVABILITY[character] = survivability
	STRINGS.NAMES[upper] = name
	STRINGS.CHARACTERS[upper] = require("speech_" .. (speech or character))

	AddMinimapAtlas("images/map_icons/" .. character .. ".xml")

	AddModCharacter(character, gender, {
		{
			type = "ghost_skin",
			anim_bank = "ghost",
			idle_anim = "idle",
			scale = 0.75,
			offset = { 0, -25 },
		},
	})
end

--- Sets a character's ability description. Accepts any number of lines.
--- @param character (string) Character name
--- @param ... (string) Ability descriptions (empty / nil entries are skipped)
function CharacterAbillity(character, ...)
	local lines = {}
	for i = 1, select("#", ...) do
		local line = select(i, ...)
		if line and line ~= "" then
			table.insert(lines, "*" .. line)
		end
	end
	STRINGS.CHARACTER_DESCRIPTIONS[character] = table.concat(lines, "\n")
end
CharacterAbility = CharacterAbillity

--- @param character (string) Character name
--- @param text (string) About me text
function AddAboutMe(character, text)
	STRINGS.CHARACTER_ABOUTME[character] = text
end

--- Adds a custom character skin
--- @param character (string) Base character prefab
--- @param skin (string) Skin identifier
--- @param name (string) Skin name
--- @param description (string) Skin description
--- @param quote (string) Skin quote
--- @param modded (boolean) If true the skin id is used as-is, otherwise "<character>_<skin>"
--- @param dynamicskin (boolean) Should dynamic animations be used?
--- @param addprefabs (boolean) Should prefab be added?
function AddCharacterSkin(character, skin, name, description, quote, modded, dynamicskin, addprefabs)
	local charname = modded and skin or (character .. "_" .. skin)
	if addprefabs then
		AddPrefab(charname)
	end

	STRINGS.SKIN_NAMES[charname] = name
	STRINGS.SKIN_DESCRIPTIONS[charname] = description
	STRINGS.SKIN_QUOTES[charname] = Quote(quote)

	InsertDynamicAtlas("bigportraits/" .. skin)

	if dynamicskin then
		AddDynamic(charname)
	else
		AddAnim(charname)
	end

	local PREFAB_SKINS = GLOBAL.PREFAB_SKINS
	local SKIN_AFFINITY_INFO = GLOBAL.require("skin_affinity_info")

	PREFAB_SKINS[character] = PREFAB_SKINS[character] or {}
	SKIN_AFFINITY_INFO[character] = SKIN_AFFINITY_INFO[character] or {}

	-- Unique insert: modmain and modclientmain can both register the same skin.
	InsertUnique(PREFAB_SKINS[character], charname)
	InsertUnique(SKIN_AFFINITY_INFO[character], charname)
end

local registered_fonts = {}

--- Loads fonts/talkingfont_<prefab>.zip and makes it the prefab's talker font.
--- Also exposes the global TALKINGFONT_<PREFAB> = "talkingfont_<prefab>".
--- @param prefab (string) Character prefab name
function AddCharFont(prefab)
	if registered_fonts[prefab] then
		return
	end
	registered_fonts[prefab] = true

	local alias = "talkingfont_" .. prefab
	local global_name = "TALKINGFONT_" .. string.upper(prefab)
	local font_path = MODROOT .. "fonts/" .. alias .. ".zip"
	local font_prefab = prefab .. "_font"

	-- Declare the global without tripping strict.lua (thanks CarlZalph)
	GLOBAL.rawset(GLOBAL, global_name, alias)

	AddSimPostInit(function()
		if GLOBAL.TheNet:IsDedicated() then
			return -- servers never render text
		end
		local Sim = GLOBAL.TheSim
		Sim:UnloadFont(alias)
		Sim:UnloadPrefabs({ font_prefab })
		GLOBAL.RegisterPrefabs(GLOBAL.Prefab(font_prefab, function()
			return GLOBAL.CreateEntity()
		end, { Asset("FONT", font_path) }))
		Sim:LoadPrefabs({ font_prefab })
		Sim:LoadFont(font_path, alias)
		Sim:SetupFontFallbacks(alias, GLOBAL.DEFAULT_FALLBACK_TABLE_OUTLINE)
	end)

	AddPrefabPostInit(prefab, function(inst)
		if inst.components.talker then
			inst.components.talker.font = alias
		end
	end)
end

-- ########## SCRAPBOOK ##########

local SCRAPBOOK_TYPES = { creature = true, item = true, food = true, giant = true, thing = true, POI = true }

-- Named fields for AddScrapbookItem({ ... }) -> positional order
local SCRAPBOOK_ARGS = {
	"prefab", "category", "subcat", "description", "fuel", "bank", "build", "anim",
	"atlas", "hide", "scale", "damage", "offset", "deps", "weaponrange", "food",
}
local SCRAPBOOK_ALIASES = {
	type = "category", is_burnable = "fuel", symbolstohide = "hide", offsets = "offset", foodstuff = "food",
}

--- Adds an item to the scrapbook system.
---
--- Positional (original form):
---   AddScrapbookItem(prefab, category, subcat, description, fuel, bank, build, anim, atlas,
---                    hide, scale, damage, offset, deps, weaponrange, food)
---
--- Named fields (any order, skip what you don't need):
---   AddScrapbookItem({
---       prefab = "wiku_leek", category = "item", subcat = "weapon",
---       description = "A trusty leek.",
---       bank = "wiku_leek", build = "wiku_leek", anim = "idle",
---       atlas = "wiku_items",                 -- images/inventoryimages/<atlas>.xml
---       weapondamage = 51, weaponrange = 1,
---       food = { hunger = 25, health = 3, sanity = 5, foodtype = "VEGGIE", perish = TUNING.PERISH_MED, stacksize = 40 },
---       data = { finiteuses = 100 },          -- any extra raw scrapbook fields
---   })
---
--- @param prefab (string|table) Prefab name, or a table of named fields.
--- @param category (string|nil) creature, item, food, giant, thing or POI (defaults to "item").
--- @param subcat (string|nil) Subcategory. Shown name is created if the game lacks one.
--- @param description (string|nil) Scrapbook text. Defaults to "PLACEHOLDER".
--- @param fuel (number|nil) Fuel value; makes the item burnable if provided.
--- @param bank (string) Animation bank.
--- @param build (string) Animation build.
--- @param anim (string|nil) Animation to play (defaults to "idle").
--- @param atlas (string|nil) images/inventoryimages/<atlas>.xml (defaults to prefab).
--- @param hide (table|nil) Symbols to hide.
--- @param scale (number|nil) Display scale (defaults to 1).
--- @param damage (number|table|nil) Damage, or { value, true } for weapon damage.
--- @param offset (table|nil) { x, y } animation offset.
--- @param deps (table|nil) Related prefabs.
--- @param weaponrange (number|nil) Weapon range.
--- @param food (table|nil) { stacksize, hunger, health, sanity, foodtype, perishable } or the same as named fields.
--- @return (table|nil) The scrapbook entry (edit it further if needed), or nil if skipped.
function AddScrapbookItem(prefab, ...)
	local o
	if type(prefab) == "table" then
		o = {}
		for k, v in pairs(prefab) do
			o[SCRAPBOOK_ALIASES[k] or k] = v
		end
	else
		o = {}
		local args = { prefab, ... }
		for i, field in ipairs(SCRAPBOOK_ARGS) do
			o[field] = args[i]
		end
	end
	prefab = o.prefab

	-- The prefab must come from one of this mod's prefab files.
	if PrefabFiles and not o.skipcheck then
		local found = false
		for _, file in pairs(PrefabFiles) do
			if type(file) == "string" and string.find(file, prefab, 1, true) then
				found = true
				break
			end
		end
		if not found then
			print("[ArtiCore] AddScrapbookItem: no prefab file for " .. tostring(prefab) .. " (pass skipcheck = true to ignore)")
			return
		end
	end

	local category = SCRAPBOOK_TYPES[o.category] and o.category or "item"
	local subcat = (o.subcat ~= nil and o.subcat ~= "") and o.subcat or nil
	local key = string.upper(prefab)
	local food = o.food or {}
	local offset = o.offset or {}

	STRINGS.SCRAPBOOK.SPECIALINFO[key] = o.description or "PLACEHOLDER"

	local entry = {
		name = prefab,
		prefab = prefab,
		tex = o.tex or (prefab .. ".tex"),
		type = category,
		subcat = subcat,
		fueltype = o.fuel and "BURNABLE" or nil,
		fuelvalue = o.fuel,
		burnable = o.fuel ~= nil,
		build = o.build,
		bank = o.bank,
		anim = o.anim or "idle",
		specialinfo = key,
		hidesymbol = o.hide,
		scale = o.scale or 1,
		weaponrange = o.weaponrange,
		animoffsetx = offset[1] or offset.x or 0,
		animoffsety = offset[2] or offset.y or 0,
		deps = o.deps or {},
		notes = {},
		stacksize = food[1] or food.stacksize,
		hungervalue = food[2] or food.hunger,
		healthvalue = food[3] or food.health,
		sanityvalue = food[4] or food.sanity,
		foodtype = food[5] or food.foodtype,
		perishable = food[6] or food.perish or food.perishable,
	}

	local damage = o.damage
	if type(damage) == "table" then
		if damage[2] == true then
			entry.weapondamage = damage[1]
		else
			entry.damage = damage[1]
		end
	else
		entry.damage = damage
	end
	if o.weapondamage then
		entry.weapondamage = o.weapondamage
	end

	for k, v in pairs(o.data or {}) do
		entry[k] = v
	end

	-- Create the subcategory name if the game doesn't have one
	if subcat and STRINGS.SCRAPBOOK.SUBCATS[string.upper(subcat)] == nil then
		STRINGS.SCRAPBOOK.SUBCATS[string.upper(subcat)] = o.subcatname or subcat
	end

	local atlas_path = softresolvefilepath("images/inventoryimages/" .. (o.atlas or prefab) .. ".xml")
	if atlas_path then
		RegisterScrapbookIconAtlas(atlas_path, entry.tex)
	else
		print("[ArtiCore] AddScrapbookItem: atlas not found for " .. prefab .. " (icon may be missing)")
	end

	require("scrapbook_prefabs")[prefab] = true
	require("screens/redux/scrapbookdata")[prefab] = entry
	return entry
end

-- ########## CRAFTING ##########

--- Adds a crafting menu filter.
--- @param atlas (string) Atlas name (without .xml)
--- @param name (string) Internal filter name (uppercased)
--- @param tex (string|nil) Icon tex (without .tex, defaults to atlas)
--- @param filtername (string|nil) Name shown in the crafting menu
--- @param custompath (string|nil) Subfolder of images/, e.g. "inventoryimages"
function AddRecipeFilter_2(atlas, name, tex, filtername, custompath)
	local atlas_path = custompath and ("images/" .. custompath .. "/" .. atlas .. ".xml") or ("images/" .. atlas .. ".xml")
	name = name and string.upper(name)

	AddRecipeFilter({
		name = name,
		atlas = function()
			return resolvefilepath(atlas_path)
		end,
		image = (tex or atlas) .. ".tex",
	})

	if name then
		STRINGS.UI.CRAFTING_FILTERS[name] = filtername
	end
end

-- All trader wares share one RerollWares hook instead of one per item.
local trader_wares = {}
local trader_hooked = false

local function HookWanderingTrader()
	if trader_hooked then
		return
	end
	trader_hooked = true

	AddPrefabPostInit("wanderingtrader", function(inst)
		if not TheWorld.ismastersim then
			return
		end

		local old_reroll = inst.RerollWares or function() end
		inst.RerollWares = function(inst, ...)
			old_reroll(inst, ...)
			if inst.AddWares then
				inst:AddWares(trader_wares)
			end
			if inst.AddPrototyper then
				inst:AddPrototyper()
			end
		end

		inst:DoTaskInTime(0.5, function()
			inst:RerollWares()
		end)
	end)
end

--- Sells an item at the Wandering Trader.
--- @param data (table) {
---   recipe_name, product, ingredients, tech?, islimited?, actionstr?, sg_state?,
---   builder_tag?, atlas?, image?, isblueprint?, israre?, recipestring?, min?, max?, limit? }
function RegisterTraderItem(data)
	if AllRecipes and AllRecipes[data.recipe_name] then
		print("Recipe " .. data.recipe_name .. " already exists")
		return
	end

	if data.isblueprint == true then
		local base_product = string.gsub(data.product, "_blueprint", "")
		local upper_product = string.upper(data.product)

		STRINGS.NAMES[upper_product] = (STRINGS.NAMES[string.upper(base_product)] or base_product) .. " Blueprint"
		data.atlas = "images/inventoryimages.xml"
		data.image = data.israre and "blueprint_rare.tex" or "blueprint.tex"

		if data.recipestring then
			STRINGS.RECIPE_DESC[upper_product] = data.recipestring
		end
	end

	AddRecipe2(data.recipe_name, data.ingredients, data.tech or TECH.LOST, {
		limitedamount = data.islimited ~= false, -- default true; explicit false now respected
		nounlock = true,
		actionstr = data.actionstr or "WANDERINGTRADERSHOP",
		sg_state = data.sg_state or "give",
		product = data.product,
		atlas = data.atlas,
		image = data.image,
		builder_tag = data.builder_tag,
	})

	trader_wares[data.product] = {
		recipe = data.recipe_name,
		min = data.min or 1,
		max = data.max or 1,
		limit = data.limit or 1,
	}

	HookWanderingTrader()
end

-- ########## LOBBY ##########

--- Plays music on the lobby screen while this character is selected.
--- @param music (string) FMOD event path
--- @param prefab (string) Character prefab name
--- @param hasreverb (boolean) Unused, kept for compatibility
--- @param volume (number|nil) Volume (defaults to 1)
--- @param opts (table|nil) { picked = 0.1, skins = { skin_name = "parameter" } }
---        picked: value the "fade" parameter fades to once the player has picked the character (default 0.1)
---        skins:  FMOD parameters that go to the same value when that skin is the one picked, and back
---                to 0 otherwise (e.g. { ms_teto_kasane = "isteto" })
function AddCharLobbyMusic(music, prefab, hasreverb, volume, opts)
	opts = opts or {}
	local picked = opts.picked or 0.1
	if not music then
		return
	end
	volume = volume or 1
	local handle = "characterselect_" .. prefab

	AddClassPostConstruct("screens/redux/lobbyscreen", function(self)
		local FrontEnd = GLOBAL.TheFrontEnd
		if not FrontEnd then
			return
		end
		local swapped_override = false
		local last_panel = 0

		local old_OnUpdate = self.OnUpdate
		self.OnUpdate = function(self, ...)
			local ret = { old_OnUpdate(self, ...) }
			local sound = FrontEnd:GetSound()

			local scroll_list = self.panel and self.panel.character_scroll_list
			if scroll_list then
				if scroll_list:GetCharacter() == prefab then
					if not sound:PlayingSound(handle) then
						sound:PlaySound(music, handle)
					end
					sound:SetVolume(handle, volume)
				elseif sound:PlayingSound(handle) then
					sound:SetVolume(handle, 0)
				end
			end

			-- backing out of the loadout panel ends the music (hovering the character again starts it fresh)
			if last_panel == 2 and self.current_panel_index ~= 2 then
				sound:KillSound(handle)
			end
			last_panel = self.current_panel_index

			local playing = sound:PlayingSound(handle)
			if playing and self.current_panel_index == 2 then
				sound:SetParameter(handle, "reverb", 0)
				sound:SetParameter(handle, "fade", picked)
			else
				sound:SetParameter(handle, "reverb", 0.02)
				sound:SetParameter(handle, "fade", 0)
			end

			-- the skin drives its own parameter (e.g. isteto): the one being picked in the loadout panel, or, while
			-- hovering the character, the skin used last time (remembered by the profile)
			if playing and opts.skins ~= nil then
				local base
				local loadout = self.panel and self.panel.loadout
				if self.current_panel_index == 2 and loadout and loadout.selected_skins then
					base = loadout.selected_skins.base
				else
					local ok, skins = pcall(function() return GLOBAL.Profile:GetSkinsForCharacter(prefab) end)
					base = ok and type(skins) == "table" and skins.base or nil
				end
				for skin, parameter in pairs(opts.skins) do
					sound:SetParameter(handle, parameter, (base == skin) and picked or 0)
				end
			end

			if playing and self.overrideskinparameter and not swapped_override then
				swapped_override = true
				sound:SetParameter(handle, self.overrideskinparameter, 0.1)
			end

			return unpack(ret)
		end

		local old_StopLobbyMusic = self.StopLobbyMusic
		self.StopLobbyMusic = function(self, ...)
			local ret = { old_StopLobbyMusic(self, ...) }
			FrontEnd:GetSound():KillSound(handle)
			return unpack(ret)
		end
	end)
end

-- ########## SKINS ##########

--- Defines a new skin mode for a character
--- @param name (string) Character name
--- @param mode1 (string) Skin mode identifier
--- @param hasclothing (boolean) Does this skin mode support clothing?
function AddSkinMode(name, mode1, hasclothing)
	if not mode1 then
		return
	end

	local modes = GLOBAL.MODCHARACTERMODES
	modes[name] = modes[name] or {}
	table.insert(modes[name], 1, { type = mode1, play_emotes = true })

	if hasclothing then
		InsertUnique(GLOBAL.SKIN_TYPES_THAT_RECEIVE_CLOTHING, mode1)
	end
end

--- @param character (string) Collection id
--- @param name (string) Display name
function AddSkinCollection(character, name)
	STRINGS.SKIN_TAG_CATEGORIES.COLLECTION[string.upper(character)] = name
end

-- ########## ASSET MANAGEMENT ##########

local function SubPath(base, subfolder)
	return subfolder and (base .. subfolder .. "/") or base
end

--- Adds an animation asset with subfolder support
--- @param anim (string) Name of the animation asset (without extension)
--- @param subfolder (string|nil) Subfolder path (optional)
function AddAnim(anim, subfolder)
	local path = SubPath("anim/", subfolder)
	InsertAsset("ANIM", path .. anim .. ".zip")
	ArticoreLog("Imported animation: " .. path .. anim .. ".zip")
end

--- Adds a sound bank with subfolder support
--- @param sound (string) Name of the .fsb (without extension)
--- @param subfolder (string|nil) Subfolder path (optional)
function AddSoundBank(sound, subfolder)
	InsertAsset("SOUND", SubPath("sound/", subfolder) .. sound .. ".fsb")
end

--- Adds a sound event bank with subfolder support
--- @param soundpkg (string) Name of the .fev (without extension)
--- @param subfolder (string|nil) Subfolder path (optional)
function AddEventBank(soundpkg, subfolder)
	InsertAsset("SOUNDPACKAGE", SubPath("sound/", subfolder) .. soundpkg .. ".fev")
end

--- Adds a dynamic animation asset with subfolder support
--- @param anim (string) Name of the dynamic animation asset
--- @param dynamic (string|nil) .dyn name (defaults to anim)
--- @param subfolder (string|nil) Subfolder path (optional)
function AddDynamic(anim, dynamic, subfolder)
	local path = SubPath("anim/dynamic/", subfolder)
	dynamic = dynamic or anim
	InsertAsset("DYNAMIC_ANIM", path .. anim .. ".zip")
	InsertAsset("PKGREF", path .. dynamic .. ".dyn")
	ArticoreLog("Imported dynamic animation: " .. path .. anim .. ".zip and " .. dynamic .. ".dyn")
end

--- Adds a texture asset with subfolder support
--- @param tex (string) Name of the texture asset (without extension)
--- @param atlas (string|nil) Atlas name (defaults to tex)
--- @param inv (boolean) Inventory image (images/inventoryimages/ + ATLAS_BUILD)
--- @param subfolder (string|nil) Subfolder path (optional)
function AddTex(tex, atlas, inv, subfolder)
	atlas = atlas or tex
	local path = SubPath(inv and "images/inventoryimages/" or "images/", subfolder)

	InsertAsset("PKGREF", path .. tex .. ".tex")
	InsertAsset("DYNAMIC_ATLAS", path .. atlas .. ".xml")
	if inv then
		InsertAsset("ATLAS_BUILD", path .. atlas .. ".xml", 256)
	end

	ArticoreLog("Imported texture: " .. path .. tex .. ".tex and " .. atlas .. ".xml")
end

-- ########## BULK HELPERS ##########
-- Each takes varargs or one table: AddPrefabs("a", "b") / AddPrefabs({ "a", "b" })

function AddPrefabs(...)
	for _, v in ipairs(ArgList(...)) do
		AddPrefab(v)
	end
end

function AddAnims(...)
	for _, v in ipairs(ArgList(...)) do
		AddAnim(v)
	end
end

function AddSoundBanks(...)
	for _, v in ipairs(ArgList(...)) do
		AddSoundBank(v)
	end
end

function AddEventBanks(...)
	for _, v in ipairs(ArgList(...)) do
		AddEventBank(v)
	end
end

-- ########## INVENTORY / SCRAPBOOK ATLASES ##########
-- Atlases registered here are looked up with TheSim:AtlasContains, so every
-- image inside them works without one RegisterInventoryItemAtlas per item
-- (including on drawable minisigns, which is what needs ATLAS_BUILD).

local inventory_atlases = {}
local scrapbook_atlases = {}

local function FindAtlas(list, imagename)
	local Sim = GLOBAL.TheSim
	for _, atlas in ipairs(list) do
		if Sim:AtlasContains(atlas, imagename) then
			return atlas
		end
	end
end

local inventory_hooked = false
local function HookInventoryAtlasLookup()
	if inventory_hooked then
		return
	end
	inventory_hooked = true

	local old = GLOBAL.GetInventoryItemAtlas_Internal
	GLOBAL.GetInventoryItemAtlas_Internal = function(imagename, ...)
		return FindAtlas(inventory_atlases, imagename) or old(imagename, ...)
	end
end

local scrapbook_hooked = false
local function HookScrapbookAtlasLookup()
	if scrapbook_hooked then
		return
	end
	scrapbook_hooked = true

	local old = GLOBAL.GetScrapbookIconAtlas_Internal
	GLOBAL.GetScrapbookIconAtlas_Internal = function(imagename, ...)
		return FindAtlas(scrapbook_atlases, imagename) or old(imagename, ...)
	end
end

local function AtlasPath(atlas, subfolder)
	return SubPath("images/inventoryimages/", subfolder) .. atlas .. ".xml"
end

--- Registers a whole inventory atlas: adds IMAGE + ATLAS + ATLAS_BUILD assets
--- and makes every image inside it resolve automatically.
--- @param atlas (string) images/inventoryimages/<atlas>.xml (without .xml)
--- @param opts (table|nil) { subfolder = "...", scrapbook = true } or a list of
---        image names to also RegisterInventoryItemAtlas explicitly
function AddInventoryAtlas(atlas, opts)
	opts = opts or {}
	local xml = AtlasPath(atlas, opts.subfolder)
	local tex = xml:gsub("%.xml$", ".tex")

	InsertAsset("IMAGE", tex)
	InsertAsset("ATLAS", xml)
	InsertAsset("ATLAS_BUILD", xml, 256)

	local resolved = resolvefilepath(xml)
	InsertUnique(inventory_atlases, resolved)
	HookInventoryAtlasLookup()

	for _, image in ipairs(opts) do
		RegisterInventoryItemAtlas(xml, image:find("%.tex$") and image or (image .. ".tex"))
	end

	if opts.scrapbook then
		InsertUnique(scrapbook_atlases, resolved)
		HookScrapbookAtlasLookup()
	end

	ArticoreLog("Imported inventory atlas: " .. xml)
	return resolved
end

--- Makes every image in an atlas resolve as a scrapbook icon.
--- @param atlas (string) images/inventoryimages/<atlas>.xml (without .xml)
--- @param subfolder (string|nil) Subfolder path (optional)
function AddScrapbookAtlas(atlas, subfolder)
	local xml = AtlasPath(atlas, subfolder)
	InsertAsset("IMAGE", (xml:gsub("%.xml$", ".tex")))
	InsertAsset("ATLAS", xml)

	local resolved = resolvefilepath(xml)
	InsertUnique(scrapbook_atlases, resolved)
	HookScrapbookAtlasLookup()
	return resolved
end

-- ########## SOUNDS ##########

--- Sets the sound played when a prefab is picked up.
--- @param prefab (string) Prefab name
--- @param sound (string) FMOD event path
function AddPickupSound(prefab, sound)
	GLOBAL.PICKUPSOUNDS[prefab] = sound
end

--- @param sounds (table) { prefab = sound, ... }
function AddPickupSounds(sounds)
	for prefab, sound in pairs(sounds) do
		AddPickupSound(prefab, sound)
	end
end

-- ########## STATS / STRINGS ##########

--- Sets TUNING.<PREFAB>_<STAT> from mod config (same key name), falling back
--- to the given default.
---   AddCharacterStats("wiku", { health = 150, hunger = 150, sanity = 200 })
---   -> TUNING.WIKU_HEALTH = GetModConfigData("WIKU_HEALTH") or 150, ...
--- @param prefab (string) Character prefab
--- @param stats (table|nil) { stat = default }; defaults to health/hunger/sanity from config only
function AddCharacterStats(prefab, stats)
	stats = stats or { health = false, hunger = false, sanity = false }
	local prefix = string.upper(prefab) .. "_"

	for stat, default in pairs(stats) do
		local key = prefix .. string.upper(stat)
		local value = GetModConfigData(key)
		if value == nil and default ~= false then
			value = default
		end
		TUNING[key] = value
	end
end

local function MergeStrings(target, source)
	for k, v in pairs(source) do
		-- Lists (e.g. CHARACTER_BIOS entries) replace; keyed tables merge.
		if type(v) == "table" and v[1] == nil and type(target[k]) == "table" then
			MergeStrings(target[k], v)
		else
			target[k] = v
		end
	end
end

--- Merges the strings for the current language into STRINGS (falls back to `en`).
---   AddLocalizedStrings({ en = { CHARACTER_ABOUTME = { wiku = "..." } }, zh = { ... } })
--- @param lookups (table) { [lang] = { STRINGS subtree } }
--- @param fallback (string|nil) Fallback language (defaults to "en")
function AddLocalizedStrings(lookups, fallback)
	local translator = GLOBAL.LanguageTranslator
	local lang = translator and translator.defaultlang
	local strings = (lang and lookups[lang]) or lookups[fallback or "en"]
	if strings then
		MergeStrings(STRINGS, strings)
	end
end

-- ########## NAMES / DESCRIPTIONS ##########

--- STRINGS.NAMES[PREFAB] = name
function Name(prefab, name)
	STRINGS.NAMES[string.upper(prefab)] = name
end

--- STRINGS.RECIPE_DESC[PREFAB] = text
function RecipeDesc(prefab, text)
	STRINGS.RECIPE_DESC[string.upper(prefab)] = text
end

-- Common names that differ from the speech table key
local SPEECH_KEYS = {
	wilson = "GENERIC",
	generic = "GENERIC",
	maxwell = "WAXWELL",
	wigfrid = "WATHGRITHR",
	wx = "WX78",
}

local function SpeechKey(character)
	local lower = string.lower(character or "generic")
	return SPEECH_KEYS[lower] or string.upper(lower)
end

--- Sets what a character says when inspecting a prefab.
--- `text` can be a string or a table (e.g. players: { GENERIC, ATTACKER, MURDERER, REVIVER, GHOST, FIRESTARTER }).
---   Describe("wilson", "wiku_leek", "A leek. Obviously.")
--- @param character (string) wilson/generic, webber, maxwell, wx78, your own character...
--- @param prefab (string) Prefab being inspected
--- @param text (string|table) Description
function Describe(character, prefab, text)
	local speech = STRINGS.CHARACTERS[SpeechKey(character)]
	if not speech then
		print("[ArtiCore] Describe: no speech table for " .. tostring(character))
		return
	end
	speech.DESCRIBE = speech.DESCRIBE or {}
	speech.DESCRIBE[string.upper(prefab)] = text
end

--- Sets one prefab's description for many characters at once.
---   AddDescriptions("welina", {
---       GENERIC = { GENERIC = "...", ATTACKER = "...", ... },
---       WEBBER  = { GENERIC = "...", ... },
---   })
--- @param prefab (string) Prefab being inspected
--- @param descriptions (table) { [character] = string|table }
function AddDescriptions(prefab, descriptions)
	for character, text in pairs(descriptions) do
		Describe(character, prefab, text)
	end
end

-- ########## STARTING ITEMS ##########

--- Sets a character's starting inventory (all game modes use DEFAULT unless overridden).
---   AddStartingItems("welina", { "trinket_22" })
---   AddStartingItems("wiku", { "wiku_leek" }, { wiku_leek = "wiku_items" })
--- @param character (string) Character prefab
--- @param items (table) List of prefabs (repeat a prefab for multiples)
--- @param images (table|nil) { [prefab] = inventory atlas name } for the select-screen icons
function AddStartingItems(character, items, images)
	TUNING.GAMEMODE_STARTING_ITEMS.DEFAULT[string.upper(character)] = items

	for prefab, atlas in pairs(images or {}) do
		TUNING.STARTING_ITEM_IMAGE_OVERRIDE[prefab] = {
			atlas = "images/inventoryimages/" .. atlas .. ".xml",
			image = prefab .. ".tex",
		}
	end
end

--- Builds the start_inv table a character prefab passes to MakePlayerCharacter.
--- Use inside the character prefab file:
---   local start_inv = GetStartingInventory("welina")
--- @param character (string) Character prefab
function GetStartingInventory(character)
	local key = string.upper(character)
	local start_inv = {}
	for mode, lists in pairs(GLOBAL.TUNING.GAMEMODE_STARTING_ITEMS) do
		start_inv[string.lower(mode)] = lists[key]
	end
	return start_inv
end

-- Prefab files run in the global environment, not the mod environment,
-- so publish this one to GLOBAL (rawset avoids strict.lua's undeclared-global error).
-- If several mods define it, they're identical, so the first one wins.
if GLOBAL.rawget(GLOBAL, "GetStartingInventory") == nil then
	GLOBAL.rawset(GLOBAL, "GetStartingInventory", GetStartingInventory)
end

-- ########## WORLD / PREFAB EXTRAS ##########

--- Shows a minimap icon for a prefab (images/map_icons/<tex>.tex).
--- @param prefab (string) Prefab
--- @param tex (string|nil) Icon name (defaults to prefab)
--- @param atlas (string|nil) Atlas name (defaults to tex)
function AddMapIcon(prefab, tex, atlas)
	tex = tex or prefab
	atlas = atlas or tex
	local xml = "images/map_icons/" .. atlas .. ".xml"

	InsertAsset("IMAGE", "images/map_icons/" .. tex .. ".tex")
	InsertAsset("ATLAS", xml)
	AddMinimapAtlas(xml)

	AddPrefabPostInit(prefab, function(inst)
		if inst.MiniMapEntity == nil then
			inst.entity:AddMiniMapEntity()
		end
		inst.MiniMapEntity:SetIcon(tex .. ".tex")
	end)
end

--- Adds an extra chance drop to a prefab's loot.
--- @param prefab (string) Prefab that drops it
--- @param item (string) Dropped prefab
--- @param chance (number|nil) 0-1 (defaults to 1)
function AddPrefabLoot(prefab, item, chance)
	AddPrefabPostInit(prefab, function(inst)
		if not TheWorld.ismastersim then
			return
		end
		if inst.components.lootdropper then
			inst.components.lootdropper:AddChanceLoot(item, chance or 1)
		end
	end)
end

--- Registers a table of prepared foods in the cook pots.
---   AddCookerRecipes(require("wiku_foods"))
---   AddCookerRecipes(require("wiku_foods"), { spiced = true })
--- @param foods (table) { [name] = recipe data } as in preparedfoods.lua
--- @param opts (table|nil) { cookers = {...}, spiced = true }
function AddCookerRecipes(foods, opts)
	opts = opts or {}
	local cookers = opts.cookers or { "cookpot", "portablecookpot", "archive_cookpot" }
	local PreparedFoods = require("preparedfoods")

	for name, data in pairs(foods) do
		for _, cooker in ipairs(cookers) do
			AddCookerRecipe(cooker, data)
		end
		PreparedFoods[name] = data
	end

	if opts.spiced then
		local SpicedFoods = require("spicedfoods")
		GLOBAL.GenerateSpicedFoods(foods)
		for _, data in pairs(SpicedFoods) do
			if data.basename and foods[data.basename] then
				AddCookerRecipe("portablespicer", data)
			end
		end
	end
end

--- Builds a cook pot test from a plain list of ingredients, or from several such lists (any one of them works).
local function RecipeTest(recipe)
	if recipe[1] ~= nil then
		local tests = {}
		for i, alternative in ipairs(recipe) do
			tests[i] = RecipeTest(alternative)
		end
		return function(cooker, names, tags)
			for _, test in ipairs(tests) do
				if test(cooker, names, tags) then
					return true
				end
			end
			return false
		end
	end
	return function(cooker, names, tags)
		for name, amount in pairs(recipe.items or {}) do
			if (names[name] or 0) ~= amount then
				return false
			end
		end
		for tag, amount in pairs(recipe.tags or {}) do
			if (tags[tag] or 0) ~= amount then
				return false
			end
		end
		for tag, amount in pairs(recipe.atleast or {}) do
			if (tags[tag] or 0) < amount then
				return false
			end
		end
		for _, banned in ipairs(recipe.without or {}) do
			if tags[banned] or names[banned] then
				return false
			end
		end
		return true
	end
end

--- Adds dishes: fills in everything that is the same for every cook pot dish, then registers them in the cook
--- pots. A food file only has to say what makes each dish different:
---   -- scripts/my_foods.lua
---   return {
---       wiku_burger = {
---           recipe = {                                     -- which ingredients make it
---               items = { goatmilk = 1 },                  -- exact amounts of these prefabs
---               tags = { meat = 2, veggie = 1 },           -- exact amounts of these food values
---               atleast = { meat = 1.5 },                  -- this much of a food value or more
---               without = { "monster", "inedible" },       -- none of these (food values or prefabs)
---           },                                             -- (or write your own test = function(...) end)
---           eatsound = "path/to/sound", eatsoundchance = 0.15, -- optional, works together with oneatenfn
---           stacksize = 3,                                 -- optional, how many one cooking makes (like Jellybeans)
---           priority = 10, foodtype = FOODTYPE.MEAT,
---           stats = TUNING.WIKU.BURGER,                    -- { HEALTH, HUNGER, SANITY, PERISH }
---           temperature = 5, potlevel = "mid",
---           cooktime = 40,                                 -- SECONDS in a Crock Pot (default 10); the portable
---                                                          -- pot is faster (0.8x), spicing has its own time
---       },
---   }
---   -- modmain
---   AddDishes(require("my_foods"), { atlas = "wiku_fooditems", build = "wiku_cook_pot_food", spiced = true })
--- The table is filled in place, so a prefab file that requires the same foods sees the finished dishes.
--- Anything set on a dish itself wins over the defaults.
--- @param foods (table) { [name] = dish }
--- @param opts (table|nil) { atlas = inventory atlas with <dish>.tex (cookbook icon),
---                           build = anim build with a symbol per dish, bank = anim bank,
---                           flag = field set to true on every dish, cookers = {...}, spiced = true }
function AddDishes(foods, opts)
	opts = opts or {}
	local function Default(data, key, value)
		if data[key] == nil then
			data[key] = value
		end
	end

	for name, data in pairs(foods) do
		if data.test == nil and data.recipe ~= nil then
			data.test = RecipeTest(data.recipe)
			data.recipe = nil
		end
		assert(data.test ~= nil, "AddDishes: dish " .. name .. " needs a recipe or a test function")

		-- a sound the eater may make after eating it (after the dish's own oneatenfn, if it has one)
		if data.eatsound ~= nil then
			local sound, chance, own = data.eatsound, data.eatsoundchance or 1, data.oneatenfn
			data.eatsound = nil -- (built once, even if the same table is added again)
			data.oneatenfn = function(inst, eater, ...)
				if own ~= nil then
					own(inst, eater, ...)
				end
				eater:DoTaskInTime(0.1, function()
					if eater:IsValid() and eater.SoundEmitter ~= nil and math.random() < chance then
						eater.SoundEmitter:PlaySound(sound)
					end
				end)
			end
		end

		local stats = data.stats
		if stats ~= nil then
			Default(data, "health", stats.HEALTH)
			Default(data, "hunger", stats.HUNGER)
			Default(data, "sanity", stats.SANITY)
			Default(data, "perishtime", stats.PERISH)
			data.stats = nil
		end

		data.name = name
		Default(data, "weight", 10)
		Default(data, "priority", 1)
		-- cooktime is written in SECONDS here; the game wants it as a multiple of its base cook time (20 s)
		if not data.articore_cooktime_set then
			data.articore_cooktime_set = true -- (converted once, even if the same table is added again)
			data.cooktime = (data.cooktime or 10) / TUNING.BASE_COOK_TIME
		end
		Default(data, "isdrink", false)
		Default(data, "floater", { "small", 0.1, 0.8 })
		Default(data, "overridebuild", opts.build or "cook_pot_food")
		Default(data, "overridebank", opts.bank or "cook_pot_food")
		Default(data, "overridesymbolname", name)
		if data.temperature ~= nil then
			Default(data, "temperatureduration", TUNING.FOOD_TEMP_AVERAGE)
		end
		if opts.atlas ~= nil then
			Default(data, "cookbook_atlas", resolvefilepath("images/inventoryimages/" .. opts.atlas .. ".xml"))
		end
		Default(data, "cookbook_tex", name .. ".tex")
		if opts.flag ~= nil then
			data[opts.flag] = true
		end
	end

	AddCookerRecipes(foods, opts)
	return foods
end

--- Adds a table of ready-made scrapbook entries ({ [prefab] = data }).
--- @param entries (table)
function AddScrapbookEntries(entries)
	local scrapbook_prefabs = require("scrapbook_prefabs")
	local scrapbookdata = require("screens/redux/scrapbookdata")
	for prefab, data in pairs(entries) do
		scrapbook_prefabs[prefab] = true
		scrapbookdata[prefab] = data
	end
end

-- ########## MORE ASSETS ##########

--- Adds a .fsb + .fev pair (same name unless soundpkg is given).
--- @param sound (string) .fsb name
--- @param soundpkg (string|nil) .fev name (defaults to sound)
--- @param subfolder (string|nil) Subfolder path (optional)
function AddSound(sound, soundpkg, subfolder)
	AddSoundBank(sound, subfolder)
	AddEventBank(soundpkg or sound, subfolder)
end

--- Adds an ATLAS_BUILD so items in the atlas can be drawn on minisigns.
--- @param xml (string) Full path, e.g. "images/inventoryimages/wiku_items.xml"
--- @param resolution (number|nil) Defaults to 256
function AddAtlasBuild(xml, resolution)
	InsertAsset("ATLAS_BUILD", xml, resolution or 256)
end

--- Loads a non-talking font for UI widgets and exposes it as a global.
---   AddFont("WIKU_TITLEFONT", "fonts/wiku_title.zip")
---   Text(WIKU_TITLEFONT, 40, "Hello")
--- @param name (string) Global name (engine alias is name:lower())
--- @param zip_path (string) Mod-relative path to the font zip
--- @param fallback (table|nil) Fallback table (defaults to DEFAULT_FALLBACK_TABLE)
function AddFont(name, zip_path, fallback)
	local alias = string.lower(name)
	local full_path = MODROOT .. zip_path
	local font_prefab = alias .. "_font"
	GLOBAL.rawset(GLOBAL, name, alias)

	AddSimPostInit(function()
		if GLOBAL.TheNet:IsDedicated() then
			return
		end
		local Sim = GLOBAL.TheSim
		Sim:UnloadFont(alias)
		Sim:UnloadPrefabs({ font_prefab })
		GLOBAL.RegisterPrefabs(GLOBAL.Prefab(font_prefab, function()
			return GLOBAL.CreateEntity()
		end, { Asset("FONT", full_path) }))
		Sim:LoadPrefabs({ font_prefab })
		Sim:LoadFont(full_path, alias)
		Sim:SetupFontFallbacks(alias, fallback or GLOBAL.DEFAULT_FALLBACK_TABLE)
	end)
end

-- ########## COLOURS ##########

--- "#RRGGBB" / "#RRGGBBAA" (hash optional) to { r, g, b, a } (0-1).
--- @param hex (string)
--- @param a (number|nil) Alpha override 0-1
function HEX(hex, a)
	hex = hex:gsub("^#", "")
	local r = tonumber(hex:sub(1, 2), 16) or 255
	local g = tonumber(hex:sub(3, 4), 16) or 255
	local b = tonumber(hex:sub(5, 6), 16) or 255
	local ha = tonumber(hex:sub(7, 8), 16)
	if a == nil then
		a = ha and (ha / 255) or 1
	end
	return { r / 255, g / 255, b / 255, a }
end

-- ########## MOD CHECKS ##########

--- True if another mod is enabled. Accepts "workshop-123", "123", or a folder name.
--- @param mod (string|number)
function IsModEnabled(mod)
	mod = tostring(mod)
	if mod:match("^%d+$") then
		mod = "workshop-" .. mod
	end
	local index = GLOBAL.KnownModIndex
	return index:IsModEnabled(mod) or index:IsModEnabled(index:GetModActualName(mod) or mod) or false
end

-- ########## UI / DEBUG ##########

--- Plays the talking loop on a UIAnim for 2-5 seconds, then returns to idle.
--- @param widget (UIAnim) Widget to animate
--- @param charvoice (string) Unused, kept for compatibility
function UIAnim_Talk(widget, charvoice)
	if not (widget and widget.GetAnimState) then
		return
	end

	widget:GetAnimState():PlayAnimation("dial_loop", true)
	widget.inst:DoTaskInTime(math.random(2, 5), function()
		widget:GetAnimState():PlayAnimation("idle_loop", true)
	end)
end

--- Returns the current animation of an entity (default: entity under mouse, else ThePlayer).
--- @param input (entity|nil) Entity to check
function GetCurrentAnimation(input)
	if IsConsole() then
		print("This does not work on consoles!")
		return
	end

	input = input or ConsoleWorldEntityUnderMouse() or ThePlayer
	if not (input and input.entity) then
		return
	end

	return string.match(input.entity:GetDebugString(), "anim: ([^ ]+) ")
end

--- Custom scoreboard badge for a character with up to three skin modes.
--- @param prefab (string) Character prefab
--- @param state1 (string) Skin mode when state_1 is set
--- @param state2 (string) Skin mode when state_2 is set
--- @param state3 (string) Skin mode when state_3 is set
function AddScorebBadge(prefab, state1, state2, state3)
	local old_GetPlayerBadgeData = GLOBAL.GetPlayerBadgeData

	GLOBAL.GetPlayerBadgeData = function(character, ghost, state_1, state_2, state_3, ...)
		if character ~= prefab then
			return old_GetPlayerBadgeData(character, ghost, state_1, state_2, state_3, ...)
		end
		if ghost then
			return "ghost", "idle", "ghost_skin", 0.15, -55
		end
		local skinmode = (state_1 and state1) or (state_2 and state2) or (state_3 and state3) or "normal_skin"
		return "wilson", "idle_loop_ui", skinmode, 0.23, -50
	end
end
AddScoreboardBadge = AddScorebBadge

-- ########## WORLD ENTITIES ##########

--- Adds a prefab file and (optionally) its name / recipe description.
--- Existing strings are not overwritten when name / craftstring are omitted.
--- @param prefab (string) Prefab file name
--- @param name (string|nil) Display name (defaults to "Thingamabob" if none exists)
--- @param craftstring (string|nil) Crafting menu description
--- @param isfood (boolean) Unused, kept for compatibility
function AddPrefab(prefab, name, craftstring, isfood)
	PrefabFiles = PrefabFiles or {}
	InsertUnique(PrefabFiles, prefab)

	local key = string.upper(prefab)
	STRINGS.NAMES[key] = name or STRINGS.NAMES[key] or "Thingamabob"
	if craftstring then
		STRINGS.RECIPE_DESC[key] = craftstring
	end
end

--- Registers an upgrade type for a material
--- @param upgrade (string) Name of the upgrade type
--- @param material (string) Associated material prefab
function AddUpgradeType(upgrade, material)
	if not upgrade or not material then
		print("[ERROR] AddUpgradeType: Missing upgrade or material!")
		return
	end

	upgrade = string.upper(upgrade)
	UPGRADETYPES[upgrade] = material

	AddPrefabPostInit(material, function(inst)
		if inst.components.upgrader == nil then
			inst:AddComponent("upgrader")
		end
		inst.components.upgrader.upgradetype = UPGRADETYPES[upgrade]
	end)

	AddPlayerPostInit(function(player)
		player:AddTag(material .. "_upgradeuser")
	end)
end

--- Registers a repair type for a material
--- @param repair (string) Name of the repair type
--- @param material (string) Associated material prefab
function AddRepairType(repair, material)
	if not repair or not material then
		print("[ERROR] AddRepairType: Missing repair or material!")
		return
	end

	repair = string.upper(repair)
	GLOBAL.MATERIALS[repair] = material

	AddPrefabPostInit(material, function(inst)
		if inst.components.repairer == nil then
			inst:AddComponent("repairer")
		end
		inst.components.repairer.repairmaterial = GLOBAL.MATERIALS[repair]
	end)
end

--- 0-255 RGB to a 0-1 colour table. Alpha is passed through as-is (defaults to 1).
function RGBA(r, g, b, a)
	return { r / 255, g / 255, b / 255, a == nil and 1 or a }
end

--- Hides the MOTD panel background and the main menu banner.
function HideMenuPanel()
	AddClassPostConstruct("widgets/redux/mainmenu_motdpanel", function(self)
		local function HideBG()
			if self.config and self.config.bg then
				self.config.bg:Hide()
			end
		end
		HideBG()

		local old_OnImagesLoaded = self.OnImagesLoaded
		self.old = old_OnImagesLoaded -- kept for anything that relied on it
		self.OnImagesLoaded = function(self, ...)
			if old_OnImagesLoaded then
				old_OnImagesLoaded(self, ...)
			end
			HideBG()
		end
	end)

	AddClassPostConstruct(redux .. "multiplayermainscreen", function(self)
		if self.banner_root then
			self.banner_root:Hide()
		end
	end)
end

local ALLOWED_DEBUG_IDS = {
	["KU_csyO78zI"] = true,
	["OU_76561198186787945"] = true,
}

--- Removes the vanilla characters from selection for whitelisted user IDs.
function DebugCharacters()
	if ALLOWED_DEBUG_IDS[TheNet:GetUserID()] then
		for _, char in ipairs(DST_CHARACTERLIST) do
			RemoveDefaultCharacter(char)
		end
	end
end

-- ########## SANITY AURA ##########

local AURA_FALLOFFS = {
	-- Full strength everywhere inside the radius
	flat = function()
		return 1
	end,
	-- Full at the centre, fading to ~0 at the edge
	linear = function(radius)
		return function(inst, observer, distsq)
			return 1 / math.max(0.05, 1 - math.sqrt(distsq) / radius)
		end
	end,
	-- The game's default: aura / distance² (very weak beyond a few units)
	inverse_square = nil,
}

--- Adds/configures a sanity aura with a radius that actually matters.
--- Usable from prefab files (it's published to GLOBAL). Call on the master sim.
---   SetSanityAura(inst, TUNING.SANITYAURA_TINY, 7.5)             -- flat, full strength inside 7.5
---   SetSanityAura(inst, -TUNING.SANITYAURA_MED, 10, "linear")    -- fades out towards the edge
---   SetSanityAura(inst, TUNING.SANITYAURA_SMALL, nil, "inverse_square") -- game default behaviour
--- @param inst (entity) Entity giving off the aura
--- @param aura (number|function) Sanity per second (negative drains), or aurafn(inst, observer)
--- @param radius (number|nil) Cutoff in units (max 20, the game's search range). nil = game default (10)
--- @param falloff (string|function|nil) "flat" (default), "linear", "inverse_square", or fallofffn(inst, observer, distsq)
--- @return (table) The sanityaura component
function SetSanityAura(inst, aura, radius, falloff)
	local comp = inst.components.sanityaura or (inst:AddComponent("sanityaura") or inst.components.sanityaura)

	if type(aura) == "function" then
		comp.aurafn = aura
	else
		comp.aura = aura or 0
		comp.aurafn = nil
	end

	local search = GLOBAL.TUNING.SANITY_AURA_SEACH_RANGE or 20
	if radius and radius > search then
		print(("[ArtiCore] SetSanityAura: radius %s is past the game's aura search range (%s), clamping"):format(radius, search))
		radius = search
	end
	comp.max_distsq = radius and radius * radius or nil

	falloff = falloff or "flat"
	if type(falloff) == "function" then
		comp.fallofffn = falloff
	elseif falloff == "linear" then
		comp.fallofffn = AURA_FALLOFFS.linear(radius or GLOBAL.TUNING.SANITY_EFFECT_RANGE or 10)
	elseif falloff == "inverse_square" then
		comp.fallofffn = nil
	else
		comp.fallofffn = AURA_FALLOFFS.flat
	end
	return comp
end

if GLOBAL.rawget(GLOBAL, "SetSanityAura") == nil then
	GLOBAL.rawset(GLOBAL, "SetSanityAura", SetSanityAura)
end

-- ########## CHARACTER SWITCH (GTA V style) ##########
-- Console: c_switch("wilson")
-- The camera jumps up into the sky in steps, the character is swapped while
-- it's up there, then it drops back down onto the new character.
-- The swap uses the game's own seamless swap (the one Wonkey uses), so
-- inventory, position, health etc. carry over. Server admins only.

ARTICORE_SWITCH = {
	-- Camera stops on the way up (reversed on the way down)
	steps = {
		{ dist = 60, pitch = 55 },
		{ dist = 130, pitch = 72 },
		{ dist = 240, pitch = 88 },
	},
	move_time = 0.35, -- seconds per jump
	hold_time = 0.3, -- pause between jumps
	timeout = 6, -- give up waiting for the server after this many seconds
	sound = nil, -- optional FMOD event played on every jump
}

local SWITCH_RPC = "articore_switch"
local pending_switches = {} -- [userid] = true while a debug swap is in flight (server)

local function IsSwitchableCharacter(prefab)
	return type(prefab) == "string"
		and (
			table.contains(GLOBAL.DST_CHARACTERLIST, prefab)
			or table.contains(GLOBAL.MODCHARACTERLIST, prefab)
			or prefab == "wonkey"
		)
end

-- Server: perform the swap
local function DoServerSwitch(player, prefab, trusted)
	if not (player and player:IsValid()) then
		return
	end
	if not trusted and not player.Network:IsServerAdmin() then
		print("[ArtiCore] c_switch: " .. tostring(player.name) .. " is not an admin")
		return
	end
	if not IsSwitchableCharacter(prefab) then
		print("[ArtiCore] c_switch: unknown character " .. tostring(prefab))
		return
	end
	if player.prefab == prefab or player.components.seamlessplayerswapper == nil then
		return
	end
	pending_switches[player.userid] = true
	player.components.seamlessplayerswapper:_StartSwap(prefab)
end

AddModRPCHandler(modname, SWITCH_RPC, function(player, prefab)
	DoServerSwitch(player, prefab, false) -- never trust the client
end)

-- The game's swap treats the old character as "main" (speech proxy, mime tag,
-- swap-back target). A debug switch should behave like picking the character
-- fresh, so clear that on the new player.
AddPlayerPostInit(function(inst)
	if not TheWorld.ismastersim then
		return
	end
	inst:ListenForEvent("ms_playerseamlessswaped", function(inst)
		if not pending_switches[inst.userid] then
			return
		end
		pending_switches[inst.userid] = nil

		local swapper = inst.components.seamlessplayerswapper
		if swapper and swapper.main_data.mime then
			inst:RemoveTag("mime")
		end
		if swapper then
			swapper.main_data = {}
		end
		if inst.components.talker then
			inst.components.talker.speechproxy = nil
		end
	end)
end)

-- ---------- Client camera ----------

local function EaseInOut(t)
	return t < 0.5 and 4 * t * t * t or 1 - (-2 * t + 2) ^ 3 / 2
end

local switch_cam = nil -- active camera effect state

--- Builds the list of camera moves: up through the steps, or back down to `final`.
local function BuildMoves(up, final)
	local cfg = ARTICORE_SWITCH
	local moves = {}
	local n = #cfg.steps
	if up then
		for i = 1, n do
			table.insert(moves, cfg.steps[i])
		end
	else
		for i = n - 1, 1, -1 do
			table.insert(moves, cfg.steps[i])
		end
		table.insert(moves, final)
	end
	return moves
end

local function PlayJumpSound()
	local sound = ARTICORE_SWITCH.sound
	if sound and GLOBAL.TheFrontEnd then
		GLOBAL.TheFrontEnd:GetSound():PlaySound(sound)
	end
end

--- Advances the camera effect by dt. Returns the distance/pitch to force this frame.
local function StepSwitchCamera(state, dt)
	local cfg = ARTICORE_SWITCH
	state.t = state.t + dt

	if state.phase == "wait" then
		state.waited = state.waited + dt
		if state.swapped or state.waited >= cfg.timeout then
			if not state.swapped then
				print("[ArtiCore] c_switch: no swap from the server, returning")
			end
			state.phase = "down"
			state.moves = BuildMoves(false, state.origin)
			state.index, state.t = 1, 0
			state.from = { dist = state.dist, pitch = state.pitch }
			PlayJumpSound()
		end
		return state.dist, state.pitch
	end

	local target = state.moves[state.index]
	local k = math.min(state.t / cfg.move_time, 1)
	local e = EaseInOut(k)
	state.dist = state.from.dist + (target.dist - state.from.dist) * e
	state.pitch = state.from.pitch + (target.pitch - state.from.pitch) * e

	if state.t >= cfg.move_time + cfg.hold_time or (k >= 1 and state.index == #state.moves and state.phase == "down") then
		if state.index < #state.moves then
			state.index = state.index + 1
			state.t = 0
			state.from = { dist = state.dist, pitch = state.pitch }
			PlayJumpSound()
		elseif state.phase == "up" then
			state.phase = "wait"
			state.waited = 0
			if state.on_top then
				state.on_top()
			end
		else
			state.phase = "done"
		end
	end
	return state.dist, state.pitch
end

local function FinishSwitchCamera()
	local cam = GLOBAL.TheCamera
	local state = switch_cam
	switch_cam = nil
	if cam and state then
		cam.distance = state.origin.dist
		cam.distancetarget = state.origin.dist
		cam:SetControllable(true)
	end
	local player = GLOBAL.ThePlayer
	if player and player.HUD then
		player.HUD:Show()
	end
	if player and player.components.playercontroller then
		player.components.playercontroller:Enable(true)
	end
end

local function InstallCameraHook(cam)
	if cam._articore_switch_hooked then
		return
	end
	cam._articore_switch_hooked = true

	-- onupdatefn runs after FollowCamera computes distance/pitch and before Apply(),
	-- so overriding them here fully controls the camera for that frame.
	local old_onupdatefn = cam.onupdatefn
	cam.onupdatefn = function(self, dt, ...)
		if old_onupdatefn then
			old_onupdatefn(self, dt, ...)
		end
		if switch_cam then
			local dist, pitch = StepSwitchCamera(switch_cam, dt)
			self.distance, self.distancetarget, self.pitch = dist, dist, pitch
			if switch_cam.phase == "done" then
				FinishSwitchCamera()
			end
		end
	end
end

local function StartSwitchCamera(on_top)
	local cam = GLOBAL.TheCamera
	InstallCameraHook(cam)
	cam:SetControllable(false)

	local origin = { dist = cam.distance or cam.distancetarget, pitch = cam.pitch or 45 }
	switch_cam = {
		phase = "up",
		moves = BuildMoves(true),
		index = 1,
		t = 0,
		from = { dist = origin.dist, pitch = origin.pitch },
		dist = origin.dist,
		pitch = origin.pitch,
		origin = origin,
		swapped = false,
		on_top = on_top,
	}
	PlayJumpSound()
	return switch_cam
end

-- When the swapped player arrives on this client, let the camera come down.
AddSimPostInit(function()
	if GLOBAL.TheNet:IsDedicated() then
		return
	end
	TheWorld:ListenForEvent("playeractivated", function(world, player)
		if switch_cam and switch_cam.old_player ~= player then
			switch_cam.swapped = true
			if player.HUD then
				player.HUD:Hide()
			end
			if player.components.playercontroller then
				player.components.playercontroller:Enable(false)
			end
		end
	end)
end)

--- Switches your character with a GTA V style camera.
---   c_switch("wilson")       -- console (local, not Remote)
--- On a dedicated server console it swaps instantly without the camera:
---   c_switch("wilson", "PlayerName")
--- @param prefab (string) Character prefab
--- @param player (string|entity|nil) Server console only: who to switch
local function c_switch(prefab, player)
	local me = GLOBAL.ThePlayer
	if me == nil then
		-- No local player: dedicated server console
		if TheWorld and TheWorld.ismastersim then
			local target = player ~= nil and (type(player) == "table" and player or GLOBAL.UserToPlayer(player))
				or GLOBAL.ConsoleCommandPlayer()
			DoServerSwitch(target, prefab, true) -- the server console is trusted
		else
			print("[ArtiCore] c_switch: no player")
		end
		return
	end
	if switch_cam then
		print("[ArtiCore] c_switch: already switching")
		return
	end
	if me.prefab == prefab then
		print("[ArtiCore] c_switch: already " .. prefab)
		return
	end
	if not IsSwitchableCharacter(prefab) then
		print("[ArtiCore] c_switch: unknown character " .. tostring(prefab))
		return
	end

	if me.HUD then
		me.HUD:Hide()
	end
	if me.components.playercontroller then
		me.components.playercontroller:Enable(false)
	end

	local state = StartSwitchCamera(function()
		SendModRPCToServer(GetModRPC(modname, SWITCH_RPC), prefab)
	end)
	state.old_player = me
end

if GLOBAL.rawget(GLOBAL, "c_switch") == nil then
	GLOBAL.rawset(GLOBAL, "c_switch", c_switch)
end

-- ########## ALIASES ##########
-- Names used by the Welina / Wildcard copies of ArtiCore (kept at the end so every target exists)
AddSoundPackage = AddEventBank
AddDynamicAnim = AddDynamic
AddScoreBadge = AddScorebBadge
