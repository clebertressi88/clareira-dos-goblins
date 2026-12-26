          $brandIcon = Run-Godot '--headless --path Voxel-Lab --script res://test_brand_icon.gd' (Join-Path $testRoot 'brand-icon')
          if ($brandIcon -notmatch 'REINO ICON TEST ERRORS 0') { throw 'Identidade visual Reino Goblin invalida.' }
          $null = Run-Godot '--headless --path Voxel-Lab --quit-after 60' (Join-Path $testRoot 'launch')
          $dist = Join-Path $env:GITHUB_WORKSPACE 'voxel-dist'
          New-Item -ItemType Directory -Path $dist -Force | Out-Null
          $exe = Join-Path $dist 'Clareira-Voxel-Lab.exe'
          $null = Run-Godot "--headless --path Voxel-Lab --export-release `"Windows Desktop`" `"$exe`""
          if (-not (Test-Path $exe)) { throw 'EXE ausente.' }
          $nativeIcon = Run-Godot "--headless --path Voxel-Lab --script res://verify_windows_icon.gd -- `"$exe`"" (Join-Path $testRoot 'native-icon-pe')
          if ($nativeIcon -notmatch 'WINDOWS ICON PE OK') { throw 'EXE sem os seis icones nativos aprovados.' }
          $env:GITHUB_SHA | Set-Content -LiteralPath (Join-Path $dist 'versao-github.txt') -Encoding ascii
          $hash = (Get-FileHash -LiteralPath $exe -Algorithm SHA256).Hash.ToLowerInvariant()
          "$hash  Clareira-Voxel-Lab.exe" | Set-Content -LiteralPath (Join-Path $dist 'SHA256SUMS.txt') -Encoding ascii
          Compress-Archive -Path (Join-Path $dist '*') -DestinationPath 'Clareira-Voxel-Lab-Windows.zip' -Force
          $versionLine = Get-Content -LiteralPath 'Voxel-Lab/project.godot' | Where-Object { $_ -match '^config/version="([0-9]+\.[0-9]+\.[0-9]+)"$' } | Select-Object -First 1
          if (-not $versionLine -or $versionLine -notmatch '^config/version="([0-9]+\.[0-9]+\.[0-9]+)"$') { throw 'Versao do projeto nao localizada.' }
          if ((git rev-parse HEAD).Trim() -ne $env:GITHUB_SHA) { throw 'Checkout divergente do commit compilado.' }
          $zip = Get-Item -LiteralPath 'Clareira-Voxel-Lab-Windows.zip'
          $meta = @{ commit=$env:GITHUB_SHA; run_id=$env:GITHUB_RUN_ID; version=$Matches[1]; zip_bytes=$zip.Length; zip_sha256=(Get-FileHash -LiteralPath $zip.FullName -Algorithm SHA256).Hash.ToLowerInvariant(); exe_sha256=$hash }
          $meta | ConvertTo-Json -Compress | Set-Content -LiteralPath 'release-artifact-manifest.json' -Encoding ascii
