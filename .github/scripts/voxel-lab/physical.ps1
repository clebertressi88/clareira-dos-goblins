          $extra = Run-Godot '--headless --path Voxel-Lab --script res://test_time_command_solo.gd' (Join-Path $testRoot 'time-command-solo')
          if ($extra -notmatch 'TIME COMMAND SOLO OK') { throw 'Comandos de tempo solo falharam.' }
          $extra = Run-Godot '--headless --path Voxel-Lab --script res://test_time_command_lan.gd' (Join-Path $testRoot 'time-command-lan')
          if ($extra -notmatch 'TIME COMMAND LAN OK') { throw 'Comandos de tempo LAN falharam.' }
          $extra = Run-Godot '--headless --path Voxel-Lab --script res://test_corpse_fall.gd' (Join-Path $testRoot 'corpse-solo')
          if ($extra -notmatch 'CORPSE FALL SOLO errors=0') { throw 'Queda de criaturas solo falhou.' }
          $hostJob = Start-Godot '--headless --path Voxel-Lab --script res://test_corpse_fall.gd -- --lan-host 127.0.0.1' (Join-Path $testRoot 'corpse-host')
          Start-Sleep -Seconds 2
          $guestJob = Start-Godot '--headless --path Voxel-Lab --script res://test_corpse_fall.gd -- --lan-join 127.0.0.1' (Join-Path $testRoot 'corpse-guest')
          try {
            $h = Wait-Godot $hostJob
            $g = Wait-Godot $guestJob
            if ($h -notmatch 'CORPSE FALL LAN host errors=0' -or $g -notmatch 'CORPSE FALL LAN guest errors=0') { throw 'Queda de criaturas LAN falhou.' }
          } finally {
            foreach ($task in @($hostJob,$guestJob)) { try { if (-not $task.Proc.HasExited) { $task.Proc.Kill() } } catch {} }
          }
          foreach ($terrain in @(1,2,3)) {
            $hostArg = switch ($terrain) { 1 { '--lan-host' }; 2 { '--lan-host-cavernas' }; 3 { '--lan-host-biomas' } }
            $extra = Run-Godot "--headless --path Voxel-Lab --script res://test_old_profiles_fingerprint.gd -- $hostArg 127.0.0.1" (Join-Path $testRoot "old-profile-$terrain")
            if ($extra -notmatch "OLD PROFILE FINGERPRINT $terrain ") { throw "Perfil antigo $terrain falhou." }
          }
          foreach ($phase in @('initial','resume')) {
            $hostJob = Start-Godot "--headless --path Voxel-Lab --script res://test_lan_villages.gd -- --lan-host-vilas 127.0.0.1 $phase" (Join-Path $testRoot 'villages-host')
            Start-Sleep -Seconds 6
            $guestJob = Start-Godot "--headless --path Voxel-Lab --script res://test_lan_villages.gd -- --lan-join 127.0.0.1 $phase" (Join-Path $testRoot 'villages-guest')
            try {
              $h = Wait-Godot $hostJob
              $g = Wait-Godot $guestJob
              if ($h -notmatch 'VILLAGES LAN HOST OK' -or $g -notmatch 'VILLAGES LAN GUEST OK' -or $h -notmatch 'VILLAGES TERRAIN OK' -or $g -notmatch 'VILLAGES TERRAIN OK') { throw "Vilas LAN $phase falhou." }
              $hf = [regex]::Match($h,'VILLAGES PLAN OK: (.*?\r?$)',[System.Text.RegularExpressions.RegexOptions]::Multiline)
              $gf = [regex]::Match($g,'VILLAGES PLAN OK: (.*?\r?$)',[System.Text.RegularExpressions.RegexOptions]::Multiline)
              if (-not $hf.Success -or -not $gf.Success -or $hf.Groups[1].Value.Trim() -ne $gf.Groups[1].Value.Trim()) { throw 'Plano de vila divergiu entre host e convidado.' }
            } finally {
              foreach ($task in @($hostJob,$guestJob)) { try { if (-not $task.Proc.HasExited) { $task.Proc.Kill() } } catch {} }
            }
            $hostJob = Start-Godot "--headless --path Voxel-Lab --script res://test_lan_biome_bucket.gd -- --lan-host-vilas 127.0.0.1 $phase vilas" (Join-Path $testRoot 'villages-bucket-host')
            Start-Sleep -Seconds 5
            $guestJob = Start-Godot "--headless --path Voxel-Lab --script res://test_lan_biome_bucket.gd -- --lan-join 127.0.0.1 $phase vilas" (Join-Path $testRoot 'villages-bucket-guest')
            try {
              $h = Wait-Godot $hostJob
              $g = Wait-Godot $guestJob
              if ($h -notmatch 'BIOME BUCKET HOST OK' -or $g -notmatch 'BIOME BUCKET GUEST OK') { throw "Baldes nas vilas LAN $phase falhou." }
            } finally {
              foreach ($task in @($hostJob,$guestJob)) { try { if (-not $task.Proc.HasExited) { $task.Proc.Kill() } } catch {} }
            }
          }
          $extra = Run-Godot '--headless --path Voxel-Lab --script res://test_goblin_village_spawn.gd -- --lan-host-vilas 127.0.0.1' (Join-Path $testRoot 'goblin-village-spawn')
          if ($extra -notmatch 'GOBLIN VILLAGE OK') { throw 'Protecao de vilas naturais contra spawn falhou.' }
          $extra = Run-Godot '--headless --path Voxel-Lab --script res://test_seeded_generation.gd' (Join-Path $testRoot 'seeded-generation')
          if ($extra -notmatch 'SEEDED GENERATION OK') { throw 'Geracao unificada por semente falhou.' }
          $extra = Run-Godot '--headless --path Voxel-Lab --script res://test_seeded_world.gd' (Join-Path $testRoot 'seeded-world-solo')
          if ($extra -notmatch 'SEEDED WORLD SOLO OK') { throw 'Troca de mundo solo e saves isolados falharam.' }
          foreach ($phase in @('initial','resume')) {
            $hostJob = Start-Godot "--headless --path Voxel-Lab --script res://test_seeded_lan.gd -- --lan-host-seed 127.0.0.1 324553 $phase" (Join-Path $testRoot 'seeded-lan-host')
            Start-Sleep -Seconds 6
            $guestJob = Start-Godot "--headless --path Voxel-Lab --script res://test_seeded_lan.gd -- --lan-join 127.0.0.1 $phase" (Join-Path $testRoot 'seeded-lan-guest')
            try {
              $h = Wait-Godot $hostJob
              $g = Wait-Godot $guestJob
              if ($h -notmatch 'SEEDED LAN HOST OK' -or $g -notmatch 'SEEDED LAN GUEST OK') { throw "Mundo unificado LAN $phase falhou." }
              $hf = [regex]::Match($h,'SEEDED LAN FINGERPRINT (.*?\r?$)',[System.Text.RegularExpressions.RegexOptions]::Multiline)
              $gf = [regex]::Match($g,'SEEDED LAN FINGERPRINT (.*?\r?$)',[System.Text.RegularExpressions.RegexOptions]::Multiline)
              if (-not $hf.Success -or -not $gf.Success -or $hf.Groups[1].Value.Trim() -ne $gf.Groups[1].Value.Trim()) { throw 'Semente, terreno ou identidade divergiu na LAN.' }
            } finally {
              foreach ($task in @($hostJob,$guestJob)) { try { if (-not $task.Proc.HasExited) { $task.Proc.Kill() } } catch {} }
            }
          }
          $hotbar = Run-Godot '--headless --path Voxel-Lab --script res://test_hotbar_physical.gd' (Join-Path $testRoot 'hotbar-physical')
          if ($hotbar -notmatch 'HOTBAR PHYSICAL errors=0') { throw 'Hotbar fisica ou autoridade LAN falhou.' }
          $migration = Run-Godot '--headless --path Voxel-Lab --script res://test_inventory_migration.gd' (Join-Path $testRoot 'inventory-migration')
          if ($migration -notmatch 'INVENTORY LEGACY MIGRATION errors=0') { throw 'Migracao de inventario legado falhou.' }
          $crop = Run-Godot '--headless --path Voxel-Lab --script res://test_crop_support_drop.gd' (Join-Path $testRoot 'crop-support-drop')
          if ($crop -notmatch 'CROP SUPPORT OK') { throw 'Colheita por suporte e drops falharam.' }
          $tufts = Run-Godot '--headless --path Voxel-Lab --script res://test_grass_tufts.gd' (Join-Path $testRoot 'grass-tufts')
          if ($tufts -notmatch 'GRASS TUFTS OK') { throw 'Capim e sementes falharam.' }
          $farm = Run-Godot '--headless --path Voxel-Lab --script res://test_farmland.gd' (Join-Path $testRoot 'farmland')
          if ($farm -notmatch 'FARM TEST ERRORS 0') { throw 'Enxada e terra arada falharam.' }
          $decay = Run-Godot '--headless --path Voxel-Lab --script res://test_parallel_leaf_decay.gd' (Join-Path $testRoot 'parallel-leaf-decay')
          if ($decay -notmatch 'DECAY TEST ERRORS 0') { throw 'Cadencia independente das folhas falhou.' }
          $rabbit = Run-Godot '--headless --path Voxel-Lab --script res://test_rabbit_lure.gd' (Join-Path $testRoot 'rabbit-lure')
          if ($rabbit -notmatch 'LURE TEST ERRORS 0') { throw 'Atracao do coelho falhou.' }
          $river = Run-Godot '--headless --path Voxel-Lab --script res://test_river_valley_geometry.gd' (Join-Path $testRoot 'river-geometry')
          if ($river -notmatch 'RIVER GEOMETRY errors=0') { throw 'Geometria dos rios e margens falhou.' }
          $riverWorld = Run-Godot '--headless --path Voxel-Lab --script res://test_river_valley_world.gd' (Join-Path $testRoot 'river-world')
          if ($riverWorld -notmatch 'RIVER WORLD errors=0') { throw 'Rios em mundo real e saves legados falharam.' }
          foreach ($phase in @('fresh','resume')) {
            $hostJob = Start-Godot "--headless --path Voxel-Lab --script res://test_river_valley_lan.gd -- --lan-host-seed-v2 127.0.0.1 324553 $phase" (Join-Path $testRoot 'river-lan-host')
            Start-Sleep -Seconds 8
            $guestJob = Start-Godot "--headless --path Voxel-Lab --script res://test_river_valley_lan.gd -- --lan-join 127.0.0.1 $phase" (Join-Path $testRoot 'river-lan-guest')
            try {
              $h = Wait-Godot $hostJob
              $g = Wait-Godot $guestJob
              if ($h -notmatch 'RIVER LAN HOST OK' -or $g -notmatch 'RIVER LAN GUEST OK') { throw "Mundo fluvial LAN $phase falhou." }
              $hf = [regex]::Match($h,'RIVER LAN FINGERPRINT (.*?\r?$)',[System.Text.RegularExpressions.RegexOptions]::Multiline)
              $gf = [regex]::Match($g,'RIVER LAN FINGERPRINT (.*?\r?$)',[System.Text.RegularExpressions.RegexOptions]::Multiline)
              if (-not $hf.Success -or -not $gf.Success -or $hf.Groups[1].Value.Trim() -ne $gf.Groups[1].Value.Trim()) { throw 'Terreno ou identidade de rios divergiu na LAN.' }
            } finally {
              foreach ($task in @($hostJob,$guestJob)) { try { if (-not $task.Proc.HasExited) { $task.Proc.Kill() } } catch {} }
            }
          }
          $chestPhysical = Run-Godot '--headless --path Voxel-Lab --script res://test_chest_slots_physical.gd' (Join-Path $testRoot 'chest-physical')
          if ($chestPhysical -notmatch 'CHEST PHYSICAL errors=0') { throw 'Slots fisicos, durabilidade, migracao e sincronizacao do bau falharam.' }
          $chestHotbar = Run-Godot '--headless --path Voxel-Lab --script res://test_chest_hotbar_exchange.gd' (Join-Path $testRoot 'chest-hotbar')
          if ($chestHotbar -notmatch 'CHEST HOTBAR errors=0') { throw 'Transferencia direta bau e hotbar falhou.' }
          $chestVisual = Run-Godot '--headless --path Voxel-Lab --script res://test_double_chest_visual.gd' (Join-Path $testRoot 'double-chest-visual')
          if ($chestVisual -notmatch 'CHEST VISUAL TEST ERRORS 0') { throw 'Visual unificado, tampa e sincronizacao do bau duplo falharam.' }
          $bagPhysical = Run-Godot '--headless --path Voxel-Lab --script res://test_bag_physical.gd' (Join-Path $testRoot 'bag-physical')
          if ($bagPhysical -notmatch 'BAG PHYSICAL errors=0') { throw 'Mochila fisica, hotbar, estações e persistencia LAN falharam.' }
          $playerContact = Run-Godot '--headless --path Voxel-Lab --script res://test_lan_player_contact.gd' (Join-Path $testRoot 'test-lan-player-contact')
          if ($playerContact -notmatch 'CONTACT TEST ERRORS 0') { throw 'Contato entre jogadores e separacao LAN falhou.' }
          $playerStep = Run-Godot '--headless --path Voxel-Lab --script res://test_player_auto_step.gd' (Join-Path $testRoot 'test-player-auto-step')
          if ($playerStep -notmatch 'STEP TEST ERRORS 0') { throw 'Subida automatica de meios blocos falhou.' }
          $bedVariants = Run-Godot '--headless --path Voxel-Lab --script res://test_bed_variants.gd' (Join-Path $testRoot 'test-bed-variants')
          if ($bedVariants -notmatch 'BED VARIANTS errors=0') { throw 'Camas feno e couro falhou.' }
          $perfLog = Run-Godot '--headless --path Voxel-Lab --script res://test_performance_log.gd' (Join-Path $testRoot 'test-performance-log')
          if ($perfLog -notmatch 'PERFORMANCE LOG TEST errors=0') { throw 'Diagnostico de desempenho opt-in falhou.' }
          $perfId = Run-Godot '--headless --path Voxel-Lab --script res://test_performance_identity.gd' (Join-Path $testRoot 'performance-id')
          if ($perfId -notmatch 'PERF ID ERRORS 0') { throw 'Identidade local e metadados de diagnostico falharam.' }
          $viewProfile = Join-Path $testRoot 'view-distance-solo'
          $viewSolo = Run-Godot '--headless --path Voxel-Lab --script res://test_local_view_distance.gd' $viewProfile
          if ($viewSolo -notmatch 'VIEW DISTANCE SOLO errors=0') { throw 'Distancia visual local e colisoes falharam.' }
          $viewReopen = Run-Godot '--headless --path Voxel-Lab --script res://test_local_view_distance.gd -- --view-reopen' $viewProfile
          if ($viewReopen -notmatch 'VIEW DISTANCE REOPEN errors=0') { throw 'Preferencia visual nao persistiu.' }
          $viewReady = Join-Path $env:GITHUB_WORKSPACE 'Voxel-Lab/.godot/local-view-ready'
          Remove-Item -LiteralPath $viewReady -Force -ErrorAction SilentlyContinue
          $hostJob = Start-Godot '--headless --path Voxel-Lab --script res://test_local_view_distance.gd -- --view-host' (Join-Path $testRoot 'view-host')
          try {
            $deadline = (Get-Date).AddSeconds(90)
            while (-not (Test-Path -LiteralPath $viewReady)) {
              if ($hostJob.Proc.HasExited) { $null = Wait-Godot $hostJob; throw 'Anfitriao de distancia visual encerrou antes de pronto.' }
              if ((Get-Date) -ge $deadline) { throw 'Anfitriao de distancia visual nao ficou pronto a tempo.' }
              Start-Sleep -Milliseconds 250
            }
            $guestJob = Start-Godot '--headless --path Voxel-Lab --script res://test_local_view_distance.gd -- --lan-join 127.0.0.1' (Join-Path $testRoot 'view-guest')
            try {
              $g = Wait-Godot $guestJob
              $h = Wait-Godot $hostJob
              if ($g -notmatch 'VIEW DISTANCE GUEST errors=0' -or $h -notmatch 'VIEW DISTANCE HOST errors=0') { throw 'Distancias diferentes no host e convidado falharam.' }
            } finally { try { if (-not $guestJob.Proc.HasExited) { $guestJob.Proc.Kill() } } catch {} }
          } finally { try { if (-not $hostJob.Proc.HasExited) { $hostJob.Proc.Kill() } } catch {} }
          $chestSpill = Run-Godot '--headless --path Voxel-Lab --script res://test_chest_break_spill.gd' (Join-Path $testRoot 'test-chest-break-spill')
          if ($chestSpill -notmatch 'CHEST SPILL TEST ERRORS 0') { throw 'Quebra de bau cheio e conservacao do conteudo falhou.' }

          $rabbitFrontPaw = Run-Godot '--headless --path Voxel-Lab --script res://test_rabbit_frontpaw.gd -- --classico' (Join-Path $testRoot 'rabbit-frontpaw')
          if ($rabbitFrontPaw -notmatch 'RABBIT FRONT PAW errors=0') { throw 'Conexao das patas do coelho ou pose idle falhou.' }

          $camera=Run-Godot '--headless --path Voxel-Lab --script res://test_local_camera_view.gd' (Join-Path $testRoot 'local-camera')
          if ($camera -notmatch 'CAMERA ERRORS 0') {throw 'Camera F5 solo/LAN falhou.'}
          $veg=Run-Godot '--headless --path Voxel-Lab --script res://test_vegetation_light.gd -- --classico' (Join-Path $testRoot 'vegetation-solo')
          if ($veg -notmatch 'VEGETATION LIGHT errors=0 .*role=solo') {throw 'Iluminacao das plantas solo falhou.'}
          $vegMarker=Join-Path $env:GITHUB_WORKSPACE 'Voxel-Lab/.godot/vegetation-light-ready'
          Remove-Item -LiteralPath $vegMarker -Force -ErrorAction SilentlyContinue
          $hostJob=Start-Godot '--headless --path Voxel-Lab --script res://test_vegetation_light.gd -- --lan-host 127.0.0.1' (Join-Path $testRoot 'vegetation-host')
          try {
            $deadline=(Get-Date).AddSeconds(90)
            while (-not (Test-Path -LiteralPath $vegMarker)) {
              if ($hostJob.Proc.HasExited) {$null=Wait-Godot $hostJob;throw 'Host vegetacao encerrou cedo.'}
              if ((Get-Date) -ge $deadline) {throw 'Host vegetacao nao abriu a tempo.'}
              Start-Sleep -Milliseconds 250
            }
            $guestJob=Start-Godot '--headless --path Voxel-Lab --script res://test_vegetation_light.gd -- --lan-join 127.0.0.1' (Join-Path $testRoot 'vegetation-guest')
            try {
              $h=Wait-Godot $hostJob
              $g=Wait-Godot $guestJob
              if ($h -notmatch 'VEGETATION LIGHT errors=0 .*role=host' -or $g -notmatch 'VEGETATION LIGHT errors=0 .*role=guest') {throw 'Iluminacao das plantas LAN falhou.'}
            } finally {try {if (-not $guestJob.Proc.HasExited) {$guestJob.Proc.Kill()}} catch {}}
          } finally {try {if (-not $hostJob.Proc.HasExited) {$hostJob.Proc.Kill()}} catch {}}
