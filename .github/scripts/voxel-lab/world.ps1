          $extra = Run-Godot '--headless --path Voxel-Lab --script res://test_grass_solo.gd' (Join-Path $testRoot 'grass-solo')
          if ($extra -notmatch 'SOLO GRASS OK') { throw 'Crescimento de grama solo falhou.' }
          $extra = Run-Godot '--headless --path Voxel-Lab --script res://test_grass_lan.gd' (Join-Path $testRoot 'grass-lan')
          if ($extra -notmatch 'LAN GRASS OK') { throw 'Crescimento de grama LAN falhou.' }
          $extra = Run-Godot '--headless --path Voxel-Lab --script res://test_water_refill.gd' (Join-Path $testRoot 'water-refill-solo')
          if ($extra -notmatch 'WATER REFILL SOLO OK') { throw 'Regeneracao de agua solo falhou.' }
          foreach ($map in @('classic','biome')) {
            $hostArg = if ($map -eq 'biome') { '--lan-host-biomas' } else { '--lan-host' }
            foreach ($phase in @('initial','resume')) {
              $hostJob = Start-Godot "--headless --path Voxel-Lab --script res://test_water_refill.gd -- $hostArg 127.0.0.1 $map $phase" (Join-Path $testRoot "water-refill-host-$map")
              Start-Sleep -Seconds 4
              $guestJob = Start-Godot "--headless --path Voxel-Lab --script res://test_water_refill.gd -- --lan-join 127.0.0.1 $map $phase" (Join-Path $testRoot "water-refill-guest-$map")
              try {
                $h = Wait-Godot $hostJob
                $g = Wait-Godot $guestJob
                if ($h -notmatch 'WATER REFILL HOST OK' -or $g -notmatch 'WATER REFILL GUEST OK') { throw "Regeneracao de agua LAN $map $phase falhou." }
              } finally {
                foreach ($task in @($hostJob,$guestJob)) { try { if (-not $task.Proc.HasExited) { $task.Proc.Kill() } } catch {} }
              }
            }
          }
          $extra = Run-Godot '--headless --path Voxel-Lab --script res://test_swim_shore.gd' (Join-Path $testRoot 'swim-shore-solo')
          if ($extra -notmatch 'SWIM SHORE SOLO OK') { throw 'Saida da correnteza solo falhou.' }
          $hostJob = Start-Godot '--headless --path Voxel-Lab --script res://test_swim_shore.gd -- --lan-host 127.0.0.1' (Join-Path $testRoot 'swim-shore-host')
          Start-Sleep -Seconds 4
          $guestJob = Start-Godot '--headless --path Voxel-Lab --script res://test_swim_shore.gd -- --lan-join 127.0.0.1' (Join-Path $testRoot 'swim-shore-guest')
          try {
            $h = Wait-Godot $hostJob
            $g = Wait-Godot $guestJob
            if ($h -notmatch 'SWIM SHORE HOST OK' -or $g -notmatch 'SWIM SHORE GUEST OK') { throw 'Saida da correnteza LAN falhou.' }
          } finally {
            foreach ($task in @($hostJob,$guestJob)) { try { if (-not $task.Proc.HasExited) { $task.Proc.Kill() } } catch {} }
          }
          $extra = Run-Godot '--headless --path Voxel-Lab --script res://test_suffocation.gd' (Join-Path $testRoot 'suffocation')
          if ($extra -notmatch 'SUFFOCATION SOLO OK' -or $extra -notmatch 'SUFFOCATION LAN OK') { throw 'Sufocamento solo/LAN falhou.' }
          $extra = Run-Godot '--headless --path Voxel-Lab --script res://test_recipe_book_max.gd' (Join-Path $testRoot 'recipe-book-max-solo')
          if ($extra -notmatch 'RECIPE MAX SOLO errors=0') { throw 'Fabricacao maxima no livro solo falhou.' }
          $hostJob = Start-Godot '--headless --path Voxel-Lab --script res://test_recipe_book_max.gd -- --lan-host 127.0.0.1' (Join-Path $testRoot 'recipe-book-max-host')
          Start-Sleep -Seconds 2
          $guestJob = Start-Godot '--headless --path Voxel-Lab --script res://test_recipe_book_max.gd -- --lan-join 127.0.0.1' (Join-Path $testRoot 'recipe-book-max-guest')
          try {
            $h = Wait-Godot $hostJob
            $g = Wait-Godot $guestJob
            if ($h -notmatch 'RECIPE MAX LAN .*errors=0' -or $g -notmatch 'RECIPE MAX LAN .*errors=0') { throw 'Fabricacao maxima no livro LAN falhou.' }
          } finally {
            foreach ($task in @($hostJob,$guestJob)) { try { if (-not $task.Proc.HasExited) { $task.Proc.Kill() } } catch {} }
          }
          foreach ($kind in @('graceful','abrupt')) {
            foreach ($phase in @('initial','resume')) {
              $hostJob = Start-Godot "--headless --path Voxel-Lab --script res://test_lan_disconnect_menu.gd -- --lan-host 127.0.0.1 $kind $phase" (Join-Path $testRoot "disconnect-$kind-host")
              Start-Sleep -Seconds 3
              $jobs = @()
              foreach ($role in @('menu','inventory','storage')) {
                $jobs += (Start-Godot "--headless --path Voxel-Lab --script res://test_lan_disconnect_menu.gd -- --lan-join 127.0.0.1 $kind $phase $role" (Join-Path $testRoot "disconnect-$kind-$role"))
              }
              try {
                $h = Wait-Godot $hostJob
                $hostMarker = if ($phase -eq 'resume') { 'DISCONNECT RECONNECT HOST OK' } elseif ($kind -eq 'abrupt') { 'DISCONNECT HOST ABRUPT' } else { 'DISCONNECT HOST GRACEFUL' }
                $guestMarker = if ($phase -eq 'resume') { 'DISCONNECT RECONNECT GUEST OK' } else { 'DISCONNECT GUEST OK' }
                if ($h -notmatch $hostMarker) { throw "Desconexao host $kind $phase falhou." }
                foreach ($task in $jobs) { $g = Wait-Godot $task; if ($g -notmatch $guestMarker) { throw "Desconexao guest $kind $phase falhou." } }
              } finally {
                foreach ($task in (@($hostJob) + $jobs)) { try { if (-not $task.Proc.HasExited) { $task.Proc.Kill() } } catch {} }
              }
            }
          }
          $extra = Run-Godot '--headless --path Voxel-Lab --script res://test_crop_roots_style.gd' (Join-Path $testRoot 'crop-roots-style')
          if ($extra -notmatch 'CROP ROOTS STYLE OK') { throw 'Visual de cenoura e batata falhou.' }
          $extra = Run-Godot '--headless --path Voxel-Lab --script res://test_inventory_20_slots.gd' (Join-Path $testRoot 'inventory-20-solo')
          if ($extra -notmatch 'INVENTORY 20 SOLO errors=0') { throw 'Inventario 20 slots solo falhou.' }
          $hostJob = Start-Godot '--headless --path Voxel-Lab --script res://test_inventory_20_slots.gd -- --lan-host 127.0.0.1' (Join-Path $testRoot 'inventory-20-host')
          Start-Sleep -Seconds 2
          $guestJob = Start-Godot '--headless --path Voxel-Lab --script res://test_inventory_20_slots.gd -- --lan-join 127.0.0.1' (Join-Path $testRoot 'inventory-20-guest')
          try {
            $h = Wait-Godot $hostJob
            $g = Wait-Godot $guestJob
            if ($h -notmatch 'INVENTORY 20 LAN host errors=0' -or $g -notmatch 'INVENTORY 20 LAN guest errors=0') { throw 'Inventario 20 slots LAN falhou.' }
          } finally {
            foreach ($task in @($hostJob,$guestJob)) { try { if (-not $task.Proc.HasExited) { $task.Proc.Kill() } } catch {} }
          }
          $extra = Run-Godot '--headless --path Voxel-Lab --script res://test_storage_inventory_20.gd' (Join-Path $testRoot 'storage-inventory-20-solo')
          if ($extra -notmatch 'STORAGE INVENTORY 20 SOLO errors=0') { throw 'Inventario de estacoes solo falhou.' }
          $hostJob = Start-Godot '--headless --path Voxel-Lab --script res://test_storage_inventory_20.gd -- --lan-host 127.0.0.1' (Join-Path $testRoot 'storage-inventory-20-host')
          Start-Sleep -Seconds 2
          $guestJob = Start-Godot '--headless --path Voxel-Lab --script res://test_storage_inventory_20.gd -- --lan-join 127.0.0.1' (Join-Path $testRoot 'storage-inventory-20-guest')
          try {
            $h = Wait-Godot $hostJob
            $g = Wait-Godot $guestJob
            if ($h -notmatch 'STORAGE INVENTORY 20 HOST errors=0' -or $g -notmatch 'STORAGE INVENTORY 20 GUEST errors=0') { throw 'Inventario de estacoes LAN falhou.' }
          } finally {
            foreach ($task in @($hostJob,$guestJob)) { try { if (-not $task.Proc.HasExited) { $task.Proc.Kill() } } catch {} }
          }
          $extra = Run-Godot '--headless --path Voxel-Lab --script res://test_recipe_availability.gd' (Join-Path $testRoot 'recipe-availability-solo')
          if ($extra -notmatch 'RECIPE AVAIL SOLO errors=0') { throw 'Disponibilidade de receitas solo falhou.' }
          $hostJob = Start-Godot '--headless --path Voxel-Lab --script res://test_recipe_availability.gd -- --lan-host 127.0.0.1' (Join-Path $testRoot 'recipe-availability-host')
          Start-Sleep -Seconds 2
          $guestJob = Start-Godot '--headless --path Voxel-Lab --script res://test_recipe_availability.gd -- --lan-join 127.0.0.1' (Join-Path $testRoot 'recipe-availability-guest')
          try {
            $h = Wait-Godot $hostJob
            $g = Wait-Godot $guestJob
            if ($h -notmatch 'RECIPE AVAIL LAN host errors=0' -or $g -notmatch 'RECIPE AVAIL LAN guest errors=0') { throw 'Disponibilidade de receitas LAN falhou.' }
          } finally {
            foreach ($task in @($hostJob,$guestJob)) { try { if (-not $task.Proc.HasExited) { $task.Proc.Kill() } } catch {} }
          }
          $extra = Run-Godot '--headless --path Voxel-Lab --script res://test_hotbar_clear.gd' (Join-Path $testRoot 'hotbar-clear-solo')
          if ($extra -notmatch 'HOTBAR CLEAR SOLO errors=0') { throw 'Esvaziar atalho solo falhou.' }
          foreach ($phase in @('initial','resume')) {
            $env:HOTBAR_RESTART = if ($phase -eq 'resume') { '1' } else { '0' }
            $hostJob = Start-Godot '--headless --path Voxel-Lab --script res://test_hotbar_clear.gd -- --lan-host 127.0.0.1' (Join-Path $testRoot 'hotbar-clear-host')
            Start-Sleep -Seconds 2
            $guestJob = Start-Godot '--headless --path Voxel-Lab --script res://test_hotbar_clear.gd -- --lan-join 127.0.0.1' (Join-Path $testRoot 'hotbar-clear-guest')
            try {
              $h = Wait-Godot $hostJob
              $g = Wait-Godot $guestJob
              $marker = if ($phase -eq 'resume') { 'HOTBAR CLEAR RESTART errors=0' } else { 'HOTBAR CLEAR LAN .*errors=0' }
              if ($h -notmatch $marker -or $g -notmatch $marker) { throw "Esvaziar atalho LAN $phase falhou." }
            } finally {
              foreach ($task in @($hostJob,$guestJob)) { try { if (-not $task.Proc.HasExited) { $task.Proc.Kill() } } catch {} }
            }
          }
          Remove-Item Env:HOTBAR_RESTART -ErrorAction SilentlyContinue
          $extra = Run-Godot '--headless --path Voxel-Lab --script res://test_rabbit_hide.gd' (Join-Path $testRoot 'rabbit-hide-solo')
          if ($extra -notmatch 'RABBIT HIDE SOLO errors=0') { throw 'Couro de coelho solo falhou.' }
          foreach ($phase in @('initial','resume')) {
            $hostJob = Start-Godot "--headless --path Voxel-Lab --script res://test_rabbit_hide.gd -- --lan-host 127.0.0.1 $phase" (Join-Path $testRoot 'rabbit-hide-host')
            Start-Sleep -Seconds 2
            $guestJob = Start-Godot "--headless --path Voxel-Lab --script res://test_rabbit_hide.gd -- --lan-join 127.0.0.1 $phase" (Join-Path $testRoot 'rabbit-hide-guest')
            try {
              $h = Wait-Godot $hostJob
              $g = Wait-Godot $guestJob
              $marker = if ($phase -eq 'resume') { 'RABBIT HIDE RESTART .*errors=0' } else { 'RABBIT HIDE LAN .*errors=0' }
              if ($h -notmatch $marker -or $g -notmatch $marker) { throw "Couro de coelho LAN $phase falhou." }
            } finally {
              foreach ($task in @($hostJob,$guestJob)) { try { if (-not $task.Proc.HasExited) { $task.Proc.Kill() } } catch {} }
            }
          }
          $extra = Run-Godot '--headless --path Voxel-Lab --script res://test_goblin_spawn_safety.gd' (Join-Path $testRoot 'goblin-spawn-solo')
          if ($extra -notmatch 'GOBLIN SPAWN SOLO OK') { throw 'Spawn seguro do goblin solo falhou.' }
          $hostJob = Start-Godot '--headless --path Voxel-Lab --script res://test_goblin_spawn_safety.gd -- --lan-host 127.0.0.1' (Join-Path $testRoot 'goblin-spawn-host')
          Start-Sleep -Seconds 2
          $guestA = Start-Godot '--headless --path Voxel-Lab --script res://test_goblin_spawn_safety.gd -- --lan-join 127.0.0.1 nome=SpawnA' (Join-Path $testRoot 'goblin-spawn-a')
          $guestB = Start-Godot '--headless --path Voxel-Lab --script res://test_goblin_spawn_safety.gd -- --lan-join 127.0.0.1 nome=SpawnB' (Join-Path $testRoot 'goblin-spawn-b')
          try {
            $h = Wait-Godot $hostJob
            $a = Wait-Godot $guestA
            $b = Wait-Godot $guestB
            if ($h -notmatch 'GOBLIN SPAWN HOST OK' -or $a -notmatch 'GOBLIN SPAWN GUEST OK side=24' -or $b -notmatch 'GOBLIN SPAWN GUEST OK side=-24') { throw 'Spawn seguro do goblin LAN falhou.' }
          } finally {
            foreach ($task in @($hostJob,$guestA,$guestB)) { try { if (-not $task.Proc.HasExited) { $task.Proc.Kill() } } catch {} }
          }
