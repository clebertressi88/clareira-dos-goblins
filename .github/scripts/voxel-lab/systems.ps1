          $trees = Run-Godot '--headless --path Voxel-Lab --script res://test_tree_soil_profile.gd' (Join-Path $testRoot 'tree-soil-profile')
          if ($trees -notmatch 'TREE SOIL totals.*errors=0') { throw 'Arvores e solo do perfil 7 falharam.' }
          $glassShatter = Run-Godot '--headless --path Voxel-Lab --script res://test_glass_shatter.gd' (Join-Path $testRoot 'glass-shatter')
          if ($glassShatter -notmatch 'GLASS SHATTER ERRORS 0') { throw 'Vidro estilhacado falhou.' }
          $rabbitRug = Run-Godot '--headless --path Voxel-Lab --script res://test_rabbit_rug.gd' (Join-Path $testRoot 'rabbit-rug')
          if ($rabbitRug -notmatch 'RUG ERRORS 0') { throw 'Tapete de coelho, colocacao, suporte e persistencia LAN falharam.' }
          $recipeParity = Run-Godot '--headless --path Voxel-Lab --script res://test_recipe_parity.gd' (Join-Path $testRoot 'recipe-parity')
          if ($recipeParity -notmatch 'RECIPE PARITY total catalog entries 61, errors 0') { throw 'Paridade de todas as receitas solo e LAN falhou.' }
          $bowLan = Run-Godot '--headless --path Voxel-Lab --script res://test_bow_lan.gd' (Join-Path $testRoot 'bow-lan')
          if ($bowLan -notmatch 'BOW LAN ERRORS 0') { throw 'Arco, flechas e escudo em combate LAN falharam.' }
          $shieldLan = Run-Godot '--headless --path Voxel-Lab --script res://test_lan_shield.gd' (Join-Path $testRoot 'shield-lan')
          if ($shieldLan -notmatch 'LAN SHIELD TEST errors=0') { throw 'Escudo LAN e durabilidade falharam.' }
          $recipeStructures = Run-Godot '--headless --path Voxel-Lab --script res://test_recipe_structures.gd' (Join-Path $testRoot 'recipe-structures')
          if ($recipeStructures -notmatch 'RECIPE STRUCTURES ERRORS 0') { throw 'Escadas, degraus e persistencia LAN falharam.' }
          $lanSwords = Run-Godot '--headless --path Voxel-Lab --script res://test_lan_swords.gd' (Join-Path $testRoot 'lan-swords')
          if ($lanSwords -notmatch 'LAN SWORDS TEST errors=0') { throw 'Espadas LAN falharam.' }
          $ironArmor = Run-Godot '--headless --path Voxel-Lab --script res://test_iron_armor_lan.gd' (Join-Path $testRoot 'iron-armor')
          if ($ironArmor -notmatch 'IRON ARMOR ERRORS 0') { throw 'Armadura de ferro LAN, desgaste e persistencia falharam.' }
          $inventoryLayout = Run-Godot '--headless --path Voxel-Lab --script res://test_inventory_layout_equipment.gd' (Join-Path $testRoot 'inventory-layout-equipment')
          if ($inventoryLayout -notmatch 'INVENTORY LAYOUT ERRORS 0') { throw 'Layout, interacao de armadura e fonte exata falharam.' }
          $protectionHud = Run-Godot '--headless --path Voxel-Lab --script res://test_protection_hud.gd' (Join-Path $testRoot 'protection-hud')
          if ($protectionHud -notmatch 'PROTECTION HUD ERRORS 0') { throw 'Indicador percentual de armadura e dano real falhou.' }
          $armorInput = Run-Godot '--headless --path Voxel-Lab --script res://test_world_armor_input.gd' (Join-Path $testRoot 'world-armor-input')
          if ($armorInput -notmatch 'WORLD ARMOR ERRORS 0') { throw 'Clique no mundo, descarte e armadura equipada falharam.' }
          $nonStackable = Run-Godot '--headless --path Voxel-Lab --script res://test_nonstackable_items.gd' (Join-Path $testRoot 'nonstackable-items')
          if ($nonStackable -notmatch 'NONSTACKABLE ERRORS 0') { throw 'Ferramentas e armaduras individuais, descarte e migracao de pilhas falharam.' }
          $foodAnimation = Run-Godot '--headless --path Voxel-Lab --script res://test_food_animation.gd' (Join-Path $testRoot 'food-animation')
          if ($foodAnimation -notmatch 'FOOD ANIMATION ERRORS 0') { throw 'Animacao e som de alimento confirmado falharam.' }
          $originalSfx = Run-Godot '--headless --path Voxel-Lab --script res://test_original_sfx.gd' (Join-Path $testRoot 'original-sfx')
          if ($originalSfx -notmatch 'ORIGINAL SFX ERRORS 0') { throw 'Sons originais, variacao e autoridade falharam.' }
          $wallSign = Run-Godot '--headless --path Voxel-Lab --script res://test_wall_sign.gd' (Join-Path $testRoot 'wall-sign')
          if ($wallSign -notmatch 'WALL SIGN ERRORS 0') { throw 'Placa lateral, montagem e persistencia falharam.' }
          $roofContinuity = Run-Godot '--headless --path Voxel-Lab --script res://test_roof_continuity.gd' (Join-Path $testRoot 'roof-continuity')
          if ($roofContinuity -notmatch 'ROOF CONTINUITY errors=0') { throw 'Continuidade de malha de telhado falhou.' }
          $handWall = Run-Godot '--headless --path Voxel-Lab --script res://test_hand_wall.gd' (Join-Path $testRoot 'hand-wall')
          if ($handWall -notmatch 'HAND WALL ERRORS 0') { throw 'Mao e ferramenta perto de parede, colisoes parciais e LAN falharam.' }
          $saplingClock = Run-Godot '--headless --path Voxel-Lab --script res://test_lan_sapling_clock.gd' (Join-Path $testRoot 'lan-sapling-clock')
          if ($saplingClock -notmatch 'SAPLING CLOCK OK') { throw 'Relogio real de mudas LAN falhou.' }
          $villageRoofs = Run-Godot '--headless --path Voxel-Lab --script res://test_village_roofs.gd' (Join-Path $testRoot 'village-roofs')
          if ($villageRoofs -notmatch 'VILLAGE ROOF ERRORS 0') { throw 'Telhados naturais e variantes de vilas falharam.' }
          foreach ($terrain in @('v2','v3')) {
            $meshCache = Run-Godot "--headless --path Voxel-Lab --script res://test_mesh_slice_cache.gd -- --world-seed-$terrain 324553" (Join-Path $testRoot "mesh-slice-cache-$terrain")
            if ($meshCache -notmatch 'MESH CACHE TEST ERRORS 0') { throw "Paridade do cache de malha $terrain falhou." }
          }
          foreach ($phase in @('fresh','resume')) {
            $treeReady = Join-Path $env:GITHUB_WORKSPACE "Voxel-Lab/.godot/tree-soil-ready-$phase"
            Remove-Item -LiteralPath $treeReady -Force -ErrorAction SilentlyContinue
            $hostJob = Start-Godot "--headless --path Voxel-Lab --script res://test_tree_soil_lan.gd -- --lan-host-seed-v3 127.0.0.1 324553 $phase" (Join-Path $testRoot 'tree-soil-lan-host')
            $guestJob = $null
            try {
              $deadline = (Get-Date).AddSeconds(90)
              while (-not (Test-Path -LiteralPath $treeReady)) {
                if ($hostJob.Proc.HasExited) { $null = Wait-Godot $hostJob; throw 'Host perfil 7 encerrou antes de preparar o mundo.' }
                if ((Get-Date) -ge $deadline) { throw 'Host perfil 7 nao preparou o mundo a tempo.' }
                Start-Sleep -Milliseconds 250
              }
              $guestJob = Start-Godot "--headless --path Voxel-Lab --script res://test_tree_soil_lan.gd -- --lan-join 127.0.0.1 nome=TreeTest $phase" (Join-Path $testRoot 'tree-soil-lan-guest')
              $h = Wait-Godot $hostJob
              $g = Wait-Godot $guestJob
              if ($h -notmatch 'TREE ROOT LAN HOST OK' -or $g -notmatch 'TREE ROOT LAN GUEST OK') { throw "Perfil 7 LAN $phase falhou." }
              $hf = [regex]::Match($h,'TREE ROOT LAN FINGERPRINT (-?\d+) root=(.*?) soil=\d+ world=([a-f0-9]+)')
              $gf = [regex]::Match($g,'TREE ROOT LAN FINGERPRINT (-?\d+) root=(.*?) soil=\d+ world=([a-f0-9]+)')
              if (-not $hf.Success -or -not $gf.Success -or $hf.Groups[1].Value -ne $gf.Groups[1].Value -or $hf.Groups[2].Value -ne $gf.Groups[2].Value -or $hf.Groups[3].Value -ne $gf.Groups[3].Value) { throw 'Terreno, raiz ou identidade do perfil 7 divergiu.' }
            } finally {
              foreach ($task in @($hostJob,$guestJob)) { try { if ($null -ne $task -and -not $task.Proc.HasExited) { $task.Proc.Kill() } } catch {} }
            }
          }
          foreach ($phase in @('fresh','resume')) {
            $villageReady = Join-Path $env:GITHUB_WORKSPACE "Voxel-Lab/.godot/village-roof-$phase-ready"
            foreach ($stage in @('ready','guest-seen','broken')) {
              Remove-Item -LiteralPath (Join-Path $env:GITHUB_WORKSPACE "Voxel-Lab/.godot/village-roof-$phase-$stage") -Force -ErrorAction SilentlyContinue
            }
            $hostJob = Start-Godot "--headless --path Voxel-Lab --script res://test_village_roofs_lan.gd -- --lan-host-seed-v4 127.0.0.1 324553 $phase" (Join-Path $testRoot 'village-roof-host')
            $guestJob = $null
            try {
              $deadline = (Get-Date).AddSeconds(90)
              while (-not (Test-Path -LiteralPath $villageReady)) {
                if ($hostJob.Proc.HasExited) { $null = Wait-Godot $hostJob; throw 'Host perfil 8 encerrou antes da vila estar pronta.' }
                if ((Get-Date) -ge $deadline) { throw 'Host perfil 8 nao ficou pronto a tempo.' }
                Start-Sleep -Milliseconds 250
              }
              $guestJob = Start-Godot "--headless --path Voxel-Lab --script res://test_village_roofs_lan.gd -- --lan-join 127.0.0.1 $phase" (Join-Path $testRoot 'village-roof-guest')
              $h = Wait-Godot $hostJob
              $g = Wait-Godot $guestJob
              if ($h -notmatch 'VILLAGE ROOF LAN HOST OK' -or $g -notmatch 'VILLAGE ROOF LAN GUEST OK') { throw "Perfil 8 LAN $phase falhou." }
              $hf = [regex]::Match($h,'VILLAGE ROOF LAN FINGERPRINT (.+)')
              $gf = [regex]::Match($g,'VILLAGE ROOF LAN FINGERPRINT (.+)')
              if (-not $hf.Success -or -not $gf.Success -or $hf.Groups[1].Value.Trim() -ne $gf.Groups[1].Value.Trim()) { throw 'Vila, telhados ou identidade do perfil 8 divergiram.' }
            } finally {
              foreach ($task in @($hostJob,$guestJob)) { try { if ($null -ne $task -and -not $task.Proc.HasExited) { $task.Proc.Kill() } } catch {} }
            }
          }
          $water = Run-Godot '--headless --path Voxel-Lab --script res://test_distributed_water.gd' (Join-Path $testRoot 'distributed-water')
          if ($water -notmatch 'DISTRIBUTED WATER TEST errors=0') { throw 'Agua distribuida por regioes falhou.' }
          $waterFingerprint = $null
          foreach ($phase in @('fresh','resume')) {
            $waterReady = Join-Path $env:GITHUB_WORKSPACE "Voxel-Lab/.godot/distributed-water-ready-$phase"
            Remove-Item -LiteralPath $waterReady -Force -ErrorAction SilentlyContinue
            $hostJob = Start-Godot "--headless --path Voxel-Lab --script res://test_distributed_water_lan.gd -- --lan-host-seed-v5 127.0.0.1 1705441059 $phase" (Join-Path $testRoot 'distributed-water-host')
            $guestJob = $null
            try {
              $deadline = (Get-Date).AddSeconds(90)
              while (-not (Test-Path -LiteralPath $waterReady)) {
                if ($hostJob.Proc.HasExited) { $null = Wait-Godot $hostJob; throw 'Host perfil 9 encerrou antes de preparar a agua.' }
                if ((Get-Date) -ge $deadline) { throw 'Host perfil 9 nao ficou pronto a tempo.' }
                Start-Sleep -Milliseconds 250
              }
              $guestJob = Start-Godot "--headless --path Voxel-Lab --script res://test_distributed_water_lan.gd -- --lan-join 127.0.0.1 $phase" (Join-Path $testRoot 'distributed-water-guest')
              $h = Wait-Godot $hostJob
              $g = Wait-Godot $guestJob
              if ($h -notmatch 'DISTRIBUTED LAN HOST OK' -or $g -notmatch 'DISTRIBUTED LAN GUEST OK') { throw "Perfil 9 LAN $phase falhou." }
              $hf = [regex]::Match($h,'DISTRIBUTED LAN FINGERPRINT (-?\d+) world=([a-f0-9]+) source=(.+)')
              $gf = [regex]::Match($g,'DISTRIBUTED LAN FINGERPRINT (-?\d+) world=([a-f0-9]+) source=(.+)')
              if (-not $hf.Success -or -not $gf.Success -or $hf.Value.Trim() -ne $gf.Value.Trim()) { throw 'Agua, fonte ou identidade do perfil 9 divergiu.' }
              if ($null -ne $waterFingerprint -and $waterFingerprint -ne $hf.Value.Trim()) { throw 'Perfil 9 mudou ao reabrir.' }
              $waterFingerprint = $hf.Value.Trim()
            } finally {
              foreach ($task in @($hostJob,$guestJob)) { try { if ($null -ne $task -and -not $task.Proc.HasExited) { $task.Proc.Kill() } } catch {} }
            }
          }
          $species = Run-Godot '--headless --path Voxel-Lab --script res://test_tree_species.gd' (Join-Path $testRoot 'tree-species')
          if ($species -notmatch 'TREE SPECIES ERRORS 0') { throw 'Especies de arvores, solo, sementes e brotos falharam.' }
          $speciesSolo = Run-Godot '--headless --path Voxel-Lab --script res://test_tree_species_solo.gd -- --world-seed-v6 324553' (Join-Path $testRoot 'tree-species-solo')
          if ($speciesSolo -notmatch 'TREE SPECIES SOLO ERRORS 0') { throw 'Plantio, save e derrubada tipada solo falharam.' }
          $registry = Run-Godot '--headless --path Voxel-Lab --script res://test_wood_registry.gd' (Join-Path $testRoot 'wood-registry')
          if ($registry -notmatch 'WOOD REGISTRY ERRORS 0' -or ([regex]::Matches($registry,'WOOD REGISTRY OK:')).Count -ne 83) { throw 'Registro de madeiras, portas, fornos e colocacao falhou.' }
          $speciesFingerprint = $null
          foreach ($phase in @('fresh','resume')) {
            $speciesReady = Join-Path $env:GITHUB_WORKSPACE "Voxel-Lab/.godot/species-lan-ready-$phase"
            Remove-Item -LiteralPath $speciesReady -Force -ErrorAction SilentlyContinue
            $hostJob = Start-Godot "--headless --path Voxel-Lab --script res://test_tree_species_lan.gd -- --lan-host-seed-v6 127.0.0.1 324553 $phase" (Join-Path $testRoot 'tree-species-host')
            $guestJob = $null
            try {
              $deadline = (Get-Date).AddSeconds(90)
              while (-not (Test-Path -LiteralPath $speciesReady)) {
                if ($hostJob.Proc.HasExited) { $null = Wait-Godot $hostJob; throw 'Host perfil 10 encerrou antes do plantio.' }
                if ((Get-Date) -ge $deadline) { throw 'Host perfil 10 nao ficou pronto a tempo.' }
                Start-Sleep -Milliseconds 250
              }
              $guestJob = Start-Godot "--headless --path Voxel-Lab --script res://test_tree_species_lan.gd -- --lan-join 127.0.0.1 $phase" (Join-Path $testRoot 'tree-species-guest')
              $h = Wait-Godot $hostJob
              $g = Wait-Godot $guestJob
              if ($h -notmatch 'TREE SPECIES LAN HOST OK' -or $g -notmatch 'TREE SPECIES LAN GUEST OK') { throw "Perfil 10 LAN $phase falhou." }
              $hf = [regex]::Match($h,'SPECIES LAN FINGERPRINT (-?\d+) world=([a-f0-9]+)')
              $gf = [regex]::Match($g,'SPECIES LAN FINGERPRINT (-?\d+) world=([a-f0-9]+)')
              if (-not $hf.Success -or -not $gf.Success -or $hf.Value.Trim() -ne $gf.Value.Trim()) { throw 'Arvores ou identidade do perfil 10 divergiram.' }
              if ($null -ne $speciesFingerprint -and $speciesFingerprint -ne $hf.Value.Trim()) { throw 'Perfil 10 mudou ao reabrir.' }
              $speciesFingerprint = $hf.Value.Trim()
            } finally {
              foreach ($task in @($hostJob,$guestJob)) { try { if ($null -ne $task -and -not $task.Proc.HasExited) { $task.Proc.Kill() } } catch {} }
            }
          }
