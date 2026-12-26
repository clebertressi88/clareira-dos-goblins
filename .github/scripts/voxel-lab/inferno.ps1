          # Inferno is profile 11, isolated from all legacy save paths and normal LAN menus.
          $infernoPure = Run-Godot '--headless --path Voxel-Lab --script res://test_inferno_generation.gd' (Join-Path $testRoot 'inferno-pure')
          if ($infernoPure -notmatch 'INFERNO PURE errors=0') { throw 'Geracao deterministica do Inferno falhou.' }
          $infernoSolo = Run-Godot '--headless --path Voxel-Lab --script res://test_inferno_generation.gd -- --world-inferno 987654' (Join-Path $testRoot 'inferno-solo')
          if ($infernoSolo -notmatch 'INFERNO SOLO errors=0') { throw 'Terreno, recursos e save solo do Inferno falharam.' }
          $legacyInferno = Run-Godot '--headless --path Voxel-Lab --script res://test_inferno_legacy_fingerprint.gd -- --classico' (Join-Path $testRoot 'inferno-legacy')
          if ($legacyInferno -notmatch 'LEGACY FINGERPRINT errors=0') { throw 'Inferno alterou a geracao legada.' }
          $infernoHazardSolo = Run-Godot '--headless --path Voxel-Lab --script res://test_inferno_hazards.gd -- --world-inferno 1705441059' (Join-Path $testRoot 'inferno-hazard-solo')
          if ($infernoHazardSolo -notmatch 'INFERNO HAZARDS OK: 19 checks') { throw 'Lava ou criaturas do Inferno solo falharam.' }
          function Wait-InfernoReady($running,[string]$marker) {
            $readyPath = Join-Path $env:GITHUB_WORKSPACE "Voxel-Lab/.godot/$marker"
            $deadline = (Get-Date).AddSeconds(90)
            while (-not (Test-Path -LiteralPath $readyPath)) {
              if ($running.Proc.HasExited) { $null = Wait-Godot $running; throw "Host Inferno encerrou antes de $marker." }
              if ((Get-Date) -ge $deadline) { throw "Host Inferno nao abriu a tempo: $marker." }
              Start-Sleep -Milliseconds 250
            }
          }
          $infernoIdentity = ''
          foreach ($phase in @('fresh','resume')) {
            $marker = "inferno-generation-ready-$phase"
            Remove-Item -LiteralPath (Join-Path $env:GITHUB_WORKSPACE "Voxel-Lab/.godot/$marker") -Force -ErrorAction SilentlyContinue
            $hostJob = Start-Godot "--headless --path Voxel-Lab --script res://test_inferno_generation.gd -- --lan-host-inferno 127.0.0.1 987654 $phase" (Join-Path $testRoot 'inferno-generation-host')
            try {
              Wait-InfernoReady $hostJob $marker
              $guestJob = Start-Godot "--headless --path Voxel-Lab --script res://test_inferno_generation.gd -- --lan-join 127.0.0.1 Teste $phase" (Join-Path $testRoot 'inferno-generation-guest')
              try {
                $h = Wait-Godot $hostJob
                $g = Wait-Godot $guestJob
                if ($h -notmatch 'INFERNO LAN host errors=0' -or $g -notmatch 'INFERNO LAN guest errors=0') { throw "Geracao LAN Inferno $phase falhou." }
                $hf = [regex]::Match($h,'INFERNO LAN FINGERPRINT (-?\d+) world=([a-f0-9]+)')
                $gf = [regex]::Match($g,'INFERNO LAN FINGERPRINT (-?\d+) world=([a-f0-9]+)')
                if (-not $hf.Success -or -not $gf.Success -or $hf.Value -ne $gf.Value) { throw 'Terreno ou identidade Inferno divergiu entre peers.' }
                if ($phase -eq 'fresh') { $infernoIdentity = $hf.Value }
                elseif ($hf.Value -ne $infernoIdentity) { throw 'Terreno ou identidade Inferno mudou no rejoin.' }
              } finally { try { if (-not $guestJob.Proc.HasExited) { $guestJob.Proc.Kill() } } catch {} }
            } finally { try { if (-not $hostJob.Proc.HasExited) { $hostJob.Proc.Kill() } } catch {} }
          }
          foreach ($phase in @('fresh','resume')) {
            $marker = "inferno-hazard-lan-ready-$phase"
            Remove-Item -LiteralPath (Join-Path $env:GITHUB_WORKSPACE "Voxel-Lab/.godot/$marker") -Force -ErrorAction SilentlyContinue
            $hostJob = Start-Godot "--headless --path Voxel-Lab --script res://test_inferno_hazards_lan.gd -- --lan-host-inferno 127.0.0.1 1705441059 $phase" (Join-Path $testRoot 'inferno-hazard-host')
            try {
              Wait-InfernoReady $hostJob $marker
              $guestJob = Start-Godot "--headless --path Voxel-Lab --script res://test_inferno_hazards_lan.gd -- --lan-join 127.0.0.1 Teste $phase" (Join-Path $testRoot 'inferno-hazard-guest')
              try {
                $h = Wait-Godot $hostJob
                $g = Wait-Godot $guestJob
                $hostChecks = if ($phase -eq 'fresh') { 9 } else { 7 }
                $guestChecks = if ($phase -eq 'fresh') { 7 } else { 5 }
                if ($h -notmatch "INFERNO HAZARDS LAN HOST OK: $hostChecks checks" -or $g -notmatch "INFERNO HAZARDS LAN GUEST OK: $guestChecks checks") { throw "Lava e criaturas Inferno LAN $phase falharam." }
              } finally { try { if (-not $guestJob.Proc.HasExited) { $guestJob.Proc.Kill() } } catch {} }
            } finally { try { if (-not $hostJob.Proc.HasExited) { $hostJob.Proc.Kill() } } catch {} }
          }
          $infernoMenuProfile = Join-Path $testRoot 'inferno-menu-solo'
          $infernoMenuSolo = Run-Godot '--headless --path Voxel-Lab --script res://test_inferno_menu.gd' $infernoMenuProfile
          if ($infernoMenuSolo -notmatch 'INFERNO MENU SOLO errors=0') { throw 'Menu Inferno solo falhou.' }
          $infernoMenuReopen = Run-Godot '--headless --path Voxel-Lab --script res://test_inferno_menu.gd -- reopen-case' $infernoMenuProfile
          if ($infernoMenuReopen -notmatch 'INFERNO MENU REOPEN errors=0') { throw 'Reabertura menu Inferno falhou.' }
          foreach ($marker in @('inferno-menu-ready-1','inferno-menu-ready-2','inferno-menu-wrong-return','inferno-menu-accept-correct')) {
            Remove-Item -LiteralPath (Join-Path $env:GITHUB_WORKSPACE "Voxel-Lab/.godot/$marker") -Force -ErrorAction SilentlyContinue
          }
          $hostJob = Start-Godot '--headless --path Voxel-Lab --script res://test_inferno_menu.gd -- host-case' (Join-Path $testRoot 'inferno-menu-host')
          try {
            Wait-InfernoReady $hostJob 'inferno-menu-ready-1'
            $guestJob = Start-Godot '--headless --path Voxel-Lab --script res://test_inferno_menu.gd -- guest-case' (Join-Path $testRoot 'inferno-menu-guest')
            try {
              $h = Wait-Godot $hostJob
              $g = Wait-Godot $guestJob
              if ($h -notmatch 'INFERNO MENU HOST errors=0' -or $g -notmatch 'INFERNO MENU GUEST errors=0') { throw 'Menu, filtros e reentrada Inferno LAN falharam.' }
            } finally { try { if (-not $guestJob.Proc.HasExited) { $guestJob.Proc.Kill() } } catch {} }
          } finally { try { if (-not $hostJob.Proc.HasExited) { $hostJob.Proc.Kill() } } catch {} }

          # Brightness must apply only to Inferno, including actual LAN guest profile.
          $lightSolo = Run-Godot '--headless --path Voxel-Lab --script res://test_inferno_light.gd -- --world-inferno 987654' (Join-Path $testRoot 'inferno-light-solo')
          if ($lightSolo -notmatch 'INFERNO LIGHT render .* errors=0 role=solo') { throw 'Iluminacao Inferno solo falhou.' }
          $lightNormal = Run-Godot '--headless --path Voxel-Lab --script res://test_inferno_light.gd -- --classico' (Join-Path $testRoot 'inferno-light-normal')
          if ($lightNormal -notmatch 'INFERNO LIGHT render .* errors=0 role=normal') { throw 'Iluminacao normal alterada.' }
          $marker = 'inferno-light-host-ready'
          Remove-Item -LiteralPath (Join-Path $env:GITHUB_WORKSPACE "Voxel-Lab/.godot/$marker") -Force -ErrorAction SilentlyContinue
          $hostJob = Start-Godot '--headless --path Voxel-Lab --script res://test_inferno_light.gd -- --lan-host-inferno 127.0.0.1 987654' (Join-Path $testRoot 'inferno-light-host')
          try {
            Wait-InfernoReady $hostJob $marker
            $guestJob = Start-Godot '--headless --path Voxel-Lab --script res://test_inferno_light.gd -- --lan-join 127.0.0.1 --inferno-only' (Join-Path $testRoot 'inferno-light-guest')
            try {
              $h = Wait-Godot $hostJob
              $g = Wait-Godot $guestJob
              if ($h -notmatch 'INFERNO LIGHT render .* errors=0 role=host' -or $g -notmatch 'INFERNO LIGHT render .* errors=0 role=guest') { throw 'Iluminacao Inferno LAN falhou.' }
            } finally { try { if (-not $guestJob.Proc.HasExited) { $guestJob.Proc.Kill() } } catch {} }
          } finally { try { if (-not $hostJob.Proc.HasExited) { $hostJob.Proc.Kill() } } catch {} }

          $dryPure=Run-Godot '--headless --path Voxel-Lab --script res://test_inferno_drytrees.gd' (Join-Path $testRoot 'dry-tree-pure')
          if ($dryPure -notmatch 'DRY TREES PURE .* errors=0') { throw 'Arvores secas deterministicas falharam.' }
          foreach ($profile in @(11,12)) {
            $worldArg=if ($profile -eq 11) {'--world-inferno'} else {'--world-inferno-v2'}
            $drySolo=Run-Godot "--headless --path Voxel-Lab --script res://test_inferno_drytrees.gd -- $worldArg 987654" (Join-Path $testRoot "dry-tree-solo-$profile")
            if ($drySolo -notmatch "DRY TREES WORLD profile=$profile errors=0 role=solo") { throw "Arvores Inferno solo perfil $profile falharam." }
          }
          $dryStarter=''
          foreach ($phase in @('fresh','resume')) {
            $marker="drytree-ready-$phase"
            Remove-Item -LiteralPath (Join-Path $env:GITHUB_WORKSPACE "Voxel-Lab/.godot/$marker") -Force -ErrorAction SilentlyContinue
            $hostJob=Start-Godot "--headless --path Voxel-Lab --script res://test_inferno_drytrees.gd -- --lan-host-inferno-v2 127.0.0.1 987654 $phase" (Join-Path $testRoot 'dry-tree-host')
            try {
              Wait-InfernoReady $hostJob $marker
              $guestJob=Start-Godot "--headless --path Voxel-Lab --script res://test_inferno_drytrees.gd -- --lan-join 127.0.0.1 --inferno-only $phase" (Join-Path $testRoot 'dry-tree-guest')
              try {
                $h=Wait-Godot $hostJob
                $g=Wait-Godot $guestJob
                if ($h -notmatch 'DRY TREES WORLD profile=12 errors=0 role=host' -or $g -notmatch 'DRY TREES WORLD profile=12 errors=0 role=guest') { throw "Arvores secas LAN $phase falharam." }
                $hf=[regex]::Match($h,'DRY TREES STARTER (-?\d+)')
                $gf=[regex]::Match($g,'DRY TREES STARTER (-?\d+)')
                if (-not $hf.Success -or -not $gf.Success -or $hf.Value -ne $gf.Value) { throw 'Arvores iniciais divergem entre host e convidado.' }
                if ($phase -eq 'fresh') {$dryStarter=$hf.Value}
                elseif ($hf.Value -ne $dryStarter) {throw 'Arvores iniciais mudaram no retorno.'}
              } finally {try {if (-not $guestJob.Proc.HasExited) {$guestJob.Proc.Kill()}} catch {}}
            } finally {try {if (-not $hostJob.Proc.HasExited) {$hostJob.Proc.Kill()}} catch {}}
          }
