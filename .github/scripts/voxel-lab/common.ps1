          $ErrorActionPreference = 'Stop'
          function Start-Godot([string]$arguments, [string]$profile='') {
            $proc = New-Object System.Diagnostics.Process
            $proc.StartInfo.FileName = $env:GODOT_EXE
            $proc.StartInfo.Arguments = $arguments
            $proc.StartInfo.WorkingDirectory = $env:GITHUB_WORKSPACE
            $proc.StartInfo.UseShellExecute = $false
            $proc.StartInfo.RedirectStandardOutput = $true
            $proc.StartInfo.RedirectStandardError = $true
            $proc.StartInfo.CreateNoWindow = $true
            if ($profile) {
              New-Item -ItemType Directory -Path $profile -Force | Out-Null
              $proc.StartInfo.EnvironmentVariables['APPDATA'] = $profile
              $proc.StartInfo.EnvironmentVariables['LOCALAPPDATA'] = $profile
            }
            [void]$proc.Start()
            return @{ Proc=$proc; Stdout=$proc.StandardOutput.ReadToEndAsync(); Stderr=$proc.StandardError.ReadToEndAsync() }
          }
          function Wait-Godot($running) {
            $proc = $running.Proc
            $stdout = $running.Stdout
            $stderr = $running.Stderr
            if (-not $proc.WaitForExit(180000)) { $proc.Kill(); $proc.WaitForExit(); throw 'Godot timeout.' }
            $rc = $proc.ExitCode
            $output = $stdout.GetAwaiter().GetResult() + "`n" + $stderr.GetAwaiter().GetResult()
            $proc.Dispose()
            Write-Host $output
            if ($rc -ne 0 -or $output -match 'SCRIPT ERROR:|Parse Error') { throw "Godot falhou: $rc" }
            return $output
          }
          function Run-Godot([string]$arguments, [string]$profile='') { return (Wait-Godot (Start-Godot $arguments $profile)) }
          $testRoot = Join-Path $env:RUNNER_TEMP ('clareira-tests-' + [guid]::NewGuid().ToString('N'))
          $null = Run-Godot '--headless --path Voxel-Lab --import'
