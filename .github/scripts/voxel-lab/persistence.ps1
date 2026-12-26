          $extra = Run-Godot '--headless --path Voxel-Lab --script res://test_held_items.gd' (Join-Path $testRoot 'held-solo')
          if ($extra -notmatch 'HELD SOLO OK') { throw 'Itens nas maos solo falharam.' }
          $extra = Run-Godot '--headless --path Voxel-Lab --script res://test_qdrop_solo.gd' (Join-Path $testRoot 'qdrop-solo')
          if ($extra -notmatch 'QDROP SOLO OK') { throw 'Q drop solo falhou.' }
          $extra = Run-Godot '--headless --path Voxel-Lab --script res://test_qdrop_lan.gd' (Join-Path $testRoot 'qdrop-lan')
          if ($extra -notmatch 'QDROP LAN OK') { throw 'Q drop LAN falhou.' }
          $extra = Run-Godot '--headless --path Voxel-Lab --script res://test_lan_sapling_plant.gd' (Join-Path $testRoot 'sapling-plant')
          if ($extra -notmatch 'LAN SAPLING PLANT OK') { throw 'Plantio LAN falhou.' }
          $extra = Run-Godot '--headless --path Voxel-Lab --script res://test_adjacent_saplings.gd' (Join-Path $testRoot 'adjacent-saplings')
          if ($extra -notmatch 'ADJACENT TREE SOLO OK' -or $extra -notmatch 'ADJACENT TREE LAN OK') { throw 'Arvores adjacentes falharam.' }
          $extra = Run-Godot '--headless --path Voxel-Lab --script res://test_double_chest.gd' (Join-Path $testRoot 'double-chest-solo')
          if ($extra -notmatch 'DOUBLE CHEST SOLO errors=0') { throw 'Bau duplo solo falhou.' }
          $extra = Run-Godot '--headless --path Voxel-Lab --script res://test_bed_lan.gd' (Join-Path $testRoot 'bed-hay-solo')
          if ($extra -notmatch 'BED HAY SOLO 0') { throw 'Cama e palha solo falharam.' }
          $extra = Run-Godot '--headless --path Voxel-Lab --script res://test_sleep_visual.gd' (Join-Path $testRoot 'sleep-visual-solo')
          if ($extra -notmatch 'SLEEP VISUAL SOLO errors=0') { throw 'Visual de descanso solo falhou.' }
          $hostJob = Start-Godot '--headless --path Voxel-Lab --script res://test_held_items.gd -- --lan-host 127.0.0.1' (Join-Path $testRoot 'held-host')
          Start-Sleep -Seconds 2
          $guestJob = Start-Godot '--headless --path Voxel-Lab --script res://test_held_items.gd -- --lan-join 127.0.0.1' (Join-Path $testRoot 'held-guest')
          try {
            $h = Wait-Godot $hostJob
            $g = Wait-Godot $guestJob
            if ($h -notmatch 'HELD LAN OK' -or $g -notmatch 'HELD LAN OK') { throw 'Itens nas maos LAN falharam.' }
          } finally {
            foreach ($task in @($hostJob,$guestJob)) { try { if (-not $task.Proc.HasExited) { $task.Proc.Kill() } } catch {} }
          }
          foreach ($terrain in @(1,2,3)) {
            $hostArg = switch ($terrain) { 1 { '--lan-host' }; 2 { '--lan-host-cavernas' }; 3 { '--lan-host-biomas' } }
            foreach ($phase in @('phase1','phase2')) {
              $hostJob = Start-Godot "--headless --path Voxel-Lab --script res://test_lan_sapling_profiles.gd -- $hostArg 127.0.0.1 $terrain $phase" (Join-Path $testRoot "sapling-host-$terrain")
              Start-Sleep -Seconds 2
              $guestJob = Start-Godot "--headless --path Voxel-Lab --script res://test_lan_sapling_profiles.gd -- --lan-join 127.0.0.1 $terrain $phase" (Join-Path $testRoot "sapling-guest-$terrain")
              try {
                $h = Wait-Godot $hostJob
                $g = Wait-Godot $guestJob
                if ($h -notmatch 'LAN SAPLING PROFILE OK' -or $g -notmatch 'LAN SAPLING PROFILE OK') { throw "Plantio LAN perfil $terrain falhou." }
              } finally {
                foreach ($task in @($hostJob,$guestJob)) { try { if (-not $task.Proc.HasExited) { $task.Proc.Kill() } } catch {} }
              }
            }
          }
          foreach ($phase in @('initial','resume')) {
            $env:CHEST_RESTART = if ($phase -eq 'resume') { '1' } else { '0' }
            $hostJob = Start-Godot '--headless --path Voxel-Lab --script res://test_double_chest.gd -- --lan-host 127.0.0.1' (Join-Path $testRoot 'double-chest-host')
            Start-Sleep -Seconds 2
            $guestJob = Start-Godot '--headless --path Voxel-Lab --script res://test_double_chest.gd -- --lan-join 127.0.0.1' (Join-Path $testRoot 'double-chest-guest')
            try {
              $h = Wait-Godot $hostJob
              $g = Wait-Godot $guestJob
              $marker = if ($phase -eq 'resume') { 'DOUBLE CHEST RESTART errors=0' } else { 'DOUBLE CHEST LAN .*errors=0' }
              if ($h -notmatch $marker -or $g -notmatch $marker) { throw "Bau duplo LAN $phase falhou." }
            } finally {
              foreach ($task in @($hostJob,$guestJob)) { try { if (-not $task.Proc.HasExited) { $task.Proc.Kill() } } catch {} }
            }
          }
          Remove-Item Env:CHEST_RESTART -ErrorAction SilentlyContinue
          foreach ($phase in @('initial','resume')) {
            $env:BED_RESTART = if ($phase -eq 'resume') { '1' } else { '0' }
            $hostJob = Start-Godot '--headless --path Voxel-Lab --script res://test_bed_lan.gd -- --lan-host 127.0.0.1' (Join-Path $testRoot 'bed-host')
            Start-Sleep -Seconds 2
            $env:BED_GUEST = 'a'
            $guestJob = Start-Godot '--headless --path Voxel-Lab --script res://test_bed_lan.gd -- --lan-join 127.0.0.1' (Join-Path $testRoot 'bed-a')
            $jobs = @($hostJob,$guestJob)
            if ($phase -eq 'initial') {
              $env:BED_GUEST = 'b'
              $guestB = Start-Godot '--headless --path Voxel-Lab --script res://test_bed_lan.gd -- --lan-join 127.0.0.1' (Join-Path $testRoot 'bed-b')
              $jobs += $guestB
            }
            try {
              $marker = if ($phase -eq 'resume') { 'BED RESTART .*errors=0' } else { 'BED LAN .*errors=0' }
              foreach ($task in $jobs) { $output = Wait-Godot $task; if ($output -notmatch $marker) { throw "Cama LAN $phase falhou." } }
            } finally {
              foreach ($task in $jobs) { try { if (-not $task.Proc.HasExited) { $task.Proc.Kill() } } catch {} }
            }
          }
          Remove-Item Env:BED_RESTART -ErrorAction SilentlyContinue
          Remove-Item Env:BED_GUEST -ErrorAction SilentlyContinue
          $hostJob = Start-Godot '--headless --path Voxel-Lab --script res://test_sleep_visual.gd -- --lan-host 127.0.0.1' (Join-Path $testRoot 'sleep-visual-host')
          Start-Sleep -Seconds 2
          $guestJob = Start-Godot '--headless --path Voxel-Lab --script res://test_sleep_visual.gd -- --lan-join 127.0.0.1' (Join-Path $testRoot 'sleep-visual-guest')
          try {
            $h = Wait-Godot $hostJob
            $g = Wait-Godot $guestJob
            if ($h -notmatch 'SLEEP VISUAL LAN host errors=0' -or $g -notmatch 'SLEEP VISUAL LAN guest errors=0') { throw 'Visual de descanso LAN falhou.' }
          } finally {
            foreach ($task in @($hostJob,$guestJob)) { try { if (-not $task.Proc.HasExited) { $task.Proc.Kill() } } catch {} }
          }
          foreach ($phase in @('initial','resume')) {
            $hostJob = Start-Godot "--headless --path Voxel-Lab --script res://test_lan_mobs.gd -- --lan-host 127.0.0.1 $phase" (Join-Path $testRoot 'mobs-host')
            Start-Sleep -Seconds 2
            $guestJob = Start-Godot "--headless --path Voxel-Lab --script res://test_lan_mobs.gd -- --lan-join 127.0.0.1 nome=Fighter $phase" (Join-Path $testRoot 'mobs-fighter')
            $jobs = @($hostJob,$guestJob)
            if ($phase -eq 'initial') {
              $observerJob = Start-Godot '--headless --path Voxel-Lab --script res://test_lan_mobs.gd -- --lan-join 127.0.0.1 nome=Observer observer' (Join-Path $testRoot 'mobs-observer')
              $jobs += $observerJob
            }
            try {
              $h = Wait-Godot $hostJob
              if ($h -notmatch 'MOBS HOST OK') { throw "Mobs host $phase falhou." }
              foreach ($task in $jobs | Select-Object -Skip 1) { $g = Wait-Godot $task; if ($g -notmatch 'MOBS GUEST OK') { throw "Mobs guest $phase falhou." } }
            } finally {
              foreach ($task in $jobs) { try { if (-not $task.Proc.HasExited) { $task.Proc.Kill() } } catch {} }
            }
          }
