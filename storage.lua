-- Tekkit Storage / CC:Tweaked 1.89.2 + Plethora 1.2.3
-- Host/worker 1.2: native turtle inventory RPC; Plethora transfers from the chest side.
local args={...}
local VERSION="1.2"
local HOST_VERSION="1.6 Crafting Queue / 64 Workers"
local MAX_WORKERS=64
local MAX_ORDER=100000
local LP_PENDING="storage_lp_pending"
local PROTO="tk.storage.craft.v1"
local CONF="storage_config"
local DB="storage_recipes.db"
local EXTRA="storage_learned.db"
local GRID={1,2,3,5,6,7,9,10,11}
local function fail(s) error(s,0) end
local function sorted(t) local r={} for k in pairs(t) do r[#r+1]=k end table.sort(r) return r end
local function split(s,sep) local r={} for v in (s..sep):gmatch("(.-)"..sep) do r[#r+1]=v end return r end
local function key(i) return i.name.."@"..tostring(i.damage or 0) end
local function plain(i) return i and not (i.nbtHash and i.nbtHash~="") end
local rawLabels={
  ["additionalpipes:pipe_items_teleport@0"]="Item Teleport Pipe",
  ["advancedsolars:advancedsolarpanel@*"]="Advanced Solar Panel",
  ["advancedsolars:enrichedsunnarium@*"]="Enriched Sunnarium",
  ["advancedsolars:enrichedsunnariumalloy@*"]="Enriched Sunnarium Alloy",
  ["advancedsolars:hybridsolarhelmet@*"]="Hybrid Solar Helmet",
  ["advancedsolars:hybridsolarpanel@*"]="Hybrid Solar Panel",
  ["advancedsolars:iridiumironplate@*"]="Iridium Iron Plate",
  ["advancedsolars:irradiantglasspane@*"]="Irradiant Glass Pane",
  ["advancedsolars:irradiantreinforcedplate@*"]="Irradiant Reinforced Plate",
  ["advancedsolars:irradianturanium@*"]="Irradiant Uranium",
  ["advancedsolars:reinforcediridiumironplate@*"]="Reinforced Iridium Iron Plate",
  ["advancedsolars:sunnarium@*"]="Sunnarium",
  ["advancedsolars:sunnariumalloy@*"]="Sunnarium Alloy",
  ["advancedsolars:sunnariumpart@*"]="Sunnarium Part",
  ["advancedsolars:ultimatesolarpanel@*"]="Ultimate Hybrid Solar Panel",
  ["balkonsexpansion:battleaxe.thaumium@*"]="Thaumium Battleaxe",
  ["balkonsexpansion:boomerang.thaumium@*"]="Thaumium Boomerang",
  ["balkonsexpansion:flail.thaumium@*"]="Thaumium Flail",
  ["balkonsexpansion:halberd.thaumium@*"]="Thaumium Halberd",
  ["balkonsexpansion:katana.thaumium@*"]="Thaumium Katana",
  ["balkonsexpansion:knife.bronze.ic2c@*"]="Bronze Knife",
  ["balkonsexpansion:knife.peridot.pr@*"]="Peridot Knife",
  ["balkonsexpansion:knife.ruby.pr@*"]="Ruby Knife",
  ["balkonsexpansion:knife.sapphire.pr@*"]="Sapphire Knife",
  ["balkonsexpansion:knife.thaumium@*"]="Thaumium Knife",
  ["balkonsexpansion:spear.thaumium@*"]="Thaumium Spear",
  ["balkonsexpansion:warhammer.thaumium@*"]="Thaumium Warhammer",
  ["blockcraftery:editable_block@*"]="Framed Block",
  ["blockcraftery:editable_block_reinforced@*"]="Reinforced Framed Block",
  ["blockcraftery:editable_slant@*"]="Framed Slant",
  ["blockcraftery:editable_slant_reinforced@*"]="Reinforced Framed Slant",
  ["botany:flowerbed@0"]="Flowerbed",
  ["botany:flowerbed@1"]="Flowerbed",
  ["botany:flowerbed@2"]="Flowerbed",
  ["botany:flowerbed@3"]="Flowerbed",
  ["botany:flowerbed@4"]="Flowerbed",
  ["botany:flowerbed@5"]="Flowerbed",
  ["botany:flowerbed@6"]="Flowerbed",
  ["botany:flowerbed@7"]="Flowerbed",
  ["botany:flowerbed@8"]="Flowerbed",
  ["botany:loam@0"]="Loam",
  ["botany:loam@1"]="Loam",
  ["botany:loam@2"]="Loam",
  ["botany:loam@3"]="Loam",
  ["botany:loam@4"]="Loam",
  ["botany:loam@5"]="Loam",
  ["botany:loam@6"]="Loam",
  ["botany:loam@7"]="Loam",
  ["botany:loam@8"]="Loam",
  ["botany:misc@6"]="Mortar",
  ["botany:pigment@0"]="Aquamarine Pigment",
  ["botany:pigment@1"]="Black Pigment",
  ["botany:pigment@10"]="Gray Pigment",
  ["botany:pigment@11"]="Dark Green Pigment",
  ["botany:pigment@12"]="Dark Beige Pigment",
  ["botany:pigment@13"]="Dark Olive Pigment",
  ["botany:pigment@14"]="Red-Orange Pigment",
  ["botany:pigment@15"]="Dark Salmon Pigment",
  ["botany:pigment@16"]="Dull Green Pigment",
  ["botany:pigment@17"]="Dark Slate Pigment",
  ["botany:pigment@18"]="Dark Teal Pigment",
  ["botany:pigment@19"]="Turquoise Pigment",
  ["botany:pigment@2"]="Deep Blue Pigment",
  ["botany:pigment@20"]="Purple Pigment",
  ["botany:pigment@21"]="Deep Pink Pigment",
  ["botany:pigment@22"]="Light Blue Pigment",
  ["botany:pigment@23"]="Dark Gray Pigment",
  ["botany:pigment@24"]="Blue Pigment",
  ["botany:pigment@25"]="Gold Pigment",
  ["botany:pigment@26"]="Bronze Pigment",
  ["botany:pigment@27"]="Dim Gray Pigment",
  ["botany:pigment@28"]="Green Pigment",
  ["botany:pigment@29"]="Pink Pigment",
  ["botany:pigment@3"]="Red-Brown Pigment",
  ["botany:pigment@30"]="Brick Red Pigment",
  ["botany:pigment@31"]="Indigo Pigment",
  ["botany:pigment@32"]="Beige Pigment",
  ["botany:pigment@33"]="Alice Blue Pigment",
  ["botany:pigment@34"]="Pale Yellow Pigment",
  ["botany:pigment@35"]="Light Gray Pigment",
  ["botany:pigment@36"]="Dark Turquoise Pigment",
  ["botany:pigment@37"]="Pale Blue Pigment",
  ["botany:pigment@38"]="Lime Pigment",
  ["botany:pigment@39"]="Light Green Pigment",
  ["botany:pigment@4"]="Dull Blue Pigment",
  ["botany:pigment@40"]="Magenta Pigment",
  ["botany:pigment@41"]="Maroon Pigment",
  ["botany:pigment@42"]="Light Mint Pigment",
  ["botany:pigment@43"]="Light Purple Pigment",
  ["botany:pigment@44"]="Light Slate Pigment",
  ["botany:pigment@45"]="Mint Pigment",
  ["botany:pigment@46"]="Purple-Red Pigment",
  ["botany:pigment@47"]="Pale Rose Pigment",
  ["botany:pigment@48"]="Navy Pigment",
  ["botany:pigment@49"]="Dark Yellow Pigment",
  ["botany:pigment@5"]="Light Brown Pigment",
  ["botany:pigment@50"]="Olive Pigment",
  ["botany:pigment@51"]="Orange Pigment",
  ["botany:pigment@52"]="Pale Green Pigment",
  ["botany:pigment@53"]="Pale Turquoise Pigment",
  ["botany:pigment@54"]="Dull Pink Pigment",
  ["botany:pigment@55"]="Tan Pigment",
  ["botany:pigment@56"]="Pale Pink Pigment",
  ["botany:pigment@57"]="Light Mauve Pigment",
  ["botany:pigment@58"]="Dark Purple Pigment",
  ["botany:pigment@59"]="Red Pigment",
  ["botany:pigment@6"]="Coral Pigment",
  ["botany:pigment@60"]="Dull Red Pigment",
  ["botany:pigment@61"]="Royal Blue Pigment",
  ["botany:pigment@62"]="Salmon Pigment",
  ["botany:pigment@63"]="Pale Brown Pigment",
  ["botany:pigment@64"]="Dark Mint Pigment",
  ["botany:pigment@65"]="Brown Pigment",
  ["botany:pigment@66"]="Sky Blue Pigment",
  ["botany:pigment@67"]="Slate Blue Pigment",
  ["botany:pigment@68"]="Slate Pigment",
  ["botany:pigment@69"]="Spring Green Pigment",
  ["botany:pigment@7"]="Crimson Pigment",
  ["botany:pigment@70"]="Steel Blue Pigment",
  ["botany:pigment@71"]="Pale Tan Pigment",
  ["botany:pigment@72"]="Teal Pigment",
  ["botany:pigment@73"]="Pale Purple Pigment",
  ["botany:pigment@74"]="Light Turquoise Pigment",
  ["botany:pigment@75"]="Mauve Pigment",
  ["botany:pigment@76"]="Pale Orange Pigment",
  ["botany:pigment@77"]="White Pigment",
  ["botany:pigment@78"]="Yellow Pigment",
  ["botany:pigment@79"]="Yellow-Green Pigment",
  ["botany:pigment@8"]="Cyan Pigment",
  ["botany:pigment@9"]="Dark Bronze Pigment",
  ["botany:soil@0"]="Soil",
  ["botany:soil@1"]="Soil",
  ["botany:soil@2"]="Soil",
  ["botany:soil@3"]="Soil",
  ["botany:soil@4"]="Soil",
  ["botany:soil@5"]="Soil",
  ["botany:soil@6"]="Soil",
  ["botany:soil@7"]="Soil",
  ["botany:soil@8"]="Soil",
  ["botany:soil_meter@*"]="Soil Meter",
  ["buildcraftsilicon:redstone_chipset@0"]="Redstone Chipset",
  ["buildcraftsilicon:redstone_chipset@1"]="Iron Chipset",
  ["buildcraftsilicon:redstone_chipset@2"]="Golden Chipset",
  ["buildcrafttransport:pipe_clay_item@*"]="Clay Transport Pipe",
  ["buildcrafttransport:pipe_cobble_fluid@*"]="Cobblestone Fluid Pipe",
  ["buildcrafttransport:pipe_cobble_item@*"]="Cobblestone Transport Pipe",
  ["buildcrafttransport:pipe_diamond_item@*"]="Diamond Transport Pipe",
  ["buildcrafttransport:pipe_emerald_item@*"]="Emerald Transport Pipe",
  ["buildcrafttransport:pipe_gold_item@*"]="Golden Transport Pipe",
  ["buildcrafttransport:pipe_iron_item@*"]="Iron Transport Pipe",
  ["buildcrafttransport:pipe_quartz_item@*"]="Quartz Transport Pipe",
  ["buildcrafttransport:pipe_sandstone_item@*"]="Sandstone Transport Pipe",
  ["buildcrafttransport:pipe_stone_fluid@*"]="Stone Fluid Pipe",
  ["buildcrafttransport:pipe_stone_item@*"]="Stone Transport Pipe",
  ["buildcrafttransport:pipe_void_item@*"]="Void Transport Pipe",
  ["buildcrafttransport:pipe_wood_item@*"]="Wooden Transport Pipe",
  ["buildcrafttransport:waterproof@*"]="Pipe Sealant",
  ["cathedral:basalt_block_checkered@2"]="Checkered Small",
  ["cathedral:basalt_block_checkered@3"]="Checkered Tiles",
  ["cathedral:basalt_block_checkered@4"]="Checkered Small Tiles",
  ["cathedral:cathedral_glass_stained@1"]="Amber Rhombus Cathedral Glass",
  ["cathedral:dwemer_block_carved@11"]="Dwarven Panel",
  ["cathedral:dwemer_block_carved@8"]="Dwarven Ray Carving",
  ["cathedral:extras_block_endstone@0"]="Endstone Paver",
  ["cathedral:extras_block_endstone@1"]="Endstone Checkered Tiles",
  ["chisel:basalt2@0"]="Basalt",
  ["chisel:basalt2@1"]="Basalt",
  ["chisel:basalt2@3"]="Basalt",
  ["chisel:basalt2@7"]="Basalt",
  ["chisel:basalt@15"]="Basalt",
  ["chisel:basalt@7"]="Basalt",
  ["chisel:basalt@8"]="Basalt",
  ["chisel:chisel_diamond@*"]="Diamond Chisel",
  ["chisel:cobblestone1@0"]="Cobblestone",
  ["chisel:cobblestone1@1"]="Cobblestone",
  ["chisel:cobblestone1@2"]="Cobblestone",
  ["chisel:cobblestone1@3"]="Cobblestone",
  ["chisel:cobblestone1@4"]="Cobblestone",
  ["chisel:cobblestone1@5"]="Cobblestone",
  ["chisel:cobblestone1@6"]="Cobblestone",
  ["chisel:cobblestone1@7"]="Cobblestone",
  ["chisel:cobblestone1@8"]="Cobblestone",
  ["chisel:cobblestone1@9"]="Cobblestone",
  ["chisel:cobblestone2@0"]="Cobblestone",
  ["chisel:cobblestone2@1"]="Cobblestone",
  ["chisel:cobblestone2@2"]="Cobblestone",
  ["chisel:cobblestone2@3"]="Cobblestone",
  ["chisel:cobblestone2@4"]="Cobblestone",
  ["chisel:cobblestone2@5"]="Cobblestone",
  ["chisel:cobblestone2@6"]="Cobblestone",
  ["chisel:cobblestone2@7"]="Cobblestone",
  ["chisel:cobblestone2@8"]="Cobblestone",
  ["chisel:cobblestone2@9"]="Cobblestone",
  ["chisel:cobblestone@0"]="Cobblestone",
  ["chisel:cobblestone@1"]="Cobblestone",
  ["chisel:cobblestone@10"]="Cobblestone",
  ["chisel:cobblestone@11"]="Cobblestone",
  ["chisel:cobblestone@12"]="Cobblestone",
  ["chisel:cobblestone@13"]="Cobblestone",
  ["chisel:cobblestone@14"]="Cobblestone",
  ["chisel:cobblestone@15"]="Cobblestone",
  ["chisel:cobblestone@2"]="Cobblestone",
  ["chisel:cobblestone@3"]="Cobblestone",
  ["chisel:cobblestone@4"]="Cobblestone",
  ["chisel:cobblestone@5"]="Cobblestone",
  ["chisel:cobblestone@6"]="Cobblestone",
  ["chisel:cobblestone@7"]="Cobblestone",
  ["chisel:cobblestone@8"]="Cobblestone",
  ["chisel:cobblestone@9"]="Cobblestone",
  ["chisel:dirt@0"]="Dirt",
  ["chisel:dirt@1"]="Dirt",
  ["chisel:dirt@10"]="Dirt",
  ["chisel:dirt@11"]="Dirt",
  ["chisel:dirt@12"]="Dirt",
  ["chisel:dirt@13"]="Dirt",
  ["chisel:dirt@14"]="Dirt",
  ["chisel:dirt@15"]="Dirt",
  ["chisel:dirt@2"]="Dirt",
  ["chisel:dirt@3"]="Dirt",
  ["chisel:dirt@4"]="Dirt",
  ["chisel:dirt@5"]="Dirt",
  ["chisel:dirt@6"]="Dirt",
  ["chisel:dirt@7"]="Dirt",
  ["chisel:dirt@8"]="Dirt",
  ["chisel:dirt@9"]="Dirt",
  ["chisel:endstone2@0"]="Endstone",
  ["chisel:endstone2@1"]="Endstone",
  ["chisel:endstone2@3"]="Endstone",
  ["chisel:endstone@0"]="Endstone",
  ["chisel:endstone@15"]="Endstone",
  ["chisel:endstone@8"]="Endstone",
  ["chisel:glass1@0"]="Glass",
  ["chisel:glass1@1"]="Glass",
  ["chisel:glass@0"]="Glass",
  ["chisel:glass@1"]="Glass",
  ["chisel:glass@10"]="Glass",
  ["chisel:glass@11"]="Glass",
  ["chisel:glass@12"]="Glass",
  ["chisel:glass@13"]="Glass",
  ["chisel:glass@14"]="Glass",
  ["chisel:glass@15"]="Glass",
  ["chisel:glass@2"]="Glass",
  ["chisel:glass@3"]="Glass",
  ["chisel:glass@4"]="Glass",
  ["chisel:glass@5"]="Glass",
  ["chisel:glass@6"]="Glass",
  ["chisel:glass@7"]="Glass",
  ["chisel:glass@8"]="Glass",
  ["chisel:glass@9"]="Glass",
  ["chisel:glassdyedblack@0"]="Black Stained Glass",
  ["chisel:glassdyedblack@1"]="Black Stained Glass",
  ["chisel:glassdyedblack@2"]="Black Stained Glass",
  ["chisel:glassdyedblack@3"]="Black Stained Glass",
  ["chisel:glassdyedblack@4"]="Black Stained Glass",
  ["chisel:glassdyedblack@5"]="Black Stained Glass",
  ["chisel:glassdyedblue@0"]="Blue Stained Glass",
  ["chisel:glassdyedblue@1"]="Blue Stained Glass",
  ["chisel:glassdyedblue@2"]="Blue Stained Glass",
  ["chisel:glassdyedblue@3"]="Blue Stained Glass",
  ["chisel:glassdyedblue@4"]="Blue Stained Glass",
  ["chisel:glassdyedblue@5"]="Blue Stained Glass",
  ["chisel:glassdyedbrown@0"]="Brown Stained Glass",
  ["chisel:glassdyedbrown@1"]="Brown Stained Glass",
  ["chisel:glassdyedbrown@2"]="Brown Stained Glass",
  ["chisel:glassdyedbrown@3"]="Brown Stained Glass",
  ["chisel:glassdyedbrown@4"]="Brown Stained Glass",
  ["chisel:glassdyedbrown@5"]="Brown Stained Glass",
  ["chisel:glassdyedcyan@0"]="Cyan Stained Glass",
  ["chisel:glassdyedcyan@1"]="Cyan Stained Glass",
  ["chisel:glassdyedcyan@2"]="Cyan Stained Glass",
  ["chisel:glassdyedcyan@3"]="Cyan Stained Glass",
  ["chisel:glassdyedcyan@4"]="Cyan Stained Glass",
  ["chisel:glassdyedcyan@5"]="Cyan Stained Glass",
  ["chisel:glassdyedgray@0"]="Gray Stained Glass",
  ["chisel:glassdyedgray@1"]="Gray Stained Glass",
  ["chisel:glassdyedgray@2"]="Gray Stained Glass",
  ["chisel:glassdyedgray@3"]="Gray Stained Glass",
  ["chisel:glassdyedgray@4"]="Gray Stained Glass",
  ["chisel:glassdyedgray@5"]="Gray Stained Glass",
  ["chisel:glassdyedgreen@0"]="Green Stained Glass",
  ["chisel:glassdyedgreen@1"]="Green Stained Glass",
  ["chisel:glassdyedgreen@2"]="Green Stained Glass",
  ["chisel:glassdyedgreen@3"]="Green Stained Glass",
  ["chisel:glassdyedgreen@4"]="Green Stained Glass",
  ["chisel:glassdyedgreen@5"]="Green Stained Glass",
  ["chisel:glassdyedlightblue@0"]="Light Blue Stained Glass",
  ["chisel:glassdyedlightblue@1"]="Light Blue Stained Glass",
  ["chisel:glassdyedlightblue@2"]="Light Blue Stained Glass",
  ["chisel:glassdyedlightblue@3"]="Light Blue Stained Glass",
  ["chisel:glassdyedlightblue@4"]="Light Blue Stained Glass",
  ["chisel:glassdyedlightblue@5"]="Light Blue Stained Glass",
  ["chisel:glassdyedlightgray@0"]="Light Gray Stained Glass",
  ["chisel:glassdyedlightgray@1"]="Light Gray Stained Glass",
  ["chisel:glassdyedlightgray@2"]="Light Gray Stained Glass",
  ["chisel:glassdyedlightgray@3"]="Light Gray Stained Glass",
  ["chisel:glassdyedlightgray@4"]="Light Gray Stained Glass",
  ["chisel:glassdyedlightgray@5"]="Light Gray Stained Glass",
  ["chisel:glassdyedlime@0"]="Lime Stained Glass",
  ["chisel:glassdyedlime@1"]="Lime Stained Glass",
  ["chisel:glassdyedlime@2"]="Lime Stained Glass",
  ["chisel:glassdyedlime@3"]="Lime Stained Glass",
  ["chisel:glassdyedlime@4"]="Lime Stained Glass",
  ["chisel:glassdyedlime@5"]="Lime Stained Glass",
  ["chisel:glassdyedmagenta@0"]="Magenta Stained Glass",
  ["chisel:glassdyedmagenta@1"]="Magenta Stained Glass",
  ["chisel:glassdyedmagenta@2"]="Magenta Stained Glass",
  ["chisel:glassdyedmagenta@3"]="Magenta Stained Glass",
  ["chisel:glassdyedmagenta@4"]="Magenta Stained Glass",
  ["chisel:glassdyedmagenta@5"]="Magenta Stained Glass",
  ["chisel:glassdyedorange@0"]="Orange Stained Glass",
  ["chisel:glassdyedorange@1"]="Orange Stained Glass",
  ["chisel:glassdyedorange@2"]="Orange Stained Glass",
  ["chisel:glassdyedorange@3"]="Orange Stained Glass",
  ["chisel:glassdyedorange@4"]="Orange Stained Glass",
  ["chisel:glassdyedorange@5"]="Orange Stained Glass",
  ["chisel:glassdyedpink@0"]="Pink Stained Glass",
  ["chisel:glassdyedpink@1"]="Pink Stained Glass",
  ["chisel:glassdyedpink@2"]="Pink Stained Glass",
  ["chisel:glassdyedpink@3"]="Pink Stained Glass",
  ["chisel:glassdyedpink@4"]="Pink Stained Glass",
  ["chisel:glassdyedpink@5"]="Pink Stained Glass",
  ["chisel:glassdyedpurple@0"]="Purple Stained Glass",
  ["chisel:glassdyedpurple@1"]="Purple Stained Glass",
  ["chisel:glassdyedpurple@2"]="Purple Stained Glass",
  ["chisel:glassdyedpurple@3"]="Purple Stained Glass",
  ["chisel:glassdyedpurple@4"]="Purple Stained Glass",
  ["chisel:glassdyedpurple@5"]="Purple Stained Glass",
  ["chisel:glassdyedred@0"]="Red Stained Glass",
  ["chisel:glassdyedred@1"]="Red Stained Glass",
  ["chisel:glassdyedred@2"]="Red Stained Glass",
  ["chisel:glassdyedred@3"]="Red Stained Glass",
  ["chisel:glassdyedred@4"]="Red Stained Glass",
  ["chisel:glassdyedred@5"]="Red Stained Glass",
  ["chisel:glassdyedwhite@0"]="White Stained Glass",
  ["chisel:glassdyedwhite@1"]="White Stained Glass",
  ["chisel:glassdyedwhite@2"]="White Stained Glass",
  ["chisel:glassdyedwhite@3"]="White Stained Glass",
  ["chisel:glassdyedwhite@4"]="White Stained Glass",
  ["chisel:glassdyedwhite@5"]="White Stained Glass",
  ["chisel:glassdyedyellow@0"]="Yellow Stained Glass",
  ["chisel:glassdyedyellow@1"]="Yellow Stained Glass",
  ["chisel:glassdyedyellow@2"]="Yellow Stained Glass",
  ["chisel:glassdyedyellow@3"]="Yellow Stained Glass",
  ["chisel:glassdyedyellow@4"]="Yellow Stained Glass",
  ["chisel:glassdyedyellow@5"]="Yellow Stained Glass",
  ["chisel:glasspanedyedwhite@0"]="White Stained Glass Pane",
  ["chisel:glasspanedyedwhite@1"]="White Stained Glass Pane",
  ["chisel:glasspanedyedwhite@2"]="White Stained Glass Pane",
  ["chisel:glasspanedyedwhite@3"]="White Stained Glass Pane",
  ["chisel:glasspanedyedwhite@4"]="White Stained Glass Pane",
  ["chisel:glasspanedyedwhite@5"]="White Stained Glass Pane",
  ["chisel:lapis@0"]="Lapis Lazuli Block",
  ["chisel:lapis@1"]="Lapis Lazuli Block",
  ["chisel:lapis@2"]="Lapis Lazuli Block",
  ["chisel:lapis@3"]="Lapis Lazuli Block",
  ["chisel:lapis@4"]="Lapis Lazuli Block",
  ["chisel:lapis@5"]="Lapis Lazuli Block",
  ["chisel:lapis@6"]="Lapis Lazuli Block",
  ["chisel:lapis@7"]="Lapis Lazuli Block",
  ["chisel:lapis@8"]="Lapis Lazuli Block",
  ["chisel:limestone2@7"]="Limestone",
  ["chisel:marble2@7"]="Marble",
  ["chisel:planks-acacia@0"]="Acacia Wood Planks",
  ["chisel:planks-acacia@1"]="Acacia Wood Planks",
  ["chisel:planks-acacia@10"]="Acacia Wood Planks",
  ["chisel:planks-acacia@11"]="Acacia Wood Planks",
  ["chisel:planks-acacia@12"]="Acacia Wood Planks",
  ["chisel:planks-acacia@13"]="Acacia Wood Planks",
  ["chisel:planks-acacia@14"]="Acacia Wood Planks",
  ["chisel:planks-acacia@2"]="Acacia Wood Planks",
  ["chisel:planks-acacia@3"]="Acacia Wood Planks",
  ["chisel:planks-acacia@4"]="Acacia Wood Planks",
  ["chisel:planks-acacia@5"]="Acacia Wood Planks",
  ["chisel:planks-acacia@6"]="Acacia Wood Planks",
  ["chisel:planks-acacia@7"]="Acacia Wood Planks",
  ["chisel:planks-acacia@8"]="Acacia Wood Planks",
  ["chisel:planks-acacia@9"]="Acacia Wood Planks",
  ["chisel:planks-birch@0"]="Birch Wood Planks",
  ["chisel:planks-birch@1"]="Birch Wood Planks",
  ["chisel:planks-birch@10"]="Birch Wood Planks",
  ["chisel:planks-birch@11"]="Birch Wood Planks",
  ["chisel:planks-birch@12"]="Birch Wood Planks",
  ["chisel:planks-birch@13"]="Birch Wood Planks",
  ["chisel:planks-birch@14"]="Birch Wood Planks",
  ["chisel:planks-birch@2"]="Birch Wood Planks",
  ["chisel:planks-birch@3"]="Birch Wood Planks",
  ["chisel:planks-birch@4"]="Birch Wood Planks",
  ["chisel:planks-birch@5"]="Birch Wood Planks",
  ["chisel:planks-birch@6"]="Birch Wood Planks",
  ["chisel:planks-birch@7"]="Birch Wood Planks",
  ["chisel:planks-birch@8"]="Birch Wood Planks",
  ["chisel:planks-birch@9"]="Birch Wood Planks",
  ["chisel:planks-dark-oak@0"]="Dark Oak Wood Planks",
  ["chisel:planks-dark-oak@1"]="Dark Oak Wood Planks",
  ["chisel:planks-dark-oak@10"]="Dark Oak Wood Planks",
  ["chisel:planks-dark-oak@11"]="Dark Oak Wood Planks",
  ["chisel:planks-dark-oak@12"]="Dark Oak Wood Planks",
  ["chisel:planks-dark-oak@13"]="Dark Oak Wood Planks",
  ["chisel:planks-dark-oak@14"]="Dark Oak Wood Planks",
  ["chisel:planks-dark-oak@2"]="Dark Oak Wood Planks",
  ["chisel:planks-dark-oak@3"]="Dark Oak Wood Planks",
  ["chisel:planks-dark-oak@4"]="Dark Oak Wood Planks",
  ["chisel:planks-dark-oak@5"]="Dark Oak Wood Planks",
  ["chisel:planks-dark-oak@6"]="Dark Oak Wood Planks",
  ["chisel:planks-dark-oak@7"]="Dark Oak Wood Planks",
  ["chisel:planks-dark-oak@8"]="Dark Oak Wood Planks",
  ["chisel:planks-dark-oak@9"]="Dark Oak Wood Planks",
  ["chisel:planks-jungle@0"]="Jungle Wood Planks",
  ["chisel:planks-jungle@1"]="Jungle Wood Planks",
  ["chisel:planks-jungle@10"]="Jungle Wood Planks",
  ["chisel:planks-jungle@11"]="Jungle Wood Planks",
  ["chisel:planks-jungle@12"]="Jungle Wood Planks",
  ["chisel:planks-jungle@13"]="Jungle Wood Planks",
  ["chisel:planks-jungle@14"]="Jungle Wood Planks",
  ["chisel:planks-jungle@2"]="Jungle Wood Planks",
  ["chisel:planks-jungle@3"]="Jungle Wood Planks",
  ["chisel:planks-jungle@4"]="Jungle Wood Planks",
  ["chisel:planks-jungle@5"]="Jungle Wood Planks",
  ["chisel:planks-jungle@6"]="Jungle Wood Planks",
  ["chisel:planks-jungle@7"]="Jungle Wood Planks",
  ["chisel:planks-jungle@8"]="Jungle Wood Planks",
  ["chisel:planks-jungle@9"]="Jungle Wood Planks",
  ["chisel:planks-oak@0"]="Oak Wood Planks",
  ["chisel:planks-oak@1"]="Oak Wood Planks",
  ["chisel:planks-oak@10"]="Oak Wood Planks",
  ["chisel:planks-oak@11"]="Oak Wood Planks",
  ["chisel:planks-oak@12"]="Oak Wood Planks",
  ["chisel:planks-oak@13"]="Oak Wood Planks",
  ["chisel:planks-oak@14"]="Oak Wood Planks",
  ["chisel:planks-oak@2"]="Oak Wood Planks",
  ["chisel:planks-oak@3"]="Oak Wood Planks",
  ["chisel:planks-oak@4"]="Oak Wood Planks",
  ["chisel:planks-oak@5"]="Oak Wood Planks",
  ["chisel:planks-oak@6"]="Oak Wood Planks",
  ["chisel:planks-oak@7"]="Oak Wood Planks",
  ["chisel:planks-oak@8"]="Oak Wood Planks",
  ["chisel:planks-oak@9"]="Oak Wood Planks",
  ["chisel:planks-spruce@0"]="Spruce Wood Planks",
  ["chisel:planks-spruce@1"]="Spruce Wood Planks",
  ["chisel:planks-spruce@10"]="Spruce Wood Planks",
  ["chisel:planks-spruce@11"]="Spruce Wood Planks",
  ["chisel:planks-spruce@12"]="Spruce Wood Planks",
  ["chisel:planks-spruce@13"]="Spruce Wood Planks",
  ["chisel:planks-spruce@14"]="Spruce Wood Planks",
  ["chisel:planks-spruce@2"]="Spruce Wood Planks",
  ["chisel:planks-spruce@3"]="Spruce Wood Planks",
  ["chisel:planks-spruce@4"]="Spruce Wood Planks",
  ["chisel:planks-spruce@5"]="Spruce Wood Planks",
  ["chisel:planks-spruce@6"]="Spruce Wood Planks",
  ["chisel:planks-spruce@7"]="Spruce Wood Planks",
  ["chisel:planks-spruce@8"]="Spruce Wood Planks",
  ["chisel:planks-spruce@9"]="Spruce Wood Planks",
  ["chisel:stonebrick1@0"]="Chiseled Stone",
  ["chisel:stonebrick1@1"]="Chiseled Stone",
  ["chisel:stonebrick1@2"]="Chiseled Stone",
  ["chisel:stonebrick1@3"]="Chiseled Stone",
  ["chisel:stonebrick1@4"]="Chiseled Stone",
  ["chisel:stonebrick1@5"]="Chiseled Stone",
  ["chisel:stonebrick1@6"]="Chiseled Stone",
  ["chisel:stonebrick1@7"]="Chiseled Stone",
  ["chisel:stonebrick1@8"]="Chiseled Stone",
  ["chisel:stonebrick1@9"]="Chiseled Stone",
  ["chisel:stonebrick2@0"]="Chiseled Stone",
  ["chisel:stonebrick2@1"]="Chiseled Stone",
  ["chisel:stonebrick2@2"]="Chiseled Stone",
  ["chisel:stonebrick2@3"]="Chiseled Stone",
  ["chisel:stonebrick2@4"]="Chiseled Stone",
  ["chisel:stonebrick2@5"]="Chiseled Stone",
  ["chisel:stonebrick2@6"]="Chiseled Stone",
  ["chisel:stonebrick2@7"]="Chiseled Stone",
  ["chisel:stonebrick2@8"]="Chiseled Stone",
  ["chisel:stonebrick2@9"]="Chiseled Stone",
  ["chisel:stonebrick@0"]="Chiseled Stone",
  ["chisel:stonebrick@1"]="Chiseled Stone",
  ["chisel:stonebrick@10"]="Chiseled Stone",
  ["chisel:stonebrick@11"]="Chiseled Stone",
  ["chisel:stonebrick@12"]="Chiseled Stone",
  ["chisel:stonebrick@13"]="Chiseled Stone",
  ["chisel:stonebrick@14"]="Chiseled Stone",
  ["chisel:stonebrick@15"]="Chiseled Stone",
  ["chisel:stonebrick@2"]="Chiseled Stone",
  ["chisel:stonebrick@3"]="Chiseled Stone",
  ["chisel:stonebrick@4"]="Chiseled Stone",
  ["chisel:stonebrick@5"]="Chiseled Stone",
  ["chisel:stonebrick@6"]="Chiseled Stone",
  ["chisel:stonebrick@7"]="Chiseled Stone",
  ["chisel:stonebrick@8"]="Chiseled Stone",
  ["chisel:stonebrick@9"]="Chiseled Stone",
  ["chiselsandbits:mirrorprint@*"]="Mirror Chisel Design",
  ["chiselsandbits:negativeprint@*"]="Negative Chisel Design",
  ["chiselsandbits:positiveprint@*"]="Positive Chisel Design",
  ["computercraft:turtle@0"]="Turtle",
  ["computronics:cipher@*"]="Cipher Block",
  ["computronics:iron_note_block@*"]="Iron Note Block",
  ["computronics:speaker@*"]="Speaker",
  ["computronics:tape_reader@*"]="Tape Drive",
  ["crimsonrevelations:crimson_fabric@*"]="Crimson Fabric",
  ["crimsonrevelations:crimson_fabric@0"]="Crimson Fabric",
  ["crimsonrevelations:crimson_plate@*"]="Crimson Plate",
  ["energycontrol:item_card@0"]="Energy Sensor Card",
  ["energycontrol:item_card@1"]="Counter Sensor Card",
  ["energycontrol:item_card@10"]="Energy Array Card",
  ["energycontrol:item_card@11"]="Liquid Array Card",
  ["energycontrol:item_card@13"]="Remote Toggle Card",
  ["energycontrol:item_card@14"]="Remote Vanilla Card",
  ["energycontrol:item_card@15"]="Remote Inventory Card",
  ["energycontrol:item_card@16"]="Remote Redstone Card",
  ["energycontrol:item_card@2"]="Liquid Sensor Card",
  ["energycontrol:item_card@23"]="Galacticraft Sensor Card",
  ["energycontrol:item_card@3"]="Advanced Liquid Sensor Card",
  ["energycontrol:item_card@4"]="IC2 Sensor Card",
  ["energycontrol:item_component@0"]="Advanced Circuit",
  ["energycontrol:item_component@2"]="Machine Casing",
  ["exchangers:diamond_exchanger@*"]="Diamond Exchanger",
  ["exchangers:emerald_exchanger@*"]="Emerald Exchanger",
  ["exchangers:exchanger_core_tier1@*"]="Exchanger Core (Tier 1)",
  ["exchangers:exchanger_core_tier2@*"]="Exchanger Core (Tier 2)",
  ["exchangers:exchanger_core_tier3@*"]="Exchanger Core (Tier 3)",
  ["exchangers:golden_exchanger@*"]="Golden Exchanger",
  ["exchangers:iron_exchanger@*"]="Iron Exchanger",
  ["exchangers:obsidian_exchanger@*"]="Obsidian Exchanger",
  ["exchangers:stone_exchanger@*"]="Stone Exchanger",
  ["exchangers:wooden_exchanger@*"]="Wooden Exchanger",
  ["extrabees:honey_drop@0"]="Energy Drop",
  ["extrabees:misc@1"]="Diamond Fragment",
  ["extrabees:misc@10"]="Copper Grains",
  ["extrabees:misc@11"]="Tin Grains",
  ["extrabees:misc@12"]="Nickel Grains",
  ["extrabees:misc@13"]="Lead Grains",
  ["extrabees:misc@14"]="Zinc Grains",
  ["extrabees:misc@15"]="Titanium Grains",
  ["extrabees:misc@18"]="Coal Grains",
  ["extrabees:misc@19"]="Red Dye",
  ["extrabees:misc@2"]="Emerald Fragment",
  ["extrabees:misc@20"]="Yellow Dye",
  ["extrabees:misc@21"]="Blue Dye",
  ["extrabees:misc@22"]="Green Dye",
  ["extrabees:misc@23"]="White Dye",
  ["extrabees:misc@24"]="Black Dye",
  ["extrabees:misc@25"]="Brown Dye",
  ["extrabees:misc@3"]="Ruby Fragment",
  ["extrabees:misc@4"]="Sapphire Fragment",
  ["extrabees:misc@5"]="Lapis Fragment",
  ["extrabees:misc@6"]="Iron Grains",
  ["extrabees:misc@7"]="Gold Grains",
  ["extrabees:misc@8"]="Silver Grains",
  ["extratrees:food@1"]="Orange",
  ["extratrees:leaves.decorative.0@*"]="Orchard Apple Leaves",
  ["extratrees:leaves.decorative.1@*"]="Tangerine Leaves",
  ["extratrees:leaves.decorative.2@*"]="Common Alder Leaves",
  ["extratrees:leaves.decorative.3@*"]="Great Sallow Leaves",
  ["extratrees:leaves.decorative.4@*"]="Purpleheart Leaves",
  ["extratrees:leaves.decorative.5@*"]="Blueberry Leaves",
  ["extratrees:leaves.decorative.6@*"]="Dwarf Hazel Leaves",
  ["extratrees:leaves.default.0@*"]="trees.grammar.leaves.type",
  ["extratrees:leaves.default.10@*"]="trees.grammar.leaves.type",
  ["extratrees:leaves.default.11@*"]="trees.grammar.leaves.type",
  ["extratrees:leaves.default.12@*"]="trees.grammar.leaves.type",
  ["extratrees:leaves.default.13@*"]="trees.grammar.leaves.type",
  ["extratrees:leaves.default.14@*"]="trees.grammar.leaves.type",
  ["extratrees:leaves.default.15@*"]="trees.grammar.leaves.type",
  ["extratrees:leaves.default.16@*"]="trees.grammar.leaves.type",
  ["extratrees:leaves.default.17@*"]="trees.grammar.leaves.type",
  ["extratrees:leaves.default.18@*"]="trees.grammar.leaves.type",
  ["extratrees:leaves.default.19@*"]="trees.grammar.leaves.type",
  ["extratrees:leaves.default.1@*"]="trees.grammar.leaves.type",
  ["extratrees:leaves.default.20@*"]="trees.grammar.leaves.type",
  ["extratrees:leaves.default.21@*"]="trees.grammar.leaves.type",
  ["extratrees:leaves.default.22@*"]="trees.grammar.leaves.type",
  ["extratrees:leaves.default.23@*"]="trees.grammar.leaves.type",
  ["extratrees:leaves.default.24@*"]="trees.grammar.leaves.type",
  ["extratrees:leaves.default.2@*"]="trees.grammar.leaves.type",
  ["extratrees:leaves.default.3@*"]="trees.grammar.leaves.type",
  ["extratrees:leaves.default.4@*"]="trees.grammar.leaves.type",
  ["extratrees:leaves.default.5@*"]="trees.grammar.leaves.type",
  ["extratrees:leaves.default.6@*"]="trees.grammar.leaves.type",
  ["extratrees:leaves.default.7@*"]="trees.grammar.leaves.type",
  ["extratrees:leaves.default.8@*"]="trees.grammar.leaves.type",
  ["extratrees:leaves.default.9@*"]="trees.grammar.leaves.type",
  ["extratrees:leaves.default.fruit.0@*"]="trees.grammar.leaves.type",
  ["extratrees:leaves.default.fruit.10@*"]="trees.grammar.leaves.type",
  ["extratrees:leaves.default.fruit.11@*"]="trees.grammar.leaves.type",
  ["extratrees:leaves.default.fruit.12@*"]="trees.grammar.leaves.type",
  ["extratrees:leaves.default.fruit.13@*"]="trees.grammar.leaves.type",
  ["extratrees:leaves.default.fruit.14@*"]="trees.grammar.leaves.type",
  ["extratrees:leaves.default.fruit.1@*"]="trees.grammar.leaves.type",
  ["extratrees:leaves.default.fruit.2@*"]="trees.grammar.leaves.type",
  ["extratrees:leaves.default.fruit.3@*"]="trees.grammar.leaves.type",
  ["extratrees:leaves.default.fruit.4@*"]="trees.grammar.leaves.type",
  ["extratrees:leaves.default.fruit.5@*"]="trees.grammar.leaves.type",
  ["extratrees:leaves.default.fruit.6@*"]="trees.grammar.leaves.type",
  ["extratrees:leaves.default.fruit.7@*"]="trees.grammar.leaves.type",
  ["extratrees:leaves.default.fruit.8@*"]="trees.grammar.leaves.type",
  ["extratrees:leaves.default.fruit.9@*"]="trees.grammar.leaves.type",
  ["extratrees:logs.0@0"]="Apple Wood",
  ["extratrees:logs.0@1"]="Fig Wood",
  ["extratrees:logs.0@2"]="Butternut Wood",
  ["extratrees:logs.0@3"]="Whitebeam Wood",
  ["extratrees:logs.1@0"]="Rowan Wood",
  ["extratrees:logs.1@1"]="Hemlock Wood",
  ["extratrees:logs.1@2"]="Ash Wood",
  ["extratrees:logs.1@3"]="Alder Wood",
  ["extratrees:logs.2@0"]="Beech Wood",
  ["extratrees:logs.2@1"]="Hawthorn Wood",
  ["extratrees:logs.2@2"]="Banana Wood",
  ["extratrees:logs.2@3"]="Yew Wood",
  ["extratrees:logs.3@0"]="Cypress Wood",
  ["extratrees:logs.3@1"]="Fir Wood",
  ["extratrees:logs.3@2"]="Hazel Wood",
  ["extratrees:logs.3@3"]="Hickory Wood",
  ["extratrees:logs.4@0"]="Elm Wood",
  ["extratrees:logs.4@1"]="Elder Wood",
  ["extratrees:logs.4@2"]="Holly Wood",
  ["extratrees:logs.4@3"]="Hornbeam Wood",
  ["extratrees:logs.5@0"]="Cedar Wood",
  ["extratrees:logs.5@1"]="Olive Wood",
  ["extratrees:logs.5@2"]="Sweetgum Wood",
  ["extratrees:logs.5@3"]="Locust Wood",
  ["extratrees:logs.6@0"]="Pear Wood",
  ["extratrees:logs.6@1"]="Maclura Wood",
  ["extratrees:logs.6@2"]="Brazilwood Wood",
  ["extratrees:logs.6@3"]="Logwood Wood",
  ["extratrees:logs.7@0"]="Rosewood Wood",
  ["extratrees:logs.7@1"]="Purpleheart Wood",
  ["extratrees:logs.7@2"]="Iroko Wood",
  ["extratrees:logs.7@3"]="Gingko Wood",
  ["extratrees:logs.8@1"]="Box Wood",
  ["extratrees:logs.8@2"]="Syzgium Wood",
  ["extratrees:logs.8@3"]="Pink Ivory Wood",
  ["extratrees:logs.9@1"]="Eucalyptus Wood",
  ["extratrees:logs.9@2"]="Cherry Wood",
  ["extratrees:logs.9@3"]="Cinnamon Wood",
  ["extratrees:logs.fireproof.0@0"]="Apple Wood (Fireproof)",
  ["extratrees:logs.fireproof.0@1"]="Fig Wood (Fireproof)",
  ["extratrees:logs.fireproof.0@2"]="Butternut Wood (Fireproof)",
  ["extratrees:logs.fireproof.0@3"]="Whitebeam Wood (Fireproof)",
  ["extratrees:logs.fireproof.1@0"]="Rowan Wood (Fireproof)",
  ["extratrees:logs.fireproof.1@1"]="Hemlock Wood (Fireproof)",
  ["extratrees:logs.fireproof.1@2"]="Ash Wood (Fireproof)",
  ["extratrees:logs.fireproof.1@3"]="Alder Wood (Fireproof)",
  ["extratrees:logs.fireproof.2@0"]="Beech Wood (Fireproof)",
  ["extratrees:logs.fireproof.2@1"]="Hawthorn Wood (Fireproof)",
  ["extratrees:logs.fireproof.2@2"]="Banana Wood (Fireproof)",
  ["extratrees:logs.fireproof.2@3"]="Yew Wood (Fireproof)",
  ["extratrees:logs.fireproof.3@0"]="Cypress Wood (Fireproof)",
  ["extratrees:logs.fireproof.3@1"]="Fir Wood (Fireproof)",
  ["extratrees:logs.fireproof.3@2"]="Hazel Wood (Fireproof)",
  ["extratrees:logs.fireproof.3@3"]="Hickory Wood (Fireproof)",
  ["extratrees:logs.fireproof.4@0"]="Elm Wood (Fireproof)",
  ["extratrees:logs.fireproof.4@1"]="Elder Wood (Fireproof)",
  ["extratrees:logs.fireproof.4@2"]="Holly Wood (Fireproof)",
  ["extratrees:logs.fireproof.4@3"]="Hornbeam Wood (Fireproof)",
  ["extratrees:logs.fireproof.5@0"]="Cedar Wood (Fireproof)",
  ["extratrees:logs.fireproof.5@1"]="Olive Wood (Fireproof)",
  ["extratrees:logs.fireproof.5@2"]="Sweetgum Wood (Fireproof)",
  ["extratrees:logs.fireproof.5@3"]="Locust Wood (Fireproof)",
  ["extratrees:logs.fireproof.6@0"]="Pear Wood (Fireproof)",
  ["extratrees:logs.fireproof.6@1"]="Maclura Wood (Fireproof)",
  ["extratrees:logs.fireproof.6@2"]="Brazilwood Wood (Fireproof)",
  ["extratrees:logs.fireproof.6@3"]="Logwood Wood (Fireproof)",
  ["extratrees:logs.fireproof.7@0"]="Rosewood Wood (Fireproof)",
  ["extratrees:logs.fireproof.7@1"]="Purpleheart Wood (Fireproof)",
  ["extratrees:logs.fireproof.7@2"]="Iroko Wood (Fireproof)",
  ["extratrees:logs.fireproof.7@3"]="Gingko Wood (Fireproof)",
  ["extratrees:logs.fireproof.8@1"]="Box Wood (Fireproof)",
  ["extratrees:logs.fireproof.8@2"]="Syzgium Wood (Fireproof)",
  ["extratrees:logs.fireproof.8@3"]="Pink Ivory Wood (Fireproof)",
  ["extratrees:logs.fireproof.9@1"]="Eucalyptus Wood (Fireproof)",
  ["extratrees:logs.fireproof.9@2"]="Cherry Wood (Fireproof)",
  ["extratrees:logs.fireproof.9@3"]="Cinnamon Wood (Fireproof)",
  ["extratrees:planks.0@*"]="Apple Wood Planks",
  ["extratrees:planks.1@*"]="Elm Wood Planks",
  ["extratrees:planks.2@*"]="Eucalyptus Wood Planks",
  ["extratrees:planks.fireproof.0@*"]="Apple Wood Planks (Fireproof)",
  ["extratrees:planks.fireproof.1@*"]="Elm Wood Planks (Fireproof)",
  ["extratrees:planks.fireproof.2@*"]="Eucalyptus Wood Planks (Fireproof)",
  ["fairylights:light@1"]="Red Fairy Light",
  ["fairylights:light@10"]="Lime Fairy Light",
  ["fairylights:light@11"]="Yellow Fairy Light",
  ["fairylights:light@113"]="Red Jack o'Lantern",
  ["fairylights:light@114"]="Green Jack o'Lantern",
  ["fairylights:light@115"]="Brown Jack o'Lantern",
  ["fairylights:light@116"]="Blue Jack o'Lantern",
  ["fairylights:light@117"]="Purple Jack o'Lantern",
  ["fairylights:light@118"]="Cyan Jack o'Lantern",
  ["fairylights:light@119"]="Light Gray Jack o'Lantern",
  ["fairylights:light@12"]="Light Blue Fairy Light",
  ["fairylights:light@120"]="Gray Jack o'Lantern",
  ["fairylights:light@121"]="Pink Jack o'Lantern",
  ["fairylights:light@122"]="Lime Jack o'Lantern",
  ["fairylights:light@123"]="Yellow Jack o'Lantern",
  ["fairylights:light@124"]="Light Blue Jack o'Lantern",
  ["fairylights:light@125"]="Magenta Jack o'Lantern",
  ["fairylights:light@126"]="Orange Jack o'Lantern",
  ["fairylights:light@127"]="White Jack o'Lantern",
  ["fairylights:light@129"]="Red Skull Light",
  ["fairylights:light@13"]="Magenta Fairy Light",
  ["fairylights:light@130"]="Green Skull Light",
  ["fairylights:light@131"]="Brown Skull Light",
  ["fairylights:light@132"]="Blue Skull Light",
  ["fairylights:light@133"]="Purple Skull Light",
  ["fairylights:light@134"]="Cyan Skull Light",
  ["fairylights:light@135"]="Light Gray Skull Light",
  ["fairylights:light@136"]="Gray Skull Light",
  ["fairylights:light@137"]="Pink Skull Light",
  ["fairylights:light@138"]="Lime Skull Light",
  ["fairylights:light@139"]="Yellow Skull Light",
  ["fairylights:light@14"]="Orange Fairy Light",
  ["fairylights:light@140"]="Light Blue Skull Light",
  ["fairylights:light@141"]="Magenta Skull Light",
  ["fairylights:light@142"]="Orange Skull Light",
  ["fairylights:light@143"]="White Skull Light",
  ["fairylights:light@145"]="Red Ghost Light",
  ["fairylights:light@146"]="Green Ghost Light",
  ["fairylights:light@147"]="Brown Ghost Light",
  ["fairylights:light@148"]="Blue Ghost Light",
  ["fairylights:light@149"]="Purple Ghost Light",
  ["fairylights:light@15"]="White Fairy Light",
  ["fairylights:light@150"]="Cyan Ghost Light",
  ["fairylights:light@151"]="Light Gray Ghost Light",
  ["fairylights:light@152"]="Gray Ghost Light",
  ["fairylights:light@153"]="Pink Ghost Light",
  ["fairylights:light@154"]="Lime Ghost Light",
  ["fairylights:light@155"]="Yellow Ghost Light",
  ["fairylights:light@156"]="Light Blue Ghost Light",
  ["fairylights:light@157"]="Magenta Ghost Light",
  ["fairylights:light@158"]="Orange Ghost Light",
  ["fairylights:light@159"]="White Ghost Light",
  ["fairylights:light@161"]="Red Spider Light",
  ["fairylights:light@162"]="Green Spider Light",
  ["fairylights:light@163"]="Brown Spider Light",
  ["fairylights:light@164"]="Blue Spider Light",
  ["fairylights:light@165"]="Purple Spider Light",
  ["fairylights:light@166"]="Cyan Spider Light",
  ["fairylights:light@167"]="Light Gray Spider Light",
  ["fairylights:light@168"]="Gray Spider Light",
  ["fairylights:light@169"]="Pink Spider Light",
  ["fairylights:light@17"]="Red Paper Lantern",
  ["fairylights:light@170"]="Lime Spider Light",
  ["fairylights:light@171"]="Yellow Spider Light",
  ["fairylights:light@172"]="Light Blue Spider Light",
  ["fairylights:light@173"]="Magenta Spider Light",
  ["fairylights:light@174"]="Orange Spider Light",
  ["fairylights:light@175"]="White Spider Light",
  ["fairylights:light@177"]="Red Witch Light",
  ["fairylights:light@178"]="Green Witch Light",
  ["fairylights:light@179"]="Brown Witch Light",
  ["fairylights:light@18"]="Green Paper Lantern",
  ["fairylights:light@180"]="Blue Witch Light",
  ["fairylights:light@181"]="Purple Witch Light",
  ["fairylights:light@182"]="Cyan Witch Light",
  ["fairylights:light@183"]="Light Gray Witch Light",
  ["fairylights:light@184"]="Gray Witch Light",
  ["fairylights:light@185"]="Pink Witch Light",
  ["fairylights:light@186"]="Lime Witch Light",
  ["fairylights:light@187"]="Yellow Witch Light",
  ["fairylights:light@188"]="Light Blue Witch Light",
  ["fairylights:light@189"]="Magenta Witch Light",
  ["fairylights:light@19"]="Brown Paper Lantern",
  ["fairylights:light@190"]="Orange Witch Light",
  ["fairylights:light@191"]="White Witch Light",
  ["fairylights:light@193"]="Red Snowflake Light",
  ["fairylights:light@194"]="Green Snowflake Light",
  ["fairylights:light@195"]="Brown Snowflake Light",
  ["fairylights:light@196"]="Blue Snowflake Light",
  ["fairylights:light@197"]="Purple Snowflake Light",
  ["fairylights:light@198"]="Cyan Snowflake Light",
  ["fairylights:light@199"]="Light Gray Snowflake Light",
  ["fairylights:light@2"]="Green Fairy Light",
  ["fairylights:light@20"]="Blue Paper Lantern",
  ["fairylights:light@200"]="Gray Snowflake Light",
  ["fairylights:light@201"]="Pink Snowflake Light",
  ["fairylights:light@202"]="Lime Snowflake Light",
  ["fairylights:light@203"]="Yellow Snowflake Light",
  ["fairylights:light@204"]="Light Blue Snowflake Light",
  ["fairylights:light@205"]="Magenta Snowflake Light",
  ["fairylights:light@206"]="Orange Snowflake Light",
  ["fairylights:light@207"]="White Snowflake Light",
  ["fairylights:light@209"]="Red Icicle Lights",
  ["fairylights:light@21"]="Purple Paper Lantern",
  ["fairylights:light@210"]="Green Icicle Lights",
  ["fairylights:light@211"]="Brown Icicle Lights",
  ["fairylights:light@212"]="Blue Icicle Lights",
  ["fairylights:light@213"]="Purple Icicle Lights",
  ["fairylights:light@214"]="Cyan Icicle Lights",
  ["fairylights:light@215"]="Light Gray Icicle Lights",
  ["fairylights:light@216"]="Gray Icicle Lights",
  ["fairylights:light@217"]="Pink Icicle Lights",
  ["fairylights:light@218"]="Lime Icicle Lights",
  ["fairylights:light@219"]="Yellow Icicle Lights",
  ["fairylights:light@22"]="Cyan Paper Lantern",
  ["fairylights:light@220"]="Light Blue Icicle Lights",
  ["fairylights:light@221"]="Magenta Icicle Lights",
  ["fairylights:light@222"]="Orange Icicle Lights",
  ["fairylights:light@223"]="White Icicle Lights",
  ["fairylights:light@225"]="Red Meteor Light",
  ["fairylights:light@226"]="Green Meteor Light",
  ["fairylights:light@227"]="Brown Meteor Light",
  ["fairylights:light@228"]="Blue Meteor Light",
  ["fairylights:light@229"]="Purple Meteor Light",
  ["fairylights:light@23"]="Light Gray Paper Lantern",
  ["fairylights:light@230"]="Cyan Meteor Light",
  ["fairylights:light@231"]="Light Gray Meteor Light",
  ["fairylights:light@232"]="Gray Meteor Light",
  ["fairylights:light@233"]="Pink Meteor Light",
  ["fairylights:light@234"]="Lime Meteor Light",
  ["fairylights:light@235"]="Yellow Meteor Light",
  ["fairylights:light@236"]="Light Blue Meteor Light",
  ["fairylights:light@237"]="Magenta Meteor Light",
  ["fairylights:light@238"]="Orange Meteor Light",
  ["fairylights:light@239"]="White Meteor Light",
  ["fairylights:light@24"]="Gray Paper Lantern",
  ["fairylights:light@25"]="Pink Paper Lantern",
  ["fairylights:light@26"]="Lime Paper Lantern",
  ["fairylights:light@27"]="Yellow Paper Lantern",
  ["fairylights:light@28"]="Light Blue Paper Lantern",
  ["fairylights:light@29"]="Magenta Paper Lantern",
  ["fairylights:light@3"]="Brown Fairy Light",
  ["fairylights:light@30"]="Orange Paper Lantern",
  ["fairylights:light@31"]="White Paper Lantern",
  ["fairylights:light@33"]="Red Orb Lantern",
  ["fairylights:light@34"]="Green Orb Lantern",
  ["fairylights:light@35"]="Brown Orb Lantern",
  ["fairylights:light@36"]="Blue Orb Lantern",
  ["fairylights:light@37"]="Purple Orb Lantern",
  ["fairylights:light@38"]="Cyan Orb Lantern",
  ["fairylights:light@39"]="Light Gray Orb Lantern",
  ["fairylights:light@4"]="Blue Fairy Light",
  ["fairylights:light@40"]="Gray Orb Lantern",
  ["fairylights:light@41"]="Pink Orb Lantern",
  ["fairylights:light@42"]="Lime Orb Lantern",
  ["fairylights:light@43"]="Yellow Orb Lantern",
  ["fairylights:light@44"]="Light Blue Orb Lantern",
  ["fairylights:light@45"]="Magenta Orb Lantern",
  ["fairylights:light@46"]="Orange Orb Lantern",
  ["fairylights:light@47"]="White Orb Lantern",
  ["fairylights:light@49"]="Red Flower Light",
  ["fairylights:light@5"]="Purple Fairy Light",
  ["fairylights:light@50"]="Green Flower Light",
  ["fairylights:light@51"]="Brown Flower Light",
  ["fairylights:light@52"]="Blue Flower Light",
  ["fairylights:light@53"]="Purple Flower Light",
  ["fairylights:light@54"]="Cyan Flower Light",
  ["fairylights:light@55"]="Light Gray Flower Light",
  ["fairylights:light@56"]="Gray Flower Light",
  ["fairylights:light@57"]="Pink Flower Light",
  ["fairylights:light@58"]="Lime Flower Light",
  ["fairylights:light@59"]="Yellow Flower Light",
  ["fairylights:light@6"]="Cyan Fairy Light",
  ["fairylights:light@60"]="Light Blue Flower Light",
  ["fairylights:light@61"]="Magenta Flower Light",
  ["fairylights:light@62"]="Orange Flower Light",
  ["fairylights:light@63"]="White Flower Light",
  ["fairylights:light@65"]="Red Ornate Lantern",
  ["fairylights:light@66"]="Green Ornate Lantern",
  ["fairylights:light@67"]="Brown Ornate Lantern",
  ["fairylights:light@68"]="Blue Ornate Lantern",
  ["fairylights:light@69"]="Purple Ornate Lantern",
  ["fairylights:light@7"]="Light Gray Fairy Light",
  ["fairylights:light@70"]="Cyan Ornate Lantern",
  ["fairylights:light@71"]="Light Gray Ornate Lantern",
  ["fairylights:light@72"]="Gray Ornate Lantern",
  ["fairylights:light@73"]="Pink Ornate Lantern",
  ["fairylights:light@74"]="Lime Ornate Lantern",
  ["fairylights:light@75"]="Yellow Ornate Lantern",
  ["fairylights:light@76"]="Light Blue Ornate Lantern",
  ["fairylights:light@77"]="Magenta Ornate Lantern",
  ["fairylights:light@78"]="Orange Ornate Lantern",
  ["fairylights:light@79"]="White Ornate Lantern",
  ["fairylights:light@8"]="Gray Fairy Light",
  ["fairylights:light@81"]="Red Oil Lantern",
  ["fairylights:light@82"]="Green Oil Lantern",
  ["fairylights:light@83"]="Brown Oil Lantern",
  ["fairylights:light@84"]="Blue Oil Lantern",
  ["fairylights:light@85"]="Purple Oil Lantern",
  ["fairylights:light@86"]="Cyan Oil Lantern",
  ["fairylights:light@87"]="Light Gray Oil Lantern",
  ["fairylights:light@88"]="Gray Oil Lantern",
  ["fairylights:light@89"]="Pink Oil Lantern",
  ["fairylights:light@9"]="Pink Fairy Light",
  ["fairylights:light@90"]="Lime Oil Lantern",
  ["fairylights:light@91"]="Yellow Oil Lantern",
  ["fairylights:light@92"]="Light Blue Oil Lantern",
  ["fairylights:light@93"]="Magenta Oil Lantern",
  ["fairylights:light@94"]="Orange Oil Lantern",
  ["fairylights:light@95"]="White Oil Lantern",
  ["fairylights:pennant@1"]="Red Pennant",
  ["fairylights:pennant@10"]="Lime Pennant",
  ["fairylights:pennant@11"]="Yellow Pennant",
  ["fairylights:pennant@12"]="Light Blue Pennant",
  ["fairylights:pennant@13"]="Magenta Pennant",
  ["fairylights:pennant@14"]="Orange Pennant",
  ["fairylights:pennant@15"]="White Pennant",
  ["fairylights:pennant@2"]="Green Pennant",
  ["fairylights:pennant@3"]="Brown Pennant",
  ["fairylights:pennant@4"]="Blue Pennant",
  ["fairylights:pennant@5"]="Purple Pennant",
  ["fairylights:pennant@6"]="Cyan Pennant",
  ["fairylights:pennant@7"]="Light Gray Pennant",
  ["fairylights:pennant@8"]="Gray Pennant",
  ["fairylights:pennant@9"]="Pink Pennant",
  ["forbiddenmagicre:black_rose@0"]="Umbral Rose",
  ["forbiddenmagicre:log_tainted@0"]="Tainted Log",
  ["forbiddenmagicre:tainted_stone@0"]="Tainted Stone",
  ["forestry:ash@*"]="Ash",
  ["forestry:ash@0"]="Ash",
  ["forestry:bee_chest@*"]="Apiarist's Chest",
  ["forestry:bee_combs@*"]="Honey Comb",
  ["forestry:bee_combs@0"]="Honey Comb",
  ["forestry:bee_combs@15"]="Mossy Comb",
  ["forestry:bee_combs@16"]="Mellow Comb",
  ["forestry:bee_combs@2"]="Simmering Comb",
  ["forestry:bee_combs@3"]="Stringy Comb",
  ["forestry:bee_combs@4"]="Frozen Comb",
  ["forestry:bee_combs@5"]="Dripping Comb",
  ["forestry:bee_combs@6"]="Silky Comb",
  ["forestry:bee_combs@7"]="Parched Comb",
  ["forestry:beeswax@*"]="Beeswax",
  ["forestry:bronze_pickaxe@*"]="Survivalist's Pickaxe",
  ["forestry:bronze_shovel@*"]="Survivalist's Shovel",
  ["forestry:can@*"]="Can",
  ["forestry:capsule@*"]="Wax Capsule",
  ["forestry:carton@*"]="Carton",
  ["forestry:climatiser@0"]="Greenhouse Hygroregulator",
  ["forestry:crafting_material@2"]="Silk Wisp",
  ["forestry:crafting_material@3"]="Woven Silk",
  ["forestry:crafting_material@6"]="Scented Paneling",
  ["forestry:fertilizer_bio@*"]="Compost",
  ["forestry:fertilizer_compound@*"]="Fertilizer",
  ["forestry:flexible_casing@*"]="Flexible Casing",
  ["forestry:frame_proven@0"]="Proven Frame",
  ["forestry:frame_untreated@*"]="Untreated Frame",
  ["forestry:fruits@4"]="Plum",
  ["forestry:greenhouse.window@*"]="Greenhouse Window",
  ["forestry:greenhouse.window_up@*"]="Greenhouse Roof Window",
  ["forestry:greenhouse@0"]="Greenhouse Block",
  ["forestry:hardened_machine@*"]="Hardened Casing",
  ["forestry:honey_drop@*"]="Honey Drop",
  ["forestry:honey_drop@0"]="Honey Drop",
  ["forestry:honeydew@*"]="Honeydew",
  ["forestry:honeydew@0"]="Honeydew",
  ["forestry:impregnated_casing@*"]="Impregnated Casing",
  ["forestry:impregnated_casing@0"]="Impregnated Casing",
  ["forestry:ingot_bronze@0"]="Bronze Ingot",
  ["forestry:ingot_copper@0"]="Copper Ingot",
  ["forestry:ingot_tin@0"]="Tin Ingot",
  ["forestry:leaves.decorative.0@*"]="Apple Oak Leaves",
  ["forestry:leaves.decorative.1@*"]="Teak Leaves",
  ["forestry:leaves.decorative.2@*"]="Papaya Leaves",
  ["forestry:leaves.default.0@*"]="trees.grammar.leaves.type",
  ["forestry:leaves.default.1@*"]="trees.grammar.leaves.type",
  ["forestry:leaves.default.2@*"]="trees.grammar.leaves.type",
  ["forestry:leaves.default.3@*"]="trees.grammar.leaves.type",
  ["forestry:leaves.default.4@*"]="trees.grammar.leaves.type",
  ["forestry:leaves.default.5@*"]="trees.grammar.leaves.type",
  ["forestry:leaves.default.6@*"]="trees.grammar.leaves.type",
  ["forestry:leaves.default.7@*"]="trees.grammar.leaves.type",
  ["forestry:leaves.default.8@*"]="trees.grammar.leaves.type",
  ["forestry:leaves.default.fruit.0@*"]="trees.grammar.leaves.type",
  ["forestry:leaves.default.fruit.1@*"]="trees.grammar.leaves.type",
  ["forestry:leaves@*"]="trees.grammar.leaves.type",
  ["forestry:logs.0@0"]="Larch Wood",
  ["forestry:logs.0@1"]="Teak Wood",
  ["forestry:logs.0@2"]="Desert Acacia Wood",
  ["forestry:logs.0@3"]="Lime Wood",
  ["forestry:logs.1@0"]="Chestnut Wood",
  ["forestry:logs.1@1"]="Wenge Wood",
  ["forestry:logs.1@2"]="Baobab Wood",
  ["forestry:logs.1@3"]="Sequoia Wood",
  ["forestry:logs.2@0"]="Kapok Wood",
  ["forestry:logs.2@1"]="Ebony Wood",
  ["forestry:logs.2@2"]="Mahogany Wood",
  ["forestry:logs.2@3"]="Balsa Wood",
  ["forestry:logs.3@0"]="Willow Wood",
  ["forestry:logs.3@1"]="Walnut Wood",
  ["forestry:logs.3@2"]="Greenheart Wood",
  ["forestry:logs.3@3"]="Cherry Wood",
  ["forestry:logs.4@0"]="Mahoe Wood",
  ["forestry:logs.4@1"]="Poplar Wood",
  ["forestry:logs.4@2"]="Palm Wood",
  ["forestry:logs.4@3"]="Papaya Wood",
  ["forestry:logs.5@0"]="Pine Wood",
  ["forestry:logs.5@1"]="Plum Wood",
  ["forestry:logs.5@2"]="Maple Wood",
  ["forestry:logs.5@3"]="Citrus Wood",
  ["forestry:logs.6@0"]="Giant Sequoia Wood",
  ["forestry:logs.6@1"]="Ipe Wood",
  ["forestry:logs.6@2"]="Padauk Wood",
  ["forestry:logs.6@3"]="Cocobolo Wood",
  ["forestry:logs.7@0"]="Zebrawood Wood",
  ["forestry:logs.fireproof.0@0"]="Larch Wood (Fireproof)",
  ["forestry:logs.fireproof.0@1"]="Teak Wood (Fireproof)",
  ["forestry:logs.fireproof.0@3"]="Lime Wood (Fireproof)",
  ["forestry:logs.fireproof.1@0"]="Chestnut Wood (Fireproof)",
  ["forestry:logs.fireproof.1@1"]="Wenge Wood (Fireproof)",
  ["forestry:logs.fireproof.1@2"]="Baobab Wood (Fireproof)",
  ["forestry:logs.fireproof.1@3"]="Sequoia Wood (Fireproof)",
  ["forestry:logs.fireproof.2@0"]="Kapok Wood (Fireproof)",
  ["forestry:logs.fireproof.2@1"]="Ebony Wood (Fireproof)",
  ["forestry:logs.fireproof.2@2"]="Mahogany Wood (Fireproof)",
  ["forestry:logs.fireproof.2@3"]="Balsa Wood (Fireproof)",
  ["forestry:logs.fireproof.3@0"]="Willow Wood (Fireproof)",
  ["forestry:logs.fireproof.3@1"]="Walnut Wood (Fireproof)",
  ["forestry:logs.fireproof.3@2"]="Greenheart Wood (Fireproof)",
  ["forestry:logs.fireproof.3@3"]="Cherry Wood (Fireproof)",
  ["forestry:logs.fireproof.4@0"]="Mahoe Wood (Fireproof)",
  ["forestry:logs.fireproof.4@1"]="Poplar Wood (Fireproof)",
  ["forestry:logs.fireproof.4@2"]="Palm Wood (Fireproof)",
  ["forestry:logs.fireproof.4@3"]="Papaya Wood (Fireproof)",
  ["forestry:logs.fireproof.5@0"]="Pine Wood (Fireproof)",
  ["forestry:logs.fireproof.5@1"]="Plum Wood (Fireproof)",
  ["forestry:logs.fireproof.5@2"]="Maple Wood (Fireproof)",
  ["forestry:logs.fireproof.5@3"]="Citrus Wood (Fireproof)",
  ["forestry:logs.fireproof.6@0"]="Giant Sequoia Wood (Fireproof)",
  ["forestry:logs.fireproof.6@1"]="Ipe Wood (Fireproof)",
  ["forestry:logs.fireproof.6@2"]="Padauk Wood (Fireproof)",
  ["forestry:logs.fireproof.6@3"]="Cocobolo Wood (Fireproof)",
  ["forestry:logs.fireproof.7@0"]="Zebrawood Wood (Fireproof)",
  ["forestry:logs.vanilla.fireproof.0@0"]="Oak Wood (Fireproof)",
  ["forestry:logs.vanilla.fireproof.0@1"]="Spruce Wood (Fireproof)",
  ["forestry:logs.vanilla.fireproof.0@2"]="Birch Wood (Fireproof)",
  ["forestry:logs.vanilla.fireproof.0@3"]="Jungle Wood (Fireproof)",
  ["forestry:logs.vanilla.fireproof.1@0"]="Acacia Wood (Fireproof)",
  ["forestry:logs.vanilla.fireproof.1@1"]="Dark Oak Wood (Fireproof)",
  ["forestry:mulch@0"]="Mulch",
  ["forestry:oak_stick@*"]="Impregnated Stick",
  ["forestry:oak_stick@0"]="Impregnated Stick",
  ["forestry:peat@*"]="Peat",
  ["forestry:planks.0@*"]="Larch Wood Planks",
  ["forestry:planks.1@*"]="Mahoe Wood Planks",
  ["forestry:planks.fireproof.0@*"]="Larch Wood Planks (Fireproof)",
  ["forestry:planks.fireproof.1@*"]="Mahoe Wood Planks (Fireproof)",
  ["forestry:planks.vanilla.fireproof.0@*"]="Oak Wood Planks (Fireproof)",
  ["forestry:pollen@0"]="Pollen Cluster",
  ["forestry:portable_alyzer@*"]="Portable Analyzer",
  ["forestry:propolis@*"]="Propolis",
  ["forestry:refractory_wax@*"]="Refractory Wax",
  ["forestry:royal_jelly@*"]="Royal Jelly",
  ["forestry:royal_jelly@0"]="Royal Jelly",
  ["forestry:sapling_ge@*"]="tile.for.sapling_ge.name",
  ["forestry:slabs.fireproof.0@2"]="Desert Acacia Wood Slab (Fireproof)",
  ["forestry:stamps@*"]="Stamp (1n)",
  ["forestry:sturdy_machine@*"]="Sturdy Casing",
  ["forestry:thermionic_tubes@0"]="Copper Electron Tube",
  ["forestry:thermionic_tubes@10"]="Apatine Electron Tube",
  ["forestry:thermionic_tubes@12"]="Ender Electron Tube",
  ["forestry:thermionic_tubes@2"]="Bronze Electron Tube",
  ["forestry:thermionic_tubes@3"]="Iron Electron Tube",
  ["forestry:thermionic_tubes@5"]="Diamantine Electron Tube",
  ["forestry:thermionic_tubes@6"]="Obsidian Electron Tube",
  ["forestry:wood_pile@*"]="Wood Pile",
  ["forestry:wood_pile_decorative@*"]="Decorative Wood Pile",
  ["forestry:wood_pulp@0"]="Wood Pulp",
  ["galacticraftcore:basic_block_moon@14"]="Moon Dungeon Brick",
  ["galacticraftcore:basic_block_moon@4"]="Moon Rock",
  ["galacticraftcore:basic_item@10"]="Compressed Bronze",
  ["galacticraftcore:basic_item@13"]="Basic Wafer",
  ["galacticraftcore:basic_item@14"]="Advanced Wafer",
  ["galacticraftcore:basic_item@3"]="Copper Ingot",
  ["galacticraftcore:basic_item@4"]="Tin Ingot",
  ["galacticraftcore:basic_item@6"]="Compressed Copper",
  ["galacticraftcore:basic_item@7"]="Compressed Tin",
  ["galacticraftcore:canister@*"]="Tin Canister",
  ["galacticraftcore:cheese_curd@0"]="Cheese Curd",
  ["galacticraftcore:emergency_kit@0"]="Space Emergency Kit",
  ["galacticraftcore:food@7"]="Beef Patty (Cooked)",
  ["galacticraftcore:fuel_canister_partial@1"]="Filled Fuel Canister",
  ["galacticraftcore:heavy_plating@0"]="Heavy-Duty Plate",
  ["galacticraftcore:ic2compat@7"]="Tiny Pile of Titanium Dust",
  ["galacticraftcore:item_basic_moon@1"]="Compressed Meteoric Iron",
  ["galacticraftcore:meteoric_iron_raw@0"]="Raw Meteoric Iron",
  ["galacticraftcore:unlit_torch@0"]="Torch",
  ["galacticraftplanets:asteroids_block@0"]="Asteroid Rock",
  ["galacticraftplanets:asteroids_block@1"]="Asteroid Rock",
  ["galacticraftplanets:asteroids_block@2"]="Asteroid Rock",
  ["galacticraftplanets:basic_item_venus@2"]="Radioisotope Core",
  ["galacticraftplanets:item_basic_asteroids@5"]="Heavy-Duty Plate",
  ["galacticraftplanets:item_basic_asteroids@6"]="Compressed Titanium",
  ["galacticraftplanets:item_basic_mars@3"]="Heavy-Duty Plate",
  ["galacticraftplanets:item_basic_mars@5"]="Compressed Desh",
  ["galacticraftplanets:mars@4"]="Mars Cobblestone",
  ["galacticraftplanets:mars@7"]="Mars Dungeon Brick",
  ["genetics:misc@3"]="Enzyme",
  ["gravisuit:advancedchainsaw@*"]="Advanced Chainsaw",
  ["gravisuit:advanceddrill@*"]="Advanced Diamond Drill",
  ["gravisuit:advancedelectricjetpack@*"]="Advanced Electric Jetpack",
  ["gravisuit:advancedlappack@*"]="Advanced Lappack",
  ["gravisuit:advancednanochestplate@*"]="Advanced Nano Chestplate",
  ["gravisuit:advancednuclearnanochestplate@*"]="Advanced Nuclear Nano Chestplate",
  ["gravisuit:coolingcore@*"]="Cooling Core",
  ["gravisuit:gravisuit@*"]="Gravitation Chestplate",
  ["gravisuit:gravitationengine@*"]="Gravitation Engine",
  ["gravisuit:magnetron@*"]="Magnetron",
  ["gravisuit:superconductorcover@*"]="Super Conductor Cover",
  ["gravisuit:ultimatelappack@*"]="Ultimate Lappack",
  ["gravisuit:vajracore@*"]="Vajra Core",
  ["ic2:blockfoam@0"]="Construction Foam",
  ["ic2:blockrubsapling@0"]="Rubber Tree Sapling",
  ["ic2:blockrubwood@0"]="Rubber Wood",
  ["ic2:blockwall@*"]="Construction Foam Wall",
  ["ic2:blockwool@*"]="Construction Foam Wool",
  ["ic2:coffee@1"]="Dark Coffee",
  ["ic2:itembarrel@*"]="Empty Booze Barrel",
  ["ic2:itembatre@*"]="RE-Battery",
  ["ic2:itemcellempty@1"]="Water Cell",
  ["ic2:itemcellempty@2"]="Lava Cell",
  ["ic2:itemfoamsprayer@*"]="CF Sprayer",
  ["ic2:itemheatstorage@0"]="10k Coolant Cell",
  ["ic2:itemic2boats@2"]="Rubber Boat Broken",
  ["ic2:itemmisc@100"]="Compressed Air Cell",
  ["ic2:itemmisc@105"]="Electrolyzed Water Cell",
  ["ic2:itemmisc@108"]="Plasma Cell",
  ["ic2:itemmisc@11"]="Netherrack Dust",
  ["ic2:itemmisc@12"]="Charcoal Dust",
  ["ic2:itemmisc@13"]="Hydrated Charcoal Dust",
  ["ic2:itemmisc@14"]="Rare Earth Dust",
  ["ic2:itemmisc@150"]="Grin Powder",
  ["ic2:itemmisc@153"]="Coffee Beans",
  ["ic2:itemmisc@158"]="Hemp Seeds",
  ["ic2:itemmisc@159"]="Hemp",
  ["ic2:itemmisc@200"]="Scrap",
  ["ic2:itemmisc@202"]="UU-Matter",
  ["ic2:itemmisc@251"]="Compressed Coal Ball",
  ["ic2:itemmisc@253"]="Industrial Diamond",
  ["ic2:itemmisc@256"]="Carbon Plate",
  ["ic2:itemmisc@257"]="Advanced Alloy",
  ["ic2:itemmisc@259"]="Dense Copper Plate",
  ["ic2:itemmisc@263"]="Magnet",
  ["ic2:itemmisc@264"]="Plasma Core",
  ["ic2:itemmisc@300"]="Scrap Metal Chunk",
  ["ic2:itemmisc@303"]="Obsidian Blade",
  ["ic2:itemmisc@351"]="Compressed Plants",
  ["ic2:itemmisc@352"]="H. Coal",
  ["ic2:itemmisc@356"]="Compressed Bio Ball",
  ["ic2:itemmisc@450"]="Rubber",
  ["ic2:itemmisc@550"]="Re-Enriched Uranium Cell",
  ["ic2:itemmisc@551"]="Re-Enriched Redstone Uranium Cell",
  ["ic2:itemmisc@552"]="Re-Enriched Blaze Uranium Cell",
  ["ic2:itemmisc@553"]="Re-Enriched EnderPearl Uranium Cell",
  ["ic2:itemmisc@554"]="Re-Enriched NetherStar Uranium Cell",
  ["ic2:itemmisc@555"]="Re-Enriched Charcoal Uranium Cell",
  ["ic2:itemmisc@57"]="Redstone Enriched Uranium Ingot",
  ["ic2:itemmisc@58"]="Blaze Enriched Uranium Ingot",
  ["ic2:itemmisc@59"]="EnderPearl Enriched Uranium Ingot",
  ["ic2:itemmisc@60"]="NetherStar Enriched Uranium Ingot",
  ["ic2:itemmisc@61"]="Charcoal Enriched Uranium Ingot",
  ["ic2:itemmisc@7"]="Hydrated Coal Dust",
  ["ic2:itemmisc@8"]="Clay Dust",
  ["ic2:itemmisc@9"]="Obsidian Dust",
  ["ic2:itemnouse@0"]="No Use",
  ["ic2:itemteas@1"]="Black Tea",
  ["ic2:itemterrawart@0"]="Terra Wart",
  ["ic2:leaves@0"]="Leaves",
  ["industrialforegoing:artificial_dye@0"]="White Artificial Dye",
  ["industrialforegoing:artificial_dye@1"]="Orange Artificial Dye",
  ["industrialforegoing:artificial_dye@10"]="Purple Artificial Dye",
  ["industrialforegoing:artificial_dye@11"]="Blue Artificial Dye",
  ["industrialforegoing:artificial_dye@12"]="Brown Artificial Dye",
  ["industrialforegoing:artificial_dye@13"]="Green Artificial Dye",
  ["industrialforegoing:artificial_dye@14"]="Red Artificial Dye",
  ["industrialforegoing:artificial_dye@15"]="Black Artificial Dye",
  ["industrialforegoing:artificial_dye@2"]="Magenta Artificial Dye",
  ["industrialforegoing:artificial_dye@3"]="Light Blue Artificial Dye",
  ["industrialforegoing:artificial_dye@4"]="Yellow Artificial Dye",
  ["industrialforegoing:artificial_dye@5"]="Lime Artificial Dye",
  ["industrialforegoing:artificial_dye@6"]="Pink Artificial Dye",
  ["industrialforegoing:artificial_dye@7"]="Gray Artificial Dye",
  ["industrialforegoing:artificial_dye@8"]="Light Gray Artificial Dye",
  ["industrialforegoing:artificial_dye@9"]="Cyan Artificial Dye",
  ["industrialforegoing:conveyor@*"]="White Conveyor Belt",
  ["industrialforegoing:dryrubber@*"]="Dry Rubber",
  ["industrialforegoing:fertilizer@0"]="Fertilizer",
  ["industrialforegoing:laser_lens@*"]="White Laser Lens",
  ["industrialforegoing:laser_lens_inverted@*"]="White Laser Lens (Inverted)",
  ["industrialforegoing:pink_slime@0"]="Pink Slime",
  ["industrialforegoing:pink_slime_ingot@0"]="Pink Slime Ingot",
  ["industrialforegoing:tinydryrubber@0"]="Tiny Dry Rubber",
  ["isorropia:chocolate_milk_bucket@0"]="Chocolate Bucket",
  ["isorropia:ink_egg@0"]="Ink Egg",
  ["logisticspipes:chip_advanced@0"]="Advanced Chip",
  ["logisticspipes:chip_basic@0"]="Basic Chip",
  ["logisticspipes:chip_fpga@0"]="FPGA",
  ["logisticspipes:module_blank@*"]="Blank Module",
  ["logisticspipes:module_enchantment_sink@*"]="Enchantment Sink Module",
  ["logisticspipes:module_extractor@*"]="Extractor Module",
  ["logisticspipes:module_item_sink@*"]="ItemSink Module",
  ["logisticspipes:pipe_basic@*"]="Basic Logistics Pipe",
  ["logisticspipes:pipe_chassis_mk1@*"]="Logistics Chassis Mk1",
  ["logisticspipes:pipe_chassis_mk2@*"]="Logistics Chassis Mk2",
  ["logisticspipes:pipe_chassis_mk3@*"]="Logistics Chassis Mk3",
  ["logisticspipes:pipe_chassis_mk4@*"]="Logistics Chassis Mk4",
  ["logisticspipes:pipe_fluid_basic@*"]="Logistics Fluid Basic Pipe",
  ["logisticspipes:pipe_fluid_supplier@*"]="Logistics Fluid Container Supplier",
  ["logisticspipes:pipe_provider@*"]="Provider Logistics Pipe",
  ["logisticspipes:pipe_request@*"]="Request Logistics Pipe",
  ["magicbees:drop@1"]="Intellect Drop",
  ["magicbees:pollen@0"]="Unusual Pollen",
  ["magicbees:resource@0"]="Lore Fragment",
  ["magicbees:resource@2"]="Concentrated Compound",
  ["magicbees:resource@3"]="Wither Skeleton Bone Chip",
  ["magicbees:resource@5"]="Draconic Dust",
  ["magicbees:wax@0"]="Magic Wax",
  ["magicbees:wax@1"]="Soulful Wax",
  ["microblockcbe:saw_diamond@*"]="Diamond Saw",
  ["minecraft:anvil@*"]="Anvil",
  ["minecraft:apple@0"]="Apple",
  ["minecraft:bed@*"]="White Bed",
  ["minecraft:beef@*"]="Raw Beef",
  ["minecraft:beef@0"]="Raw Beef",
  ["minecraft:beetroot@0"]="Beetroot",
  ["minecraft:beetroot_seeds@0"]="Beetroot Seeds",
  ["minecraft:black_shulker_box@0"]="Black Shulker Box",
  ["minecraft:blaze_powder@*"]="Blaze Powder",
  ["minecraft:blaze_rod@*"]="Blaze Rod",
  ["minecraft:blue_shulker_box@0"]="Blue Shulker Box",
  ["minecraft:boat@*"]="Oak Boat",
  ["minecraft:bone@*"]="Bone",
  ["minecraft:book@*"]="Book",
  ["minecraft:bookshelf@*"]="Bookshelf",
  ["minecraft:bow@*"]="Bow",
  ["minecraft:bowl@*"]="Bowl",
  ["minecraft:bread@*"]="Bread",
  ["minecraft:brick@*"]="Brick",
  ["minecraft:brick_block@*"]="Bricks",
  ["minecraft:brown_mushroom@*"]="Mushroom",
  ["minecraft:brown_mushroom@0"]="Mushroom",
  ["minecraft:brown_shulker_box@0"]="Brown Shulker Box",
  ["minecraft:bucket@*"]="Bucket",
  ["minecraft:cactus@*"]="Cactus",
  ["minecraft:carrot@0"]="Carrot",
  ["minecraft:chainmail_boots@*"]="Chain Boots",
  ["minecraft:chainmail_chestplate@*"]="Chain Chestplate",
  ["minecraft:chainmail_helmet@*"]="Chain Helmet",
  ["minecraft:chainmail_leggings@*"]="Chain Leggings",
  ["minecraft:chest@*"]="Oak Chest",
  ["minecraft:chest_minecart@*"]="Chest Cart",
  ["minecraft:chicken@*"]="Raw Chicken",
  ["minecraft:chorus_flower@0"]="Chorus Flower",
  ["minecraft:chorus_fruit@*"]="Chorus Fruit",
  ["minecraft:clay@*"]="Clay",
  ["minecraft:clay_ball@*"]="Clay",
  ["minecraft:clock@*"]="Clock",
  ["minecraft:coal@*"]="Coal",
  ["minecraft:coal_ore@*"]="Coal Ore",
  ["minecraft:cobblestone@*"]="Cobblestone",
  ["minecraft:command_block@0"]="Command Block",
  ["minecraft:comparator@*"]="Redstone Comparator",
  ["minecraft:compass@*"]="Compass",
  ["minecraft:concrete@*"]="White Concrete",
  ["minecraft:crafting_table@*"]="Crafting Table",
  ["minecraft:cyan_shulker_box@0"]="Cyan Shulker Box",
  ["minecraft:diamond@*"]="Diamond",
  ["minecraft:diamond_ore@*"]="Diamond Ore",
  ["minecraft:diamond_pickaxe@*"]="Diamond Pickaxe",
  ["minecraft:dirt@*"]="Dirt",
  ["minecraft:dirt@2"]="Podzol",
  ["minecraft:dispenser@*"]="Dispenser",
  ["minecraft:double_plant@0"]="Sunflower",
  ["minecraft:double_plant@1"]="Lilac",
  ["minecraft:double_plant@4"]="Rose Bush",
  ["minecraft:double_plant@5"]="Peony",
  ["minecraft:dragon_egg@*"]="Dragon Egg",
  ["minecraft:egg@*"]="Egg",
  ["minecraft:egg@0"]="Egg",
  ["minecraft:emerald@*"]="Emerald",
  ["minecraft:emerald_ore@*"]="Emerald Ore",
  ["minecraft:enchanting_table@*"]="Enchantment Table",
  ["minecraft:end_stone@*"]="End Stone",
  ["minecraft:ender_eye@*"]="Eye of Ender",
  ["minecraft:ender_pearl@*"]="Ender Pearl",
  ["minecraft:feather@*"]="Feather",
  ["minecraft:filled_map@*"]="Map",
  ["minecraft:fire_charge@*"]="Fire Charge",
  ["minecraft:fish@0"]="Raw Fish",
  ["minecraft:fish@1"]="Raw Salmon",
  ["minecraft:flint@*"]="Flint",
  ["minecraft:flint_and_steel@*"]="Flint and Steel",
  ["minecraft:furnace@*"]="Furnace",
  ["minecraft:furnace_minecart@*"]="Furnace Cart",
  ["minecraft:ghast_tear@0"]="Ghast Tear",
  ["minecraft:glass@*"]="Glass",
  ["minecraft:glass_bottle@*"]="Glass Bottle",
  ["minecraft:glass_pane@*"]="Glass Pane",
  ["minecraft:glowstone@*"]="Glowstone",
  ["minecraft:glowstone_dust@*"]="Glowstone Dust",
  ["minecraft:glowstone_dust@0"]="Glowstone Dust",
  ["minecraft:gold_block@*"]="Block of Gold",
  ["minecraft:gold_ingot@*"]="Gold Ingot",
  ["minecraft:gold_nugget@*"]="Gold Nugget",
  ["minecraft:gold_ore@*"]="Gold Ore",
  ["minecraft:golden_axe@*"]="Golden Axe",
  ["minecraft:golden_boots@*"]="Golden Boots",
  ["minecraft:golden_chestplate@*"]="Golden Chestplate",
  ["minecraft:golden_helmet@*"]="Golden Helmet",
  ["minecraft:golden_hoe@*"]="Golden Hoe",
  ["minecraft:golden_horse_armor@*"]="Gold Horse Armor",
  ["minecraft:golden_leggings@*"]="Golden Leggings",
  ["minecraft:golden_pickaxe@*"]="Golden Pickaxe",
  ["minecraft:golden_shovel@*"]="Golden Shovel",
  ["minecraft:golden_sword@*"]="Golden Sword",
  ["minecraft:gravel@*"]="Gravel",
  ["minecraft:gravel@0"]="Gravel",
  ["minecraft:gray_shulker_box@0"]="Gray Shulker Box",
  ["minecraft:green_shulker_box@0"]="Green Shulker Box",
  ["minecraft:gunpowder@*"]="Gunpowder",
  ["minecraft:hay_block@*"]="Hay Bale",
  ["minecraft:hopper@*"]="Hopper",
  ["minecraft:hopper_minecart@*"]="Hopper Cart",
  ["minecraft:ice@*"]="Ice",
  ["minecraft:iron_axe@*"]="Iron Axe",
  ["minecraft:iron_bars@*"]="Iron Bars",
  ["minecraft:iron_block@*"]="Block of Iron",
  ["minecraft:iron_boots@*"]="Iron Boots",
  ["minecraft:iron_chestplate@*"]="Iron Chestplate",
  ["minecraft:iron_helmet@*"]="Iron Helmet",
  ["minecraft:iron_hoe@*"]="Iron Hoe",
  ["minecraft:iron_horse_armor@*"]="Iron Horse Armor",
  ["minecraft:iron_ingot@*"]="Iron Ingot",
  ["minecraft:iron_leggings@*"]="Iron Leggings",
  ["minecraft:iron_ore@*"]="Iron Ore",
  ["minecraft:iron_pickaxe@*"]="Iron Pickaxe",
  ["minecraft:iron_shovel@*"]="Iron Shovel",
  ["minecraft:iron_sword@*"]="Iron Sword",
  ["minecraft:jukebox@*"]="Jukebox",
  ["minecraft:lapis_block@*"]="Lapis Lazuli Block",
  ["minecraft:lapis_ore@*"]="Lapis Lazuli Ore",
  ["minecraft:lava_bucket@*"]="Lava Bucket",
  ["minecraft:leather@*"]="Leather",
  ["minecraft:leather_boots@*"]="Leather Boots",
  ["minecraft:leather_chestplate@*"]="Leather Tunic",
  ["minecraft:leather_helmet@*"]="Leather Cap",
  ["minecraft:leather_leggings@*"]="Leather Pants",
  ["minecraft:leaves2@*"]="Acacia Leaves",
  ["minecraft:leaves2@0"]="Acacia Leaves",
  ["minecraft:leaves2@1"]="Dark Oak Leaves",
  ["minecraft:leaves@*"]="Oak Leaves",
  ["minecraft:leaves@0"]="Oak Leaves",
  ["minecraft:leaves@1"]="Spruce Leaves",
  ["minecraft:leaves@2"]="Birch Leaves",
  ["minecraft:leaves@3"]="Jungle Leaves",
  ["minecraft:lever@*"]="Lever",
  ["minecraft:light_blue_shulker_box@0"]="Light Blue Shulker Box",
  ["minecraft:light_weighted_pressure_plate@*"]="Weighted Pressure Plate (Light)",
  ["minecraft:lime_shulker_box@0"]="Lime Shulker Box",
  ["minecraft:lit_pumpkin@*"]="Jack o'Lantern",
  ["minecraft:log2@*"]="Acacia Wood",
  ["minecraft:log@*"]="Oak Wood",
  ["minecraft:magenta_shulker_box@0"]="Magenta Shulker Box",
  ["minecraft:magma@*"]="Magma Block",
  ["minecraft:magma_cream@*"]="Magma Cream",
  ["minecraft:melon@*"]="Melon",
  ["minecraft:melon@0"]="Melon",
  ["minecraft:milk_bucket@*"]="Milk",
  ["minecraft:milk_bucket@0"]="Milk",
  ["minecraft:minecart@*"]="Minecart",
  ["minecraft:mossy_cobblestone@*"]="Moss Stone",
  ["minecraft:mutton@*"]="Raw Mutton",
  ["minecraft:mycelium@*"]="Mycelium",
  ["minecraft:nether_brick@*"]="Nether Brick",
  ["minecraft:netherbrick@*"]="Nether Brick",
  ["minecraft:netherrack@*"]="Netherrack",
  ["minecraft:noteblock@*"]="Note Block",
  ["minecraft:obsidian@*"]="Obsidian",
  ["minecraft:orange_shulker_box@0"]="Orange Shulker Box",
  ["minecraft:packed_ice@*"]="Packed Ice",
  ["minecraft:packed_ice@0"]="Packed Ice",
  ["minecraft:painting@*"]="Painting",
  ["minecraft:paper@*"]="Paper",
  ["minecraft:pink_shulker_box@0"]="Pink Shulker Box",
  ["minecraft:piston@*"]="Piston",
  ["minecraft:planks@*"]="Oak Wood Planks",
  ["minecraft:porkchop@*"]="Raw Porkchop",
  ["minecraft:potato@*"]="Potato",
  ["minecraft:potato@0"]="Potato",
  ["minecraft:pumpkin@0"]="Pumpkin",
  ["minecraft:quartz@*"]="Nether Quartz",
  ["minecraft:quartz_block@*"]="Block of Quartz",
  ["minecraft:quartz_ore@*"]="Nether Quartz Ore",
  ["minecraft:rabbit@*"]="Raw Rabbit",
  ["minecraft:rabbit_hide@0"]="Rabbit Hide",
  ["minecraft:rail@*"]="Track",
  ["minecraft:red_flower@*"]="Poppy",
  ["minecraft:red_flower@0"]="Poppy",
  ["minecraft:red_flower@1"]="Blue Orchid",
  ["minecraft:red_flower@2"]="Allium",
  ["minecraft:red_flower@3"]="Azure Bluet",
  ["minecraft:red_flower@4"]="Red Tulip",
  ["minecraft:red_flower@5"]="Orange Tulip",
  ["minecraft:red_flower@6"]="White Tulip",
  ["minecraft:red_flower@7"]="Pink Tulip",
  ["minecraft:red_flower@8"]="Oxeye Daisy",
  ["minecraft:red_mushroom@0"]="Mushroom",
  ["minecraft:red_shulker_box@0"]="Red Shulker Box",
  ["minecraft:redstone@*"]="Redstone",
  ["minecraft:redstone_block@*"]="Block of Redstone",
  ["minecraft:redstone_lamp@*"]="Redstone Lamp",
  ["minecraft:redstone_ore@*"]="Redstone Ore",
  ["minecraft:redstone_torch@*"]="Redstone Torch",
  ["minecraft:repeater@*"]="Redstone Repeater",
  ["minecraft:rotten_flesh@*"]="Rotten Flesh",
  ["minecraft:sand@*"]="Sand",
  ["minecraft:sand@0"]="Sand",
  ["minecraft:sand@1"]="Red Sand",
  ["minecraft:sandstone@*"]="Sandstone",
  ["minecraft:sapling@*"]="Oak Sapling",
  ["minecraft:shield@*"]="Shield",
  ["minecraft:shulker_shell@0"]="Shulker Shell",
  ["minecraft:silver_shulker_box@0"]="Light Gray Shulker Box",
  ["minecraft:skull@*"]="Skeleton Skull",
  ["minecraft:skull@0"]="Skeleton Skull",
  ["minecraft:snowball@*"]="Snowball",
  ["minecraft:soul_sand@*"]="Soul Sand",
  ["minecraft:spider_eye@*"]="Spider Eye",
  ["minecraft:spider_eye@0"]="Spider Eye",
  ["minecraft:sponge@1"]="Wet Sponge",
  ["minecraft:stained_glass@*"]="White Stained Glass",
  ["minecraft:stick@*"]="Stick",
  ["minecraft:sticky_piston@*"]="Sticky Piston",
  ["minecraft:stone@*"]="Stone",
  ["minecraft:stone_axe@*"]="Stone Axe",
  ["minecraft:stone_button@*"]="Button",
  ["minecraft:stone_pressure_plate@*"]="Stone Pressure Plate",
  ["minecraft:stonebrick@*"]="Stone Bricks",
  ["minecraft:string@*"]="String",
  ["minecraft:sugar@*"]="Sugar",
  ["minecraft:tallgrass@1"]="Grass",
  ["minecraft:tnt@*"]="TNT",
  ["minecraft:tnt_minecart@*"]="TNT Cart",
  ["minecraft:trapdoor@*"]="Oak Trapdoor",
  ["minecraft:vine@*"]="Vines",
  ["minecraft:water_bucket@*"]="Water Bucket",
  ["minecraft:water_bucket@0"]="Water Bucket",
  ["minecraft:wheat@*"]="Wheat",
  ["minecraft:wheat_seeds@*"]="Seeds",
  ["minecraft:wheat_seeds@0"]="Seeds",
  ["minecraft:white_shulker_box@0"]="White Shulker Box",
  ["minecraft:wooden_pressure_plate@*"]="Oak Pressure Plate",
  ["minecraft:wooden_slab@*"]="Oak Wood Slab",
  ["minecraft:wool@*"]="White Wool",
  ["minecraft:writable_book@*"]="Book and Quill",
  ["minecraft:yellow_flower@0"]="Dandelion",
  ["minecraft:yellow_shulker_box@0"]="Yellow Shulker Box",
  ["mocreatures:ancient_ore@0"]="Ancient Ore [NYI]",
  ["mocreatures:ancient_silver_boots@*"]="Ancient Silver Boots",
  ["mocreatures:ancient_silver_chestplate@*"]="Ancient Silver Chestplate",
  ["mocreatures:ancient_silver_helmet@*"]="Ancient Silver Helmet",
  ["mocreatures:ancient_silver_leggings@*"]="Ancient Silver Leggings",
  ["mocreatures:ancient_silver_mattock@*"]="Ancient Silver Mattock",
  ["mocreatures:ancientsilveringot@*"]="Ancient Silver Ingot",
  ["mocreatures:ancientsilvernugget@*"]="Ancient Silver Nugget",
  ["mocreatures:ancientsilverscrap@*"]="Ancient Silver Scrap",
  ["mocreatures:bigcatclaw@0"]="Big Cat Claw",
  ["mocreatures:cobbled_deep_wyvstone@0"]="Cobbled Deep Wyvstone [NYI]",
  ["mocreatures:cobbled_wyvstone@0"]="Cobbled Wyvstone",
  ["mocreatures:crabraw@*"]="Raw Crab",
  ["mocreatures:duckraw@*"]="Raw Duck",
  ["mocreatures:fur@0"]="Fur",
  ["mocreatures:heart_eternal@0"]="Heart of Eternity [NYI]",
  ["mocreatures:heart_ice@0"]="Heart of Ice [NYI]",
  ["mocreatures:heartdarkness@0"]="Heart of Darkness",
  ["mocreatures:heartfire@0"]="Heart of Fire",
  ["mocreatures:heartundead@0"]="Heart of Undead",
  ["mocreatures:hide@0"]="Hide",
  ["mocreatures:mocegg@*"]="Blue Fishy Egg",
  ["mocreatures:ostrichraw@*"]="Raw Ostrich",
  ["mocreatures:ratraw@*"]="Raw Rat",
  ["mocreatures:reptilehide@0"]="Reptile Hide",
  ["mocreatures:scorpstingcave@*"]="Dark Scorpion Stinger",
  ["mocreatures:scorpstingdirt@*"]="Earth Scorpion Stinger",
  ["mocreatures:scorpstingfrost@*"]="Frost Scorpion Stinger",
  ["mocreatures:scorpstingnether@*"]="Fire Scorpion Stinger",
  ["mocreatures:scorpstingundead@*"]="Undead Scorpion Stinger",
  ["mocreatures:sharkteeth@0"]="Shark Tooth",
  ["mocreatures:silver_sand@0"]="Silver Sand",
  ["mocreatures:silveraxe@*"]="Ancient Silver Axe",
  ["mocreatures:silversword@*"]="Ancient Silver Sword",
  ["mocreatures:tall_wyvgrass@0"]="Wyvgrass",
  ["mocreatures:turkeyraw@*"]="Raw Turkey",
  ["mocreatures:turtleraw@*"]="Raw Turtle",
  ["mocreatures:unicornhorn@0"]="Unicorn Horn",
  ["mocreatures:venisonraw@*"]="Raw Venison",
  ["mocreatures:wyvdirt@0"]="Wyvdirt",
  ["mocreatures:wyvern_diamond_ore@0"]="Wyvern Diamond Ore [NYI]",
  ["mocreatures:wyvern_emerald_ore@0"]="Wyvern Emerald Ore [NYI]",
  ["mocreatures:wyvern_gold_ore@0"]="Wyvern Gold Ore [NYI]",
  ["mocreatures:wyvern_iron_ore@0"]="Wyvern Iron Ore [NYI]",
  ["mocreatures:wyvern_lapis_ore@0"]="Wyvern Lapis Lazuli Ore [NYI]",
  ["mocreatures:wyvwood_leaves@0"]="Wyvwood Leaves",
  ["mocreatures:wyvwood_log@0"]="Wyvwood Log",
  ["mocreatures:wyvwood_sapling@0"]="Wyvwood Sapling",
  ["modularforcefieldsystem:access_card@*"]="MFFS Card: Access",
  ["modularforcefieldsystem:datalink_card@*"]="MFFS Card: Data-Link",
  ["modularforcefieldsystem:personal_id@*"]="MFFS Card: ID",
  ["modularforcefieldsystem:powerlink_card@*"]="MFFS Card: Power Link",
  ["modularforcefieldsystem:projector_focus_matrix@*"]="Projector Upgrade: Focus Matrix",
  ["modularforcefieldsystem:securitylink_card@*"]="MFFS Card: Security Link",
  ["mystcraft:blockcrystal@0"]="Crystal",
  ["mystcraft:unlinkedbook@0"]="Unlinked Link Book",
  ["netherendingores:ore_other_1@0"]="Overworld Quartz Ore",
  ["netherendingores:ore_other_1@1"]="End Quartz Ore",
  ["projecte:item.pe_alchemical_bag@*"]="Alchemical Bag (White)",
  ["projectred-core:drawplate@*"]="Draw Plate",
  ["projectred-core:resource_item@0"]="Circuit Plate",
  ["projectred-core:resource_item@300"]="Silicon Boule",
  ["projectred-core:resource_item@320"]="Infused Silicon",
  ["projectred-core:resource_item@341"]="Energized Silicon",
  ["projectred-core:resource_item@342"]="Electro Silicon",
  ["projectred-exploration:stone@2"]="Basalt Cobblestone",
  ["projectred-exploration:stone@3"]="Basalt",
  ["projectred-exploration:wool_gin@*"]="Wool Gin",
  ["quark:biome_cobblestone@0"]="Brimstone",
  ["quark:biome_cobblestone@1"]="Permafrost",
  ["quark:biome_cobblestone@2"]="Cobbedstone",
  ["quark:crystal@0"]="White Cave Crystal",
  ["quark:crystal@1"]="Red Cave Crystal",
  ["quark:crystal@2"]="Orange Cave Crystal",
  ["quark:crystal@3"]="Yellow Cave Crystal",
  ["quark:crystal@4"]="Green Cave Crystal",
  ["quark:crystal@5"]="Blue Cave Crystal",
  ["quark:crystal@6"]="Indigo Cave Crystal",
  ["quark:crystal@7"]="Violet Cave Crystal",
  ["quark:crystal@8"]="Black Cave Crystal",
  ["quark:custom_chest@*"]="Spruce Chest",
  ["quark:custom_chest_trap@*"]="Spruce Trapped Chest",
  ["quark:elder_prismarine@0"]="Elder Prismarine",
  ["quark:jasper@0"]="Jasper",
  ["quark:limestone@0"]="Limestone",
  ["quark:quilted_wool@*"]="White Quilted Wool",
  ["quark:root_flower@0"]="Blue Sprout",
  ["quark:root_flower@1"]="Black Sprout",
  ["quark:root_flower@2"]="White Sprout",
  ["quark:slate@0"]="Slate",
  ["quark:soul_bead@0"]="Soul Bead",
  ["quark:soul_sandstone@*"]="Soul Sandstone",
  ["quark:stained_planks@*"]="White Stained Planks",
  ["quark:variant_leaves@*"]="Swamp Oak Leaves",
  ["quark:variant_sapling@*"]="Swamp Oak Sapling",
  ["quark:vertical_planks@*"]="Vertical Oak Wood Planks",
  ["quark:vertical_stained_planks@*"]="Vertical White Stained Planks",
  ["railcraft:abyssal@2"]="Polished Abyssal Stone",
  ["railcraft:bleachedbone@2"]="Polished Bleached Bone Stone",
  ["railcraft:cart_bed@*"]="Bed Cart",
  ["railcraft:cart_cargo@*"]="Cargo Cart",
  ["railcraft:cart_chest_metals@*"]="Metals Chest Cart",
  ["railcraft:cart_chest_void@*"]="Void Chest Cart",
  ["railcraft:cart_ic2_batbox@*"]="Batbox Cart",
  ["railcraft:cart_ic2_mfe@*"]="MFE Cart",
  ["railcraft:cart_ic2_mfsu@*"]="MFSU Cart",
  ["railcraft:cart_jukebox@*"]="Jukebox Cart",
  ["railcraft:cart_spawner@*"]="Spawner Cart",
  ["railcraft:cart_tank@*"]="Tank Cart",
  ["railcraft:cart_trade_station@*"]="Trade Station Cart",
  ["railcraft:cart_work@*"]="Work Cart",
  ["railcraft:cart_worldspike_personal@*"]="Personal Worldspike Cart",
  ["railcraft:cart_worldspike_standard@*"]="Standard Worldspike Cart",
  ["railcraft:charge@10"]="Silver Electrode",
  ["railcraft:charge@4"]="Large Charge Wire Spool",
  ["railcraft:charge@6"]="Nickel Electrode",
  ["railcraft:charge@7"]="Iron Electrode",
  ["railcraft:charge@8"]="Zinc Electrode",
  ["railcraft:charge@9"]="Carbon Electrode",
  ["railcraft:chest_metals@*"]="Metals Chest",
  ["railcraft:chest_void@*"]="Void Chest",
  ["railcraft:creosote_block@*"]="Creosote Wood Block",
  ["railcraft:dust@1"]="Sulfur",
  ["railcraft:dust@3"]="Charcoal Dust",
  ["railcraft:dust@5"]="Coal Dust",
  ["railcraft:filter_bee_genome@*"]="Bee Genome Filter",
  ["railcraft:filter_blank@*"]="Blank Filter",
  ["railcraft:firestone_raw@*"]="Raw Firestone",
  ["railcraft:fuel_coke@*"]="Coal Coke",
  ["railcraft:glass@*"]="Strengthened Glass",
  ["railcraft:ingot@1"]="Copper Ingot",
  ["railcraft:ingot@2"]="Tin Ingot",
  ["railcraft:ingot@4"]="Silver Ingot",
  ["railcraft:ingot@5"]="Bronze Ingot",
  ["railcraft:jaded@2"]="Polished Jaded Stone",
  ["railcraft:nether@2"]="Polished Nether Stone",
  ["railcraft:plate@0"]="Iron Plate",
  ["railcraft:plate@1"]="Steel Plate",
  ["railcraft:plate@11"]="Brass Plate",
  ["railcraft:plate@2"]="Tin Plate",
  ["railcraft:plate@9"]="Invar Plate",
  ["railcraft:post_metal@*"]="White Metal Post",
  ["railcraft:post_metal_platform@*"]="White Metal Post Platform",
  ["railcraft:quarried@2"]="Polished Quarried Stone",
  ["railcraft:rail@1"]="Advanced Rail",
  ["railcraft:rail@5"]="Electric Rail",
  ["railcraft:rebar@*"]="Rebar",
  ["railcraft:rebar@0"]="Rebar",
  ["railcraft:red_nether@2"]="Polished Red Nether Stone",
  ["railcraft:reinforced_concrete@*"]="White Reinforced Concrete",
  ["railcraft:routing_table@*"]="Routing Table",
  ["railcraft:routing_ticket_gold@*"]="Golden Railway Ticket",
  ["railcraft:signal_lamp@*"]="Signal Lamp",
  ["railcraft:tank_iron_valve@*"]="Iron Tank Valve",
  ["railcraft:tank_iron_wall@*"]="Iron Tank Wall",
  ["railcraft:tank_steel_valve@*"]="Steel Tank Valve",
  ["railcraft:tank_steel_wall@*"]="Steel Tank Wall",
  ["railcraft:tie@0"]="Wooden Tie",
  ["railcraft:tie@1"]="Stone Tie",
  ["railcraft:tool_magnifying_glass@*"]="Magnifying Glass",
  ["railcraft:tool_shovel_steel@*"]="Steel Shovel",
  ["railcraft:trade_station@*"]="Trade Station",
  ["railcraft:turbine_blade@*"]="Turbine Blade",
  ["railcraft:turbine_disk@*"]="Turbine Disk",
  ["railcraft:turbine_rotor@*"]="Turbine Rotor",
  ["stevescarts:modulecomponents@12"]="Refined Handle",
  ["stevescarts:modulecomponents@19"]="Refined Hardener",
  ["tekkit2jc:edible@0"]="Sponge Cake",
  ["teslacorelib:energy_tier1@0"]="Energy Upgrade I",
  ["teslacorelib:speed_tier1@0"]="Speed Upgrade I",
  ["thaumcraft:alumentum@0"]="Alumentum",
  ["thaumcraft:arcane_workbench@0"]="Arcane Workbench",
  ["thaumcraft:brain@0"]="Zombie Brain",
  ["thaumcraft:cinderpearl@*"]="Cinderpearl",
  ["thaumcraft:cluster@2"]="Native Copper Cluster",
  ["thaumcraft:cluster@3"]="Native Tin Cluster",
  ["thaumcraft:cluster@4"]="Native Silver Cluster",
  ["thaumcraft:cluster@5"]="Native Lead Cluster",
  ["thaumcraft:condenser@*"]="Flux Condenser",
  ["thaumcraft:condenser_lattice@*"]="Flux Condenser Lattice",
  ["thaumcraft:crucible@0"]="Crucible",
  ["thaumcraft:flesh_block@*"]="Block of Flesh",
  ["thaumcraft:focus_1@0"]="Blank Lesser Focus",
  ["thaumcraft:leaves_greatwood@*"]="Greatwood Leaves",
  ["thaumcraft:leaves_silverwood@*"]="Silverwood Leaves",
  ["thaumcraft:leaves_silverwood@0"]="Silverwood Leaves",
  ["thaumcraft:log_greatwood@0"]="Greatwood Log",
  ["thaumcraft:log_silverwood@0"]="Silverwood Log",
  ["thaumcraft:mechanism_complex@*"]="Complex Arcane Mechanism",
  ["thaumcraft:metal_alchemical_advanced@*"]="Advanced Alchemical Construct",
  ["thaumcraft:mind@1"]="Biothaumic Mind",
  ["thaumcraft:nugget@10"]="Rare Earths",
  ["thaumcraft:nugget@4"]="Lead Nugget",
  ["thaumcraft:primordial_pearl@*"]="Primordial Pearl",
  ["thaumcraft:salis_mundus@*"]="Salis Mundus",
  ["thaumcraft:sapling_greatwood@0"]="Greatwood Sapling",
  ["thaumcraft:sapling_silverwood@0"]="Silverwood Sapling",
  ["thaumcraft:scribing_tools@*"]="Scribing Tools",
  ["thaumcraft:shimmerleaf@*"]="Shimmerleaf",
  ["thaumcraft:slab_arcane_stone@*"]="Arcane Stone Slab",
  ["thaumcraft:stone_ancient@*"]="Ancient Stone",
  ["thaumcraft:stone_ancient_tile@*"]="Ancient Stone Tile",
  ["thaumcraft:stone_arcane@*"]="Arcane Stone",
  ["thaumcraft:stone_eldritch_tile@0"]="Eldritch Stone",
  ["thaumcraft:thaumonomicon@0"]="Thaumonomicon",
  ["thaumcraft:tube@*"]="Essentia Tube",
  ["thaumicaugmentation:material@3"]="Impetus Cell",
  ["thaumicaugmentation:material@5"]="Impetus Jewel",
  ["thaumictinkerer:gas_light_item@*"]="Light Gas Phial",
  ["thaumictinkerer:gas_shadow_item@*"]="Shadow Gas Phial",
  ["thaumicwonders:eldritch_cluster@0"]="Eldritch Iron Cluster",
  ["thaumicwonders:eldritch_cluster@1"]="Eldritch Gold Cluster",
  ["thaumicwonders:eldritch_cluster@2"]="Eldritch Copper Cluster",
  ["thaumicwonders:eldritch_cluster@3"]="Eldritch Tin Cluster",
  ["thaumicwonders:eldritch_cluster@4"]="Eldritch Silver Cluster",
  ["thaumicwonders:eldritch_cluster@5"]="Eldritch Lead Cluster",
  ["thaumicwonders:eldritch_cluster@6"]="Eldritch Cinnabar Cluster",
  ["thaumicwonders:eldritch_cluster@7"]="Eldritch Quartz Cluster",
  ["thaumicwonders:eldritch_cluster@8"]="Eldritch Void Cluster",
  ["weaponmod:musket@*"]="Musket",
  ["welectromagic:itemdiamondchainsaw@*"]="Diamond Chainsaw",
  ["welectromagic:itemironomnitool@*"]="Iron Omnitool",
  ["welectromagic:itemmaterial@3"]="Glue",
  ["wrcbe:triangulator@*"]="Triangulator",
  ["zettaindustries:batterywall@*"]="Battery Wall",
  ["zettaindustries:blockgraphite@*"]="Block of Graphite",
  ["zettaindustries:rfmeterblock@*"]="FU Meter",
}
local catalogNames,observedNames={},{}
local function rawName(k)
  return (k:gsub("@0$",""):gsub("^minecraft:",""):gsub("_"," "))
end
local function nameOf(k)
  if type(k)~="string" then return tostring(k) end
  if k:sub(1,1)=="#" then
    local tag=k:sub(2):gsub("(%l)(%u)","%1 %2")
    return "Ore Dictionary: "..tag
  end
  local known=catalogNames[k] or rawLabels[k] or observedNames[k]
  if k:sub(-2)=="@*" then
    local exact=k:sub(1,-2).."0"
    known=known or catalogNames[exact] or rawLabels[exact] or observedNames[exact]
    return (known or rawName(k)).." (any variant)"
  end
  return known or rawName(k)
end
local function describeItem(k)
  local n=nameOf(k)
  if type(k)~="string" then return n end
  local ns=k:match("^([^:]+):")
  local short={ic2="IC2",forestry="Forestry",advancedsolars="Advanced Solars",
    industrialforegoing="Industrial Foregoing",logisticspipes="Logistics Pipes"}
  if ns and ns:find("buildcraft",1,true)==1 then short[ns]="BuildCraft" end
  if ns and ns~="minecraft" and (catalogNames[k] or rawLabels[k] or observedNames[k]) then
    return n.." ("..(short[ns] or ns)..")"
  end
  return n
end
local function ingredientDescription(alts)
  local list={}
  for i=1,math.min(3,#alts) do list[#list+1]=describeItem(alts[i]) end
  if #alts>3 then list[#list+1]="+"..(#alts-3).." alternatives" end
  return table.concat(list," / ")
end
local function finite(n) return type(n)=="number" and n==math.floor(n) and n>=1 and n<=4096 end
local function slotQty(op,i) return (op.quantities and op.quantities[i]) or 1 end
local function counted(op)
  for _,q in pairs(op.quantities or {}) do if q>1 then return true end end
  return false
end
local function methods(n) local ok,r=pcall(peripheral.getMethods,n); local s={} if ok and r then for _,m in ipairs(r) do s[m]=true end end return s end
local function wired(side)
  for _,s in ipairs({"left","right","back","front","top","bottom"}) do
    if not side or side==s then
      local m=peripheral.wrap(s)
      if m and m.isWireless and not m.isWireless() then rednet.close(); rednet.open(s); return s end
    end
  end
  fail("Connect a wired modem directly to this computer/turtle.")
end
local function getConfig()
  if not fs.exists(CONF) then fail("Run storage setup first.") end
  local h=fs.open(CONF,"r"); local c=textutils.unserialize(h.readAll());h.close()
  if type(c)~="table" or type(c.stores)~="table" or #c.stores==0 or type(c.workers)~="table" then fail("Invalid storage_config") end
  return c
end
local function saveConfig(c)
  local h=assert(fs.open(CONF..".new","w"));h.write(textutils.serialize(c));h.close()
  if fs.exists(CONF..".bak") then fs.delete(CONF..".bak") end
  if fs.exists(CONF) then fs.move(CONF,CONF..".bak") end
  fs.move(CONF..".new",CONF)
end
local function turtleInventory()
  local data={}
  for i=1,16 do
    local v=turtle.getItemDetail(i)
    if v then
      local count=turtle.getItemCount(i)
      local info={name=v.name,damage=v.damage or 0,count=count}
      if type(turtle.getItemSpace)=="function" then
        local ok,space=pcall(turtle.getItemSpace,i)
        if ok and type(space)=="number" and space>=0 and count+space>=1 and count+space<=64 then info.maxCount=count+space end
      end
      data[i]=info
    end
  end
  return data
end
local function worker()
  if not turtle or not turtle.craft then fail("Install a Crafting Table on this turtle.") end
  local host=tonumber(args[2])
  if not host then fail("Usage: storage turtle HOST_ID [modem side]") end
  local side=wired(args[3])
  term.clear();term.setCursorPos(1,1);print("TEKKIT CRAFT WORKER "..VERSION.." + COUNTED");print("ID: "..os.getComputerID());print("Host: "..host);print("Wired: "..side)
  local lastToken,lastReply
  while true do
    local from,msg=rednet.receive(PROTO)
    if from==host and type(msg)=="table" and type(msg.token)=="string" then
      if msg.token==lastToken and lastReply then rednet.send(host,lastReply,PROTO)
      elseif msg.op=="ping" or msg.op=="inventory" then
        rednet.send(host,{token=msg.token,ok=true,id=os.getComputerID(),version=VERSION,counted=true,countedBatch=true,build=HOST_VERSION,inventory=turtleInventory()},PROTO)
      elseif msg.op=="craft" then
        local ok,err=pcall(function()
          if not finite(msg.n) or msg.n>64 or type(msg.slots)~="table" then fail("Invalid batch") end
          if msg.amounts and type(msg.amounts)~="table" then fail("Invalid counted batch") end
          for i=1,16 do
            local item=turtle.getItemDetail(i); local wanted=msg.slots[i]
            if wanted then
              local qty=msg.amounts and msg.amounts[i] or msg.n
              if not finite(qty) or qty>64 or qty%msg.n~=0 or not item or key(item)~=wanted or turtle.getItemCount(i)~=qty then fail("Unexpected ingredients in slot "..i) end
            elseif item then fail("Unexpected extra item in slot "..i) end
          end
          local valid,why=turtle.craft(0);if not valid then fail(why or "No valid recipe") end
          turtle.select(16)
          local made,reason=turtle.craft(msg.n);if not made then fail(reason or "Craft failed") end
        end)
        lastToken=msg.token;lastReply={token=msg.token,ok=ok,reason=ok and nil or tostring(err),inventory=turtleInventory(),version=VERSION}
        rednet.send(host,lastReply,PROTO)
      end
    end
  end
end
if args[1]=="turtle" or args[1]=="worker" then worker();return end
local function choose(prompt,list,optional)
  print(prompt)
  for i,v in ipairs(list) do print(i..") "..v) end
  if optional then print("0) None / done") end
  while true do write("> ");local n=tonumber(read()); if n==0 and optional then return nil end;if n and list[n] then return list[n] end;print("Choose a listed number.") end
end
local function isCondenser(n)
  return type(n)=="string" and n:lower():match("^projecte:condenser[%w_]*_%d+$")~=nil
end
local function call(n,m,...)
  local ok,v=pcall(peripheral.call,n,m,...)
  if not ok then fail(n.." / "..m..": "..tostring(v)) end
  return v
end
local cfg,recipes,labels,total
local function ilist(n)
  local v=call(n,"list");if type(v)~="table" then fail("Inventory not accessible: "..n) end
  if isCondenser(n) then
    -- ProjectE's lock slot is separate from the automated inventory.
    -- MK1 has 91 mixed slots: only the explicitly configured target is stock.
    -- MK2 has 42 input + 42 output slots: only slots 43..84 are stock.
    local rule=cfg and cfg.condenserSources and cfg.condenserSources[n]
    local result={}
    if not rule then return result end
    for slot,it in pairs(v) do
      if type(slot)=="number" and type(it)=="table" and plain(it) and type(it.name)=="string" and
        ((rule.size==91 and slot>=1 and slot<=91 and key(it)==rule.item) or
         (rule.size==84 and slot>=43 and slot<=84)) then result[slot]=it end
    end
    return result
  end
  return v
end
local function loadDB()
  local r,labels={},{};local total=0
  local function add(k,count,label,g,quantities)
    if not (type(k)=="string" and k:match("^[%w_:%./%-]+@%d+$") and finite(count) and count<=64 and next(g)) then return false end
    local rec={out=k,count=count,label=label,grid=g,quantities=quantities}
    r[k]=r[k] or {};if counted(rec) then r[k][#r[k]+1]=rec else table.insert(r[k],1,rec) end;labels[k]=label;total=total+1
    return true
  end
  for _,path in ipairs({DB,EXTRA}) do
    if fs.exists(path) then
      local h=fs.open(path,"r")
      local l=h.readLine()
      if l=="!TKDB2" then
        local keys,names,cells={},{},{}
        local function num(s) return tonumber(s,36) end
        local function invalid()
          h.close();fail("Invalid compact recipe database: "..path)
        end
        while true do
          l=h.readLine();if not l then break end
          local p=split(l,"|")
          if p[1]=="K" and #p==3 then
            if not (p[2]:match("^[%w_:%./%-]+@[%d*]+$") or p[2]:match("^#[%w_.%-]+$")) then invalid() end
            keys[#keys+1]=p[2];names[#keys]=p[3]
          elseif p[1]=="C" and #p==2 then
            local c={}
            for _,id in ipairs(split(p[2],",")) do
              local k=keys[num(id) or 0];if not k then invalid() end;c[#c+1]=k
            end
            if #c==0 then invalid() end
            cells[#cells+1]=c
          elseif p[1]=="R" and (#p==4 or #p==5) then
            local id=num(p[2]) or 0;local k=keys[id];local n=tonumber(p[3]);local g={}
            local ss=split(p[4],",");if #ss~=9 then invalid() end
            for i=1,9 do local v=num(ss[i]);if not v then invalid() end;if v~=0 then if not cells[v] then invalid() end;g[i]=cells[v] end end
            local quantities
            if #p==5 then
              quantities={}
              local qs=split(p[5],",");if #qs~=9 then invalid() end
              for i=1,9 do local q=tonumber(qs[i]);if not q or q~=math.floor(q) or q<0 or q>64 or (g[i] and q<1) or (not g[i] and q~=0) then invalid() end;if g[i] then quantities[i]=q end end
            end
            if not add(k,n,names[id]~="" and names[id] or nameOf(k or ""),g,quantities) then invalid() end
          else invalid() end
        end
      else
        while l do
          local p=split(l,"|")
          if #p==4 then
            local ss=split(p[4],";")
            if #ss==9 then
              local g={} for i=1,9 do if ss[i]~="-" then g[i]=split(ss[i],",") end end
              add(p[1],tonumber(p[2]),p[3],g)
            end
          end
          l=h.readLine()
        end
      end
      h.close()
    end
  end
  catalogNames=labels
  return r,labels,total
end

-- LP typed-object methods are only used through the directly attached request pipe.
-- makeRequest(false) can use both Craft and Provide in this LP release.
-- A physical Firewall that blocks Crafting is mandatory. The API guard checks
-- that no reachable craftable items exist immediately before every request.
local function lpPipe(side)
  local p=peripheral.wrap(side)
  if not p or not p.getAvailableItems or not p.getCraftableItems or not p.makeRequest or not p.getItemAmount then
    fail("LP Request Pipe not readable on "..tostring(side)..". Connect directly; check LP Security Station CC access.")
  end
  return p
end
local function lpCraftables(p)
  local a=p.getCraftableItems()
  if type(a)~="table" then fail("Invalid LP craftable list. No request sent.") end
  local n=0;for _ in pairs(a) do n=n+1 end
  return n
end
local function lpGuard(p)
  local n=lpCraftables(p)
  if n~=0 then fail("LP SAFETY STOP: "..n.." craftable items visible. Block Crafting in the Firewall.") end
end
local function lpRead(p)
  local list=p.getAvailableItems()
  if type(list)~="table" then fail("Invalid LP available-item list.") end
  local amounts,objects,names={},{},{}
  for _,pair in pairs(list) do
    local ok,id,n=pcall(function()return pair.getValue1(),pair.getValue2() end)
    if not ok or not id or type(n)~="number" then fail("Unsupported LP item pair. No request sent.") end
    if n>0 then
      local item,damage,hasTag=id.getIdName(),id.getData(),id.hasTagCompound()
      if type(item)~="string" or type(damage)~="number" or type(hasTag)~="boolean" then fail("Unexpected LP item identity.") end
      if not hasTag and item~="minecraft:air" then
        local k=item.."@"..tostring(damage)
        amounts[k]=(amounts[k] or 0)+n;objects[k]=id
        local okName,label=pcall(function()return id.getName()end)
        names[k]=okName and type(label)=="string" and label or nameOf(k)
        if okName and type(label)=="string" then observedNames[k]=label end
      end
    end
  end
  return amounts,objects,names
end
local function lpCheck(side)
  local p=lpPipe(side or "right")
  local craft=lpCraftables(p)
  print("LP visible craftable items: "..craft)
  local a,_,names=lpRead(p);local keys=sorted(a)
  print("LP available item types: "..#keys)
  for i=1,math.min(8,#keys) do local k=keys[i];print(names[k].." : "..a[k]) end
  if craft~=0 then printError("BLOCK CRAFTING at the Firewall. No requests are allowed.")
  else print("Crafting guard passed. Confirm physical firewall before lpsetup.") end
end
local function lpSetup(side)
  if side~="right" and side~="left" and side~="top" and side~="bottom" and side~="front" and side~="back" then fail("Usage: storage lpsetup right") end
  local p=lpPipe(side);lpGuard(p);local a=lpRead(p)
  print("LP reports "..#sorted(a).." item types; zero craftable items.")
  local b=choose("Select the Diamond Compartment directly attached to the Request Pipe:",cfg.stores,false)
  print("WARNING: the compartment must NOT also be an LP Provider/Supplier/Extractor.")
  print("Only this compartment is direct local storage in LP mode. Other configured stores are preserved for lpoff.")
  print("Firewall must be the ONLY path to LP crafting pipes. Providing allowed; Crafting BLOCKED.")
  write("Type BLOCKED to confirm the firewall is installed: ")
  if read()~="BLOCKED" then print("Cancelled. No LP requests enabled.");return end
  if fs.exists(LP_PENDING) then fail("Resolve the pending LP batch before changing settings.") end
  cfg.directStores=cfg.directStores or cfg.stores
  cfg.stores={b}
  cfg.previousWorkBuffer=cfg.workBuffer
  if cfg.workBuffer then cfg.workBuffer=b end
  cfg.lp={pipe=side,buffer=b,confirmed=true}
  saveConfig(cfg);print("LP stock-only source enabled. No request was sent.")
end
local function lpOff()
  if fs.exists(LP_PENDING) then fail("Resolve storage_lp_pending before switching LP mode.") end
  if cfg.directStores then cfg.stores=cfg.directStores;cfg.directStores=nil end
  if cfg.previousWorkBuffer then cfg.workBuffer=cfg.previousWorkBuffer;cfg.previousWorkBuffer=nil end
  cfg.lp=nil;saveConfig(cfg);print("LP mode disabled. Direct storage restored.")
end
local function lpClear()
  if not fs.exists(LP_PENDING) then print("No outstanding LP request.");return end
  local h=fs.open(LP_PENDING,"r");print(h.readAll());h.close()
  print("Only clear after verifying all outstanding LP deliveries have arrived or been cancelled.")
  write("Type CLEAR: ");if read()=="CLEAR" then fs.delete(LP_PENDING);print("Pending marker cleared.") end
end
local function countIn(ch,k)
  local n=0;for _,it in pairs(ilist(ch)) do if plain(it) and key(it)==k then n=n+it.count end end;return n
end
local function lpFetch(k,n,progress,id,onMade)
  if not cfg.lp or not cfg.lp.confirmed then fail("LP is not enabled.") end
  if fs.exists(LP_PENDING) then fail("Outstanding LP request. Check delivery; storage lpclear only after it is resolved.") end
  local p=lpPipe(cfg.lp.pipe)
  local requested=n
  while n>0 do
    local amount=math.min(n,256)
    lpGuard(p)
    local have=p.getItemAmount(id)
    if type(have)~="number" or have<amount then fail("LP stock changed; need "..amount.." x "..nameOf(k)..". No extra craft requested.") end
    local base=countIn(cfg.lp.buffer,k)
    lpGuard(p)
    -- Durable marker before the request. Never resend automatically if it times out.
    local f=assert(fs.open(LP_PENDING,"w"));f.write(textutils.serialize({item=k,amount=amount,before=base,buffer=cfg.lp.buffer}));f.close()
    local ok,status=pcall(function()return p.makeRequest(id,amount,false)end)
    if not ok then fail("LP request result uncertain. Check compartment before clearing: "..tostring(status)) end
    if type(status)=="table" then status=status[1] end
    if status=="NO_POWER" or status=="MISSING" then fs.delete(LP_PENDING);fail("LP: "..status.." for "..nameOf(k)) end
    if status~="DONE" then fail("LP response uncertain: "..tostring(status)..". No automatic retry.") end
    local deadline=os.clock()+120
    local received=0
    repeat
      received=math.max(0,countIn(cfg.lp.buffer,k)-base)
      progress("LP: "..nameOf(k).." "..math.min(received,amount).."/"..amount)
      if onMade then onMade(requested-n+math.min(received,amount)) end
      if received>=amount then break end
      if os.clock()>=deadline then fail("LP delivery timed out. Pending saved; do not retry until resolved.") end
      sleep(0.25)
    until false
    fs.delete(LP_PENDING);n=n-amount
  end
end
-- Only auto-select the user's named storage types, never arbitrary machines.
local function bulkStorageType(name)
  local n=name:lower()
  if isCondenser(name) then return true end
  return n:find("ironchest",1,true) or n:find("crystal_chest",1,true)
      or n:find("crystalchest",1,true) or n:find("black_hole",1,true)
      or n:find("blackhole",1,true)
end
local function newStores(c)
  local existing={[c.output]=true}
  for _,n in ipairs(c.stores) do existing[n]=true end
  local good,skipped={},{}
  for _,name in ipairs(peripheral.getNames()) do
    if not existing[name] and bulkStorageType(name) then
      local m=methods(name)
      if m.list and m.pushItems and m.size then
        local ok,items=pcall(peripheral.call,name,"list")
        if ok and type(items)=="table" then
          local valid=true
          if name:lower():find("controller",1,true) then
            for _,item in pairs(items) do
              local id=type(item)=="table" and item.name or ""
              if id and (id:find("black_hole_unit",1,true) or id:find("black_hole_tank",1,true)) then
                valid=false;break
              end
            end
          end
          if isCondenser(name) then
            local sizeOK,size=pcall(peripheral.call,name,"size")
            if not sizeOK or (size~=91 and size~=84) then
              valid=false;skipped[#skipped+1]=name.." (unknown Condenser inventory layout)"
            end
          end
          if valid then good[#good+1]=name elseif not isCondenser(name) then skipped[#skipped+1]=name.." (lists containers, not contents)" end
        else skipped[#skipped+1]=name.." (list failed)" end
      else skipped[#skipped+1]=name.." (missing list/pushItems/size)" end
    end
  end
  table.sort(good);table.sort(skipped)
  return good,skipped
end
-- Only opt into a verified ProjectE automation layout. This never pushes
-- raw or finished items into a condenser, and never accesses the GUI lock.
local function condenserRule(name,item)
  if not isCondenser(name) then fail("Select a ProjectE Energy Condenser peripheral.") end
  local m=methods(name)
  if not (m.list and m.pushItems and m.size) then fail("Condenser inventory not accessible: "..name) end
  local size=call(name,"size")
  if size~=91 and size~=84 then fail("Unsupported Condenser inventory layout: "..tostring(size)) end
  if size==91 then
    if not item or not item:match("^[%w_:%./%-]+@%d+$") then
      fail("MK1 needs the exact target item ID@metadata (e.g. ic2:itemmisc@54).")
    end
    return {size=size,item=item}
  end
  return {size=size}
end
local function registerCondenser(c,name,item)
  if c.lp then fail("Run storage lpoff first. Direct stores cannot be added in LP mode.") end
  if fs.exists(LP_PENDING) then fail("Resolve the pending LP request first.") end
  if name==c.output or name==(c.workBuffer or c.stores[1]) then fail("Condenser cannot be input/output buffer.") end
  for _,n in ipairs(c.workBuffers or {}) do if n==name then fail("Condenser cannot be an intermediate buffer.") end end
  local rule=condenserRule(name,item)
  c.condenserSources=c.condenserSources or {};c.condenserSources[name]=rule
  local exists=false;for _,n in ipairs(c.stores) do if n==name then exists=true;break end end
  if not exists then c.stores[#c.stores+1]=name end
  saveConfig(c)
  print("Condenser registered as source only: "..name)
  if rule.item then print("Target: "..rule.item.." (set again if you change the target)") else print("MK2 output slots 43-84 only") end
end
local function addStores(c)
  if c.lp then fail("Run storage lpoff first. Direct stores cannot be added in LP mode.") end
  if fs.exists(LP_PENDING) then fail("Resolve the pending LP request first.") end
  local buffer=c.workBuffer or c.stores[1]
  -- Reserve the original first input compartment for all crafted intermediates.
  local m=methods(buffer)
  if buffer==c.output or not (m.list and m.pushItems and m.pullItems) then fail("Original input buffer is not accessible; check storage setup.") end
  local list,skipped=newStores(c)
  print("Input/work buffer: "..buffer)
  print("Output only: "..c.output)
  print("Existing storage: "..#c.stores.." | New storage: "..#list)
  for i,name in ipairs(list) do print(i..") "..name) end
  for _,name in ipairs(skipped) do print("SKIP "..name) end
  if #list==0 then print("No additional compatible storage found.");return end
  print("Only add YOUR chests, Black Hole inventories and Condensers.")
  write("Type ALL or numbers separated by spaces (CANCEL): ")
  local input=read():upper():match("^%s*(.-)%s*$")
  if input=="CANCEL" or input=="" then print("Cancelled.");return end
  local chosen={}
  if input=="ALL" then
    for _,n in ipairs(list) do chosen[#chosen+1]=n end
  else
    local used={}
    for token in input:gmatch("%S+") do
      local i=tonumber(token)
      if not i or i~=math.floor(i) or not list[i] then fail("Invalid selection. No storage changed.") end
      if not used[i] then used[i]=true;chosen[#chosen+1]=list[i] end
    end
  end
  if #chosen==0 then print("Cancelled.");return end
  c.workBuffer=buffer
  local added=0
  for _,name in ipairs(chosen) do
    if isCondenser(name) then
      local size=call(name,"size")
      local item
      if size==91 then
        print("MK1 Condenser: "..name)
        local items={};for _,it in pairs(call(name,"list")) do if type(it)=="table" and plain(it) and type(it.name)=="string" then local k=key(it);items[k]=(items[k] or 0)+it.count end end
        local keys=sorted(items)
        for i,k in ipairs(keys) do print(i..") "..k.." x "..items[k]) end
        print("Choose the actual target/output item, NOT fuel.")
        write("Number or itemID@metadata (Enter to skip): ")
        local answer=read():match("^%s*(.-)%s*$")
        item=keys[tonumber(answer) or 0] or answer
      end
      if size==84 or (size==91 and item and item~="") then
        local rule=condenserRule(name,item)
        c.condenserSources=c.condenserSources or {};c.condenserSources[name]=rule
        c.stores[#c.stores+1]=name;added=added+1
      else print("Skipped Condenser: "..name) end
    else c.stores[#c.stores+1]=name;added=added+1 end
  end
  saveConfig(c)
  print("Added "..added.." storage inventories.")
  print("Total "..#c.stores.." | Output unchanged | Workers "..#c.workers)
  print("Run storage to view stock. Run addstores again for newly connected inventories.")
end
-- Store finished batches in explicitly selected, wired ordinary inventories.
-- Never use Black Hole Units/controllers as arbitrary-output destinations:
-- some accept or void only particular items.
local function ordinaryBuffer(name)
  local low=name:lower()
  return low:find("ironchest",1,true) or low:find("crystal_chest",1,true)
    or low:find("crystalchest",1,true) or low:find("binniecore:tile_machine",1,true)
end
local function buffers(c)
  local primary=c.workBuffer or c.stores[1]
  local result,seen={},{}
  local registered={}
  for _,n in ipairs(c.stores) do registered[n]=true end
  local function add(n)
    if n and not isCondenser(n) and n~=c.output and registered[n] and not seen[n] then
      result[#result+1]=n;seen[n]=true
    end
  end
  if not c.lp then
    for _,n in ipairs(c.workBuffers or {}) do add(n) end
    if c.strictWorkBuffers then return result end
  end
  add(primary)
  return result
end
local function bufferStatus(c)
  local list=buffers(c)
  print("Intermediate buffers ("..#list..") in priority order:")
  for i,n in ipairs(list) do print(i..") "..n) end
  print("Final output: "..c.output)
end
local function bufferSetup(c,fromArg,toArg)
  if c.lp then fail("Run storage lpoff first.") end
  if fs.exists(LP_PENDING) then fail("Resolve pending LP request first.") end
  local primary=c.workBuffer or c.stores[1]
  if fromArg or toArg then
    local low,high=tonumber(fromArg),tonumber(toArg)
    if not low or not high or low<0 or high<low or low~=math.floor(low) or high~=math.floor(high) or high-low>9999 then
      fail("Usage: storage buffersetup FIRST LAST (Binniecore IDs)")
    end
    local chosen,skipped,registered,new={},{},{},0
    for _,name in ipairs(c.stores) do registered[name]=true end
    for i=low,high do
      local n="binniecore:tile_machine_"..i
      if n~=primary and n~=c.output and peripheral.isPresent(n) then
        local m=methods(n)
        if m.list and m.pushItems and m.pullItems and m.size then
          local ok,items=pcall(peripheral.call,n,"list")
          if ok and type(items)=="table" then chosen[#chosen+1]=n else skipped[#skipped+1]=i end
        else skipped[#skipped+1]=i end
      else skipped[#skipped+1]=i end
      if i%20==0 and sleep then sleep(0) end
    end
    if #chosen==0 then fail("No compatible Binniecore inventories in range. Configuration unchanged.") end
    for _,name in ipairs(chosen) do
      if not registered[name] then c.stores[#c.stores+1]=name;registered[name]=true;new=new+1 end
    end
    c.workBuffers=chosen;c.workBuffer=primary;c.strictWorkBuffers=true
    saveConfig(c)
    print("Binniecore buffers saved: "..#chosen.." / "..(high-low+1).." (new storage: "..new..")")
    print("First: "..chosen[1].." | Last: "..chosen[#chosen])
    if #skipped>0 then print("Skipped unavailable/incompatible/excluded IDs: "..table.concat(skipped,", ")) end
    print("Input: "..primary.." | Final output: "..c.output)
    return
  end
  local list={}
  for _,n in ipairs(c.stores) do
    if n~=primary and n~=c.output and ordinaryBuffer(n) then
      local m=methods(n)
      if m.list and m.pushItems and m.pullItems and m.size then
        local ok,items=pcall(peripheral.call,n,"list")
        if ok and type(items)=="table" then list[#list+1]=n end
      end
    end
  end
  print("Choose YOUR ordinary LP-connected chests for intermediate products.")
  print("Only include chests that accept arbitrary items and are not actively drained by LP.")
  print("Black Hole inventories are read-only sources for this selection.")
  for i,n in ipairs(list) do print(i..") "..n) end
  print("Input fallback: "..primary.." | Final output: "..c.output)
  print("Numbers in priority order, ALL if every listed chest is safe, RESET for input only, CANCEL.")
  write("> ")
  local input=read():upper():match("^%s*(.-)%s*$")
  if input=="" or input=="CANCEL" then return end
  local chosen,seen={},{}
  if input=="ALL" then
    for _,n in ipairs(list) do chosen[#chosen+1]=n end
  elseif input~="RESET" then
    for token in input:gmatch("%S+") do
      local i=tonumber(token)
      if not i or not list[i] then fail("Invalid selection; configuration unchanged.") end
      if not seen[list[i]] then chosen[#chosen+1]=list[i];seen[list[i]]=true end
    end
  end
  c.workBuffers=chosen
  c.strictWorkBuffers=nil
  c.workBuffer=primary
  saveConfig(c);bufferStatus(c)
end
local function setup()
  wired()
  if fs.exists(LP_PENDING) then fail("Resolve the pending LP request before setup.") end
  if fs.exists(CONF) then
    print("Setup replaces the existing configuration. Stop all crafting first.")
    write("Type YES to continue (anything else cancels): ")
    if read()~="YES" then print("Cancelled.");return end
  end
  local c={stores={},workers={},workBuffers={}}
  local used={}
  local function scan(kind)
    local list={}
    for _,n in ipairs(peripheral.getNames()) do
      if not used[n] and not n:match("^turtle[_:]") then
        local m=methods(n)
        local lower=n:lower()
        local blackhole=lower:find("black_hole",1,true) or lower:find("blackhole",1,true)
        local source=kind=="resource"
        if m.list and m.pushItems and m.size and
          ((source and (m.pullItems or blackhole or isCondenser(n))) or
           (not source and m.pullItems and not blackhole and not isCondenser(n))) then
          local ok,items=pcall(peripheral.call,n,"list")
          local valid=ok and type(items)=="table"
          if valid and blackhole then
            for _,it in pairs(items) do
              local id=type(it)=="table" and it.name or ""
              if type(id)=="string" and (id:find("black_hole_unit",1,true) or id:find("black_hole_tank",1,true)) then valid=false;break end
            end
          end
          if valid and isCondenser(n) then
            local okSize,size=pcall(peripheral.call,n,"size")
            valid=okSize and (size==91 or size==84)
          end
          if valid then list[#list+1]=n end
        end
      end
    end
    table.sort(list)
    return list
  end
  local function selectList(prompt,kind,single)
    while true do
      local list=scan(kind)
      print(prompt.." ("..#list.." detected)")
      for i,n in ipairs(list) do print(i..") "..n) end
      if single then print("Enter a number or exact peripheral name.") else print("Enter numbers/names separated by spaces, ALL, or NONE.") end
      print("RESCAN refreshes the list. CANCEL leaves configuration unchanged.")
      write("> ")
      local answer=read():match("^%s*(.-)%s*$")
      local upper=answer:upper()
      if upper=="CANCEL" then return nil end
      if upper=="NONE" and not single then return {} end
      if upper~="RESCAN" then
        local chosen,seen={},{}
        local valid=true
        if not single and upper=="ALL" then chosen=list
        else
          local names={};for _,n in ipairs(list) do names[n]=true end
          for token in answer:gmatch("%S+") do
            local n=list[tonumber(token) or 0] or (names[token] and token)
            if not n then valid=false;break end
            if not seen[n] then chosen[#chosen+1]=n;seen[n]=true end
          end
        end
        if valid and #chosen>0 and (not single or #chosen==1) then return chosen end
        print("Invalid selection. Try again.")
      end
    end
  end

  print("STEP 1/4 - INPUT AND OUTPUT")
  print("Select two different dedicated inventories accepting arbitrary items.")
  local input=selectList("INPUT chest (incoming materials)", "io",true)
  if not input then return end
  c.workBuffer=input[1];c.stores[1]=input[1];used[input[1]]=true
  local output=selectList("OUTPUT chest (finished products / returned items)", "io",true)
  if not output then return end
  c.output=output[1];used[c.output]=true

  print("STEP 2/4 - RESOURCE STORAGE")
  print("Connect/activate your source inventories now.")
  print("Do not select the dedicated buffer bank here.")
  print("ALL is safe only when every listed inventory is a resource source.")
  local resources=selectList("Resource inventories", "resource",false)
  if not resources then return end
  for _,n in ipairs(resources) do
    local include=true
    if isCondenser(n) then
      local size=call(n,"size")
      local item
      if size==91 then
        print("MK1 Condenser: "..n)
        print("Enter its actual target item ID@metadata, not fuel (Enter to skip).")
        write("> ");item=read():match("^%s*(.-)%s*$")
        if item=="" then include=false end
      end
      if include then
        local rule=condenserRule(n,item)
        c.condenserSources=c.condenserSources or {};c.condenserSources[n]=rule
      end
    end
    if include then c.stores[#c.stores+1]=n;used[n]=true end
  end

  print("STEP 3/4 - INTERMEDIATE BUFFER BANK")
  print("Connect/activate dedicated intermediate chests now.")
  print("Input, output and selected resources are excluded.")
  print("Only select inventories accepting arbitrary items, not actively drained by LP.")
  local selected=selectList("Intermediate buffer inventories", "buffer",false)
  if not selected then return end
  for _,n in ipairs(selected) do c.workBuffers[#c.workBuffers+1]=n;c.stores[#c.stores+1]=n;used[n]=true end
  -- With a dedicated bank, never spill intermediate products into resource storage.
  c.strictWorkBuffers=#c.workBuffers>0 or nil

  print("STEP 4/4 - WORKERS AND DISPLAY")
  local workers,monitors={},{}
  for _,n in ipairs(peripheral.getNames()) do
    local m=methods(n)
    if n:match("^turtle[_:]") and m.getID then workers[#workers+1]=n end
    if m.setTextScale and m.getSize then monitors[#monitors+1]=n end
  end
  table.sort(workers);table.sort(monitors)
  if #workers==0 then fail("Connect a Crafty Turtle with an activated Wired Modem Block.") end
  print("Use every detected turtle ("..#workers..") on this private network?")
  write("Type ALL or Enter to choose individually: ")
  local useAll=read():upper()=="ALL"
  if useAll and #workers>MAX_WORKERS then fail("More than 64 workers detected. Select individual workers.") end
  local ids={}
  while #workers>0 and #c.workers<MAX_WORKERS do
    local n=useAll and workers[1] or choose("Crafty Turtle (0 when done):",workers,#c.workers>0)
    if not n then break end
    local ok,id=pcall(peripheral.call,n,"getID")
    if not ok or type(id)~="number" or id<0 or id~=math.floor(id) or ids[id] then fail("Invalid or duplicate turtle ID: "..n) end
    ids[id]=true;c.workers[#c.workers+1]={name=n,id=id}
    for i=#workers,1,-1 do if workers[i]==n then table.remove(workers,i) end end
  end
  c.monitor=choose("Advanced Monitor (optional):",monitors,true)
  print("Input: "..c.workBuffer.." | Output: "..c.output)
  print("Resource sources: "..(#c.stores-1-#c.workBuffers).." | Buffer chests: "..#c.workBuffers)
  print("Workers: "..#c.workers.." | Direct storage mode (LP requests disabled)")
  write("Type YES to save this configuration: ")
  if read()~="YES" then print("Cancelled. Configuration unchanged.");return end
  saveConfig(c)
  print("Saved. Host ID: "..os.getComputerID())
  print("On EACH new turtle: storage turtle "..os.getComputerID())
  print("Then on this computer: storage workers")
end
local function removeStore(c,name)
  if c.lp then fail("Run storage lpoff first.") end
  if not name or name=="" then fail("Usage: storage removestore PERIPHERAL_NAME") end
  if name==(c.workBuffer or c.stores[1]) or name==c.output then fail("Input/output cannot be removed here.") end
  for _,n in ipairs(c.workBuffers or {}) do if n==name then fail("Remove from intermediate buffers first: storage buffersetup") end end
  for i,v in ipairs(c.stores) do
    if v==name then table.remove(c.stores,i);if c.condenserSources then c.condenserSources[name]=nil end;saveConfig(c);print("Removed "..name.." from configuration. No items moved.");return end
  end
  fail("Storage not configured: "..name)
end
local cacheMeta={}
-- Actual Turtle slot capacity is authoritative when an external inventory
-- omits maxCount or reports an artificially large virtual-storage capacity.
local verifiedStackLimits={}
local function rememberWorkerLimits(inv)
  for _,it in pairs(inv or {}) do
    local max=it.maxCount
    if type(max)=="number" and max==math.floor(max) and max>=it.count and max>=1 and max<=64 then verifiedStackLimits[key(it)]=max end
  end
end
local function snapshot(withLP,onlyStores)
  local counts,loc,tag,limits,disp={},{},{},{},{}
  for storeIndex,ch in ipairs(onlyStores or cfg.stores) do
    if storeIndex%16==0 and sleep then sleep(0) end
    for slot,it in pairs(ilist(ch)) do
      if plain(it) and type(it.name)=="string" and type(it.count)=="number" and it.count>0 then
        local k=key(it)
        counts[k]=(counts[k] or 0)+it.count
        loc[k]=loc[k] or {};loc[k][#loc[k]+1]={ch=ch,slot=slot,count=it.count}
        if not cacheMeta[k] then
          local ok,meta=pcall(peripheral.call,ch,"getItemMeta",slot)
          if ok and type(meta)=="table" then
            cacheMeta[k]={ores=meta.ores or {},max=meta.maxCount or 1,display=meta.displayName or nameOf(k)}
          else cacheMeta[k]={ores={},max=1,display=nameOf(k)} end
        end
        local info=cacheMeta[k];limits[k]=verifiedStackLimits[k] or info.max;disp[k]=info.display
        if type(info.display)=="string" then observedNames[k]=info.display end
        for o,v in pairs(info.ores or {}) do
          local ore=type(o)=="number" and v or o
          if type(ore)=="string" and v~=false then tag[ore]=tag[ore] or {};tag[ore][k]=true end
        end
      end
    end
  end
  local result={counts=counts,loc=loc,tag=tag,limits=limits,display=disp,lpCounts={},lpObjects={},lpDisplay={}}
  if withLP and cfg.lp then
    local p=lpPipe(cfg.lp.pipe);lpGuard(p)
    result.lpCounts,result.lpObjects,result.lpDisplay=lpRead(p)
    -- Reuse actual ore membership of previously observed items when now in LP.
    for k in pairs(result.lpCounts) do
      local info=cacheMeta[k]
      if info then
        for o,v in pairs(info.ores or {}) do
          local ore=type(o)=="number" and v or o
          if type(ore)=="string" and v~=false then tag[ore]=tag[ore] or {};tag[ore][k]=true end
        end
      end
    end
  end
  return result
end
-- Explicit OreDictionary fallbacks for vanilla items which may not yet be stocked.
local oreFallback={
  plankWood={"minecraft:planks@0","minecraft:planks@1","minecraft:planks@2","minecraft:planks@3","minecraft:planks@4","minecraft:planks@5"},
  logWood={"minecraft:log@0","minecraft:log@1","minecraft:log@2","minecraft:log@3","minecraft:log2@0","minecraft:log2@1"},
  stickWood={"minecraft:stick@0"},ingotIron={"minecraft:iron_ingot@0"},ingotGold={"minecraft:gold_ingot@0"},
  gemDiamond={"minecraft:diamond@0"},gemEmerald={"minecraft:emerald@0"},dustRedstone={"minecraft:redstone@0"},
  blockGlass={"minecraft:glass@0"},paneGlass={"minecraft:glass_pane@0"},chestWood={"minecraft:chest@0"},
  cobblestone={"minecraft:cobblestone@0"},stone={"minecraft:stone@0"},sand={"minecraft:sand@0","minecraft:sand@1"},
  coal={"minecraft:coal@0"},blockIron={"minecraft:iron_block@0"},blockGold={"minecraft:gold_block@0"},
  blockDiamond={"minecraft:diamond_block@0"},dustGlowstone={"minecraft:glowstone_dust@0"},gemQuartz={"minecraft:quartz@0"},
  paper={"minecraft:paper@0"},string={"minecraft:string@0"},leather={"minecraft:leather@0"},
}
local function candidates(alts,state,snap,variants)
  local set={}
  for _,a in ipairs(alts) do
    if a:sub(1,1)=="#" then
      local o=a:sub(2);for k in pairs(snap.tag[o] or {}) do set[k]=true end
      for _,k in ipairs(oreFallback[o] or {}) do set[k]=true end
    elseif a:sub(-2)=="@*" then
      local prefix=a:sub(1,-2)
      for k in pairs(state.counts) do if k:sub(1,#prefix)==prefix then set[k]=true end end
      for _,k in ipairs(variants[prefix] or {}) do set[k]=true end
      for k in pairs(state.lp or {}) do if k:sub(1,#prefix)==prefix then set[k]=true end end
      set[prefix.."0"]=true
    else set[a]=true end
  end
  local list=sorted(set)
  table.sort(list,function(a,b)
    local x,y=(state.counts[a] or 0)+(state.lp[a] or 0),(state.counts[b] or 0)+(state.lp[b] or 0)
    return x==y and a<b or x>y
  end)
  return list
end
local function clone(s)
  local c={counts={},ops={},lp={}}
  for k,v in pairs(s.counts) do c.counts[k]=v end
  for k,v in pairs(s.lp or {}) do c.lp[k]=v end
  for i,v in ipairs(s.ops) do c.ops[i]=v end
  return c
end
local function replace(s,c) s.counts=c.counts;s.ops=c.ops;s.lp=c.lp end
local function makePlan(out,n,force,snap,progress)
  local s={counts={},ops={},lp={}};for k,v in pairs(snap.counts) do s.counts[k]=v end
  for k,v in pairs(snap.lpCounts or {}) do s.lp[k]=v end
  -- Index recipe variants once; the old wildcard scan walked every recipe
  -- for every slot at every depth.
  local variants={}
  for k in pairs(recipes) do
    local prefix=k:match("^(.*@)%d+$")
    if prefix then variants[prefix]=variants[prefix] or {};variants[prefix][#variants[prefix]+1]=k end
  end
  local tries,visits=0,0
  local MAX_TRIES,MAX_DEPTH,MAX_STAGES,MAX_ROUNDS=60000,96,12000,100000000
  local limitError="Planning stopped: too many unresolved recipe alternatives. Check missing raw materials."
  local acquire
  local function craft(st,k,need,vis,depth)
    -- Avoid spending the search budget on obvious recycling loops.
    if vis[k] then return false,"Missing "..need.." x "..describeItem(k).." (no raw stock)" end
    local rr=recipes[k]
    if not rr then return false,"Missing "..need.." x "..describeItem(k).." (no saved recipe)" end
    tries=tries+1
    if tries>MAX_TRIES or depth>MAX_DEPTH or #st.ops>MAX_STAGES then return false,limitError end
    vis[k]=true;local last="No usable recipe: "..describeItem(k)
    for _,r in ipairs(rr) do
      if tries>MAX_TRIES then last=limitError;break end
      local a=clone(st);local rounds=math.ceil(need/r.count);local selected={};local good=true
      if rounds>MAX_ROUNDS then good=false;last="Order exceeds safe plan size; split this order into smaller batches." end
      -- Aggregate identical ingredient groups before recursing.  Eight
      -- identical panels now ask for 8*rounds once, not eight recursive trees.
      local groups,byKey={},{}
      for i=1,9 do
        if r.grid[i] then
          local signature=table.concat(r.grid[i],",")
          local g=byKey[signature]
          if not g then g={alts=r.grid[i],slots={},qty=0};byKey[signature]=g;groups[#groups+1]=g end
          g.slots[#g.slots+1]=i;g.qty=g.qty+slotQty(r,i)
        end
      end
      local function reserve(base,alts,wanted)
        local cs=candidates(alts,base,snap,variants)
        if #cs==0 then return nil,"Missing ingredient: "..ingredientDescription(alts) end
        local why
        for _,v in ipairs(cs) do
          if tries>MAX_TRIES then return nil,limitError end
          local b=clone(base)
          local ok,e=acquire(b,v,wanted,vis,depth+1)
          if ok then return b,v end
          why=e
        end
        return nil,why or ("Missing ingredient: "..ingredientDescription(alts))
      end
      for _,g in ipairs(groups) do
        if not good then break end
        local b,v=reserve(a,g.alts,rounds*g.qty)
        if b then
          a=b;for _,i in ipairs(g.slots) do selected[i]=v end
        elseif #g.slots>1 then
          -- A recipe may allow mixed material variants across its slots.
          -- If the grouped request cannot use one variant, try slot-wise.
          last=v
          for _,i in ipairs(g.slots) do
            local one,id=reserve(a,g.alts,rounds*slotQty(r,i))
            if not one then good=false;last=id;break end
            a=one;selected[i]=id
          end
        else good=false;last=v end
      end
      if good then
        a.ops[#a.ops+1]={out=k,count=r.count,rounds=rounds,grid=selected,quantities=r.quantities}
        a.counts[k]=(a.counts[k] or 0)+rounds*r.count-need
        replace(st,a);vis[k]=nil;return true
      end
    end
    vis[k]=nil;return false,last
  end
  acquire=function(st,k,need,vis,depth)
    visits=visits+1
    -- Yield cooperatively even in alternative-heavy searches.
    if visits%256==0 and type(sleep)=="function" then sleep(0) end
    if visits%2048==0 and progress then progress("Planning: "..visits.." material checks") end
    local have=st.counts[k] or 0;local take=math.min(need,have)
    st.counts[k]=have-take;local shortage=need-take
    if shortage==0 then return true end
    local remote=math.min(shortage,st.lp[k] or 0)
    if remote>0 then
      st.lp[k]=st.lp[k]-remote;st.ops[#st.ops+1]={fetch=k,qty=remote}
      shortage=shortage-remote
    end
    if shortage==0 then return true end
    return craft(st,k,shortage,vis,depth)
  end
  local ok,e
  if force then ok,e=craft(s,out,n,{},0) else ok,e=acquire(s,out,n,{},0) end
  if not ok then return nil,e end
  local merged={}
  for _,o in ipairs(s.ops) do
    if o.fetch then
      local match
      for i=#merged,1,-1 do
        if not merged[i].fetch then break end
        if merged[i].fetch==o.fetch then match=merged[i];break end
      end
      if match then match.qty=match.qty+o.qty else merged[#merged+1]=o end
    else
      local prev=merged[#merged];local same=prev and not prev.fetch and prev.out==o.out and prev.count==o.count
      if same then for i=1,9 do if prev.grid[i]~=o.grid[i] or slotQty(prev,i)~=slotQty(o,i) then same=false;break end end end
      if same then prev.rounds=prev.rounds+o.rounds else merged[#merged+1]=o end
    end
  end
  return merged,nil,s.counts
end
local tokenCounter=0
local function token()
  tokenCounter=tokenCounter+1;return tostring(os.getComputerID())..":"..tostring(os.epoch and os.epoch("utc") or os.clock())..":"..tokenCounter
end
local function sendJobs(jobs,partial)
  local pending={};local replies={}
  for _,j in ipairs(jobs) do
    local t=token();j.msg.token=t;pending[t]=j
    if not rednet.send(j.worker.id,j.msg,PROTO) then fail("No modem for turtle "..j.worker.id) end
  end
  -- Extra reply time for larger batches; no automatic craft retries.
  local extra=math.max(0,#jobs-16)
  local deadline=os.clock()+(partial and (5+extra*0.2) or (40+extra*0.6))
  local function timeout()
    local _,j=next(pending)
    fail("Worker "..j.worker.id.." timeout during "..tostring(j.msg.op)..". STOP: inspect turtle contents.")
  end
  while next(pending) do
    local wait=deadline-os.clock();if wait<=0 then if partial then break end;timeout() end
    local from,m=rednet.receive(PROTO,wait)
    if not from then if partial then break end;timeout() end
    if type(m)=="table" and pending[m.token] and pending[m.token].worker.id==from then
      local job=pending[m.token];pending[m.token]=nil;replies[job.worker.id]=m
    end
  end
  return replies
end
local function addWorkers(c,allArg)
  local usedNames,usedIDs={},{}
  for _,w in ipairs(c.workers) do usedNames[w.name]=true;usedIDs[w.id]=true end
  if #c.workers>=MAX_WORKERS then print("Already configured "..#c.workers.." workers. Maximum active: "..MAX_WORKERS);return end
  local candidates,seen={},{}
  local names=peripheral.getNames();table.sort(names)
  for _,n in ipairs(names) do
    if n:match("^turtle[_:]") and not usedNames[n] then
      local m=methods(n)
      if m.getID then
        local ok,id=pcall(peripheral.call,n,"getID")
        if ok and type(id)=="number" and id>=0 and id==math.floor(id) and not usedIDs[id] and not seen[id] then
          candidates[#candidates+1]={name=n,id=id};seen[id]=true
        end
      end
    end
  end
  if #candidates==0 then print("No new connected turtles found. Boot and connect the new Crafty Turtles first.");return end
  local jobs={}
  for _,w in ipairs(candidates) do jobs[#jobs+1]={worker=w,msg={op="ping"}} end
  local replies=sendJobs(jobs,true)
  local ready={}
  for _,w in ipairs(candidates) do
    local response=replies[w.id]
    if response and response.ok and response.version==VERSION and type(response.inventory)=="table" then
      ready[#ready+1]=w
      print(#ready..") "..w.name.." ID "..w.id..(next(response.inventory) and " (not empty)" or " (ready)"))
    else print("SKIP "..w.name.." ID "..w.id.." (start storage turtle "..os.getComputerID()..")") end
  end
  if #ready==0 then print("No new compatible workers responded; existing configuration unchanged.");return end
  print("Existing: "..#c.workers.." / "..MAX_WORKERS.." | New responding: "..#ready)
  print("Only select your dedicated Crafty Turtles. No inventories or monitor settings will change.")
  local input=(allArg or ""):upper()
  if input=="" then write("Enter ALL, numbers in order, or CANCEL: ");input=read():upper():match("^%s*(.-)%s*$") end
  if input=="" or input=="CANCEL" then return end
  local selected,chosen={},{}
  if input=="ALL" then
    for _,w in ipairs(ready) do selected[#selected+1]=w end
  else
    for word in input:gmatch("%S+") do local i=tonumber(word)
      if not i or not ready[i] then fail("Invalid selection; configuration unchanged.") end
      if not chosen[i] then selected[#selected+1]=ready[i];chosen[i]=true end
    end
  end
  if #c.workers+#selected>MAX_WORKERS then fail("Selection exceeds 64 total; choose individual numbers. Configuration unchanged.") end
  for _,w in ipairs(selected) do c.workers[#c.workers+1]=w end
  saveConfig(c)
  print("Added "..#selected.." workers; total "..#c.workers.." / "..MAX_WORKERS..". Run storage workers.")
end
local function onlineWorkers()
  local a={}
  for _,w in ipairs(cfg.workers) do
    if peripheral.isPresent(w.name) then
      local ok,id=pcall(peripheral.call,w.name,"getID")
      if ok and id==w.id then a[#a+1]=w end
    end
  end
  if #a==0 then fail("No configured connected Crafting Turtle. Run storage addworkers after hardware changes.") end
  local pings={}
  for _,t in ipairs(a) do pings[#pings+1]={worker=t,msg={op="ping"}} end
  local replies=sendJobs(pings,true);local ready={}
  for _,t in ipairs(a) do
    local r=replies[t.id]
    if #ready<MAX_WORKERS and r and r.ok and r.version==VERSION and type(r.inventory)=="table" and not next(r.inventory) then ready[#ready+1]={name=t.name,id=t.id,counted=r.counted==true,countedBatch=r.countedBatch==true} end
  end
  if #ready==0 then fail("No empty 1.2 worker responded. Update/start storage turtle HOST_ID, or recover old items.") end
  return ready
end
-- A wired disk drive is mounted on every attached computer by CC:Tweaked.
-- ROM startup 1.89.2 searches network disks for startup.lua before the
-- local startup. This boot disk updates even the original 1.2 workers.
local updater={}
function updater.checksum(data)
  local a,b=1,0
  for i=1,#data do a=(a+data:byte(i))%65521;b=(b+a)%65521
    if i%16384==0 and sleep then sleep(0) end
  end
  return b*65536+a
end
function updater.pack(data)
  local dict={};for i=0,255 do dict[string.char(i)]=i end
  local nextCode=256;local w=""
  local abc="ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
  local out={};local acc,bits,n,width=0,0,0,8
  local function code(v)
    while width<16 and 255+n>=2^width do width=width+1 end
    acc=acc*2^width+v;bits=bits+width;n=n+1
    while bits>=6 do
      bits=bits-6;local c=math.floor(acc/2^bits);acc=acc%2^bits
      out[#out+1]=abc:sub(c+1,c+1)
    end
  end
  for i=1,#data do
    local ch=data:sub(i,i);local wc=w..ch
    if dict[wc] then w=wc
    else
      if w~="" then code(dict[w]) end
      if nextCode<65536 then dict[wc]=nextCode;nextCode=nextCode+1 end
      w=ch
    end
    if i%4096==0 and sleep then sleep(0) end
  end
  if w~="" then code(dict[w]) end
  if bits>0 then local c=acc*2^(6-bits);out[#out+1]=abc:sub(c+1,c+1) end
  return tostring(n)..":"..table.concat(out)
end
function updater.bootstrap(ids,host,n,checksum,packed)
  local selected={};for _,id in ipairs(ids) do selected[#selected+1]="["..id.."]=true" end
  local header="-- CC ME SYSTEM temporary worker update disk; do not share outside your wired network\nlocal targets={"..table.concat(selected,",").."}\nlocal host="..host.."\nlocal bytes="..n.."\nlocal expected="..checksum.."\nlocal packed="..tostring(packed).."\n"
  return header..[=[
local function localStartup()
  local startup=shell.resolveProgram("/startup")
  if startup then shell.run(startup) end
  if fs.isDir("/startup") then
    for _,v in ipairs(fs.list("/startup")) do
      local p=fs.combine("/startup",v)
      if not fs.isDir(p) then shell.run(p) end
    end
  end
end
if not turtle or not turtle.craft or not targets[os.getComputerID()] then
  localStartup();return
end
local function runWorker()
  if not fs.exists("/storage.lua") then localStartup();return end
  while true do shell.run("/storage.lua","turtle",tostring(host));sleep(5) end
end
local function check(data)
  local a,b=1,0
  for i=1,#data do a=(a+data:byte(i))%65521;b=(b+a)%65521
    if i%16384==0 then sleep(0) end
  end
  return b*65536+a
end
local function unpackData(enc)
  local abc="ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
  local map={};for i=1,#abc do map[abc:sub(i,i)]=i-1 end
  local num,data=enc:match("^(%d+):(.+)$")
  num=tonumber(num);if not num or num<1 or num>bytes then error("Invalid packed payload") end
  local dict={};for i=0,255 do dict[i]=string.char(i) end
  local nextCode=256;local prev=nil;local out={};local count=0
  local pos,acc,bits,width=1,0,0,8
  for n=0,num-1 do
    while width<16 and 255+n>=2^width do width=width+1 end
    while bits<width do
      local v=map[data:sub(pos,pos)];if not v then error("Invalid packed data") end
      pos=pos+1;acc=acc*64+v;bits=bits+6
    end
    bits=bits-width;local code=math.floor(acc/2^bits);acc=acc%2^bits
    local entry=dict[code]
    if not entry and code==nextCode and prev then entry=prev..prev:sub(1,1) end
    if not entry then error("Invalid packed code") end
    count=count+#entry;if count>bytes then error("Payload too long") end
    out[#out+1]=entry
    if prev and nextCode<65536 then dict[nextCode]=prev..entry:sub(1,1);nextCode=nextCode+1 end
    prev=entry
    if n%2048==0 then sleep(0) end
  end
  return table.concat(out)
end
local ok,why=pcall(function()
  for i=1,16 do if turtle.getItemCount(i)>0 then error("Inventory not empty; update skipped") end end
  local dir=fs.getDir(shell.getRunningProgram())
  local h=assert(fs.open(fs.combine(dir,"storage_update.payload"),"rb"),"Update payload unavailable")
  local data=h.readAll();h.close()
  local source=packed and unpackData(data) or data
  if #source~=bytes or check(source)~=expected then error("Update checksum mismatch") end
  local compiler=load or loadstring
  local fn,err=compiler(source,"@storage.lua");if not fn then error("Lua syntax error: "..tostring(err)) end
  local dest="/storage.lua";local tmp="/.storage-worker-update.new";local backup="/.storage-worker-update.bak"
  if fs.exists(tmp) then error("Old update temp file exists; inspect it first") end
  if not fs.exists(dest) and fs.exists(backup) then fs.move(backup,dest) end
  if fs.getFreeSpace("/")<bytes then error("Not enough local storage") end
  local w=assert(fs.open(tmp,"wb"));for i=1,#source,8192 do w.write(source:sub(i,i+8191));sleep(0) end;w.close()
  local verify=assert(fs.open(tmp,"rb"));local saved=verify.readAll();verify.close()
  if not saved or #saved~=bytes or check(saved)~=expected then fs.delete(tmp);error("Local write mismatch") end
  if fs.exists(dest) then
    if fs.exists(backup) then fs.delete(backup) end
    fs.move(dest,backup)
  end
  local moved,reason=pcall(fs.move,tmp,dest)
  if not moved then
    if not fs.exists(dest) and fs.exists(backup) then fs.move(backup,dest) end
    error(reason)
  end
  if not shell.resolveProgram("/startup") and not fs.isDir("/startup") then
    local st=assert(fs.open("/startup.lua","w"))
    st.write(string.format([==[sleep(5)
while true do
  shell.run("storage","turtle","%d")
  sleep(5)
end
]==],host))
    st.close()
  end
  print("Worker updated successfully.")
end)
if not ok then print("Update skipped: "..tostring(why)) end
runWorker()
]=]
end
function updater.drives()
  print("Connect a blank writable Floppy Disk in a wired Disk Drive.")
  for _,name in ipairs(peripheral.getNames()) do
    local ok,path=pcall(function()if disk.isPresent(name) and disk.hasData(name) then return disk.getMountPath(name) end end)
    if ok and path then print(name.." -> "..path.." ("..tostring(fs.getFreeSpace(path)).." bytes free)") end
  end
end
function updater.run(cfg,drive,selection)
  if not drive then updater.drives();print("Usage: storage updateworkers DRIVE [ALL|COMPUTER_ID]");return end
  local path=disk.getMountPath(drive)
  local diskID=disk.getID(drive)
  if not path or not disk.isPresent(drive) or not disk.hasData(drive) or fs.isReadOnly(path) then fail("Connect a blank writable data disk. Run storage updatedrives.") end
  if #fs.list(path)~=0 then fail("Use a completely blank update disk. No existing files will be overwritten.") end
  selection=(selection or "ALL"):upper();local id=tonumber(selection)
  if selection~="ALL" and not id then fail("Use ALL or one worker computer ID.") end
  local running=shell.getRunningProgram()
  local f=assert(fs.open(running,"rb"));local source=f.readAll();f.close()
  if not source:find('Central Worker Update',1,true) and not source:find('local HOST_VERSION=',1,true) then fail("Run updateworkers from the new host program.") end
  local ready=onlineWorkers();local targets,ids={},{}
  for _,w in ipairs(ready) do
    if selection=="ALL" or w.id==id then
      targets[#targets+1]=w;ids[#ids+1]=w.id
    end
  end
  if #targets==0 then fail("No selected empty, responding worker. Run storage workers.") end
  if selection=="ALL" and #targets~=#cfg.workers then
    print("Only "..#targets.." of "..#cfg.workers.." are empty and responding. Other workers will not be rebooted.")
  end
  print("Update "..#targets.." selected Crafty Turtles using the host's current storage program.")
  print("Use only your private wired network. Stop all production first.")
  print("The disk will temporarily contain a startup script restricted to these Turtle IDs.")
  write("Type YES: ");if read()~="YES" then print("Cancelled.");return end
  local sum=updater.checksum(source)
  local payload=source;local boot=updater.bootstrap(ids,os.getComputerID(),#source,sum,false)
  if #payload+#boot>fs.getFreeSpace(path) then
    print("Compressing host program for floppy disk...")
    payload=updater.pack(source);boot=updater.bootstrap(ids,os.getComputerID(),#source,sum,true)
  end
  if #payload+#boot>fs.getFreeSpace(path) then fail("Disk too small: need "..(#payload+#boot).." bytes. Use a larger blank data disk.") end
  local pp=fs.combine(path,"storage_update.payload");local bp=fs.combine(path,"startup.lua")
  local created={}
  local function writeFile(p,data)
    created[#created+1]=p
    local h=assert(fs.open(p,"wb"))
    for i=1,#data,8192 do h.write(data:sub(i,i+8191));sleep(0) end
    h.close()
    local h2=assert(fs.open(p,"rb"));local saved=h2.readAll();h2.close()
    if saved~=data then fail("Update disk write verification failed: "..fs.getName(p).." ("..(saved and #saved or 0).."/"..#data.." bytes)") end
  end
  local done,failed=0,{}
  local ok,why=pcall(function()
    writeFile(pp,payload);writeFile(bp,boot)
    -- Only reboot configured workers whose exact IDs and empty inventory
    -- were confirmed. Groups avoid booting 64 large Lua files at once.
    for first=1,#targets,8 do
      local pending={}
      for i=first,math.min(first+7,#targets) do
        local w=targets[i]
        local same,actual=pcall(peripheral.call,w.name,"getID")
        if same and actual==w.id then
          local rebooted=pcall(peripheral.call,w.name,"reboot")
          if rebooted then pending[w.id]=w else failed[#failed+1]=w.id end
        else failed[#failed+1]=w.id end
      end
      if next(pending) then sleep(5) end
      local deadline=os.clock()+50
      while next(pending) and os.clock()<deadline do
        local jobs={};for _,w in pairs(pending) do jobs[#jobs+1]={worker=w,msg={op="ping"}} end
        for wid,r in pairs(sendJobs(jobs,true)) do
          if pending[wid] and r.ok and r.build==HOST_VERSION and r.counted and type(r.inventory)=="table" and not next(r.inventory) then
            pending[wid]=nil;done=done+1;print("Updated "..done.."/"..#targets.." - ID "..wid)
          end
        end
        if next(pending) then sleep(2) end
      end
      for wid in pairs(pending) do failed[#failed+1]=wid end
    end
  end)
  -- Delete only the two files created by this command, never pre-existing files.
  for i=#created,1,-1 do
    local p=created[i]
    pcall(function()if disk.getMountPath(drive)==path and disk.getID(drive)==diskID and fs.exists(p) then fs.delete(p) end end)
  end
  if not ok then fail("Update interrupted: "..tostring(why)..". Remove the update disk and check workers.") end
  print("Verified updated: "..done.." / "..#targets)
  if #failed>0 then print("Not confirmed: "..table.concat(failed,", ")..". Disk startup may be disabled or unavailable at boot.") end
  print("Remove the floppy. Run storage workers. Existing startup files are preserved.")
end
local function readInventoryJobs(jobs)
  local response=sendJobs(jobs,true)
  local missing={}
  for _,j in ipairs(jobs) do
    local r=response[j.worker.id]
    if not r or not r.ok or r.version~=VERSION or type(r.inventory)~="table" then
      missing[#missing+1]={worker=j.worker,msg={op="inventory"}}
    end
  end
  if #missing>0 then
    for id,r in pairs(sendJobs(missing,true)) do response[id]=r end
  end
  for _,r in pairs(response) do if r.ok and type(r.inventory)=="table" then rememberWorkerLimits(r.inventory) end end
  return response
end
local function workerInventory(w)
  local r=readInventoryJobs({{worker=w,msg={op="inventory"}}})[w.id]
  if not r or not r.ok or r.version~=VERSION or type(r.inventory)~="table" then fail("Worker inventory unavailable on "..w.id) end
  return r.inventory
end
local function workerWave(w)
  local jobs={}
  for _,t in ipairs(w) do jobs[#jobs+1]={worker=t,msg={op="inventory"}} end
  local response=readInventoryJobs(jobs);local inv={}
  for _,t in ipairs(w) do
    local r=response[t.id]
    if not r or not r.ok or r.version~=VERSION or type(r.inventory)~="table" then fail("Worker inventory unavailable on "..t.id) end
    inv[t.id]=r.inventory
  end
  return inv
end
-- Prefer the last confirmed source chest for each exact registry item.
-- This is only a hint; every selected source is still verified before transfer.
local preferredSource={}
local function moveKey(k,n,destination,toSlot,locations,onMove)
  local moved=0
  if locations then
    for _,l in ipairs(locations[k] or {}) do
      if l.count>0 and l.ch~=destination then
        local qty=math.min(n-moved,l.count)
        local got=tonumber(call(l.ch,"pushItems",destination,l.slot,qty,toSlot)) or 0
        l.count=l.count-got;moved=moved+got
        if got>0 then preferredSource[k]=l.ch end
        if got<qty then l.count=0 end
        if moved==n then return moved end
      end
    end
    return moved
  end
  for _,ch in ipairs(cfg.stores) do
    if ch~=destination then
      for slot,it in pairs(ilist(ch)) do
        if plain(it) and key(it)==k then
          local need=n-moved;if need<=0 then return moved end
          local amount=math.min(need,it.count)
          local count
          if toSlot then count=call(ch,"pushItems",destination,slot,amount,toSlot) else count=call(ch,"pushItems",destination,slot,amount) end
          moved=moved+(tonumber(count) or 0)
          if onMove then onMove(moved) end
          if moved>=n then return moved end
        end
      end
    end
  end
  return moved
end
local function drain(w,items,skipVerify,blocked,destinations,changed)
  items=items or workerInventory(w)
  for slot,it in pairs(items) do
    local left=it.count
    destinations=destinations or buffers(cfg)
    local k=key(it)
    local unavailable=blocked and (blocked[k] or {})
    if blocked then blocked[k]=unavailable end
    if #destinations==0 then fail("No configured intermediate buffer.") end
    for _,ch in ipairs(destinations) do
      if left>0 then
        if (not unavailable or not unavailable[ch]) and peripheral.isPresent(ch) then
          local n=tonumber(call(ch,"pullItems",w.name,slot,left)) or 0
          left=left-n
          if changed and n>0 then changed[ch]=true end
          -- A zero transfer for this item is skipped during this drain wave.
          -- If necessary, retry all buffers once before reporting no space.
          if unavailable and n==0 then unavailable[ch]=true end
        end
      end
    end
    if left>0 and unavailable then
      for _,ch in ipairs(destinations) do
        if left>0 and unavailable[ch] and peripheral.isPresent(ch) then
          local n=tonumber(call(ch,"pullItems",w.name,slot,left)) or 0
          left=left-n;if n>0 then unavailable[ch]=nil;if changed then changed[ch]=true end end
        end
      end
    end
    if left>0 then fail("Intermediate buffers full/unavailable; cannot pull all items from Turtle "..w.id..". Items remain in turtle. Check transfer paths and free space.") end
  end
  if not skipVerify and next(workerInventory(w)) then fail("Turtle not empty after collection: "..w.id) end
end
local stackable={
 ["minecraft:stick@0"]=64,["minecraft:crafting_table@0"]=64,["minecraft:chest@0"]=64,
 ["minecraft:furnace@0"]=64,["minecraft:torch@0"]=64,["minecraft:iron_ingot@0"]=64,
 ["minecraft:gold_ingot@0"]=64,["minecraft:iron_block@0"]=64,["minecraft:gold_block@0"]=64,
 ["minecraft:diamond_block@0"]=64,["minecraft:diamond@0"]=64,["minecraft:gold_nugget@0"]=64,
 ["minecraft:iron_nugget@0"]=64,["minecraft:glass_pane@0"]=64,["minecraft:glass@0"]=64,
 ["minecraft:redstone@0"]=64,["minecraft:redstone_block@0"]=64
}
for i=0,5 do stackable["minecraft:planks@"..i]=64 end
local function status(s) if s then print(s) end end
-- A wave shares one real inventory snapshot, so no worker can reserve
-- the same source stack twice. Keep all inventory moves serial and verified.
local function batchCap(op,snap,w)
  local special=counted(op)
  if special and (not w or not w.countedBatch) then return 1 end
  local function limit(k)
    local n=verifiedStackLimits[k] or snap.limits[k] or stackable[k] or 1
    return math.max(1,math.min(64,math.floor(tonumber(n) or 1)))
  end
  local occupied=0;for _ in pairs(op.grid) do occupied=occupied+1 end
  -- Reserve the recipe's occupied slots for possible container/remainder
  -- items, rather than always reserving nine slots on a small-grid recipe.
  local free=math.max(1,16-occupied)
  -- Plasma Core's full 3x3 recipe was tested with exact consumption and
  -- one result, no remaining original ingredients. All 16 slots are
  -- available after that craft even if the output stack limit is unknown.
  if op.out=="ic2:itemmisc@264" and op.count==1 and special then free=16 end
  local cap=math.min(64,math.max(1,math.floor(free*limit(op.out)/op.count)))
  for i,k in pairs(op.grid) do cap=math.min(cap,math.max(1,math.floor(limit(k)/slotQty(op,i)))) end
  return math.max(1,cap)
end
local function loadCraft(w,op,n,snap)
  local slots,amounts={},nil
  if counted(op) then
    if not w.counted or (n>1 and not w.countedBatch) then fail("Counted batch requires an updated worker") end
    amounts={}
  end
  for i,k in pairs(op.grid) do
    local sl=GRID[i];local qty=n*slotQty(op,i)
    if moveKey(k,qty,w.name,sl,snap.loc)~=qty then fail("Transfer incomplete: "..nameOf(k)) end
    slots[sl]=k;if amounts then amounts[sl]=qty end
  end
  return {op="craft",n=n,slots=slots,amounts=amounts}
end
local function checkResult(j,r)
  rememberWorkerLimits(r.inventory)
  local amount=0
  local ingredientKeys={}
  if j.msg.amounts then for _,k in pairs(j.msg.slots) do ingredientKeys[k]=true end end
  local leftover=false
  for _,it in pairs(r.inventory) do
    local k=key(it)
    if k==j.out then amount=amount+it.count
    elseif ingredientKeys[k] then leftover=true end
  end
  return amount,r.ok and amount==j.expected and not leftover,leftover
end
local function returnCraftRemainders(w,items,changed)
  if not next(items) then return end
  if not cfg.output or not peripheral.isPresent(cfg.output) then fail("Return/output inventory offline. Items remain safely in Turtle "..w.id) end
  for slot,it in pairs(items) do
    local left=it.count
    while left>0 do
      local got=tonumber(call(cfg.output,"pullItems",w.name,slot,left)) or 0
      if got<=0 or got>left then fail("Return/output inventory full or unavailable: "..left.." item(s) remain in Turtle "..w.id..". Free output space before recovery.") end
      left=left-got;if changed then changed[cfg.output]=true end
    end
  end
end
local function collectCraft(j,r,blocked,destinations,changed)
  local amount,valid,leftover=checkResult(j,r)
  local results,remainders={},{}
  for slot,it in pairs(r.inventory) do
    -- Only a verified target product enters reusable intermediate stock.
    -- Failed/partial/uncertain result contents are visible at the output
    -- for inspection, not automatically treated as a successful stage.
    if valid and key(it)==j.out then results[slot]=it else remainders[slot]=it end
  end
  drain(j.worker,results,true,blocked,destinations,changed)
  returnCraftRemainders(j.worker,remainders,nil)
  return amount,valid,leftover
end
local function craftWave(assign,snap,progress,onMade,changed)
  local jobs,prepared,wave={}, {},{}
  local active={}
  for _,a in ipairs(assign) do wave[#wave+1]=a.worker;active[a.index]=(active[a.index] or 0)+1 end
  local initial=workerWave(wave)
  local ok,err=pcall(function()
    for _,a in ipairs(assign) do
      local w,op,n=a.worker,a.op,a.n
      if next(initial[w.id]) then fail("Turtle "..w.id.." is not empty") end
      prepared[#prepared+1]=w
      jobs[#jobs+1]={worker=w,msg=loadCraft(w,op,n,snap),expected=n*op.count,out=op.out,index=a.index}
      if #jobs%4==0 and sleep then sleep(0) end
    end
    local loaded=workerWave(prepared)
    for _,j in ipairs(jobs) do
      local actual=loaded[j.worker.id];local slots=j.msg.slots;local n=j.msg.n
      for i=1,16 do
        if slots[i] then
          if not actual[i] or key(actual[i])~=slots[i] or actual[i].count~=(j.msg.amounts and j.msg.amounts[i] or n) then fail("Wrong ingredient loaded in Turtle "..j.worker.id) end
        elseif actual[i] then fail("Unexpected extra item in Turtle "..j.worker.id) end
      end
    end
  end)
  if not ok then
    -- No worker has received a craft command yet.
    for _,w in ipairs(prepared) do pcall(function()returnCraftRemainders(w,workerInventory(w),nil) end) end
    fail(tostring(err))
  end
  local types=0;for _ in pairs(active) do types=types+1 end
  progress("Crafting "..types.." recipe stage(s) on "..#jobs.." turtles",{kind="active",count=#jobs})
  local replies=sendJobs(jobs)
  local wrong
  local blocked,destinations={},buffers(cfg)
  for i,j in ipairs(jobs) do
    local r=replies[j.worker.id]
    if not r or type(r.inventory)~="table" then fail("Missing worker result. Stop and inspect turtle "..j.worker.id) end
    local collected,amount,valid,leftover=pcall(collectCraft,j,r,blocked,destinations,changed)
    if not collected then wrong=wrong or tostring(amount)
    elseif not valid then
      wrong=wrong or ("Recipe/result mismatch on "..j.worker.id..": "..tostring(r.reason or amount.." / "..j.expected)..(leftover and "; original ingredients remained" or "")..". Contents returned to output for inspection.")
    elseif onMade then onMade(j.index,amount) end
    if i%4==0 and sleep then sleep(0) end
  end
  local finished=workerWave(prepared)
  for _,w in ipairs(prepared) do if next(finished[w.id]) then wrong=wrong or ("Turtle "..w.id.." still contains items; inspect output space.") end end
  if wrong then fail(wrong) end
  progress(nil,{kind="active",count=0})
end
-- Load & verify groups independently. A dedicated receiver retains early
-- craft replies even while the host is blocked in peripheral item transfers.
-- No second recipe is sent to any turtle until the current wave is collected.
local function craftPipelined(assign,snap,progress,onMade,changed)
  local pending,started,prepared={}, {},{}
  local requests,dispatchDone={},false
  local inflight=0
  local function updateActive()
    progress(nil,{kind="active",count=inflight})
  end
  local function queue(w,msg,isCraft)
    local t=token()
    msg.token=t
    local j={worker=w,msg=msg,isCraft=isCraft}
    pending[t]=j;requests[#requests+1]=j
    if isCraft then inflight=inflight+1;updateActive() end
    -- Treat an error after sending as uncertain: never retry a craft.
    if not rednet.send(w.id,msg,PROTO) then
      pending[t]=nil;j.err="No modem for turtle "..w.id
      if isCraft then inflight=inflight-1;updateActive() end
      fail(j.err)
    end
    -- Start the reply timer AFTER transmitting. On 1.89.2 sending scans
    -- every connected peripheral and can itself take appreciable time.
    j.deadline=os.clock()+(isCraft and 90 or 12)
    return j
  end
  local function await(j)
    while not j.reply and not j.err do sleep(0.05) end
    -- Inventory probes are read-only and can safely be retried once.
    -- Never retransmit a craft after an uncertain result.
    if j.err and not j.isCraft then
      local retry=queue(j.worker,{op="inventory"},false)
      while not retry.reply and not retry.err do sleep(0.05) end
      j=retry
    end
    if j.err then fail(j.err) end
    return j.reply
  end
  local function inventory(group)
    local list,result={},{}
    for _,w in ipairs(group) do list[#list+1]=queue(w,{op="inventory"},false) end
    for _,j in ipairs(list) do
      local r=await(j)
      if not r.ok or r.version~=VERSION or type(r.inventory)~="table" then fail("Worker inventory unavailable on "..j.worker.id) end
      result[j.worker.id]=r.inventory
    end
    return result
  end
  local function collect()
    -- Always listen to rednet_message events, including between timeout
    -- checks. Sleeping in the receiver loses incoming events in parallel.
    -- A single periodic timer avoids starting a timer for every packet.
    local eventMode=type(os.startTimer)=="function" and type(os.pullEvent)=="function"
    local timer=eventMode and os.startTimer(1) or nil
    while not dispatchDone or next(pending) do
      local from,r
      if eventMode then
        local e,a,b,c=os.pullEvent()
        if e=="rednet_message" and c==PROTO then from,r=a,b
        elseif e=="timer" and a==timer then timer=os.startTimer(1) end
      else
        from,r=rednet.receive(PROTO,0.5)
      end
      if from and type(r)=="table" then
        local j=pending[r.token]
        if j and j.worker.id==from then
          pending[r.token]=nil;j.reply=r
          if j.isCraft then inflight=inflight-1;updateActive() end
        end
      end
      local now=os.clock()
      for t,j in pairs(pending) do
        if j.deadline and now>=j.deadline then
          pending[t]=nil
          j.err="Worker "..j.worker.id.." timeout during "..(j.isCraft and "CRAFT (result uncertain)" or "INVENTORY CHECK")..". Inspect turtle."
          if j.isCraft then inflight=inflight-1;updateActive() end
        end
      end
    end
    if timer and os.cancelTimer then os.cancelTimer(timer) end
  end
  local errorText
  local function dispatch()
    local ok,err=pcall(function()
      local GROUP=8
      for first=1,#assign,GROUP do
        local last=math.min(#assign,first+GROUP-1)
        local group,jobs={},{}
        for i=first,last do group[#group+1]=assign[i].worker end
        progress("Loading turtles "..first.."-"..last.." / "..#assign)
        local before=inventory(group)
        for i=first,last do
          local a=assign[i];local w,op,n=a.worker,a.op,a.n
          if next(before[w.id]) then fail("Turtle "..w.id.." is not empty") end
          prepared[w.id]=w
          jobs[#jobs+1]={worker=w,msg=loadCraft(w,op,n,snap),expected=n*op.count,out=op.out,index=a.index}
          if #jobs%4==0 then sleep(0) end
        end
        local loaded=inventory(group)
        for _,j in ipairs(jobs) do
          local actual=loaded[j.worker.id]
          for i=1,16 do
            local k=j.msg.slots[i]
            if k then
              if not actual[i] or key(actual[i])~=k or actual[i].count~=(j.msg.amounts and j.msg.amounts[i] or j.msg.n) then fail("Wrong ingredient loaded in Turtle "..j.worker.id) end
            elseif actual[i] then fail("Unexpected extra item in Turtle "..j.worker.id) end
          end
        end
        for _,j in ipairs(jobs) do
          -- Mark as possibly started before sending; never recover this
          -- worker automatically if a craft reply is uncertain.
          prepared[j.worker.id]=nil
          started[#started+1]=j
          j.request=queue(j.worker,j.msg,true)
        end
        progress("Crafting while loading next group ("..last.."/"..#assign.." dispatched)")
        sleep(0)
      end
    end)
    if not ok then
      errorText=tostring(err)
      -- Only workers that were confirmed empty before loading, and never
      -- given a craft command, can be safely recovered.
      for _,w in pairs(prepared) do
        pcall(function() local a=inventory({w});returnCraftRemainders(w,a[w.id],nil) end)
      end
    end
    local destinations,blocked=buffers(cfg),{}
    local completedWorkers={}
    local collectOK,collectError=pcall(function()
      for _,j in ipairs(started) do
        if not j.request then fail("Uncertain craft send on "..j.worker.id..". Inspect turtle before recovery.") end
        local r=await(j.request)
        if type(r.inventory)~="table" or r.version~=VERSION then fail("Missing worker result on "..j.worker.id) end
        progress("Collecting verified results")
        local collected,amount,valid,leftover=pcall(collectCraft,j,r,blocked,destinations,changed)
        if not collected then errorText=errorText or tostring(amount)
        elseif not valid then errorText=errorText or ("Recipe/result mismatch on "..j.worker.id..". Contents returned to output for inspection.")
        elseif onMade then onMade(j.index,amount) end
        completedWorkers[#completedWorkers+1]=j.worker
        if #completedWorkers%4==0 then sleep(0) end
      end
      if #completedWorkers>0 then
        local final=inventory(completedWorkers)
        for _,w in ipairs(completedWorkers) do if next(final[w.id]) then fail("Turtle "..w.id.." still contains items") end end
      end
    end)
    if not collectOK then errorText=errorText or tostring(collectError) end
    dispatchDone=true
  end
  parallel.waitForAll(collect,dispatch)
  progress(nil,{kind="active",count=0})
  if errorText then fail(errorText) end
end
local function runOp(op,workers,progress,onMade)
  local rounds,made=op.rounds,0
  if counted(op) then
    local compatible={};for _,w in ipairs(workers) do if w.counted then compatible[#compatible+1]=w end end
    table.sort(compatible,function(a,b) if a.countedBatch~=b.countedBatch then return a.countedBatch==true end;return a.id<b.id end)
    workers=compatible;if #workers==0 then fail("Update at least one Crafty Turtle for counted recipes.") end
  end
  while rounds>0 do
    local snap=snapshot();local assign={}
    for i=1,math.min(#workers,MAX_WORKERS) do
      if rounds<=0 then break end
      local n=math.min(rounds,batchCap(op,snap,workers[i]));rounds=rounds-n
      assign[#assign+1]={worker=workers[i],op=op,n=n,index=1}
    end
    craftWave(assign,snap,progress,function(_,amount) made=made+amount;if onMade then onMade(made) end end)
  end
end
-- Material-lot allocation creates a dependency DAG from the existing
-- verified sequential recipe plan. Raw stock is allocated once, and
-- each earlier stage's outputs may be consumed only up to their quantity.
local function planDependencies(plan,stock)
  local lots,head,deps,alloc={},{},{},{}
  for k,n in pairs(stock) do if n>0 then lots[k]={{left=n,total=n}};head[k]=1 end end
  for i,op in ipairs(plan) do
    if op.fetch then fail("Parallel direct planner cannot contain LP requests.") end
    deps[i]={};alloc[i]={}
    local need={}
    for i,k in pairs(op.grid) do need[k]=(need[k] or 0)+slotQty(op,i) end
    for k,perRound in pairs(need) do
      local n=perRound*op.rounds
      local q=lots[k] or {};local at=head[k] or 1
      local reservation={perRound=perRound,parts={}}
      alloc[i][k]=reservation
      while n>0 do
        local lot=q[at]
        if not lot then fail("Parallel material reservation failed: "..nameOf(k)) end
        local use=math.min(n,lot.left)
        if use>0 then
          if lot.stage then deps[i][lot.stage]=true end
          reservation.parts[#reservation.parts+1]={stage=lot.stage,offset=lot.total-lot.left,qty=use}
        end
        lot.left=lot.left-use;n=n-use
        if lot.left==0 then at=at+1 end
      end
      head[k]=at
    end
    local q=lots[op.out] or {};lots[op.out]=q
    local total=op.rounds*op.count
    q[#q+1]={stage=i,left=total,total=total}
    if not head[op.out] then head[op.out]=1 end
    if i%128==0 and sleep then sleep(0) end
  end
  return deps,alloc
end
local function scheduleWave(plan,deps,remaining,complete,snap,workers,alloc,made)
  local assign,active,used={}, {},{}
  local max=math.min(MAX_WORKERS,#workers)
  local function available(special)
    -- Prefer legacy workers for normal recipes; keep capable ones available.
    if special then
      for i,w in ipairs(workers) do if i<=max and not used[i] and w.countedBatch then return i,w end end
    else
      for i,w in ipairs(workers) do if i<=max and not used[i] and not w.counted then return i,w end end
      for i,w in ipairs(workers) do if i<=max and not used[i] and not w.countedBatch then return i,w end end
    end
    for i,w in ipairs(workers) do if i<=max and not used[i] and (not special or w.counted) then return i,w end end
  end
  for i,op in ipairs(plan) do
    if #assign>=max then break end
    if remaining[i]>0 then
      local ready=remaining[i]
      if alloc then
        -- Each consumer has a distinct range of raw stock or a producer's
        -- output. Only material already VERIFIED in storage earns credit.
        -- This allows a dependent stage to start with a partial delivery
        -- while the producer continues, without double-booking materials.
        local scheduled=op.rounds-remaining[i]
        for _,r in pairs(alloc[i]) do
          local credit=0
          for _,part in ipairs(r.parts) do
            credit=credit+(part.stage and math.max(0,math.min(part.qty,(made[part.stage] or 0)-part.offset)) or part.qty)
          end
          ready=math.min(ready,math.max(0,math.floor(credit/r.perRound)-scheduled))
        end
      else
        for dep in pairs(deps[i]) do if not complete[dep] then ready=0;break end end
      end
      if ready>0 then
        while ready>0 and remaining[i]>0 and #assign<max do
          local wi,w=available(counted(op));if not w then break end;used[wi]=true
          local n=math.min(remaining[i],ready,batchCap(op,snap,w))
          remaining[i]=remaining[i]-n;ready=ready-n
          assign[#assign+1]={worker=w,op=op,n=n,index=i}
          active[i]=(active[i] or 0)+1
        end
      end
    end
  end
  return assign,active
end
-- Refresh only chests touched by the previous wave or actually required
-- for this wave. Cached slot positions are NEVER used for transfers until
-- their source inventories were re-read. Missing stock triggers a full scan.
local function mergeInventoryIndex(index,fresh,names)
  local selected={};for _,n in ipairs(names) do selected[n]=true end
  for k,locations in pairs(index.loc) do
    local kept={}
    for _,l in ipairs(locations) do if not selected[l.ch] then kept[#kept+1]=l end end
    index.loc[k]=kept
  end
  for k,locations in pairs(fresh.loc) do
    index.loc[k]=index.loc[k] or {}
    for _,l in ipairs(locations) do index.loc[k][#index.loc[k]+1]=l end
  end
  for k,v in pairs(fresh.limits) do index.limits[k]=v end
end
local function refreshChanged(index,changed)
  local names={}
  for n in pairs(changed) do names[#names+1]=n end
  if #names>0 then mergeInventoryIndex(index,snapshot(false,names),names) end
end
local function sourceNeed(assign)
  local need={}
  for _,a in ipairs(assign) do for i,k in pairs(a.op.grid) do need[k]=(need[k] or 0)+a.n*slotQty(a.op,i) end end
  return need
end
local function orderSources(loc,k,rank)
  local preferred=preferredSource[k]
  table.sort(loc,function(a,b)
    if a.ch~=b.ch then
      if a.ch==preferred then return true end
      if b.ch==preferred then return false end
      local ar,br=rank[a.ch] or math.huge,rank[b.ch] or math.huge
      if ar~=br then return ar<br end
      return a.ch<b.ch
    end
    return a.slot<b.slot
  end)
  return loc
end
local function waveSources(index,assign,rank)
  local need=sourceNeed(assign);local scanned={}
  local fresh={counts={},loc={},limits={}}
  while true do
    local names,selected={},{}
    local enough=true
    for k,n in pairs(need) do
      local covered=fresh.counts[k] or 0
      if covered<n then
        enough=false
        -- Exhaust the preferred chest before looking at another. A chest
        -- already queued for a different ingredient is only read once.
        local candidates=orderSources(index.loc[k] or {},k,rank)
        for _,l in ipairs(candidates) do
          if l.count>0 and not scanned[l.ch] then
            covered=covered+l.count
            if not selected[l.ch] then names[#names+1]=l.ch;selected[l.ch]=true end
            if covered>=n then break end
          end
        end
      end
    end
    if enough then
      for k in pairs(need) do orderSources(fresh.loc[k] or {},k,rank) end
      return fresh
    end
    if #names==0 then
      -- Cached locations were depleted or changed externally. Scan the
      -- entire network only once known candidates have been exhausted.
      local full=snapshot()
      for k,n in pairs(need) do
        if (full.counts[k] or 0)<n then fail("Stock changed: missing "..(n-(full.counts[k] or 0)).." x "..nameOf(k)) end
        orderSources(full.loc[k] or {},k,rank)
      end
      index.loc=full.loc;index.limits=full.limits
      return full
    end
    local part=snapshot(false,names)
    mergeInventoryIndex(index,part,names)
    for _,n in ipairs(names) do scanned[n]=true end
    for k,n in pairs(part.counts) do fresh.counts[k]=(fresh.counts[k] or 0)+n end
    for k,locations in pairs(part.loc) do
      fresh.loc[k]=fresh.loc[k] or {}
      for _,l in ipairs(locations) do fresh.loc[k][#fresh.loc[k]+1]=l end
    end
    for k,v in pairs(part.limits) do fresh.limits[k]=v end
  end
end
local function runParallelPlan(plan,initial,workers,progress)
  if #plan==0 then return end
  local deps,alloc=planDependencies(plan,initial.counts)
  local remaining,complete,made={}, {},{}
  for i,op in ipairs(plan) do remaining[i]=op.rounds;made[i]=0 end
  local finished=0
  local index=initial;local changed={};local rank={}
  for i,name in ipairs(cfg.stores) do rank[name]=i end
  while finished<#plan do
    refreshChanged(index,changed);changed={}
    local assign,active=scheduleWave(plan,deps,remaining,complete,index,workers,alloc,made)
    if #assign==0 then fail("No ready recipe stage. Check dependencies and worker connections.") end
    progress("Finding ingredients for "..#assign.." turtles",{kind="schedule",stages=active,workers=#workers})
    local snap=waveSources(index,assign,rank)
    local special=false;for _,a in ipairs(assign) do if counted(a.op) then special=true;break end end
    local perform=(not special and cfg.pipelineMode=="fast" and parallel and type(parallel.waitForAll)=="function" and #assign>8) and craftPipelined or craftWave
    perform(assign,snap,progress,function(i,amount)
      made[i]=made[i]+amount;progress(nil,{kind="made",index=i,done=made[i]})
    end,changed)
    for i in pairs(active) do
      if remaining[i]==0 then
        assert(made[i]==plan[i].rounds*plan[i].count,"Stage output mismatch")
        complete[i]=true;finished=finished+1
        progress("Stage complete",{kind="complete",index=i})
      end
    end
  end
end
local function deliver(k,n,onMove)
  local moved=moveKey(k,n,cfg.output,nil,nil,onMove)
  if moved~=n then fail("Delivered "..moved.."/"..n..". Output may be full; remaining items stay in storage.") end
end
local function execute(k,n,force,progress,preview)
  if type(n)~="number" or n~=math.floor(n) or n<1 or n>MAX_ORDER then fail("Amount must be 1.."..MAX_ORDER) end
  local snap=snapshot(true);local plan,why=makePlan(k,n,force,snap,progress)
  if not plan then fail(why) end
  local sum,fetches=0,0;for _,p in ipairs(plan) do if p.fetch then fetches=fetches+p.qty else sum=sum+p.rounds end end
  if preview then return #plan.." stages, "..sum.." crafts, "..fetches.." LP items" end
  progress("Production plan ready",{kind="plan",plan=plan})
  if cfg.lp and fs.exists(LP_PENDING) then fail("Outstanding LP request: check delivery and use storage lpclear only after resolved.") end
  local w={}
  if sum>0 then
    w=onlineWorkers();progress(#w.." turtles ready")
    local special=false;for _,op in ipairs(plan) do if counted(op) then special=true;break end end
    if special then
      local n=0;for _,worker in ipairs(w) do if worker.counted then n=n+1 end end
      if n==0 then fail("This order needs counted recipes. Update storage.lua on at least one empty Crafty Turtle, then reboot it. Older workers still craft normal recipes.") end
    end
  end
  if not cfg.lp then
    runParallelPlan(plan,snap,w,progress)
  else
  for i,op in ipairs(plan) do
    progress("Stage "..i.."/"..#plan,{kind="stage",index=i,workers=#w})
    if op.fetch then
      local id=snap.lpObjects[op.fetch];if not id then fail("LP identifier no longer available.") end
      lpFetch(op.fetch,op.qty,progress,id,function(done) progress(nil,{kind="made",index=i,done=done}) end)
    else
      runOp(op,w,progress,function(done) progress(nil,{kind="made",index=i,done=done}) end)
    end
    progress("Stage complete",{kind="complete",index=i})
  end
  end
  progress("Moving items to output",{kind="delivery"})
  deliver(k,n,function(done) progress(nil,{kind="delivered",done=done}) end)
  return "Delivered "..n.." x "..nameOf(k)
end
-- Build a single dependency graph for all orders. Each plan consumes a
-- virtual stock snapshot; reserve the requested final products before
-- planning the next order. Only excess intermediary items may be reused.
-- One scheduler owns all workers and all transfers; never run two execute()
-- calls concurrently (they would independently claim the same stock).
local queueEngine={max=32}
function queueEngine.plan(orders,snap,progress,canCount)
  if type(orders)~="table" or #orders<1 or #orders>queueEngine.max then fail("Queue must contain 1-"..queueEngine.max.." orders.") end
  local virtual={}
  for k,v in pairs(snap) do virtual[k]=v end
  virtual.lpCounts={}
  local plan,summary={},{}
  local rounds=0
  for i,q in ipairs(orders) do
    if type(q.k)~="string" or type(q.n)~="number" or q.n~=math.floor(q.n) or q.n<1 or q.n>MAX_ORDER then fail("Invalid quantity on order "..i) end
    progress("Planning order "..i.."/"..#orders..": "..nameOf(q.k),{kind="planningOrder",order=i})
    local ops,why,after=makePlan(q.k,q.n,true,virtual,progress)
    local entry={k=q.k,n=q.n,first=#plan+1,last=#plan}
    if ops then
      local addedRounds=0
      for _,op in ipairs(ops) do
        if op.fetch then fail("Queue supports direct storage only.") end
        if counted(op) and canCount==false then why="Needs an updated counted-recipe worker.";ops=nil;break end
        addedRounds=addedRounds+op.rounds
      end
      if ops and (#plan+#ops>12000 or rounds+addedRounds>100000000) then why="Queue exceeds safe plan size. Split into smaller orders.";ops=nil end
      if ops then
        rounds=rounds+addedRounds
        for _,op in ipairs(ops) do op.order=i;plan[#plan+1]=op end
        entry.last=#plan
        virtual.counts=after
      end
    end
    if not ops then entry.error=tostring(why or "No usable recipe");progress("Skipping order "..i..": "..entry.error,{kind="queueSkipped",order=i,error=entry.error}) end
    summary[i]=entry
  end
  planDependencies(plan,snap.counts)
  return plan,summary
end
function queueEngine.run(orders,progress)
  if cfg.lp then fail("Crafting Queue requires direct storage mode. Disable LP requests first.") end
  if fs.exists(LP_PENDING) then fail("Resolve the pending LP request before starting the queue.") end
  local snap=snapshot()
  local w=onlineWorkers()
  local canCount=false;for _,worker in ipairs(w) do if worker.counted then canCount=true;break end end
  local plan,summary=queueEngine.plan(orders,snap,progress,canCount)
  progress("All orders checked; ready orders reserved",{kind="queuePlan",plan=plan,summary=summary,workers=#w})
  -- From this point onward the UI must not automatically retry any order,
  -- even if a timeout or partial transfer prevents a successful finish.
  progress("Starting shared production",{kind="queueStarted"})
  runParallelPlan(plan,snap,w,progress)
  local completed,skipped=0,0
  for i,q in ipairs(summary) do
    if q.error then skipped=skipped+1 else
      progress("Delivering order "..i.."/"..#summary,{kind="queueDelivery",order=i})
      deliver(q.k,q.n,function(done) progress(nil,{kind="queueDelivered",order=i,done=done}) end)
      progress("Order "..i.." delivered",{kind="queueDone",order=i})
      completed=completed+1
    end
  end
  return "Queue finished: "..completed.." delivered / "..skipped.." skipped"
end
local function learn(label)
  if label=="" or label:find("[|;\r\n]") or #label>72 then fail("Use a short recipe label without | or ;") end
  local w=cfg.workers[1];if not w then fail("No worker") end
  print("Learning on Turtle "..w.id..". Put ONE item into each correct grid slot.")
  local inv=workerInventory(w);local cells,slots={},{}
  for i,sl in ipairs(GRID) do
    local it=inv[sl]
    if it then if not plain(it) or it.count~=1 then fail("Use one plain ingredient per slot") end;cells[i]=key(it);slots[sl]=cells[i] else cells[i]="-" end
  end
  for sl in pairs(inv) do if not slots[sl] then fail("Clear slots outside 3x3 grid") end end
  if not next(slots) then fail("Turtle is empty") end
  print("This will craft one real recipe, consuming ingredients.");write("Type YES: ");if read()~="YES" then return end
  local res=sendJobs({{worker=w,msg={op="craft",n=1,slots=slots}}})[w.id]
  if not res.ok then fail(res.reason or "Craft failed") end
  local out,n
  for _,it in pairs(res.inventory or workerInventory(w)) do
    if not plain(it) then fail("NBT output not supported; collect the result manually") end
    local k=key(it);if out and out~=k then fail("Multiple outputs; collect them manually; recipe not saved") end
    out=k;n=(n or 0)+it.count
  end
  if not out or not n or n>64 then fail("Unexpected result") end
  local file=assert(fs.open(EXTRA,"a"));file.writeLine(out.."|"..n.."|"..label.."|"..table.concat(cells,";"));file.close()
  print("Saved "..nameOf(out)..". Result remains in Turtle. Run storage recover to store it.")
end
local function monitor()
  if cfg.monitor and peripheral.isPresent(cfg.monitor) then
    local m=peripheral.wrap(cfg.monitor);if m then pcall(m.setTextScale,0.5);return m end
  end
end
-- Friendly mod labels; the registry namespace remains authoritative on the ID line.
local modNames={
  minecraft="Minecraft",ic2="IndustrialCraft 2",forestry="Forestry",
  advancedsolars="Advanced Solars",industrialforegoing="Industrial Foregoing",
  logisticspipes="Logistics Pipes",computercraft="CC:Tweaked",computronics="Computronics",
  plethora="Plethora",projecte="ProjectE",ironchest="Iron Chests",irontanks="Iron Tanks",
  galacticraftcore="Galacticraft",galacticraftplanets="Galacticraft Planets",
  binniecore="Binnie Core",extrabees="Extra Bees",extratrees="Extra Trees",
  botany="Botany",genetics="Genetics",chisel="Chisel",chiselsandbits="Chisels & Bits",
  railcraft="Railcraft",thaumcraft="Thaumcraft",mystcraft="Mystcraft",
  microblockcbe="Forge Microblocks",wrcbe="Wireless Redstone",
  teslacorelib="Tesla Core Lib",modularforcefieldsystem="MFFS",
  stevescarts="Steve's Carts",enderstorage="Ender Storage",energycontrol="Energy Control",
  quark="Quark",akashictome="Akashic Tome",mocreatures="Mo' Creatures",
  additionalpipes="Additional Pipes",translocators="Translocators",
  graviSuit="GraviSuite",gravisuit="GraviSuite",zettaindustries="Zetta Industries",
}
local function modLabel(k)
  local ns=k:match("^([^:]+):") or "unknown"
  if ns:match("^buildcraft") then return "BuildCraft",ns end
  if ns:match("^projectred%-") then return "ProjectRed",ns end
  return modNames[ns] or ns,ns
end
local SORT_MODES={"HIGH","LOW","AZ","ZA"}
local SORT_LABELS={HIGH="QTY HIGH",LOW="QTY LOW",AZ="A-Z",ZA="Z-A"}
local function itemRows(snap,filter,query,recipes,labels,sortMode)
  local all,base,counts,variantCounts={},{},{},{}
  for k in pairs(recipes) do all[k]=true end
  for k in pairs(snap.counts) do all[k]=true end
  for k in pairs(snap.lpCounts) do all[k]=true end
  for k in pairs(all) do
    local label=snap.display[k] or snap.lpDisplay[k] or labels[k] or nameOf(k)
    local mod,ns=modLabel(k)
    local group=(mod.."|"..label):lower()
    local meta=k:match("@(%d+)$") or "0";local variant=group.."@"..meta
    base[k]={label=label,mod=mod,namespace=ns,group=group,meta=meta,variant=variant}
    counts[group]=(counts[group] or 0)+1
    variantCounts[variant]=(variantCounts[variant] or 0)+1
  end
  local q=query:lower();local words={}
  for word in q:gmatch("%S+") do words[#words+1]=word end
  local function matches(t)
    t=t:lower()
    for _,word in ipairs(words) do if not t:find(word,1,true) then return false end end
    return true
  end
  local rows={}
  for k,b in pairs(base) do
    local count=(snap.counts[k] or 0)+(snap.lpCounts[k] or 0)
    if (filter=="ALL" or filter=="STOCK" and count>0 or filter=="CRAFT" and recipes[k])
       and matches(b.label.." "..b.mod.." "..k) then
      local prefix=b.mod
      local suffix=""
      if counts[b.group]>1 then
        prefix=b.mod.."@"..b.meta
        if variantCounts[b.variant]>1 then suffix=" ("..(k:match("^[^:]+:(.-)@%d+$") or k)..")" end
      end
      rows[#rows+1]={k=k,label=b.label,mod=b.mod,namespace=b.namespace,count=count,
        title="["..prefix.."] "..b.label..suffix}
    end
  end
  table.sort(rows,function(a,b)
    if a.count~=b.count then
      if sortMode=="HIGH" then return a.count>b.count end
      if sortMode=="LOW" then return a.count<b.count end
    end
    local al,bl=a.label:lower(),b.label:lower()
    if al~=bl then if sortMode=="ZA" then return al>bl else return al<bl end end
    local am,bm=a.mod:lower(),b.mod:lower()
    if am~=bm then return am<bm end
    return a.k<b.k
  end)
  return rows
end
local HELP_GROUPS={
  {title="QUICK START",entries={
    {"storage","Open the touchscreen control center."},
    {"storage help","Show this command reference."},
    {"TAKE","Withdraw stock; craft only any missing quantity."},
    {"MAKE","Craft the entire selected quantity anew."},
    {"PLAN","Calculate the recipe chain without moving items."},
    {"CRAFTING QUEUE / J","Open the queue; add selected items and quantities, remove pending entries, then START ALL."},
    {"SEARCH / QTY","Use the touch keyboard or the computer keyboard."},
    {"REFRESH","Scan inventories again. Tap an item for its identity."},
    {"SORT / O","Sort by quantity high/low or name A-Z/Z-A. IN STOCK hides empty items. No rescan needed."},
  }},
  {title="STORAGE & WORKERS",entries={
    {"storage status","Show version, recipe count, inventories and workers."},
    {"storage workers","Check each Crafty Turtle's readiness."},
    {"storage addworkers","Add already-running Crafty Turtles, up to 64 total, without resetting storage."},
    {"storage updatedrives","List mounted wired data disks for the central update."},
    {"storage updateworkers DRIVE [ALL|ID]","Update idle workers from the host via a blank shared floppy. Verify one worker first."},
    {"storage checkworker ID","Inspect one worker's connection and inventory without moving items."},
    {"storage pipeline safe / fast","SAFE uses established full-wave transfer plus cached storage; FAST overlaps groups. Default SAFE."},
    {"storage addstores","Scan chests, Black Hole inventories and Condensers. ALL adds compatible stores."},
    {"storage condenser NAME ITEM@META","Register or change Condenser output source. MK1 requires target; MK2 output only."},
    {"storage removestore NAME","Remove one registered source, without moving items."},
    {"storage buffersetup","Select wired ordinary LP chests as intermediate buffers; RESET restores the input-only buffer."},
    {"storage buffersetup 79 342","Register present compatible Binniecore compartments 79 through 342 as the exclusive intermediate buffers."},
    {"storage buffers","Show intermediate storage priority and final output."},
    {"storage setup","Guided setup: input/output, resource storage, buffer bank, workers and monitor."},
    {"storage turtle HOST_ID","Start on each Crafty Turtle, e.g. storage turtle 6742."},
    {"storage recover","Recover items from idle turtles. Requires YES."},
  }},
  {title="RECIPES & ORDERS",entries={
    {"storage take ITEM [QTY]","Withdraw existing stock and craft the missing amount."},
    {"storage craft ITEM [QTY]","Craft a fresh quantity; e.g. storage craft minecraft:stick 64."},
    {"storage plan ITEM [QTY]","Preview the stages without consuming items."},
    {"COUNTED RECIPES","Updated counted-batch workers use stack-aware batch sizes (up to 16 Plasma Cores each). Older counted workers make one at a time."},
    {"storage learn LABEL","Learn one manual 3x3 recipe on the first configured turtle. Requires YES."},
    {"ITEM@META","Use registry item ID; metadata defaults to 0. Example: ic2:itemmisc@53."},
    {"I / M","Open selected item details or full status message."},
  }},
  {title="LOGISTICS PIPES (OPTIONAL)",entries={
    {"storage lpoff","Disable LP API requests and use direct inventories."},
    {"storage lpcheck right","Read only: check LP stock and reachable craftable items."},
    {"storage lpsetup right","Enable LP stock-only mode, only with crafting blocked by firewall and a working server-side LP API."},
    {"storage lpclear","Clear a pending LP request ONLY once delivery/cancellation is confirmed."},
    {"CC:Tweaked 1.89.2","Known LP ItemIdentifier compatibility bug. Direct storage works without the LP API."},
  }},
}
local function commandHelp()
  local lines={"TEKKIT STORAGE // COMMAND REFERENCE",""}
  for _,group in ipairs(HELP_GROUPS) do
    lines[#lines+1]=group.title
    for _,entry in ipairs(group.entries) do
      lines[#lines+1]=entry[1]
      lines[#lines+1]="  "..entry[2]
    end
    lines[#lines+1]=""
  end
  local t=table.concat(lines,"\n")
  if textutils and textutils.pagedPrint then textutils.pagedPrint(t) else print(t) end
end
local function wrapText(text,width)
  width=math.max(1,width)
  local out={}
  for paragraph in (tostring(text).."\n"):gmatch("(.-)\n") do
    if paragraph=="" then out[#out+1]="" end
    while #paragraph>width do
      local part=paragraph:sub(1,width)
      local cut=part:match("^.*() ")
      if not cut or cut<math.floor(width/2) then cut=width
      else cut=cut-1 end
      out[#out+1]=paragraph:sub(1,cut)
      paragraph=paragraph:sub(cut+1):gsub("^ +","")
    end
    if #paragraph>0 then out[#out+1]=paragraph end
  end
  if #out==0 then out[1]="" end
  return out
end
local function countText(n)
  local s=tostring(math.floor(tonumber(n) or 0))
  return (s:reverse():gsub("(%d%d%d)","%1,"):reverse():gsub("^,",""))
end
local function renderUI()
  local mon=monitor()
  if mon then
    pcall(mon.setTextScale,1)
    local mw,mh=mon.getSize()
    if mw<76 or mh<39 then pcall(mon.setTextScale,0.5) end
  end
  local screens={{d=term.current(),touch=false}}
  if mon then screens[#screens+1]={d=mon,touch=true} end
  local C=colors
  -- Apply a restrained control-room palette only while this interface is open.
  local scheme={
    [C.black]={16,22,31},[C.gray]={34,47,63},[C.lightGray]={166,183,201},
    [C.white]={245,248,255},[C.cyan]={50,202,214},[C.blue]={27,92,139},
    [C.lime]={143,219,83},[C.orange]={246,176,77},[C.yellow]={250,222,126},
    [C.red]={185,49,71},
  }
  for _,screen in ipairs(screens) do
    local d=screen.d
    if d.getPaletteColor and d.setPaletteColor then
      screen.palette={}
      for k,rgb in pairs(scheme) do
        local ok,r,g,b=pcall(d.getPaletteColor,k)
        if ok and type(r)=="number" and type(g)=="number" and type(b)=="number" then
          screen.palette[k]={r,g,b}
          pcall(d.setPaletteColor,k,rgb[1]/255,rgb[2]/255,rgb[3]/255)
        end
      end
    end
  end
  local query,filter,amount,selected,first,message="", "ALL",1,1,1,"Ready - select an item"
  local rows,stockTypes={},0
  local sortMode,sortExplicit="AZ",false
  local snap=snapshot(true)
  local mode,editValue,helpPage,helpOffset,messageOffset="main","",1,1,1
  local dirty=true
  local production,refreshAfterOrder
  local queueEntries,queueRun={},nil
  local queueSelected,queueFirst=1,1
  local function rebuild(reset)
    local old=rows[selected] and rows[selected].k
    rows=itemRows(snap,filter,query,recipes,labels,sortMode)
    stockTypes=0
    local unique={}
    for k,n in pairs(snap.counts) do if n>0 then unique[k]=true end end
    for k,n in pairs(snap.lpCounts) do if n>0 then unique[k]=true end end
    for _ in pairs(unique) do stockTypes=stockTypes+1 end
    if reset then selected=1;first=1
    else
      selected=math.max(1,math.min(selected,#rows))
      if old then for i,r in ipairs(rows) do if r.k==old then selected=i;break end end end
      if first>#rows then first=math.max(1,#rows) end
    end
    dirty=true
  end
  local function draw()
    for _,screen in ipairs(screens) do
      local d=screen.d
      local w,h=d.getSize()
      local wide=w>=76 and h>=39
      local buttons={}
      local buffered=type(d.blit)=="function"
      local canvas={}
      local function hex(color)
        local n=0
        while color>1 and n<15 do color=color/2;n=n+1 end
        return ("0123456789abcdef"):sub(n+1,n+1)
      end
      if buffered then
        for y=1,h do canvas[y]={string.rep(" ",w),string.rep(hex(C.white),w),string.rep(hex(C.black),w)} end
      end
      local function textAt(x,y,t,fg,bg)
        if y<1 or y>h or x>w then return end
        t=tostring(t);if x<1 then t=t:sub(2-x);x=1 end
        if #t==0 then return end
        t=t:sub(1,math.max(0,w-x+1));if #t==0 then return end
        if buffered then
          local r=canvas[y];local last=x+#t
          r[1]=r[1]:sub(1,x-1)..t..r[1]:sub(last)
          r[2]=r[2]:sub(1,x-1)..string.rep(hex(fg or C.white),#t)..r[2]:sub(last)
          r[3]=r[3]:sub(1,x-1)..string.rep(hex(bg or C.black),#t)..r[3]:sub(last)
        else
          d.setCursorPos(x,y);d.setTextColor(fg or C.white);d.setBackgroundColor(bg or C.black)
          d.write(t)
        end
      end
      local function rect(x,y,ww,hh,bg)
        local xx=math.max(1,x);local xx2=math.min(w,x+ww-1)
        if xx2<xx then return end
        for yy=math.max(1,y),math.min(h,y+hh-1) do textAt(xx,yy,string.rep(" ",xx2-xx+1),C.white,bg) end
      end
      local function center(x,y,ww,label,fg,bg)
        label=tostring(label):sub(1,math.max(0,ww))
        textAt(x+math.max(0,math.floor((ww-#label)/2)),y,label,fg,bg)
      end
      local function hit(x,y,ww,hh,act)
        if ww>0 and hh>0 then buttons[#buttons+1]={x=x,x2=x+ww-1,y=y,y2=y+hh-1,act=act} end
      end
      local function btn(x,y,ww,hh,label,act,bg,fg)
        if ww<1 or hh<1 or x>w or y>h then return end
        bg=bg or C.gray;fg=fg or C.white
        rect(x,y,ww,hh,bg)
        center(x,y+math.floor((hh-1)/2),ww,label,fg,bg)
        hit(x,y,ww,hh,act)
      end
      local function spread(x,y,ww,hh,entries)
        local n=#entries
        local gap=ww>=n*7 and 1 or 0
        local base=math.floor((ww-gap*(n-1))/n)
        if base<1 then return end
        local at=x
        for i,e in ipairs(entries) do
          local bw=i==n and (x+ww-at) or base
          btn(at,y,bw,hh,e[1],e[2],e[3],e[4]);at=at+bw+gap
        end
      end
      local function section(x,y,ww,title,bg)
        rect(x,y,ww,1,bg or C.gray)
        textAt(x+1,y,title,C.cyan,bg or C.gray)
      end
      local function lines(x,y,ww,hh,value,fg,bg)
        local ll=wrapText(value,ww)
        for k=1,math.min(hh,#ll) do textAt(x,y+k-1,ll[k],fg,bg) end
        return #ll
      end
      local function pageHeader(title,sub)
        rect(1,1,w,1,C.cyan)
        textAt(2,1,title,C.black,C.cyan)
        textAt(2,2,sub,C.lightGray)
      end
      local function footer(active)
        local bg=active and C.red or C.gray
        rect(1,h-2,w,2,bg)
        textAt(2,h-2,active and "ATTENTION" or "STATUS",active and C.white or C.cyan,bg)
        textAt(2,h-1,message,C.white,bg)
        hit(1,h-2,w,2,"message")
        textAt(2,h,"Q Exit | S Search | O Sort | H Help | I Details | M Status",C.lightGray)
      end
      if not buffered then d.setBackgroundColor(C.black);d.clear() end
      if mode=="main" then
        local r=rows[selected]
        if wide then
          pageHeader("TEKKIT  /  STORAGE CONTROL CENTER",(cfg.lp and "LP STOCK" or "DIRECT INVENTORY").."   |   HOST "..os.getComputerID().."   |   AUTOCRAFTING")
          local metric={{"RECIPES",countText(total)},{"STORAGE",countText(#cfg.stores)},{"TURTLES",countText(#cfg.workers)},{"STOCK TYPES",countText(stockTypes)}}
          local tilew=math.floor((w-5)/4);local tx=2
          for i,m in ipairs(metric) do
            local tw=i==4 and (w-tx) or tilew
            rect(tx,4,tw,3,C.gray);textAt(tx+1,4,m[1],C.lightGray,C.gray)
            textAt(tx+1,5,m[2],C.lime,C.gray);tx=tx+tw+1
          end
          spread(2,8,w-2,3,{
            {"ALL","all",filter=="ALL" and C.cyan or C.gray,filter=="ALL" and C.black or C.white},
            {"IN STOCK","stock",filter=="STOCK" and C.cyan or C.gray,filter=="STOCK" and C.black or C.white},
            {"CRAFTABLE","craftfilter",filter=="CRAFT" and C.cyan or C.gray,filter=="CRAFT" and C.black or C.white},
            {"SEARCH","search",C.blue,C.white},{"REFRESH","refresh",C.gray,C.white},{"HELP","help",C.orange,C.black}
          })
          local left=math.floor((w-3)*0.58)
          local rx=left+3;local rw=w-rx
          local top=12;local bottom=h-7
          section(2,top,left-1,"ITEM CATALOG   /   "..filter)
          textAt(3,top+1,"Search: "..(query~="" and query or "all").."  |  "..countText(#rows).." results",C.lightGray)
          local sorts={}
          for _,k in ipairs(SORT_MODES) do
            sorts[#sorts+1]={SORT_LABELS[k],"sort:"..k,sortMode==k and C.cyan or C.gray,sortMode==k and C.black or C.white}
          end
          spread(2,top+2,left-1,1,sorts)
          section(2,top+3,left-1,"ITEM / MOD                     STOCK")
          local rowH=2
          local per=math.max(1,math.floor((bottom-top-3)/rowH))
          screen.per=per
          local start=math.max(1,math.min(first,math.max(1,#rows)))
          for i=1,per do
            local idx=start+i-1;local a=rows[idx];if not a then break end
            local yy=top+4+(i-1)*rowH
            local bg=idx==selected and C.blue or (i%2==0 and C.gray or C.black)
            rect(2,yy,left-1,rowH,bg)
            local number=countText(a.count)
            local marker=recipes[a.k] and "+" or " "
            local maxLabel=math.max(4,left-#number-7)
            local label=rowH==2 and a.label or a.title
            textAt(3,yy,marker.." "..label:sub(1,maxLabel),C.white,bg)
            textAt(math.max(3,left-#number),yy,number,a.count>0 and C.lime or C.lightGray,bg)
            if rowH==2 then textAt(5,yy+1,a.mod:sub(1,left-6),idx==selected and C.white or C.lightGray,bg) end
            hit(2,yy,left-1,rowH,"row:"..idx)
          end
          if #rows==0 then center(2,top+6,left-1,"NO MATCHING ITEMS",C.lightGray,C.black) end
          spread(2,h-6,left-1,3,{{"< PREVIOUS","prev",C.gray,C.white},{"NEXT >","next",C.gray,C.white}})
          textAt(3,h-3,"Showing "..math.min(start,#rows).."-"..math.min(start+per-1,#rows).." / "..#rows,C.lightGray)
          section(rx,top,rw,"SELECTED ITEM")
          rect(rx,top+1,rw,bottom-top,C.gray)
          if r then
            lines(rx+1,top+2,rw-2,2,r.label,C.yellow,C.gray)
            lines(rx+1,top+4,rw-2,1,r.mod,C.cyan,C.gray)
            lines(rx+1,top+5,rw-2,2,"ID: "..r.k,C.lightGray,C.gray)
            textAt(rx+1,top+7,"Stock: "..countText(r.count).."  /  Recipes: "..#(recipes[r.k] or {}),C.lime,C.gray)
            btn(rx+1,top+8,rw-2,2,"ITEM DETAILS","details",C.blue,C.white)
          else textAt(rx+1,top+2,"Select an item",C.lightGray,C.gray) end
          textAt(rx+1,top+11,"ORDER QUANTITY",C.cyan,C.gray)
          btn(rx+1,top+12,rw-2,3,countText(amount).."  [EDIT]","qty",C.black,C.white)
          spread(rx+1,top+16,rw-2,2,{{"-64","minus64",C.lightGray,C.black},{"-1","minus",C.lightGray,C.black},{"+1","plus",C.lightGray,C.black},{"+64","plus64",C.lightGray,C.black}})
          local actionY=top+18
          local bh=h>=45 and 3 or 2
          btn(rx+1,actionY,rw-2,bh,"TAKE  /  GET STOCK","take",C.lime,C.black)
          btn(rx+1,actionY+bh,rw-2,bh,"MAKE  /  CRAFT NEW","make",C.orange,C.black)
          btn(rx+1,actionY+2*bh,rw-2,bh,"PLAN  /  CHECK ONLY","plan",C.cyan,C.black)
          btn(rx+1,actionY+3*bh,rw-2,math.min(bh,h-2-(actionY+3*bh)),"CRAFTING QUEUE ("..#queueEntries..")","queueOpen",C.purple,C.white)
          footer(message:find("^ERROR:")~=nil)
        else
          pageHeader("TEKKIT  /  STORAGE","Recipes "..total.." | Stores "..#cfg.stores.." | Workers "..#cfg.workers)
          spread(1,3,w,1,{{"ALL","all",filter=="ALL" and C.cyan or C.gray,C.black},{"STOCK","stock",filter=="STOCK" and C.cyan or C.gray,C.black},{"CRAFT","craftfilter",filter=="CRAFT" and C.cyan or C.gray,C.black},{"SEARCH","search",C.blue,C.white},{"REF","refresh",C.gray,C.white},{"HELP","help",C.orange,C.black}})
          local sortW=math.min(w,16)
          textAt(2,4,(filter.." / "..(query~="" and query or "all items")):sub(1,math.max(0,w-sortW-2)),C.cyan)
          btn(w-sortW+1,4,sortW,1,"SORT "..SORT_LABELS[sortMode],"sortCycle",C.cyan,C.black)
          local per=math.max(1,h-11);screen.per=per
          for i=1,per do
            local idx=first+i-1;local a=rows[idx];if not a then break end
            local yy=4+i;local bg=idx==selected and C.blue or (i%2==0 and C.gray or C.black)
            rect(1,yy,w,1,bg);local number=countText(a.count)
            textAt(1,yy,(recipes[a.k] and "+" or " ").." "..a.title:sub(1,math.max(1,w-#number-4)),C.white,bg)
            textAt(w-#number+1,yy,number,a.count>0 and C.lime or C.lightGray,bg)
            hit(1,yy,w,1,"row:"..idx)
          end
          textAt(1,h-6,r and ("ID: "..r.k) or "No item selected",C.lightGray);hit(1,h-6,w,1,"details")
          textAt(1,h-5,r and (r.mod.." | "..r.label) or "No items",C.yellow)
          spread(1,h-4,w,1,{{"-64","minus64",C.gray,C.white},{"-1","minus",C.gray,C.white},{countText(amount),"qty",C.blue,C.white},{"+1","plus",C.gray,C.white},{"+64","plus64",C.gray,C.white}})
          spread(1,h-3,w,1,{{"TAKE","take",C.lime,C.black},{"MAKE","make",C.orange,C.black},{"PLAN","plan",C.cyan,C.black},{"QUEUE","queueOpen",C.purple,C.white},{"DETAILS","details",C.blue,C.white}})
          spread(1,h-2,w,1,{{"< PREV","prev",C.gray,C.white},{"NEXT >","next",C.gray,C.white},{"HELP","help",C.orange,C.black}})
          textAt(1,h-1,message,message:find("^ERROR:") and C.red or C.yellow);hit(1,h-1,w,1,"message")
          textAt(1,h,"Q Exit | S Search | O Sort | H Help | I ID | M Msg",C.lightGray)
        end
      elseif mode=="queue" then
        local run=queueRun
        local entries=run and run.rows or queueEntries
        local running=run and run.running
        local label=running and "LIVE CRAFTING QUEUE" or run and "QUEUE RESULT" or "CRAFTING QUEUE / REVIEW"
        pageHeader(label,#entries.." order(s)   |   "..(run and (run.workers or 0).." ready / "..(run.active or 0).." active" or "Nothing crafted until confirmed"))
        if run then
          local delivered,skipped,stopped=0,0,0
          for _,q in ipairs(entries) do
            if q.state=="DELIVERED" then delivered=delivered+1 elseif q.state=="SKIPPED" then skipped=skipped+1 elseif q.state=="STOPPED" then stopped=stopped+1 end
          end
          textAt(2,4,delivered.." delivered | "..skipped.." skipped | "..stopped.." stopped",skipped>0 and C.yellow or C.lime)
          lines(2,5,w-2,2,run.note,run.failed and C.red or C.lightGray)
        else
          local r=rows[selected]
          textAt(2,4,"Selected: "..(r and countText(amount).." x "..r.label or "none"),C.yellow)
          textAt(2,5,"Add the catalog selection or tap a row to remove it.",C.lightGray)
          textAt(2,6,"Review every entry before beginning production.",C.lightGray)
        end
        local bottom=h-5
        local rowH=wide and 3 or 2
        local per=math.max(1,math.floor((bottom-7)/rowH))
        screen.queuePer=per
        local pageCount=math.max(1,math.ceil(#entries/per))
        local start=math.max(1,math.min(queueFirst,math.max(1,#entries-per+1)))
        if running then start=(math.floor((os.clock()-run.started)/5)%pageCount)*per+1 end
        section(2,7,w-2,"ORDER / ITEM                         "..(run and "PROGRESS" or "QUANTITY"))
        for j=1,per do
          local i=start+j-1;local q=entries[i];if not q then break end
          local y=8+(j-1)*rowH
          local bg=(not running and i==queueSelected) and C.blue or (j%2==0 and C.gray or C.black)
          local state=q.state or "PENDING"
          local stateColor=state=="DELIVERED" and C.lime or (state=="SKIPPED" or state=="STOPPED") and C.red or C.cyan
          rect(2,y,w-2,rowH,bg)
          local suffix=countText(q.n)..(run and "  "..state or "")
          textAt(3,y,(i..". "..q.label):sub(1,math.max(1,w-#suffix-6)),C.white,bg)
          textAt(w-#suffix,y,suffix,stateColor,bg)
          if run then
            local detail=q.error or (countText(q.delivered or 0).."/"..countText(q.n).." delivered | "..(q.complete or 0).."/"..(q.stageCount or 0).." stages")
            textAt(4,y+1,detail,state=="SKIPPED" and C.yellow or C.lightGray,bg)
            if rowH==3 and q.stage and q.stage.goal>0 and state~="SKIPPED" then
              textAt(4,y+2,q.stage.label.." "..countText(q.stage.done).."/"..countText(q.stage.goal),C.lime,bg)
            end
          else textAt(4,y+1,q.k,C.lightGray,bg) end
          if not running then hit(2,y,w-2,rowH,"queueRow:"..i) end
        end
        if #entries==0 then center(2,9,w-2,"QUEUE EMPTY - ADD A CATALOG ITEM",C.lightGray,C.black) end
        if running then
          textAt(2,h-3,"Page "..math.floor((start-1)/per+1).."/"..pageCount.." | Refresh 1s | Wait for final report",C.lightGray)
          textAt(2,h-1,"Orders cannot be changed while production is running.",C.yellow)
        elseif run then
          spread(2,h-4,w-2,2,{{"< PREV","queuePrev",C.gray,C.white},{"NEXT >","queueNext",C.gray,C.white},{"DETAILS","queueDetails",C.blue,C.white},{"CATALOG","queueClose",C.cyan,C.black}})
          textAt(2,h-1,"Select an order and DETAILS for its full result.",C.lightGray)
        else
          spread(2,h-4,w-2,2,{{"< PREV","queuePrev",C.gray,C.white},{"NEXT >","queueNext",C.gray,C.white},{"REMOVE","queueRemove",C.red,C.white},{"ADD SELECTED","queueAdd",C.blue,C.white}})
          spread(2,h-2,w-2,2,{{"ADD MORE / CATALOG","back",C.gray,C.white},{"START ALL","queueStart",C.lime,C.black}})
          textAt(2,h,message,C.lightGray)
        end
      elseif mode=="queueDetails" then
        local q=queueRun and queueRun.rows[queueSelected]
        pageHeader("QUEUE ORDER DETAILS",q and (q.label.."  |  "..q.state) or "No order selected")
        local content=wrapText(q and ((q.error or (q.state=="DELIVERED" and "Successfully delivered." or queueRun.note)).."\nDelivered: "..(q.delivered or 0).." / "..q.n.."\nItem ID: "..q.k) or "No details.",w-4)
        local per=math.max(1,h-7);screen.messagePer=per;screen.messageCount=#content
        for i=1,per do local v=content[messageOffset+i-1];if not v then break end;textAt(3,3+i,v,C.white) end
        spread(2,h-3,w-2,3,{{"UP","messageUp",C.gray,C.white},{"DOWN","messageDown",C.gray,C.white},{"BACK","queueReturn",C.cyan,C.black}})
      elseif mode=="production" then
        local p=production
        local statusColor=p.state=="DELIVERED" and C.lime or p.state=="ERROR" and C.red or C.cyan
        local function bar(x,y,ww,done,goal)
          if ww<1 then return end
          rect(x,y,ww,1,C.gray)
          local filled=math.floor(ww*math.max(0,math.min(1,done/math.max(1,goal))))
          if filled>0 then rect(x,y,filled,1,C.lime) end
        end
        local elapsed=math.max(0,math.floor(os.clock()-p.started))
        if p.finished then elapsed=p.finished end
        local clockText=string.format("%02d:%02d:%02d",math.floor(elapsed/3600),math.floor(elapsed/60)%60,elapsed%60)
        pageHeader("TEKKIT  /  LIVE PRODUCTION",p.state.."   |   Elapsed "..clockText.."   |   "..p.workers.." ready / "..(p.active or 0).." active")
        local active=p.stages[p.index]
        local goal=p.amount
        textAt(2,4,p.label,C.yellow)
        textAt(2,5,countText(p.delivered).." / "..countText(goal).." delivered",statusColor)
        bar(2,6,w-2,p.delivered,goal)
        textAt(2,7,"Stages: "..p.completed.." / "..#p.stages.." complete",C.lightGray)
        if p.state=="DELIVERED" then
          section(2,9,w-2,"ORDER COMPLETE",C.gray)
          center(2,11,w-2,"DELIVERED",C.lime,C.black)
          lines(2,13,w-2,2,countText(goal).." x "..p.label.." transferred to output.",C.white,C.black)
        elseif p.state=="ERROR" then
          section(2,9,w-2,"PRODUCTION STOPPED",C.red)
          lines(2,11,w-2,math.max(1,h-15),p.note,C.white,C.black)
        elseif active then
          section(2,9,w-2,"ACTIVE  /  STAGE "..p.index.." OF "..#p.stages..((p.activeStages and p.activeStages[p.index]) and ("  |  "..p.activeStages[p.index].." turtles") or ""))
          textAt(2,10,active.label,C.white)
          local count=countText(active.done).." / "..countText(active.goal)
          textAt(2,11,count.."  "..(active.fetch and "received" or "crafted").."  |  "..math.floor(100*active.done/math.max(1,active.goal)).."%",C.lime)
          bar(2,12,w-2,active.done,active.goal)
          local pending={}
          for i,st in ipairs(p.stages) do
            if i~=p.index and not st.complete then pending[#pending+1]=i end
          end
          table.sort(pending,function(a,b)
            local aa=p.activeStages and p.activeStages[a] or 0
            local bb=p.activeStages and p.activeStages[b] or 0
            if (aa>0)~=(bb>0) then return aa>0 end
            return a<b
          end)
          local queued=#pending
          local pageSize=math.max(1,h-18)
          local pageCount=math.max(1,math.ceil(queued/pageSize))
          local page=(math.floor(elapsed/5)%pageCount)+1
          section(2,14,w-2,"OTHER ACTIVE / REMAINING STAGES  /  "..queued..(pageCount>1 and ("  |  Page "..page.."/"..pageCount) or ""))
          local y=15
          local start=1+(page-1)*pageSize
          for j=start,math.min(#pending,start+pageSize-1) do
            if y>=h-3 then break end
            local i=pending[j];local st=p.stages[i]
            local workers=p.activeStages and p.activeStages[i] or 0
            local qty=countText(st.done).."/"..countText(st.goal)..(workers>0 and (" ["..workers.."T]") or "")
            local bg=workers>0 and C.blue or (j%2==0 and C.gray or C.black)
            rect(2,y,w-2,1,bg)
            textAt(3,y,(workers>0 and "* " or "  ")..st.label:sub(1,math.max(1,w-#qty-9)),C.white,bg)
            textAt(w-#qty,y,qty,workers>0 and C.lime or C.lightGray,bg)
            y=y+1
          end
          if queued==0 then textAt(2,15,"Final recipe stage",C.lightGray) end
        elseif p.state=="DELIVERING" then
          section(2,9,w-2,"TRANSFERRING TO OUTPUT")
          textAt(2,11,countText(p.delivered).." / "..countText(goal).." items moved",C.lime)
        else
          section(2,9,w-2,"PREPARING ORDER")
          lines(2,11,w-2,3,p.note,C.lightGray)
        end
        if p.state=="DELIVERED" or p.state=="ERROR" then
          btn(2,h-3,w-2,3,"RETURN TO CATALOG","orderBack",statusColor,C.black)
        else
          rect(1,h-1,w,2,C.gray)
          textAt(2,h-1,p.note,C.white,C.gray)
          textAt(2,h,"Live refresh: 1 second  |  Do not interrupt workers",C.lightGray,C.gray)
        end
      elseif mode=="help" then
        local group=HELP_GROUPS[helpPage]
        pageHeader("HELP CENTER   /   "..group.title,"Page "..helpPage.." of "..#HELP_GROUPS.."  |  Commands are entered in the host terminal.")
        local content={}
        for _,e in ipairs(group.entries) do
          for _,t in ipairs(wrapText(e[1],w-4)) do content[#content+1]={t,C.cyan} end
          for _,t in ipairs(wrapText(e[2],w-6)) do content[#content+1]={"  "..t,C.lightGray} end
          content[#content+1]={"",C.white}
        end
        local per=math.max(1,h-7);screen.helpPer=per
        for i=1,per do local v=content[helpOffset+i-1];if not v then break end;textAt(3,3+i,v[1],v[2]) end
        screen.helpCount=#content
        spread(2,h-3,w-2,3,{{"< GROUP","helpPrev",C.gray,C.white},{"UP","helpUp",C.gray,C.white},{"DOWN","helpDown",C.gray,C.white},{"GROUP >","helpNext",C.gray,C.white},{"BACK","back",C.cyan,C.black}})
      elseif mode=="search" or mode=="qty" then
        local qty=mode=="qty"
        pageHeader(qty and "ORDER QUANTITY" or "SEARCH CATALOG",qty and ("Enter a quantity from 1 to "..MAX_ORDER..".") or "Type a name, mod or item ID.")
        rect(2,4,w-2,2,C.gray);textAt(3,4,editValue~="" and editValue or (qty and "0" or "Search..."),C.white,C.gray)
        if qty then
          local kw=math.min(w-2,36);local x=math.floor((w-kw)/2)+1
          local keysRows={{"7","8","9"},{"4","5","6"},{"1","2","3"},{"0","BACK","CLEAR"}}
          local bh=wide and 3 or 2;local gap=wide and 1 or 0;local yy=7
          for _,row in ipairs(keysRows) do
            local entries={}
            for _,v in ipairs(row) do entries[#entries+1]={v,v=="BACK" and "erase" or v=="CLEAR" and "clearInput" or "char:"..v,C.blue,C.white} end
            spread(x,yy,kw,bh,entries);yy=yy+bh+gap
          end
        else
          local ky=7;local bh=wide and 3 or 1;local gap=wide and 1 or 0
          for _,letters in ipairs({"1234567890","qwertyuiop","asdfghjkl","zxcvbnm","_:@.-/"}) do
            local entries={}
            for i=1,#letters do local ch=letters:sub(i,i);entries[#entries+1]={ch:upper(),"char:"..ch,C.blue,C.white} end
            spread(2,ky,w-2,bh,entries);ky=ky+bh+gap
          end
          spread(2,ky,w-2,bh,{{"SPACE","char: ",C.gray,C.white},{"BACKSPACE","erase",C.gray,C.white},{"CLEAR","clearInput",C.gray,C.white}})
        end
        spread(2,h-3,w-2,3,{{"CANCEL","back",C.gray,C.white},{"DONE","done",C.lime,C.black}})
      elseif mode=="details" then
        local r=rows[selected]
        pageHeader("ITEM DETAILS","Registry ID and metadata")
        if r then
          local list={{r.label,C.yellow},{"Mod: "..r.mod,C.cyan},{"ID: "..r.k,C.white},{"Visible stock: "..countText(r.count),C.lime}}
          local id,meta=r.k:match("^(.-)@(%d+)$")
          if id then list[#list+1]={"Registry: "..id,C.lightGray};list[#list+1]={"Metadata: "..meta,C.lightGray} end
          local recipe=recipes[r.k] and recipes[r.k][1]
          list[#list+1]={"Recipe options: "..#(recipes[r.k] or {}),C.cyan}
          if recipe then
            local amounts={}
            for i,alts in pairs(recipe.grid) do local n=ingredientDescription(alts);amounts[n]=(amounts[n] or 0)+slotQty(recipe,i) end
            list[#list+1]={"Example recipe (per craft):",C.yellow}
            for _,n in ipairs(sorted(amounts)) do list[#list+1]={amounts[n].." x "..n,C.white} end
            list[#list+1]={"Produces "..recipe.count.." x "..r.label,C.lime}
          end
          local content={}
          for _,entry in ipairs(list) do for _,v in ipairs(wrapText(entry[1],w-4)) do content[#content+1]={v,entry[2]} end end
          local per=math.max(1,h-7);screen.messagePer=per;screen.messageCount=#content
          for i=1,per do local v=content[messageOffset+i-1];if not v then break end;textAt(3,3+i,v[1],v[2]) end
        end
        spread(2,h-3,w-2,3,{{"UP","messageUp",C.gray,C.white},{"DOWN","messageDown",C.gray,C.white},{"BACK","back",C.cyan,C.black}})
      elseif mode=="message" then
        pageHeader("STATUS MESSAGE","Complete result of the last operation.")
        local content=wrapText(message,w-4);local per=math.max(1,h-7);screen.messagePer=per;screen.messageCount=#content
        for i=1,per do local v=content[messageOffset+i-1];if not v then break end;textAt(3,3+i,v,C.white) end
        spread(2,h-3,w-2,3,{{"UP","messageUp",C.gray,C.white},{"DOWN","messageDown",C.gray,C.white},{"BACK","back",C.cyan,C.black}})
      end
      if buffered then
        local before=screen.lastRows or {}
        if screen.lastW~=w or screen.lastH~=h then before={} end
        for y,r in ipairs(canvas) do
          local old=before[y]
          if not old or old[1]~=r[1] or old[2]~=r[2] or old[3]~=r[3] then
            d.setCursorPos(1,y);d.blit(r[1],r[2],r[3])
          end
        end
        screen.lastRows=canvas;screen.lastW=w;screen.lastH=h
      end
      screen.buttons=buttons
    end
    dirty=false
  end
  local function visiblePer(screen) return screen.per or screens[#screens].per or 1 end
  local function inputChar(ch)
    if mode~="qty" or ch:match("^%d$") then
      local max=mode=="qty" and #tostring(MAX_ORDER) or 100
      if #editValue<max then editValue=(editValue..ch):sub(1,max) end
    end
  end
  local function eventLoop()
  rebuild(true)
  while true do
    if dirty then draw() end
    local e,a,b,c=os.pullEvent()
    local action,ss
    if e=="monitor_touch" and mon and cfg.monitor==a then ss=screens[#screens]
    elseif e=="mouse_click" then ss=screens[1] end
    if ss then for _,z in ipairs(ss.buttons or {}) do if b>=z.x and b<=z.x2 and c>=z.y and c<=z.y2 then action=z.act;break end end end
    if e=="key" then
      ss=screens[1]
      if mode=="search" or mode=="qty" then
        if a==keys.enter then action="done" elseif a==keys.backspace then action="erase" elseif a==keys.escape then action="back" end
      elseif mode=="production" then
        if a==keys.q or a==keys.escape or a==keys.enter then action="orderBack" end
      elseif mode=="queue" then
        if a==keys.escape or a==keys.q then action=queueRun and "queueClose" or "back"
        elseif a==keys.up then action="queuePrev" elseif a==keys.down then action="queueNext"
        elseif a==keys.delete and not queueRun then action="queueRemove" end
      elseif mode=="queueDetails" then
        if a==keys.escape or a==keys.q or a==keys.enter then action="queueReturn"
        elseif a==keys.up then action="messageUp" elseif a==keys.down then action="messageDown" end
      elseif mode~="main" then
        if a==keys.q or a==keys.escape or a==keys.enter then action="back"
        elseif a==keys.up then action=mode=="help" and "helpUp" or "messageUp"
        elseif a==keys.down then action=mode=="help" and "helpDown" or "messageDown"
        elseif a==keys.left and mode=="help" then action="helpPrev"
        elseif a==keys.right and mode=="help" then action="helpNext" end
      else
        if a==keys.q then break elseif a==keys.s then action="search" elseif a==keys.h then action="help"
        elseif keys.j and a==keys.j then action="queueOpen" elseif a==keys.o then action="sortCycle" elseif a==keys.i then action="details" elseif a==keys.m then action="message" elseif a==keys.enter then action="take"
        elseif a==keys.up or a==keys.down then
          selected=math.max(1,math.min(#rows,selected+(a==keys.up and -1 or 1)))
          local per=visiblePer(ss);if selected<first then first=selected elseif selected>=first+per then first=selected-per+1 end;dirty=true
        elseif a==keys.left then action="prev" elseif a==keys.right then action="next" end
      end
    elseif e=="char" and (mode=="search" or mode=="qty") then inputChar(a);dirty=true
    elseif e=="paste" and (mode=="search" or mode=="qty") then for n=1,#a do inputChar(a:sub(n,n)) end;dirty=true
    elseif e=="mouse_scroll" then
      ss=screens[1]
      if mode=="main" then action=a>0 and "next" or "prev"
      elseif mode=="queue" then action=a>0 and "queueNext" or "queuePrev"
      elseif mode=="help" then action=a>0 and "helpDown" or "helpUp"
      elseif mode=="details" or mode=="message" or mode=="queueDetails" then action=a>0 and "messageDown" or "messageUp" end
    elseif e=="term_resize" or e=="monitor_resize" then dirty=true end
    if action then
      ss=ss or screens[#screens]
      dirty=true
      if action:find("^row:") then selected=tonumber(action:sub(5))
      elseif action=="queueOpen" then
        mode="queue";queueRun=nil;queueSelected=math.max(1,math.min(queueSelected,#queueEntries));queueFirst=1
      elseif action:find("^queueRow:") then
        queueSelected=tonumber(action:sub(10))
      elseif action=="queuePrev" or action=="queueNext" then
        local entries=queueRun and queueRun.rows or queueEntries
        local per=ss.queuePer or 1
        queueFirst=math.max(1,math.min(math.max(1,#entries-per+1),queueFirst+(action=="queueNext" and per or -per)))
        queueSelected=queueFirst
      elseif action=="queueAdd" and not queueRun then
        local r=rows[selected]
        if not r then message="Select an item in the catalog first."
        elseif not recipes[r.k] then message="No saved recipe for "..r.label
        elseif #queueEntries>=queueEngine.max then message="Queue is full ("..queueEngine.max.." orders)."
        else
          queueEntries[#queueEntries+1]={k=r.k,n=amount,label=r.label}
          queueSelected=#queueEntries
          queueFirst=math.max(1,queueSelected-(ss.queuePer or 1)+1)
          message="Added "..countText(amount).." x "..r.label
        end
      elseif action=="queueRemove" and not queueRun then
        if queueEntries[queueSelected] then
          local removed=table.remove(queueEntries,queueSelected)
          queueSelected=math.max(1,math.min(queueSelected,#queueEntries))
          queueFirst=math.min(queueFirst,queueSelected)
          message="Removed "..removed.label
        end
      elseif action=="queueDetails" and queueRun and not queueRun.running then
        if queueRun.rows[queueSelected] then mode="queueDetails";messageOffset=1 end
      elseif action=="queueReturn" then mode="queue"
      elseif action=="queueClose" and queueRun and not queueRun.running then
        local note=queueRun.note
        queueRun=nil;queueFirst=1;queueSelected=1
        mode="main";message="Scanning inventories...";draw()
        local ok,v=pcall(snapshot,true)
        if ok then snap=v;rebuild(false);message=note else message="ERROR: "..tostring(v) end
      elseif action=="queueStart" and not queueRun then
        if #queueEntries==0 then message="Add at least one order."
        else
          local run={rows={},stages={},running=true,started=os.clock(),note="Planning all orders...",active=0,workers=0}
          for i,q in ipairs(queueEntries) do run.rows[i]={k=q.k,n=q.n,label=q.label,state="WAITING",complete=0,delivered=0} end
          queueRun=run;draw()
          local function update(t,e)
            if t then run.note=t end
            if not e then return end
            if e.kind=="planningOrder" then run.rows[e.order].state="PLANNING"
            elseif e.kind=="queueSkipped" then
              local q=run.rows[e.order];q.state="SKIPPED";q.error=e.error
            elseif e.kind=="queuePlan" then
              run.workers=e.workers
              for i,v in ipairs(e.summary) do
                local q=run.rows[i]
                q.stageCount=math.max(0,v.last-v.first+1)
                if v.error then q.state="SKIPPED";q.error=v.error else q.state="READY" end
              end
              for i,op in ipairs(e.plan) do run.stages[i]={order=op.order,label=nameOf(op.out),goal=op.rounds*op.count,done=0} end
            elseif e.kind=="queueStarted" then
              run.startedCrafting=true;queueEntries={}
            elseif e.kind=="schedule" then
              run.workers=e.workers
              for _,q in ipairs(run.rows) do if q.state=="CRAFTING" then q.state="READY" end end
              for i in pairs(e.stages) do
                local st=run.stages[i];local q=run.rows[st.order];q.state="CRAFTING";q.stage=st
              end
            elseif e.kind=="active" then run.active=e.count
            elseif e.kind=="made" then
              local st=run.stages[e.index];st.done=math.min(st.goal,e.done);run.rows[st.order].stage=st
            elseif e.kind=="complete" then
              local st=run.stages[e.index];local q=run.rows[st.order]
              if not st.complete then st.complete=true;q.complete=q.complete+1 end
              if q.complete==q.stageCount then q.state="CRAFTED" end
            elseif e.kind=="queueDelivery" then run.rows[e.order].state="DELIVERING"
            elseif e.kind=="queueDelivered" then run.rows[e.order].delivered=e.done
            elseif e.kind=="queueDone" then run.rows[e.order].state="DELIVERED" end
          end
          local ok,v
          local function work() ok,v=pcall(queueEngine.run,queueEntries,update) end
          local function redraw() while true do sleep(1);pcall(draw) end end
          parallel.waitForAny(work,redraw)
          run.running=false;run.active=0;run.failed=not ok
          run.note=ok and tostring(v) or ("ERROR: "..tostring(v))
          if not ok then
            for _,q in ipairs(run.rows) do if q.state~="DELIVERED" and q.state~="SKIPPED" then q.state="STOPPED";q.error=run.note end end
            -- Do not silently retry any order after an actual production failure.
            -- If preflight failed before dispatch, retain the editable pending list.
            if not run.startedCrafting then message=run.note;queueRun=nil end
          end
          queueSelected=1;queueFirst=1;draw()
        end
      elseif action=="orderBack" then
        if production and (production.state=="DELIVERED" or production.state=="ERROR") then
          mode="main"
          if refreshAfterOrder then
            message="Scanning inventories...";draw()
            local ok,v=pcall(snapshot,true)
            if ok then snap=v;rebuild(false);message=production.note else message="ERROR: "..tostring(v) end
            refreshAfterOrder=false
          end
          dirty=true
        end
      elseif action=="back" then mode="main"
      elseif action=="all" or action=="stock" or action=="craftfilter" then
        filter=action=="craftfilter" and "CRAFT" or action:upper()
        if not sortExplicit then sortMode=filter=="STOCK" and "HIGH" or "AZ" end
        rebuild(true)
      elseif action=="sortCycle" then
        for i,k in ipairs(SORT_MODES) do if k==sortMode then sortMode=SORT_MODES[i%#SORT_MODES+1];break end end
        sortExplicit=true;rebuild(true);message="Sorted: "..SORT_LABELS[sortMode]
      elseif action:find("^sort:") then
        local k=action:sub(6)
        if SORT_LABELS[k] then sortMode=k;sortExplicit=true;rebuild(true);message="Sorted: "..SORT_LABELS[sortMode] end
      elseif action=="search" then mode="search";editValue=query
      elseif action=="qty" then mode="qty";editValue=tostring(amount)
      elseif action:find("^char:") then inputChar(action:sub(6))
      elseif action=="erase" then editValue=editValue:sub(1,-2)
      elseif action=="clearInput" then editValue=""
      elseif action=="done" then
        if mode=="search" then query=editValue;rebuild(true)
        elseif mode=="qty" then amount=math.max(1,math.min(MAX_ORDER,tonumber(editValue) or 1)) end
        mode="main"
      elseif action=="help" then mode="help";helpPage=1;helpOffset=1
      elseif action=="helpPrev" then helpPage=math.max(1,helpPage-1);helpOffset=1
      elseif action=="helpNext" then helpPage=math.min(#HELP_GROUPS,helpPage+1);helpOffset=1
      elseif action=="helpUp" then helpOffset=math.max(1,helpOffset-(ss.helpPer or 1))
      elseif action=="helpDown" then helpOffset=math.min(math.max(1,(ss.helpCount or 1)-(ss.helpPer or 1)+1),helpOffset+(ss.helpPer or 1))
      elseif action=="details" then mode="details";messageOffset=1
      elseif action=="message" then mode="message";messageOffset=1
      elseif action=="messageUp" then messageOffset=math.max(1,messageOffset-(ss.messagePer or 1))
      elseif action=="messageDown" then messageOffset=math.min(math.max(1,(ss.messageCount or 1)-(ss.messagePer or 1)+1),messageOffset+(ss.messagePer or 1))
      elseif action=="plus" then amount=math.min(MAX_ORDER,amount+1)
      elseif action=="minus" then amount=math.max(1,amount-1)
      elseif action=="plus64" then amount=math.min(MAX_ORDER,amount+64)
      elseif action=="minus64" then amount=math.max(1,amount-64)
      elseif action=="prev" or action=="next" then
        local per=visiblePer(ss);first=math.max(1,math.min(math.max(1,#rows-per+1),first+(action=="prev" and -per or per)))
        selected=math.max(1,math.min(#rows,first))
      elseif action=="refresh" then
        cacheMeta={};message="Scanning inventories...";draw()
        local ok,v=pcall(snapshot,true)
        if ok then snap=v;message="Inventory refreshed";rebuild(false) else message="ERROR: "..tostring(v) end;dirty=true
      elseif action=="take" or action=="make" or action=="plan" then
        local r=rows[selected]
        if r then
          if action=="plan" then
            message="Planning "..countText(amount).." x "..r.label;draw()
            local ok,v=pcall(execute,r.k,amount,false,function(t) if t then message=t;draw() end end,true)
            message=ok and tostring(v) or ("ERROR: "..tostring(v))
          else
            production={label=r.label,amount=amount,started=os.clock(),workers=0,index=0,completed=0,stages={},delivered=0,state="PLANNING",note="Scanning stock and calculating recipe chain..."}
            mode="production";draw()
            local p=production
            local function update(t,e)
              if t then p.note=t end
              if not e then return end
              if e.kind=="plan" then
                for _,op in ipairs(e.plan) do
                  p.stages[#p.stages+1]={label=nameOf(op.fetch or op.out),goal=op.fetch and op.qty or op.rounds*op.count,done=0,fetch=op.fetch~=nil}
                end
                p.state="PREPARING"
              elseif e.kind=="schedule" then
                p.activeStages=e.stages;p.workers=e.workers;p.state="CRAFTING";p.index=0
                for i in pairs(e.stages) do if p.index==0 or i<p.index then p.index=i end end
              elseif e.kind=="stage" then p.index=e.index;p.workers=e.workers;p.state="CRAFTING";p.activeStages={}
              elseif e.kind=="active" then p.active=e.count
              elseif e.kind=="made" then p.stages[e.index].done=math.min(p.stages[e.index].goal,e.done)
              elseif e.kind=="complete" then
                if not p.stages[e.index].complete then p.completed=p.completed+1;p.stages[e.index].complete=true end
                if p.activeStages then p.activeStages[e.index]=nil end
                if p.index==e.index then
                  p.index=0
                  for i in pairs(p.activeStages or {}) do if p.index==0 or i<p.index then p.index=i end end
                end
              elseif e.kind=="delivery" then p.state="DELIVERING";p.index=#p.stages+1;p.activeStages={}
              elseif e.kind=="delivered" then p.delivered=e.done end
            end
            local ok,v
            local function run() ok,v=pcall(execute,r.k,amount,action=="make",update,false) end
            local function refresh()
              while true do sleep(1);pcall(draw) end
            end
            -- A separate event coroutine refreshes the UI during modem and
            -- peripheral waits, without touching inventory or worker messages.
            parallel.waitForAny(run,refresh)
            p.finished=math.max(0,math.floor(os.clock()-p.started))
            p.state=ok and "DELIVERED" or "ERROR"
            p.note=ok and tostring(v) or ("ERROR: "..tostring(v))
            message=p.note
            refreshAfterOrder=true
            draw()
          end
          dirty=true
        end
      end
    end
  end
  end
  local ok,err=pcall(eventLoop)
  for _,screen in ipairs(screens) do
    local d=screen.d
    for k,rgb in pairs(screen.palette or {}) do pcall(d.setPaletteColor,k,rgb[1],rgb[2],rgb[3]) end
  end
  term.setBackgroundColor(C.black);term.setTextColor(C.white);term.clear();term.setCursorPos(1,1)
  if mon then pcall(mon.setBackgroundColor,C.black);pcall(mon.clear) end
  if not ok then fail(tostring(err)) end
end
local function main()
  if args[1]=="help" or args[1]=="--help" then commandHelp();return end
  if args[1]=="setup" then setup();return end
  if args[1]=="lpcheck" then lpCheck(args[2] or "right");return end
  cfg=getConfig();wired()
  if args[1]=="lpsetup" then lpSetup(args[2] or "right");return
  elseif args[1]=="lpoff" then lpOff();return
  elseif args[1]=="lpclear" then lpClear();return
  elseif args[1]=="addstores" then addStores(cfg);return
  elseif args[1]=="condenser" then registerCondenser(cfg,args[2],args[3]);return
  elseif args[1]=="addworkers" then addWorkers(cfg,args[2]);return
  elseif args[1]=="updatedrives" then updater.drives();return
  elseif args[1]=="updateworkers" then updater.run(cfg,args[2],args[3]);return
  elseif args[1]=="pipeline" then
    local mode=args[2] and args[2]:lower()
    if not mode then print("Pipeline mode: "..(cfg.pipelineMode or "safe"));return end
    if mode~="safe" and mode~="fast" then fail("Usage: storage pipeline safe|fast") end
    cfg.pipelineMode=mode;saveConfig(cfg);print("Pipeline mode: "..mode:upper());return
  elseif args[1]=="checkworker" then
    local id=tonumber(args[2]);if not id then fail("Usage: storage checkworker COMPUTER_ID") end
    for _,w in ipairs(cfg.workers) do
      if w.id==id then
        print(w.name.." ID "..w.id)
        if not peripheral.isPresent(w.name) then fail("Peripheral not connected") end
        local ok,actual=pcall(peripheral.call,w.name,"getID")
        if not ok or actual~=id then fail("Peripheral ID changed or unavailable") end
        local r=sendJobs({{worker=w,msg={op="inventory"}}},true)[id]
        if not r or not r.ok or type(r.inventory)~="table" then fail("No worker inventory reply. Check startup on this turtle.") end
        print("Worker version: "..tostring(r.version))
        if not next(r.inventory) then print("Empty / ready") else
          for slot,it in pairs(r.inventory) do print("Slot "..slot..": "..it.count.." x "..describeItem(key(it))) end
        end
        return
      end
    end
    fail("Computer ID is not a configured worker")
  elseif args[1]=="buffersetup" then bufferSetup(cfg,args[2],args[3]);return
  elseif args[1]=="buffers" then bufferStatus(cfg);return
  elseif args[1]=="removestore" then removeStore(cfg,args[2]);return end
  recipes,labels,total=loadDB()
  if total==0 then fail("Missing storage_recipes.db on host. Copy it next to storage.lua.") end
  if args[1]=="learn" then learn(table.concat(args," ",2));return
  elseif args[1]=="recover" then
    print("Only use after all workers are idle. Moves every item in configured turtles into selected storage.")
    write("Type YES: ");if read()=="YES" then
      local failed,done=0,0
      for _,w in ipairs(cfg.workers) do
        if not args[2] or tonumber(args[2])==w.id then
          local ok,err=pcall(drain,w)
          if ok then done=done+1 else failed=failed+1;print("SKIP "..w.id..": "..tostring(err)) end
        end
      end
      print("Recovery: "..done.." successful / "..failed.." failed. Inspect failed workers manually.")
    end;return
  elseif args[1]=="workers" then
    local jobs={}
    for _,w in ipairs(cfg.workers) do if peripheral.isPresent(w.name) then jobs[#jobs+1]={worker=w,msg={op="inventory"}} end end
    local replies=sendJobs(jobs,true)
    local ready=0
    for _,w in ipairs(cfg.workers) do
      local r=replies[w.id];local st
      if not r then st="offline/not running" elseif r.version~=VERSION then st="old worker version" elseif type(r.inventory)~="table" then st="inventory unavailable" elseif next(r.inventory) then st="not empty" else st="ready";ready=ready+1 end
      print(w.name.." ID "..w.id.." : "..st..(r and r.countedBatch and " + counted batches" or r and r.counted and " + counted" or "")..(r and r.build and " / "..r.build or ""))
    end
    print("Ready: "..ready.." / "..#cfg.workers.." configured; active cap "..MAX_WORKERS)
    return
  elseif args[1]=="status" then
    print("Host "..os.getComputerID().." / "..HOST_VERSION.."; "..total.." recipes")
    if cfg.lp then print("LP stock input "..cfg.lp.pipe.." -> "..cfg.lp.buffer) end
    for _,w in ipairs(cfg.workers) do print(w.id.." "..w.name.." "..(peripheral.isPresent(w.name) and "connected" or "missing")) end
    print("Storage inventories: "..#cfg.stores.." | Pipeline "..(cfg.pipelineMode or "safe"))
    bufferStatus(cfg)
    return
  elseif args[1]=="craft" or args[1]=="take" or args[1]=="plan" then
    local k=args[2] or "";if not k:find("@",1,true) then k=k.."@0" end
    print(execute(k,tonumber(args[3]) or 1,args[1]=="craft",status,args[1]=="plan"));return
  end
  renderUI()
end
if rawget(_G,"STORAGE_TEST") then return {loadDB=loadDB,commandHelp=commandHelp,nameOf=nameOf,describeItem=describeItem,itemRows=itemRows,newStores=newStores,addStores=addStores,registerCondenser=registerCondenser,removeStore=removeStore,makePlan=function(s,r,l) recipes=r;labels=l;return makePlan(s.key,s.n,s.force,s.snap) end,main=main,execute=execute,queueEngine=queueEngine,setConfig=function(c,r,l)cfg=c;recipes=r;labels=l end,snapshot=snapshot,runOp=runOp,buffers=buffers,bufferSetup=bufferSetup,addWorkers=addWorkers,planDependencies=planDependencies,scheduleWave=scheduleWave,runParallelPlan=runParallelPlan,updater=updater,lpRead=lpRead,lpGuard=lpGuard,lpFetch=lpFetch} end
local ok,e=pcall(main)
if not ok then printError(tostring(e)) end
