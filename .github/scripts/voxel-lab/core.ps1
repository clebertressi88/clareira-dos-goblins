          $test = Run-Godot '--headless --path Voxel-Lab --script res://test_voxel.gd' (Join-Path $testRoot 'voxel')
          if ($test -notmatch 'SIGN VISUAL OK' -or $test -notmatch 'ROOF VISUAL OK' -or $test -notmatch 'GLASS VISUAL OK' -or $test -notmatch 'BUILD VISUAL OK' -or $test -notmatch 'BRAND OK' -or $test -notmatch 'VOXEL LAB OK' -or $test -notmatch 'IRON OK' -or $test -notmatch 'CREATURES OK' -or $test -notmatch 'TOOLS OK' -or $test -notmatch 'UPDATE ASSET OK' -or $test -notmatch 'GEAR OK' -or $test -notmatch 'BED OK' -or $test -notmatch 'BIOMES OK' -or $test -notmatch 'GOBLIN REFINEMENT OK' -or $test -notmatch 'ITEM VISUAL OK') { throw 'Teste das etapas do laboratorio nao passou.' }
          $craftAudit = Run-Godot '--headless --path Voxel-Lab --script res://test_crafting_ui.gd' (Join-Path $testRoot 'craft-ui')
          if ($craftAudit -notmatch 'CRAFT AUDIT: 72 recipe cases, 79 inventory items, 0 errors') { throw 'Auditoria de crafting falhou.' }
          $inventoryAudit = Run-Godot '--headless --path Voxel-Lab --script res://test_inventory_tools.gd' (Join-Path $testRoot 'inventory-ui')
          if ($inventoryAudit -notmatch 'INVENTORY AUDIT: search, preserved stock, missing ingredients, 61 solo recipe previews, authoritative LAN catalog, 0 errors') { throw 'Auditoria de inventario falhou.' }
          $lifeAudit = Run-Godot '--headless --path Voxel-Lab --script res://test_item_lifecycle.gd' (Join-Path $testRoot 'item-lifecycle')
          if ($lifeAudit -notmatch 'ITEM LIFECYCLE AUDIT: 79 types, nine furnace recipes, 0 errors') { throw 'Auditoria de ciclo dos itens falhou.' }
          $extra = Run-Godot '--headless --path Voxel-Lab --script res://test_wolf_clothing.gd' (Join-Path $testRoot 'test_wolf_clothing')
          if ($extra -notmatch 'WOLF TEST ERRORS 0') { throw 'Falhou: test_wolf_clothing.' }
          $extra = Run-Godot '--headless --path Voxel-Lab --script res://test_iron_pickaxe.gd' (Join-Path $testRoot 'test_iron_pickaxe')
          if ($extra -notmatch 'IRON PICKAXE TEST errors=0') { throw 'Falhou: test_iron_pickaxe.' }
          $extra = Run-Godot '--headless --path Voxel-Lab --script res://test_vegetable_stew.gd' (Join-Path $testRoot 'test_vegetable_stew')
          if ($extra -notmatch 'VEGETABLE STEW TEST errors=0') { throw 'Falhou: test_vegetable_stew.' }
          $extra = Run-Godot '--headless --path Voxel-Lab --script res://test_furnace_facing.gd' (Join-Path $testRoot 'test_furnace_facing')
          if ($extra -notmatch 'FURNACE FACING OK') { throw 'Falhou: test_furnace_facing.' }
          $soloAudit = Run-Godot '--headless --path Voxel-Lab --script res://test_solo_audit.gd' (Join-Path $testRoot 'solo-audit')
          if ($soloAudit -notmatch 'SOLO AUDIT OK') { throw 'Auditoria do save solo falhou.' }
          $recoveryAudit = Run-Godot '--headless --path Voxel-Lab --script res://test_solo_recovery.gd -- --biomas' (Join-Path $testRoot 'recovery-audit')
          if ($recoveryAudit -notmatch 'SOLO RECOVERY DRIVE OK') { throw 'Auditoria da recuperacao falhou.' }
          $spawnAudit = Run-Godot '--headless --path Voxel-Lab --script res://test_spawn_audit.gd' (Join-Path $testRoot 'spawn-audit')
          if ($spawnAudit -notmatch 'SPAWN AUDIT OK') { throw 'Auditoria do respawn seguro falhou.' }
          $extra = Run-Godot '--headless --path Voxel-Lab --script res://test_mining_visual.gd' (Join-Path $testRoot 'test_mining_visual')
          if ($extra -notmatch 'MINING VISUAL OK') { throw 'Falhou: test_mining_visual.' }
          $extra = Run-Godot '--headless --path Voxel-Lab --script res://test_mining_hold.gd' (Join-Path $testRoot 'test_mining_hold')
          if ($extra -notmatch 'MINING HOLD SOLO OK' -or $extra -notmatch 'MINING HOLD LAN OK') { throw 'Falhou: test_mining_hold.' }
          $hostJob = Start-Godot '--headless --path Voxel-Lab --script res://test_mining_break_lan.gd -- --lan-host 127.0.0.1' (Join-Path $testRoot 'mining-break-host')
          Start-Sleep -Seconds 5
          $guestJob = Start-Godot '--headless --path Voxel-Lab --script res://test_mining_break_lan.gd -- --lan-join 127.0.0.1' (Join-Path $testRoot 'mining-break-guest')
          try {
            $h = Wait-Godot $hostJob
            $g = Wait-Godot $guestJob
            if ($h -notmatch 'MINING BREAK LAN HOST OK' -or $g -notmatch 'MINING BREAK LAN GUEST OK') { throw 'Mineracao continua apos quebra real da ferramenta falhou.' }
          } finally {
            foreach ($task in @($hostJob,$guestJob)) { try { if (-not $task.Proc.HasExited) { $task.Proc.Kill() } } catch {} }
          }
          foreach ($testName in @('test_mining_ack','test_mining_ack_delayed')) {
            $hostJob = Start-Godot "--headless --path Voxel-Lab --script res://$testName.gd -- --lan-host 127.0.0.1" (Join-Path $testRoot "$testName-host")
            Start-Sleep -Seconds 2
            $guestJob = Start-Godot "--headless --path Voxel-Lab --script res://$testName.gd -- --lan-join 127.0.0.1" (Join-Path $testRoot "$testName-guest")
            $hostMarker = if ($testName -eq 'test_mining_ack_delayed') { 'MINING ACK DELAY HOST OK' } else { 'MINING ACK HOST OK' }
            $guestMarker = if ($testName -eq 'test_mining_ack_delayed') { 'MINING ACK DELAY GUEST OK' } else { 'MINING ACK GUEST OK' }
            try {
              $h = Wait-Godot $hostJob
              $g = Wait-Godot $guestJob
              if ($h -notmatch $hostMarker -or $g -notmatch $guestMarker) { throw "Confirmacao de mineracao LAN $testName falhou." }
            } finally {
              foreach ($task in @($hostJob,$guestJob)) { try { if (-not $task.Proc.HasExited) { $task.Proc.Kill() } } catch {} }
            }
          }
          $extra = Run-Godot '--headless --path Voxel-Lab --script res://test_rock_mining.gd' (Join-Path $testRoot 'test_rock_mining')
          if ($extra -notmatch 'ROCK MINING SOLO OK') { throw 'Falhou: test_rock_mining.' }
          $extra = Run-Godot '--headless --path Voxel-Lab --script res://test_shovel_mining.gd' (Join-Path $testRoot 'shovel-mining-solo')
          if ($extra -notmatch 'SHOVEL SOLO OK') { throw 'Tempo da pa solo falhou.' }
          $hostJob = Start-Godot '--headless --path Voxel-Lab --script res://test_shovel_mining.gd -- --lan-host 127.0.0.1' (Join-Path $testRoot 'shovel-mining-host')
          Start-Sleep -Seconds 4
          $guestJob = Start-Godot '--headless --path Voxel-Lab --script res://test_shovel_mining.gd -- --lan-join 127.0.0.1' (Join-Path $testRoot 'shovel-mining-guest')
          try {
            $h = Wait-Godot $hostJob
            $g = Wait-Godot $guestJob
            if ($h -notmatch 'SHOVEL LAN HOST OK' -or $g -notmatch 'SHOVEL LAN GUEST OK') { throw 'Tempo da pa LAN falhou.' }
          } finally {
            foreach ($task in @($hostJob,$guestJob)) { try { if (-not $task.Proc.HasExited) { $task.Proc.Kill() } } catch {} }
          }
          $extra = Run-Godot '--headless --path Voxel-Lab --script res://test_mining_debris.gd' (Join-Path $testRoot 'test_mining_debris')
          if ($extra -notmatch 'MINING DEBRIS OK') { throw 'Falhou: test_mining_debris.' }
          $extra = Run-Godot '--headless --path Voxel-Lab --script res://test_mined_drops.gd' (Join-Path $testRoot 'test_mined_drops')
          if ($extra -notmatch 'MINED DROP OK') { throw 'Falhou: test_mined_drops.' }
          $extra = Run-Godot '--headless --path Voxel-Lab --script res://test_cave_lighting.gd' (Join-Path $testRoot 'test_cave_lighting')
          if ($extra -notmatch 'CAVE LIGHT OK') { throw 'Falhou: test_cave_lighting.' }
          $extra = Run-Godot '--headless --path Voxel-Lab --script res://test_craft_distribution.gd' (Join-Path $testRoot 'test_craft_distribution')
          if ($extra -notmatch 'CRAFT DISTRIBUTION OK') { throw 'Falhou: test_craft_distribution.' }
          $extra = Run-Godot '--headless --path Voxel-Lab --script res://test_recipe_book.gd' (Join-Path $testRoot 'test_recipe_book')
          if ($extra -notmatch 'RECIPE BOOK OK') { throw 'Falhou: test_recipe_book.' }
          $extra = Run-Godot '--headless --path Voxel-Lab --script res://test_leaf_support.gd' (Join-Path $testRoot 'test_leaf_support')
          if ($extra -notmatch 'LEAF SUPPORT OK') { throw 'Falhou: test_leaf_support.' }
          $extra = Run-Godot '--headless --path Voxel-Lab --script res://test_canopy_loot.gd' (Join-Path $testRoot 'test_canopy_loot')
          if ($extra -notmatch 'CANOPY LOOT OK') { throw 'Falhou: test_canopy_loot.' }
          $extra = Run-Godot '--headless --path Voxel-Lab --script res://test_lan_ground_drops.gd' (Join-Path $testRoot 'test_lan_ground_drops')
          if ($extra -notmatch 'LAN GROUND OK') { throw 'Falhou: test_lan_ground_drops.' }
          $extra = Run-Godot '--headless --path Voxel-Lab --script res://test_furnace_queue.gd' (Join-Path $testRoot 'test_furnace_queue')
          if ($extra -notmatch 'FURNACE ENGINE OK' -or $extra -notmatch 'FURNACE QUEUE UI OK') { throw 'Falhou: test_furnace_queue.' }
          $extra = Run-Godot '--headless --path Voxel-Lab --script res://test_furnace_style.gd' (Join-Path $testRoot 'test_furnace_style')
          if ($extra -notmatch 'FURNACE STYLE OK') { throw 'Falhou: test_furnace_style.' }
          $extra = Run-Godot '--headless --path Voxel-Lab --script res://test_chest_hollow.gd' (Join-Path $testRoot 'test_chest_hollow')
          if ($extra -notmatch 'CHEST HOLLOW OK') { throw 'Falhou: test_chest_hollow.' }
          $extra = Run-Godot '--headless --path Voxel-Lab --script res://test_chest_stack_ui.gd' (Join-Path $testRoot 'test_chest_stack_ui')
          if ($extra -notmatch 'CHEST STACK SOLO OK') { throw 'Falhou: test_chest_stack_ui.' }
          $extra = Run-Godot '--headless --path Voxel-Lab --script res://test_bucket_solo.gd' (Join-Path $testRoot 'test_bucket_solo')
          if ($extra -notmatch 'BUCKET SOLO OK') { throw 'Falhou: test_bucket_solo.' }
          $sand = Run-Godot '--headless --path Voxel-Lab --script res://test_sand_gravity.gd -- initial' (Join-Path $testRoot 'sand-solo')
          if ($sand -notmatch 'SAND SOLO OK') { throw 'Gravidade da areia solo falhou.' }
          $sand = Run-Godot '--headless --path Voxel-Lab --script res://test_sand_gravity.gd -- resume' (Join-Path $testRoot 'sand-solo')
          if ($sand -notmatch 'SAND SOLO RESUME OK') { throw 'Recuperacao da areia solo falhou.' }
          $sand = Run-Godot '--headless --path Voxel-Lab --script res://test_sand_budget.gd' (Join-Path $testRoot 'sand-budget')
          if ($sand -notmatch 'SAND BUDGET OK') { throw 'Limites da areia falharam.' }
          foreach ($phase in @('initial','resume')) {
            $hostJob = Start-Godot "--headless --path Voxel-Lab --script res://test_lan_sand_gravity.gd -- --lan-host-vilas 127.0.0.1 $phase" (Join-Path $testRoot 'sand-host')
            Start-Sleep -Seconds 6
            $guestA = Start-Godot "--headless --path Voxel-Lab --script res://test_lan_sand_gravity.gd -- --lan-join 127.0.0.1 $phase guard" (Join-Path $testRoot 'sand-guard')
            $guestB = Start-Godot "--headless --path Voxel-Lab --script res://test_lan_sand_gravity.gd -- --lan-join 127.0.0.1 $phase other" (Join-Path $testRoot 'sand-other')
            try {
              $h = Wait-Godot $hostJob
              $a = Wait-Godot $guestA
              $b = Wait-Godot $guestB
              if ($h -notmatch 'SAND LAN HOST OK' -or $a -notmatch 'SAND LAN GUEST OK guard' -or $b -notmatch 'SAND LAN GUEST OK other') { throw "Gravidade da areia LAN $phase falhou." }
            } finally {
              foreach ($task in @($hostJob,$guestA,$guestB)) { try { if (-not $task.Proc.HasExited) { $task.Proc.Kill() } } catch {} }
            }
          }
          $extra = Run-Godot '--headless --path Voxel-Lab --script res://test_craft_stacks.gd' (Join-Path $testRoot 'test_craft_stacks')
          if ($extra -notmatch 'CRAFT STACKS OK') { throw 'Falhou: test_craft_stacks.' }
          $extra = Run-Godot '--headless --path Voxel-Lab --script res://test_sapling_visual.gd' (Join-Path $testRoot 'test_sapling_visual')
          if ($extra -notmatch 'SAPLING VISUAL OK') { throw 'Falhou: test_sapling_visual.' }
          $extra = Run-Godot '--headless --path Voxel-Lab --script res://test_wheat_style.gd' (Join-Path $testRoot 'test_wheat_style')
          if ($extra -notmatch 'WHEAT STYLE OK') { throw 'Falhou: test_wheat_style.' }
          $extra = Run-Godot '--headless --path Voxel-Lab --script res://test_tree_sapling_quota.gd' (Join-Path $testRoot 'test_tree_sapling_quota')
          if ($extra -notmatch 'SAPLING QUOTA SOLO OK') { throw 'Falhou: test_tree_sapling_quota.' }
          $extra = Run-Godot '--headless --path Voxel-Lab --script res://test_tree_sapling_lan.gd' (Join-Path $testRoot 'test_tree_sapling_lan')
          if ($extra -notmatch 'SAPLING QUOTA LAN OK') { throw 'Falhou: test_tree_sapling_lan.' }
          $extra = Run-Godot '--headless --path Voxel-Lab --script res://test_inventory_fall.gd' (Join-Path $testRoot 'test_inventory_fall')
          if ($extra -notmatch 'INVENTORY FALL OK') { throw 'Falhou: test_inventory_fall.' }
          $extra = Run-Godot '--headless --path Voxel-Lab --script res://test_torch_recipe.gd' (Join-Path $testRoot 'test_torch_recipe')
          if ($extra -notmatch 'TORCH RECIPE OK') { throw 'Falhou: test_torch_recipe.' }
          $extra = Run-Godot '--headless --path Voxel-Lab --script res://test_furnace_lan_queue.gd' (Join-Path $testRoot 'test_furnace_lan_queue')
          if ($extra -notmatch 'FURNACE ENET QUEUE OK') { throw 'Falhou: test_furnace_lan_queue.' }
          $extra = Run-Godot '--headless --path Voxel-Lab --script res://test_lan_oxygen.gd' (Join-Path $testRoot 'test_lan_oxygen')
          if ($extra -notmatch 'LAN OXYGEN OK') { throw 'Falhou: test_lan_oxygen.' }
          $extra = Run-Godot '--headless --path Voxel-Lab --script res://test_lan_hunger.gd' (Join-Path $testRoot 'test_lan_hunger')
          if ($extra -notmatch 'LAN HUNGER OK') { throw 'Falhou: test_lan_hunger.' }
          $extra = Run-Godot '--headless --path Voxel-Lab --script res://test_regeneration_solo.gd' (Join-Path $testRoot 'regeneration-solo')
          if ($extra -notmatch 'SOLO REGEN OK') { throw 'Regeneracao solo falhou.' }
          $extra = Run-Godot '--headless --path Voxel-Lab --script res://test_lan_crouch.gd' (Join-Path $testRoot 'test_lan_crouch')
          if ($extra -notmatch 'CROUCH SOLO OK') { throw 'Falhou: test_lan_crouch.' }
          $extra = Run-Godot '--headless --path Voxel-Lab --script res://test_wheat_harvest.gd' (Join-Path $testRoot 'test_wheat_harvest')
          if ($extra -notmatch 'WHEAT HARVEST OK') { throw 'Falhou: test_wheat_harvest.' }
          $extra = Run-Godot '--headless --path Voxel-Lab --script res://test_wait_status.gd -- --lan-join 127.0.0.1' (Join-Path $testRoot 'test_wait_status')
          if ($extra -notmatch 'WAIT STATUS OK') { throw 'Falhou: test_wait_status.' }
          $extra = Run-Godot '--headless --path Voxel-Lab --script res://test_chest_orientation.gd' (Join-Path $testRoot 'test_chest_orientation')
          if ($extra -notmatch 'CHEST SOLO OK') { throw 'Falhou: test_chest_orientation.' }
          $extra = Run-Godot '--headless --path Voxel-Lab --script res://test_torch_mounts.gd' (Join-Path $testRoot 'test_torch_mounts')
          if ($extra -notmatch 'TORCH SOLO OK') { throw 'Falhou: test_torch_mounts.' }
          $extra = Run-Godot '--headless --path Voxel-Lab --script res://test_double_doors.gd' (Join-Path $testRoot 'test_double_doors')
          if ($extra -notmatch 'DOUBLE DOOR SOLO OK') { throw 'Falhou: test_double_doors.' }
          $extra = Run-Godot '--headless --path Voxel-Lab --script res://test_lan_empty_hand.gd' (Join-Path $testRoot 'test_lan_empty_hand')
          if ($extra -notmatch 'LAN EMPTY HAND OK') { throw 'Falhou: test_lan_empty_hand.' }
          $roofInverted = Run-Godot '--headless --path Voxel-Lab --script res://test_roof_inverted.gd' (Join-Path $testRoot 'roof-inverted')
          if ($roofInverted -notmatch 'ROOF INVERT errors=0') { throw 'Telhado invertido falhou.' }
          $lanRules = Run-Godot '--headless --path Voxel-Lab --script res://test_lan_admin_rules.gd' (Join-Path $testRoot 'lan-admin-rules')
          if ($lanRules -notmatch 'RULES TEST ERRORS 0') { throw 'Regras administrativas LAN falharam.' }
          $sleepCount = Run-Godot '--headless --path Voxel-Lab --script res://test_lan_sleep_count.gd' (Join-Path $testRoot 'lan-sleep-count')
          if ($sleepCount -notmatch 'SLEEP COUNT errors=0') { throw 'Contador de sono LAN falhou.' }
          $placementGuard = Run-Godot '--headless --path Voxel-Lab --script res://test_placement_guard.gd' (Join-Path $testRoot 'placement-guard')
          if ($placementGuard -notmatch 'PLACE ERRORS 0') { throw 'Protecao de colocacao falhou.' }
          $updaterTarget = Run-Godot '--headless --path Voxel-Lab --script res://test_updater_target.gd' (Join-Path $testRoot 'updater-target')
          if ($updaterTarget -notmatch 'UPDATER TARGET TEST errors=0') { throw 'Versao alvo do atualizador falhou.' }
          $rabbits = Run-Godot '--headless --path Voxel-Lab --script res://test_rabbit_breeding.gd' (Join-Path $testRoot 'rabbit-family')
          if ($rabbits -notmatch 'RABBIT FAMILY ERRORS 0') { throw 'Familia de coelhos falhou.' }
