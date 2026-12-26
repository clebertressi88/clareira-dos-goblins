          $extra = Run-Godot '--headless --path Voxel-Lab --script res://test_cavern_v2.gd' (Join-Path $testRoot 'test_cavern_v2')
          if ($extra -notmatch 'CAVERN V2 OK') { throw 'Falhou: test_cavern_v2.' }
          $extra = Run-Godot '--headless --path Voxel-Lab --script res://test_cavern_lan_guards.gd' (Join-Path $testRoot 'test_cavern_lan_guards')
          if ($extra -notmatch 'CAVERN LAN GUARDS OK') { throw 'Falhou: test_cavern_lan_guards.' }
          $extra = Run-Godot '--headless --path Voxel-Lab --script res://test_cavern_v2_entry.gd -- --cavernas-v2' (Join-Path $testRoot 'test_cavern_v2_entry')
          if ($extra -notmatch 'CAVERN V2 ENTRY OK') { throw 'Falhou: test_cavern_v2_entry.' }
          $lan = Run-Godot '--headless --path Voxel-Lab --script res://test_lan.gd' (Join-Path $testRoot 'lan-unit')
          if ($lan -notmatch 'LAN OK' -or $lan -notmatch 'LAN TOOLS OK') { throw 'Teste LAN nao passou.' }
          $lanCapacity = Run-Godot '--headless --path Voxel-Lab --script res://test_lan_capacity.gd' (Join-Path $testRoot 'lan-capacity')
          if ($lanCapacity -notmatch 'LAN TOOLS CAPACITY OK' -or $lanCapacity -notmatch 'LAN SIGN OK' -or $lanCapacity -notmatch 'LAN ROOF SLAB OK' -or $lanCapacity -notmatch 'LAN GLASS OK' -or $lanCapacity -notmatch 'LAN FURNACE ORE OK' -or $lanCapacity -notmatch 'LAN CHEST OK' -or $lanCapacity -notmatch 'LAN DOOR GATE OK' -or $lanCapacity -notmatch 'LAN CONSTRUCTION OK' -or $lanCapacity -notmatch 'LAN CAPACITY OK') { throw 'Capacidade de oito jogadores falhou.' }
          $menuProfile = Join-Path $testRoot 'main-menu-solo'
          $menuSolo = Run-Godot '--headless --path Voxel-Lab --script res://test_main_menu_flow.gd' $menuProfile
          if ($menuSolo -notmatch 'MAIN MENU SOLO errors=0') { throw 'Menu inicial, retorno e save solo falharam.' }
          $menuReopen = Run-Godot '--headless --path Voxel-Lab --script res://test_main_menu_flow.gd -- reopen-case' $menuProfile
          if ($menuReopen -notmatch 'MAIN MENU REOPEN errors=0') { throw 'Reabertura e renomeacao no menu falharam.' }
          foreach ($marker in @('main-menu-ready-1','main-menu-ready-2','main-menu-guest-rejoined')) {
            Remove-Item -LiteralPath (Join-Path $env:GITHUB_WORKSPACE "Voxel-Lab/.godot/$marker") -Force -ErrorAction SilentlyContinue
          }
          $hostJob = Start-Godot '--headless --path Voxel-Lab --script res://test_main_menu_flow.gd -- host-case' (Join-Path $testRoot 'main-menu-host')
          try {
            $menuReady = Join-Path $env:GITHUB_WORKSPACE 'Voxel-Lab/.godot/main-menu-ready-1'
            $deadline = (Get-Date).AddSeconds(90)
            while (-not (Test-Path -LiteralPath $menuReady)) {
              if ($hostJob.Proc.HasExited) { $null = Wait-Godot $hostJob; throw 'Host menu encerrou antes de abrir.' }
              if ((Get-Date) -ge $deadline) { throw 'Host menu nao abriu a tempo.' }
              Start-Sleep -Milliseconds 250
            }
            $guestJob = Start-Godot '--headless --path Voxel-Lab --script res://test_main_menu_flow.gd -- guest-case' (Join-Path $testRoot 'main-menu-guest')
            try {
              $h = Wait-Godot $hostJob
              $g = Wait-Godot $guestJob
              if ($h -notmatch 'MAIN MENU HOST errors=0' -or $g -notmatch 'MAIN MENU GUEST errors=0') { throw 'Menu LAN, retorno, reentrada e salvamento falharam.' }
            } finally { try { if (-not $guestJob.Proc.HasExited) { $guestJob.Proc.Kill() } } catch {} }
          } finally { try { if (-not $hostJob.Proc.HasExited) { $hostJob.Proc.Kill() } } catch {} }
          $lanMenu = Run-Godot '--headless --path Voxel-Lab --script res://test_lan_menu.gd' (Join-Path $testRoot 'lan-menu')
          if ($lanMenu -notmatch 'LAN MENU OK') { throw 'Menu e busca de LAN falharam.' }
          $creatures = Run-Godot '--headless --path Voxel-Lab --script res://test_creature_behavior.gd' (Join-Path $testRoot 'creatures')
          if ($creatures -notmatch 'CREATURE DRIVE OK') { throw 'Teste de comportamento das criaturas nao passou.' }
          $wolves = Run-Godot '--headless --path Voxel-Lab --script res://test_wolf_terrain.gd' (Join-Path $testRoot 'wolf-terrain')
          if ($wolves -notmatch 'WOLF TERRAIN OK') { throw 'Teste de terreno dos lobos nao passou.' }
          $wolves = Run-Godot '--headless --path Voxel-Lab --script res://test_wolf_population.gd' (Join-Path $testRoot 'wolf-population')
          if ($wolves -notmatch 'WOLF POPULATION OK') { throw 'Teste de populacao dos lobos nao passou.' }
          $wolfVisual = Run-Godot '--headless --path Voxel-Lab --script res://test_wolf_visual.gd' (Join-Path $testRoot 'wolf-visual')
          if ($wolfVisual -notmatch 'WOLF VISUAL ERRORS 0') { throw 'Visual e comportamento do lobo falharam.' }
          $windowDoor = Run-Godot '--headless --path Voxel-Lab --script res://test_window_door.gd' (Join-Path $testRoot 'window-door')
          if ($windowDoor -notmatch 'WINDOW DOOR ERRORS 0') { throw 'Porta de madeira com janela falhou.' }
          $adminTpName = Run-Godot '--headless --path Voxel-Lab --script res://test_admin_tp_name.gd' (Join-Path $testRoot 'admin-tp-name')
          if ($adminTpName -notmatch 'ADMIN TP NAME TEST errors=0') { throw 'Nome de jogador e teleporte administrativo falharam.' }
          $worldNameProfile = Join-Path $testRoot 'world-names-solo'
          $worldNames = Run-Godot '--headless --path Voxel-Lab --script res://test_world_names.gd' $worldNameProfile
          if ($worldNames -notmatch 'WORLD NAME SOLO errors=0') { throw 'Nomes locais de mapas falharam.' }
          $worldReopen = Run-Godot '--headless --path Voxel-Lab --script res://test_world_names.gd -- --names-reopen' $worldNameProfile
          if ($worldReopen -notmatch 'WORLD NAME REOPEN errors=0') { throw 'Reabertura de mapa nomeado falhou.' }
          foreach ($stage in @(1,2)) {
            Remove-Item -LiteralPath (Join-Path $env:GITHUB_WORKSPACE "Voxel-Lab/.godot/world-name-ready-$stage") -Force -ErrorAction SilentlyContinue
          }
          $hostJob = Start-Godot '--headless --path Voxel-Lab --script res://test_world_names.gd -- --names-host' (Join-Path $testRoot 'world-names-host')
          try {
            foreach ($stage in @(1,2)) {
              $worldReady = Join-Path $env:GITHUB_WORKSPACE "Voxel-Lab/.godot/world-name-ready-$stage"
              $deadline = (Get-Date).AddSeconds(90)
              while (-not (Test-Path -LiteralPath $worldReady)) {
                if ($hostJob.Proc.HasExited) { $null = Wait-Godot $hostJob; throw 'Host encerrou antes de abrir o mapa nomeado.' }
                if ((Get-Date) -ge $deadline) { throw 'Host nao abriu o mapa nomeado a tempo.' }
                Start-Sleep -Milliseconds 250
              }
              $resume = if ($stage -eq 2) { 'resume' } else { '' }
              $guestJob = Start-Godot "--headless --path Voxel-Lab --script res://test_world_names.gd -- --lan-join 127.0.0.1 $resume" (Join-Path $testRoot 'world-names-guest')
              try {
                $g = Wait-Godot $guestJob
                if ($g -notmatch 'WORLD NAME LAN GUEST errors=0') { throw "Convidado mapa nomeado etapa $stage falhou." }
              } finally { try { if (-not $guestJob.Proc.HasExited) { $guestJob.Proc.Kill() } } catch {} }
            }
            $h = Wait-Godot $hostJob
            if ($h -notmatch 'WORLD NAME LAN HOST errors=0') { throw 'Anfitriao mapa nomeado falhou.' }
          } finally { try { if (-not $hostJob.Proc.HasExited) { $hostJob.Proc.Kill() } } catch {} }
          $goblinWater = Run-Godot '--headless --path Voxel-Lab --script res://test_goblin_water.gd' (Join-Path $testRoot 'goblin-water')
          if ($goblinWater -notmatch 'GOBLIN WATER OK') { throw 'Teste de nado do goblin nao passou.' }
          $ecology = Run-Godot '--headless --path Voxel-Lab --script res://test_goblin_ecology.gd' (Join-Path $testRoot 'goblin-ecology')
          if ($ecology -notmatch 'GOBLIN ECOLOGY OK') { throw 'Teste da ecologia nao passou.' }
          $sword = Run-Godot '--headless --path Voxel-Lab --script res://test_sword_mining.gd' (Join-Path $testRoot 'sword-mining-solo')
          if ($sword -notmatch 'SWORD MINING OK SOLO') { throw 'Espada minerou em modo solo.' }
          $sword = Run-Godot '--headless --path Voxel-Lab --script res://test_sword_mining.gd -- --lan-host 127.0.0.1' (Join-Path $testRoot 'sword-mining-host')
          if ($sword -notmatch 'SWORD MINING OK HOST') { throw 'Espada minerou no anfitriao.' }
          $capacity = Run-Godot '--headless --path Voxel-Lab --script res://test_inventory_capacity.gd' (Join-Path $testRoot 'inventory-capacity')
          if ($capacity -notmatch 'INVENTORY CAPACITY.*errors=0') { throw 'Limite da mochila falhou.' }

          $bed = Run-Godot '--headless --path Voxel-Lab --script res://test_bed_drive.gd' (Join-Path $testRoot 'bed')
          if ($bed -notmatch 'BED DRIVE OK') { throw 'Interacao com cama falhou.' }
          $biomes = Run-Godot '--headless --path Voxel-Lab --script res://test_biome_drive.gd -- --biomas' (Join-Path $testRoot 'biomes')
          if ($biomes -notmatch 'BIOME DRIVE OK') { throw 'Isolamento de biomas falhou.' }
          foreach ($phase in @('phase1','phase2')) {
            $hostJob = Start-Godot "--headless --path Voxel-Lab --script res://test_lan_restart.gd -- --lan-host 127.0.0.1 $phase" (Join-Path $testRoot 'host')
            Start-Sleep -Seconds 2
            $guestJob = Start-Godot "--headless --path Voxel-Lab --script res://test_lan_restart.gd -- --lan-join 127.0.0.1 $phase" (Join-Path $testRoot 'guest')
            try {
              $h = Wait-Godot $hostJob
              $g = Wait-Godot $guestJob
              if ($h -notmatch 'LAN RESTART OK' -or $g -notmatch 'LAN RESTART OK') { throw 'Teste persistente LAN falhou.' }
              if ($phase -eq 'phase1' -and $h -notmatch 'LAN TOOLS SCENE OK') { throw 'Teste de ferramenta no mundo real falhou.' }
              if ($phase -eq 'phase2' -and ($h -notmatch 'LAN TOOLS RESTART OK' -or $g -notmatch 'LAN TOOLS RESTART OK')) { throw 'Teste de durabilidade persistente falhou.' }
            } finally {
              foreach ($task in @($hostJob,$guestJob)) { try { if (-not $task.Proc.HasExited) { $task.Proc.Kill() } } catch {} }
            }
          }
          foreach ($phase in @('first','restart')) {
            $hostJob = Start-Godot "--headless --path Voxel-Lab --script res://test_lan_leaves.gd -- --lan-host 127.0.0.1 $phase" (Join-Path $testRoot 'leaf-host')
            Start-Sleep -Seconds 2
            $guestJob = Start-Godot "--headless --path Voxel-Lab --script res://test_lan_leaves.gd -- --lan-join 127.0.0.1 $phase" (Join-Path $testRoot 'leaf-guest')
            try {
              $h = Wait-Godot $hostJob
              $g = Wait-Godot $guestJob
              $marker = if ($phase -eq 'restart') { 'LAN LEAVES RESTART OK' } else { 'LAN LEAVES OK' }
              if ($h -notmatch $marker -or $g -notmatch $marker) { throw 'Queda de folhas LAN falhou.' }
            } finally {
              foreach ($task in @($hostJob,$guestJob)) { try { if (-not $task.Proc.HasExited) { $task.Proc.Kill() } } catch {} }
            }
          }
          foreach ($phase in @('phase1','phase2')) {
            $hostJob = Start-Godot "--headless --path Voxel-Lab --script res://test_chest_orientation.gd -- --lan-host 127.0.0.1 $phase" (Join-Path $testRoot 'chest-host')
            Start-Sleep -Seconds 2
            $guestJob = Start-Godot "--headless --path Voxel-Lab --script res://test_chest_orientation.gd -- --lan-join 127.0.0.1 $phase" (Join-Path $testRoot 'chest-guest')
            try {
              $h = Wait-Godot $hostJob
              $g = Wait-Godot $guestJob
              if ($h -notmatch 'CHEST LAN OK' -or $g -notmatch 'CHEST LAN OK') { throw 'Orientacao do bau LAN falhou.' }
            } finally {
              foreach ($task in @($hostJob,$guestJob)) { try { if (-not $task.Proc.HasExited) { $task.Proc.Kill() } } catch {} }
            }
          }
          foreach ($phase in @('phase1','phase2')) {
            $hostJob = Start-Godot "--headless --path Voxel-Lab --script res://test_torch_mounts.gd -- --lan-host 127.0.0.1 $phase" (Join-Path $testRoot 'torch-host')
            Start-Sleep -Seconds 2
            $guestJob = Start-Godot "--headless --path Voxel-Lab --script res://test_torch_mounts.gd -- --lan-join 127.0.0.1 $phase" (Join-Path $testRoot 'torch-guest')
            try {
              $h = Wait-Godot $hostJob
              $g = Wait-Godot $guestJob
              if ($h -notmatch 'TORCH LAN OK' -or $g -notmatch 'TORCH LAN OK') { throw 'Montagem de tocha LAN falhou.' }
            } finally {
              foreach ($task in @($hostJob,$guestJob)) { try { if (-not $task.Proc.HasExited) { $task.Proc.Kill() } } catch {} }
            }
          }
          foreach ($phase in @('phase1','phase2')) {
            $hostJob = Start-Godot "--headless --path Voxel-Lab --script res://test_double_doors.gd -- --lan-host 127.0.0.1 $phase" (Join-Path $testRoot 'door-host')
            Start-Sleep -Seconds 2
            $guestJob = Start-Godot "--headless --path Voxel-Lab --script res://test_double_doors.gd -- --lan-join 127.0.0.1 $phase" (Join-Path $testRoot 'door-guest')
            try {
              $h = Wait-Godot $hostJob
              $g = Wait-Godot $guestJob
              if ($h -notmatch 'DOUBLE DOOR LAN OK' -or $g -notmatch 'DOUBLE DOOR LAN OK') { throw 'Portas duplas LAN falharam.' }
            } finally {
              foreach ($task in @($hostJob,$guestJob)) { try { if (-not $task.Proc.HasExited) { $task.Proc.Kill() } } catch {} }
            }
          }
          foreach ($phase in @('initial','resume')) {
            $hostJob = Start-Godot "--headless --path Voxel-Lab --script res://test_bucket_lan.gd -- --lan-host 127.0.0.1 $phase" (Join-Path $testRoot 'bucket-host')
            Start-Sleep -Seconds 2
            $guestJob = Start-Godot "--headless --path Voxel-Lab --script res://test_bucket_lan.gd -- --lan-join 127.0.0.1 $phase" (Join-Path $testRoot 'bucket-guest')
            try {
              $h = Wait-Godot $hostJob
              $g = Wait-Godot $guestJob
              if ($h -notmatch 'BUCKET HOST OK' -or $g -notmatch 'BUCKET GUEST OK') { throw 'Baldes LAN falharam.' }
            } finally {
              foreach ($task in @($hostJob,$guestJob)) { try { if (-not $task.Proc.HasExited) { $task.Proc.Kill() } } catch {} }
            }
          }
          foreach ($phase in @('initial','resume')) {
            $hostJob = Start-Godot "--headless --path Voxel-Lab --script res://test_lan_biomes.gd -- --lan-host-biomas 127.0.0.1 $phase" (Join-Path $testRoot 'biome-host')
            Start-Sleep -Seconds 2
            $guestJob = Start-Godot "--headless --path Voxel-Lab --script res://test_lan_biomes.gd -- --lan-join 127.0.0.1 $phase" (Join-Path $testRoot 'biome-guest')
            try {
              $h = Wait-Godot $hostJob
              $g = Wait-Godot $guestJob
              if ($h -notmatch 'BIOME LAN HOST OK' -or $g -notmatch 'BIOME LAN GUEST OK') { throw 'Biomas LAN falharam.' }
            } finally {
              foreach ($task in @($hostJob,$guestJob)) { try { if (-not $task.Proc.HasExited) { $task.Proc.Kill() } } catch {} }
            }
          }
          foreach ($phase in @('initial','resume')) {
            $hostJob = Start-Godot "--headless --path Voxel-Lab --script res://test_lan_biome_bucket.gd -- --lan-host-biomas 127.0.0.1 $phase" (Join-Path $testRoot 'biome-bucket-host')
            Start-Sleep -Seconds 2
            $guestJob = Start-Godot "--headless --path Voxel-Lab --script res://test_lan_biome_bucket.gd -- --lan-join 127.0.0.1 $phase" (Join-Path $testRoot 'biome-bucket-guest')
            try {
              $h = Wait-Godot $hostJob
              $g = Wait-Godot $guestJob
              if ($h -notmatch 'BIOME BUCKET HOST OK' -or $g -notmatch 'BIOME BUCKET GUEST OK') { throw 'Baldes nos biomas LAN falharam.' }
            } finally {
              foreach ($task in @($hostJob,$guestJob)) { try { if (-not $task.Proc.HasExited) { $task.Proc.Kill() } } catch {} }
            }
          }
          foreach ($phase in @('phase1','phase2')) {
            $hostJob = Start-Godot "--headless --path Voxel-Lab --script res://test_biome_sapling_quota.gd -- --lan-host-biomas 127.0.0.1 $phase" (Join-Path $testRoot 'biome-tree-host')
            Start-Sleep -Seconds 2
            $guestJob = Start-Godot "--headless --path Voxel-Lab --script res://test_biome_sapling_quota.gd -- --lan-join 127.0.0.1 $phase" (Join-Path $testRoot 'biome-tree-guest')
            try {
              $h = Wait-Godot $hostJob
              $g = Wait-Godot $guestJob
              if ($h -notmatch 'BIOME SAPLING OK' -or $g -notmatch 'BIOME SAPLING OK') { throw 'Mudas nos biomas LAN falharam.' }
            } finally {
              foreach ($task in @($hostJob,$guestJob)) { try { if (-not $task.Proc.HasExited) { $task.Proc.Kill() } } catch {} }
            }
          }
          foreach ($phase in @('guard','feet','escape','rollback')) {
            $hostJob = Start-Godot "--headless --path Voxel-Lab --script res://test_body_guard.gd -- --lan-host 127.0.0.1 $phase" (Join-Path $testRoot ('body-host-'+$phase))
            Start-Sleep -Seconds 2
            $guestJob = Start-Godot "--headless --path Voxel-Lab --script res://test_body_guard.gd -- --lan-join 127.0.0.1 $phase" (Join-Path $testRoot ('body-guest-'+$phase))
            try {
              $h = Wait-Godot $hostJob
              $g = Wait-Godot $guestJob
              if ($h -notmatch 'BODY GUARD OK' -or $g -notmatch 'BODY GUARD OK') { throw 'Protecao de jogadores LAN falhou.' }
            } finally {
              foreach ($task in @($hostJob,$guestJob)) { try { if (-not $task.Proc.HasExited) { $task.Proc.Kill() } } catch {} }
            }
          }
          $hostJob = Start-Godot '--headless --path Voxel-Lab --script res://test_lan_chest_views.gd -- --lan-host 127.0.0.1' (Join-Path $testRoot 'view-host')
          Start-Sleep -Seconds 2
          $guestJob = Start-Godot '--headless --path Voxel-Lab --script res://test_lan_chest_views.gd -- --lan-join 127.0.0.1' (Join-Path $testRoot 'view-guest')
          try {
            $h = Wait-Godot $hostJob
            $g = Wait-Godot $guestJob
            if ($h -notmatch 'CHEST VIEW OK' -or $g -notmatch 'CHEST VIEW OK') { throw 'Animacao de bau LAN falhou.' }
          } finally {
            foreach ($task in @($hostJob,$guestJob)) { try { if (-not $task.Proc.HasExited) { $task.Proc.Kill() } } catch {} }
          }
          $hostJob = Start-Godot '--headless --path Voxel-Lab --script res://test_chest_stack_ui.gd -- --lan-host 127.0.0.1' (Join-Path $testRoot 'stack-host')
          Start-Sleep -Seconds 2
          $guestJob = Start-Godot '--headless --path Voxel-Lab --script res://test_chest_stack_ui.gd -- --lan-join 127.0.0.1' (Join-Path $testRoot 'stack-guest')
          try {
            $h = Wait-Godot $hostJob
            $g = Wait-Godot $guestJob
            if ($h -notmatch 'CHEST STACK LAN OK' -or $g -notmatch 'CHEST STACK LAN OK') { throw 'Pilhas do bau LAN falharam.' }
          } finally {
            foreach ($task in @($hostJob,$guestJob)) { try { if (-not $task.Proc.HasExited) { $task.Proc.Kill() } } catch {} }
          }
          $hostJob = Start-Godot '--headless --path Voxel-Lab --script res://test_lan_crouch.gd -- --lan-host 127.0.0.1' (Join-Path $testRoot 'crouch-host')
          Start-Sleep -Seconds 2
          $guestJob = Start-Godot '--headless --path Voxel-Lab --script res://test_lan_crouch.gd -- --lan-join 127.0.0.1' (Join-Path $testRoot 'crouch-guest')
          try {
            $h = Wait-Godot $hostJob
            $g = Wait-Godot $guestJob
            if ($h -notmatch 'CROUCH LAN OK' -or $g -notmatch 'CROUCH LAN OK') { throw 'Agachamento LAN falhou.' }
          } finally {
            foreach ($task in @($hostJob,$guestJob)) { try { if (-not $task.Proc.HasExited) { $task.Proc.Kill() } } catch {} }
          }
          foreach ($phase in @('initial','resume','classic')) {
            $hostArg = if ($phase -eq 'classic') { '--lan-host' } else { '--lan-host-cavernas' }
            $extraArg = if ($phase -eq 'classic') { 'expect=1' } else { $phase }
            $hostJob = Start-Godot "--headless --path Voxel-Lab --script res://test_cavern_lan.gd -- $hostArg 127.0.0.1 $extraArg" (Join-Path $testRoot 'cavern-host')
            Start-Sleep -Seconds 2
            $guestJob = Start-Godot "--headless --path Voxel-Lab --script res://test_cavern_lan.gd -- --lan-join 127.0.0.1 $extraArg" (Join-Path $testRoot 'cavern-guest')
            try {
              $h = Wait-Godot $hostJob
              $g = Wait-Godot $guestJob
              if ($h -notmatch 'CAVERN LAN HOST OK' -or $g -notmatch 'CAVERN LAN GUEST OK') { throw 'Cavernas LAN falharam.' }
              $hostFingerprint = [regex]::Match($h,'CAVERN LAN HOST READY: (terrain=.*?\r?$)',[System.Text.RegularExpressions.RegexOptions]::Multiline)
              $guestFingerprint = [regex]::Match($g,'CAVERN LAN GUEST READY: (terrain=.*?\r?$)',[System.Text.RegularExpressions.RegexOptions]::Multiline)
              if (-not $hostFingerprint.Success -or -not $guestFingerprint.Success -or $hostFingerprint.Groups[1].Value.Trim() -ne $guestFingerprint.Groups[1].Value.Trim()) { throw 'Mapa LAN divergiu entre host e convidado.' }
            } finally {
              foreach ($task in @($hostJob,$guestJob)) { try { if (-not $task.Proc.HasExited) { $task.Proc.Kill() } } catch {} }
            }
          }

          $creative=Run-Godot '--headless --path Voxel-Lab --script res://test_creative.gd' (Join-Path $testRoot 'creative-solo')
          if ($creative -notmatch 'CREATIVE SOLO errors=0') {throw 'Criativo solo falhou.'}
          $creativeCatalog=Run-Godot '--headless --path Voxel-Lab --script res://test_creative_catalog.gd' (Join-Path $testRoot 'creative-catalog')
          if ($creativeCatalog -notmatch 'CREATIVE CATALOG items=79 placeable=17 errors=0') {throw 'Catálogo criativo visual/isolamento falhou.'}
          $hostJob=Start-Godot '--headless --path Voxel-Lab --script res://test_creative.gd -- --lan-host 127.0.0.1' (Join-Path $testRoot 'creative-host')
          Start-Sleep -Seconds 6
          $guestJob=Start-Godot '--headless --path Voxel-Lab --script res://test_creative.gd -- --lan-join 127.0.0.1' (Join-Path $testRoot 'creative-guest')
          try {
            $h=Wait-Godot $hostJob
            $g=Wait-Godot $guestJob
            if ($h -notmatch 'CREATIVE LAN host errors=0' -or $g -notmatch 'CREATIVE LAN guest errors=0') {throw 'Criativo autoridade LAN falhou.'}
          } finally {foreach ($task in @($hostJob,$guestJob)) {try {if (-not $task.Proc.HasExited) {$task.Proc.Kill()}} catch {}}}

          $creativeWater=Run-Godot '--headless --path Voxel-Lab --script res://test_creative_water.gd' (Join-Path $testRoot 'creative-water-solo')
          if ($creativeWater -notmatch 'CREATIVE WATER SOLO errors=0') {throw 'Criativo em agua solo ou save falhou.'}
          $hostJob=Start-Godot '--headless --path Voxel-Lab --script res://test_creative_water.gd -- --lan-host 127.0.0.1' (Join-Path $testRoot 'creative-water-host')
          Start-Sleep -Seconds 6
          $guestJob=Start-Godot '--headless --path Voxel-Lab --script res://test_creative_water.gd -- --lan-join 127.0.0.1' (Join-Path $testRoot 'creative-water-guest')
          try {
            $h=Wait-Godot $hostJob
            $g=Wait-Godot $guestJob
            if ($h -notmatch 'CREATIVE WATER LAN host errors=0' -or $g -notmatch 'CREATIVE WATER LAN guest errors=0') {throw 'Criativo em agua LAN/sincronizacao/save falhou.'}
          } finally {foreach ($task in @($hostJob,$guestJob)) {try {if (-not $task.Proc.HasExited) {$task.Proc.Kill()}} catch {}}}
