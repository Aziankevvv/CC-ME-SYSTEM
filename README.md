# CC ME SYSTEM for Tekkit SMP

An ME-style storage and autocrafting system for Minecraft 1.12.2, Tekkit SMP 1.0.5, CC:Tweaked 1.89.2 and Plethora 1.2.3. It includes a touchscreen interface, searchable stock, recipe planning and up to 64 parallel Crafty Turtles.

**Version 1.6 — Crafting Queue:** review, add and remove multiple orders before starting shared production; orders with unavailable materials are skipped and reported. Includes guided input/output, resource storage and buffer bank setup. Includes the 1.5 maximum-batch crafting engine, automatic return of leftovers, central worker updates and 7,690 recipe variants for 6,135 craftable item/metadata combinations.

## 1. Hardware

- 1 Advanced Computer (the host).
- 1 Advanced Monitor (recommended: 8 blocks wide by 6 blocks high).
- 1–64 Crafty Turtles or Advanced Crafty Turtles with a crafting table upgrade. No fuel is needed for stationary crafting.
- Wired Modem Blocks and Networking Cable for the host, monitor, turtles and compatible inventories. Activate each modem with a right-click.
- 1 dedicated input chest and 1 separate output chest.
- Resource storage: compatible Crystal Chests, Black Hole Units/controllers or other inventories. ProjectE Energy Condensers can also be configured as sources.
- Optional dedicated intermediate buffer chests (recommended for large crafting orders).
- For central updates: 1 shared Disk Drive, 1 wired modem and 1 empty writable Floppy Disk.

Use a private wired network. Do not connect unrelated computers or machines.

```text
Advanced Monitor
       |
   HOST Computer ---- Wired Network ---- Input chest
                           |           --- Output chest
                           |           --- Resource inventories
                           |           --- Intermediate buffer bank
                           |           --- Crafty Turtles (1–64)
                           |           --- Disk Drive (updates only)
```

The host controls item transfers and recipe scheduling. The turtles run the same program in worker mode. Only the host needs the recipe database.

## 2. Install the host program

1. Place the host and connect its wired modem. Connect the input and output chests first. You can connect resource inventories and buffers during setup.
2. On the host, download both files:

   ```text
   wget https://raw.githubusercontent.com/Aziankevvv/CC-ME-SYSTEM/main/storage.lua storage.lua
   wget https://raw.githubusercontent.com/Aziankevvv/CC-ME-SYSTEM/main/storage_recipes.db storage_recipes.db
   ```

3. Run `id` and note your host computer ID. All examples below use **6742**; replace it with your own ID.
4. Run `peripherals` to see the actual names assigned to connected devices.

**Updating an existing installation?** Back up files outside Minecraft, replace the host program only, and keep your configuration and databases unless the database needs an update. You do not need to run setup again just to install this version. Existing 1.5 workers remain compatible; the queue is a host-only update. If your host program is named `startup` or `startup.lua`, use `startup` instead of `storage` in the host commands. Keep the worker program named `storage.lua`.

## 3. Guided setup — connect storage in this order

Run:

```text
storage setup
```

If an existing configuration is found, the wizard asks for confirmation before replacing it. Stop crafting before reconfiguring. Nothing is saved until the final confirmation.

### Step 1 — Input and output chests

Pick the **INPUT** chest first and then the **OUTPUT** chest. Enter the number displayed in the list or the exact peripheral name.

- Input: incoming raw materials or items delivered by Logistics Pipes.
- Output: finished orders and leftover ingredients/containers. It must not be used as a resource source.
- Use two different inventories that can accept arbitrary items. The wizard excludes the selected input from the output list.

Example names only:

| Role | Example peripheral |
|---|---|
| Input | `binniecore:tile_machine_78` |
| Output | `binniecore:tile_machine_77` |

### Step 2 — Item resource storage

Connect and activate the modems on each resource inventory. The wizard detects inventories with compatible item-transfer methods and a readable inventory.

- Type `RESCAN` after connecting new devices.
- Enter the listed numbers or exact peripheral names separated by spaces.
- Enter `ALL` only if every listed inventory is a dedicated resource source. Leave the buffer bank disconnected until the next step if you want to use ALL safely.
- Enter `NONE` if you only want to supply materials through the input chest for now.
- For an MK1 Energy Condenser, enter its exact target item ID and metadata (for example `ic2:itemmisc@54` for Silver Ingot), not the fuel. An MK2 uses its supported output slots automatically.

The input and output are not listed again. Black Hole controllers must expose actual stored items, not just container blocks.

### Step 3 — Intermediate item buffer bank

Connect and activate the separate buffer chests. Type `RESCAN` if they were connected after the list appeared.

Select their numbers/names, or `ALL` if every remaining listed inventory is a dedicated buffer. Choose `NONE` to use the input chest as the intermediate fallback.

The wizard excludes the input, output, resource sources, Black Hole inventories and condensers. Intermediate products go to the selected bank; full chests are skipped in favour of other buffers. Do not use chests that Logistics Pipes actively drains. Finished orders and leftover containers go to the separate output chest.

For a large bank of consecutively numbered Binniecore compartments, you can also register the range after setup, for example:

```text
storage buffersetup 79 342
storage buffers
```

Use your actual peripheral range. The input/output are excluded. This command replaces the selected buffer bank.

### Step 4 — Turtles and monitor

Connect the turtles and monitor to the wired network. Choose `ALL` to register all detected turtles on your private network (maximum 64), or select them individually. Select the Advanced Monitor or 0 for terminal-only use.

Review the displayed configuration and type `YES` to save it to `storage_config`. Type `CANCEL` during any storage selection or decline the final confirmation to leave the prior configuration unchanged.

## 4. Start the Crafty Turtles

For each **new** turtle, install the worker program once:

```text
wget https://raw.githubusercontent.com/Aziankevvv/CC-ME-SYSTEM/main/storage.lua storage.lua
```

Create its automatic startup file using `edit startup.lua`:

```lua
sleep(5)
while true do
    shell.run("storage", "turtle", "6742")
    sleep(5)
end
```

Replace 6742 with your own host ID. Save and reboot the turtle. The worker reconnects after a restart. Alternatively, start it manually with `storage turtle 6742`.

On the host:

```text
storage workers
storage status
storage plan minecraft:stick 64
storage
```

Check that all configured workers are ready and the recipe count is 7690 (plus any manually learned recipes). Add planks to your input or resource storage and test a small order before a large one.

## 5. Update all existing workers centrally

You can update responding, empty workers using a shared Floppy Disk instead of opening every turtle. This is supported by the ComputerCraft disk-startup mechanism. Stop all crafting before an update.

### Update the host

1. Back up your existing program and database outside Minecraft. Replace the host program with the new file, preserving `storage_config` and `storage_learned.db`. Replace `storage_recipes.db` only if needed (the current 7,690-recipe database is unchanged).
2. Run `storage status` and check the version.

The program and database occupy over 850 KB combined. Avoid storing large backups on the host's default 1 MB filesystem. `wget` does not overwrite existing files; remove an old file only after backing it up.

### Connect the update drive

Place a standard Disk Drive with an activated wired modem on the same private network. Insert a completely empty, writable floppy (not a bank card, music disc or data disk containing files).

```text
storage updatedrives
```

Example: `drive_17 -> disk (125000 bytes free)`. Use the actual drive name.

### Test one worker

Use a computer ID from `storage workers`, not the suffix of its turtle peripheral. For example:

```text
storage updateworkers drive_17 6939
```

Confirm with `YES`. The host puts a temporary startup and program payload on the floppy, reboots the selected worker and verifies its reported build. The previous worker program is backed up. Wait for `Verified updated: 1 / 1`.

### Update all existing workers

```text
storage updateworkers drive_17 ALL
```

Confirm with `YES`. Workers are updated in groups of eight. Check the verified count against your configured workers (for example 64/64), remove the floppy and run `storage workers`. The updater removes only its own temporary disk files.

The previous worker program is saved as `/.storage-worker-update.bak`; its local `startup.lua` is preserved. If the single-worker test fails, do not run ALL. Remove the floppy, check that the disk is mounted on the worker, and verify that the server permits disk startup. Do not change server security settings without permission. Non-responding or non-empty workers require attention before updating.

See [CC:Tweaked 1.89.2 disk startup](https://github.com/cc-tweaked/CC-Tweaked/blob/v1.12.2-1.89.2/src/main/resources/assets/computercraft/lua/rom/startup.lua) and [wired modem remote mount support](https://github.com/cc-tweaked/CC-Tweaked/blob/v1.12.2-1.89.2/src/main/java/dan200/computercraft/shared/peripheral/modem/wired/WiredModemPeripheral.java).

## 6. Expand storage after setup

```text
storage addstores
storage buffersetup
storage buffers
storage addworkers ALL
storage workers
```

Use `addstores` to discover additional compatible resource inventories. Select only your resource sources, not unrelated machines. For the interactive `buffersetup` command, first register compatible buffer chests (or use the Binniecore range command above); select their numbers in priority order, or RESET to use input only. Use `storage removestore PERIPHERAL_NAME` to remove a source from the configuration without moving its items.

Register or change a ProjectE MK1 condenser target explicitly, for example:

```text
storage condenser projecte:condenser_210 ic2:itemmisc@54
```

**Logistics Pipes:** Direct requests through the Request Logistics Pipe are affected by an ItemIdentifier compatibility bug in the specified pack version. Use direct wired inventory access and keep LP requests disabled (`storage lpoff` if switching from LP mode). LP crafting is not required.

## 7. Use the interface

Open with `storage`. Search for an item, choose a quantity and select:

| Button | What it does |
|---|---|
| TAKE | Withdraw existing stock; craft only the shortfall. |
| MAKE | Craft the requested quantity anew, reusing existing ingredients/intermediates. |
| PLAN | Calculate the recipe chain without moving items. |
| CRAFTING QUEUE | Review, add, remove and start multiple crafting orders. |
| IN STOCK | View items already in storage. |
| CRAFTABLE | Filter to recorded recipes. |
| QTY HIGH / QTY LOW | Sort stock by highest/lowest quantity. |
| A-Z / Z-A | Sort alphabetically. |
| HELP | Display available commands. |

MAKE opens live production progress. Independent stages can run on multiple workers; verified intermediate items are reused. The order is delivered after actual item transfers have been checked.

### Crafting Queue

1. Select an item and quantity in the catalog.
2. Open **CRAFTING QUEUE** (or **QUEUE** on the terminal), then press **ADD SELECTED**.
3. Press **ADD MORE / CATALOG** to choose another item. Repeat for up to 32 entries.
4. Review the complete selected list. Tap an order and press **REMOVE** to delete it without crafting anything.
5. Press **START ALL** when ready. Each entry is a MAKE order (craft the selected quantity anew). From this point the queue is locked until the final report.

The host plans against one shared virtual stock snapshot and reserves ingredients and final products, then runs the ready recipe stages across the available workers. Free turtles can work on independent stages belonging to other orders. A missing-material or missing-recipe order is skipped during planning; its tentative reservations are discarded and the remaining orders still run. The live view displays per-order stage completion and actual delivered quantities. The final report lists delivered and skipped orders. Tap a skipped order and **DETAILS** to read the complete missing-material reason.

Final products are delivered after the shared production plan completes, to keep material reservations intact. If a hardware/transfer error or uncertain craft occurs after production begins, the system stops for inspection rather than risk duplicating or losing items. Do not retry until you have checked the actual worker and output inventories. The editable queue lives in the current UI session and does not automatically resume after restart. Direct-storage mode is required.

Example commands:

```text
storage plan minecraft:stick 64
storage craft minecraft:stick 64
storage take minecraft:stick 64
storage plan ic2:itemmisc@264 1
storage plan advancedsolars:ultimatesolarpanel@0 1
```

Plasma Core requires 8 Magnet, 16 Advanced Alloy and 1 Plasma Cell. Updated 1.5 workers can craft up to 16 Plasma Cores per batch if the ingredients have sufficient stack limits. Other recipes are automatically batched according to ingredient slot quantities, stack limits and output capacity. Older counted-recipe workers craft one at a time. Leftovers return to the configured output, if space is available. If a timeout occurs or output is full, inspect retained items before retrying.

The included database is based on a real CraftTweaker recipe export. It contains standard 3×3 recipes and supported counted recipes; machine-specific, NBT-dependent and other unsupported recipes may require separate processing. No claim is made that every modded recipe works in a turtle.

## 8. Troubleshooting and commands

| Command | Purpose |
|---|---|
| `storage help` | Full command reference |
| `storage status` | Version, recipe count, storage and workers |
| `storage workers` | Worker readiness and build information |
| `storage checkworker 6939` | Inspect an individual worker inventory |
| `storage addstores` | Register additional resource sources |
| `storage buffers` | List intermediate buffer destinations |
| `storage buffersetup 79 342` | Configure a Binniecore buffer range |
| `storage addworkers ALL` | Register newly started workers |
| `storage updatedrives` | List connected data disks |
| `storage updateworkers drive_17 ALL` | Central worker update |
| `storage pipeline safe` | Default verified batch mode |
| `storage pipeline fast` | Experimental overlapping loading |
| `storage recover 6939` | Return items from an idle worker after inspection |
| `storage recover` | Recover all configured idle workers; confirmation required |

Never simply repeat an uncertain crafting operation after a timeout. Inspect the worker and confirm that no production is running before recovery. If a recipe is reported missing, check the installed database version and the exact item ID and metadata.

## 9. Repository files

- [storage.lua](storage.lua): host and worker application.
- [storage_recipes.db](storage_recipes.db): recipe database; host only.
- [startup.lua](startup.lua): worker startup template; change the host ID.
- [import_ct_log.py](import_ct_log.py): optional CraftTweaker recipe importer with counted ingredients.
- [Rezepte-Importieren.bat](Rezepte-Importieren.bat): Windows recipe-import helper. Skip the mods path and enter the CraftTweaker log path when importing from a log. The log importer merges the compact database without deleting existing recipes.

Previous local tests covered large HV Solar Array plans, 64 simulated workers, stock sorting, condenser sources, counted Plasma Core recipes and central worker updates. A manual Plasma Core craft and a single-worker shared-disk update were confirmed in-game. Actual server performance depends on inventory and network transfers.
