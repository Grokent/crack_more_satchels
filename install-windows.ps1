<#
.SYNOPSIS
    CRACK - 8 Hotbar Slots: Windows installer.

.DESCRIPTION
    Finds the extracted package payload and the CRACK game folder, copies the
    bundled BepInEx + plugin into the game, then clears any old Proton-only
    launch option. Native Windows needs no launch option because BepInEx loads
    through winhttp.dll. Safe to run after extracting the zip anywhere,
    including a subfolder of the game folder.

.PARAMETER GameDir
    Optional explicit game folder.

.PARAMETER NoLaunchOptions
    Skip editing Steam's localconfig.vdf.

.EXAMPLE
    install-windows.bat

.EXAMPLE
    powershell -ExecutionPolicy Bypass -File .\install-windows.ps1 -GameDir "D:\SteamLibrary\steamapps\common\CRACK"
#>
param(
    [string]$GameDir = "",
    [switch]$NoLaunchOptions
)

$ErrorActionPreference = "Stop"
$AppId = "4312190"
# Native Windows loads BepInEx through winhttp.dll automatically. Launch
# options must stay empty; the WINEDLLOVERRIDES form is only for Proton.
$LaunchOption = ""
$script:LogPath = Join-Path $env:TEMP "CrackHotbar8-install.log"

try {
    Set-Content -LiteralPath $script:LogPath -Value (
        "CRACK 8 Hotbar Slots installer" + [Environment]::NewLine +
        "Started: " + (Get-Date).ToString("s") + [Environment]::NewLine
    ) -Encoding UTF8
}
catch {
    $script:LogPath = Join-Path $PSScriptRoot "CrackHotbar8-install.log"
    Set-Content -LiteralPath $script:LogPath -Value "CRACK 8 Hotbar Slots installer" -Encoding UTF8
}

function Log {
    param([string]$Message)
    Write-Host $Message
    try { Add-Content -LiteralPath $script:LogPath -Value $Message -Encoding UTF8 } catch { }
}

function Fail {
    param([string]$Message)
    Log ""
    Log "ERROR: $Message"
    Log ""
    Log "Details were written to: $script:LogPath"
    Log "If the game is under Program Files, right-click install-windows.bat and choose"
    Log "'Run as administrator', then try again."
    exit 1
}

function Test-GameDir {
    param([string]$Dir)
    if (-not $Dir -or -not (Test-Path -LiteralPath $Dir)) { return $false }
    return (Test-Path -LiteralPath (Join-Path $Dir "CRACK_Data")) -or
           (Test-Path -LiteralPath (Join-Path $Dir "CRACK.exe")) -or
           (Test-Path -LiteralPath (Join-Path $Dir "CRACK.x86_64"))
}

function Get-Ancestors {
    param([string]$Path)
    $current = [IO.Path]::GetFullPath($Path)
    while ($true) {
        $parent = Split-Path $current -Parent
        if (-not $parent -or $parent -eq $current) { break }
        $current = $parent
        $current
    }
}

function Find-Payload {
    param([string]$Start)

    $candidates = New-Object System.Collections.Generic.List[string]
    $candidates.Add($Start)

    # Check ancestors directly (package extracted into the game or a parent).
    foreach ($ancestor in (Get-Ancestors $Start)) {
        $candidates.Add($ancestor)
    }

    # Also look one level down from the script folder and its parent, in case
    # the zip was extracted into a subfolder.
    $searchRoots = @($Start, (Split-Path $Start -Parent))
    foreach ($root in $searchRoots) {
        if (-not $root -or -not (Test-Path -LiteralPath $root)) { continue }
        try {
            foreach ($child in (Get-ChildItem -LiteralPath $root -Directory -ErrorAction SilentlyContinue)) {
                $candidates.Add($child.FullName)
            }
        }
        catch { }
    }

    foreach ($candidate in $candidates) {
        if (Test-Path -LiteralPath (Join-Path $candidate "BepInEx\core\BepInEx.dll")) {
            return $candidate
        }
    }
    return $null
}

function Get-SteamRoots {
    $roots = New-Object System.Collections.Generic.List[string]

    $reg = Get-ItemProperty -Path "HKCU:\Software\Valve\Steam" -Name SteamPath -ErrorAction SilentlyContinue
    if ($reg -and $reg.SteamPath) {
        $roots.Add($reg.SteamPath.Replace("/", "\"))
    }

    $reg = Get-ItemProperty -Path "HKLM:\SOFTWARE\WOW6432Node\Valve\Steam" -Name InstallPath -ErrorAction SilentlyContinue
    if ($reg -and $reg.InstallPath) {
        $roots.Add($reg.InstallPath.Replace("/", "\"))
    }

    foreach ($base in @(${env:ProgramFiles(x86)}, $env:ProgramFiles)) {
        if ($base) {
            $candidate = Join-Path $base "Steam"
            if (Test-Path -LiteralPath $candidate) { $roots.Add($candidate) }
        }
    }

    $unique = New-Object System.Collections.Generic.List[string]
    foreach ($root in $roots) {
        if ($root -and (Test-Path -LiteralPath $root)) {
            $full = (Resolve-Path -LiteralPath $root).Path
            if (-not $unique.Contains($full)) { $unique.Add($full) }
        }
    }
    return $unique
}

function Get-LibraryPaths {
    param([string]$SteamRoot)

    $paths = New-Object System.Collections.Generic.List[string]
    $main = Join-Path $SteamRoot "steamapps\common"
    if (Test-Path -LiteralPath $main) { $paths.Add($main) }

    $vdf = Join-Path $SteamRoot "steamapps\libraryfolders.vdf"
    if (Test-Path -LiteralPath $vdf) {
        $text = [IO.File]::ReadAllText($vdf)
        foreach ($m in [regex]::Matches($text, '"path"\s+"([^"]+)"')) {
            $library = $m.Groups[1].Value.Replace("\\", "\")
            $common = Join-Path $library "steamapps\common"
            if ((Test-Path -LiteralPath $common) -and -not $paths.Contains($common)) {
                $paths.Add($common)
            }
        }
    }
    return $paths
}

function Find-GameDir {
    param([string]$Start, $SteamRoots)

    # Extracted inside (or above) the game folder.
    $probe = $Start
    foreach ($candidate in @($probe) + @(Get-Ancestors $Start)) {
        if (Test-GameDir $candidate) { return $candidate }
        $child = Join-Path $candidate "CRACK"
        if (Test-GameDir $child) { return $child }
    }

    foreach ($root in $SteamRoots) {
        foreach ($common in (Get-LibraryPaths $root)) {
            $candidate = Join-Path $common "CRACK"
            if (Test-GameDir $candidate) { return $candidate }
        }
    }
    return $null
}

function Find-MatchingBrace {
    param([string]$Text, [int]$Open)
    $depth = 0
    $inString = $false
    $escaped = $false
    for ($i = $Open; $i -lt $Text.Length; $i++) {
        $c = $Text[$i]
        if ($inString) {
            if ($escaped) { $escaped = $false }
            elseif ($c -eq [char]0x5C) { $escaped = $true }
            elseif ($c -eq '"') { $inString = $false }
        }
        else {
            if ($c -eq '"') { $inString = $true }
            elseif ($c -eq '{') { $depth++ }
            elseif ($c -eq '}') {
                $depth--
                if ($depth -eq 0) { return $i }
            }
        }
    }
    return -1
}

function Find-AppBlock {
    param([string]$Text)
    $pattern = '"' + [regex]::Escape($AppId) + '"\s*\r?\n[ \t]*\{'
    foreach ($candidate in [regex]::Matches($Text, $pattern)) {
        $open = $Text.IndexOf('{', $candidate.Index)
        $close = Find-MatchingBrace -Text $Text -Open $open
        if ($close -lt 0) { continue }
        $block = $Text.Substring($open, $close - $open + 1)
        if ($block.Contains('"LastPlayed"') -or $block.Contains('"LaunchOptions"')) {
            return [pscustomobject]@{
                Start = $candidate.Index
                Open = $open
                Close = $close
                Indent = [regex]::Match(
                    $Text.Substring($Text.LastIndexOf("`n", $candidate.Index) + 1,
                        $candidate.Index - ($Text.LastIndexOf("`n", $candidate.Index) + 1)),
                    '^[ \t]*').Value
            }
        }
    }
    return $null
}

function Set-AppLaunchOptions {
    param([string]$Path, [string]$Options)

    $text = [IO.File]::ReadAllText($Path)
    $eol = if ($text.Contains("`r`n")) { "`r`n" } else { "`n" }
    $escaped = $Options.Replace("\", "\\").Replace('"', '\"')

    $target = Find-AppBlock -Text $text
    if ($target) {
        $block = $text.Substring($target.Open, $target.Close - $target.Open + 1)
        $childIndent = $target.Indent + "`t"
        $launchPattern = '(?m)^([ \t]*)"LaunchOptions"[ \t]*"(?:\\.|[^"\\])*"[ \t]*$'
        $launchMatch = [regex]::Match($block, $launchPattern)
        $newLine = $childIndent + '"LaunchOptions"' + "`t`t" + '"' + $escaped + '"'

        if ($launchMatch.Success) {
            $replacement = $launchMatch.Groups[1].Value + '"LaunchOptions"' + "`t`t" + '"' + $escaped + '"'
            $block = $block.Substring(0, $launchMatch.Index) + $replacement +
                     $block.Substring($launchMatch.Index + $launchMatch.Length)
        }
        else {
            $firstEol = $block.IndexOf($eol)
            $insertAt = if ($firstEol -ge 0) { $firstEol + $eol.Length } else { 1 }
            $block = $block.Substring(0, $insertAt) + $newLine + $eol +
                     $block.Substring($insertAt)
        }
        $newText = $text.Substring(0, $target.Open) + $block + $text.Substring($target.Close + 1)
    }
    else {
        # The app has no entry yet. Create one under the "apps" section.
        $apps = [regex]::Match($text, '(?m)^([ \t]*)"apps"[ \t]*\r?\n\1\{')
        if (-not $apps.Success) {
            throw "AppID $AppId is not present and the 'apps' section was not found in $Path."
        }
        $open = $text.IndexOf('{', $apps.Index)
        $close = Find-MatchingBrace -Text $text -Open $open
        if ($close -lt 0) {
            throw "Could not parse the 'apps' section in $Path."
        }
        $baseIndent = $apps.Groups[1].Value
        $childIndent = $baseIndent + "`t"
        $grandIndent = $childIndent + "`t"
        $block = $childIndent + '"' + $AppId + '"' + $eol +
                 $childIndent + '{' + $eol +
                 $grandIndent + '"LaunchOptions"' + "`t`t" + '"' + $escaped + '"' + $eol +
                 $childIndent + '}' + $eol
        $lineStart = $text.LastIndexOf("`n", $close) + 1
        if ($lineStart -lt 0) { $lineStart = $close }
        $newText = $text.Substring(0, $lineStart) + $block + $text.Substring($lineStart)
    }

    if ($newText -eq $text) { return $false }
    Copy-Item -LiteralPath $Path -Destination ($Path + ".CrackHotbar8.bak") -Force
    [IO.File]::WriteAllText($Path, $newText, [Text.UTF8Encoding]::new($false))
    return $true
}

function Get-LaunchOptionsValue {
    param([string]$Path)
    $text = [IO.File]::ReadAllText($Path)
    $target = Find-AppBlock -Text $text
    if (-not $target) { return $null }
    $block = $text.Substring($target.Open, $target.Close - $target.Open + 1)
    $match = [regex]::Match(
        $block, '(?m)^[ \t]*"LaunchOptions"[ \t]*"((?:\\.|[^"\\])*)"[ \t]*$')
    if ($match.Success) { return $match.Groups[1].Value }
    return $null
}

function Invoke-LaunchOptionUpdate {
    param($SteamRoots)

    $configs = New-Object System.Collections.Generic.List[object]
    foreach ($root in $SteamRoots) {
        $userdata = Join-Path $root "userdata"
        if (-not (Test-Path -LiteralPath $userdata)) { continue }
        foreach ($file in (Get-ChildItem -LiteralPath $userdata -Filter localconfig.vdf -Recurse -ErrorAction SilentlyContinue)) {
            if ($file.FullName -like "*\config\localconfig.vdf") { $configs.Add($file) }
        }
    }

    if ($configs.Count -eq 0) {
        Log "No Steam localconfig.vdf found. On Windows no launch option is needed."
        return $false
    }

    $managedPattern = 'WINEDLLOVERRIDES|run_bepinex\.sh'
    $changed = 0
    foreach ($config in $configs) {
        try {
            $current = Get-LaunchOptionsValue -Path $config.FullName
            if ($null -eq $current) {
                Log "No launch option present (correct for Windows): $($config.FullName)"
                $changed++
                continue
            }
            if ($current.Trim() -eq "") {
                Log "Launch options already empty: $($config.FullName)"
                $changed++
                continue
            }
            if ($current -notmatch $managedPattern) {
                Log "Preserving unrelated custom launch options: $($config.FullName)"
                Log "  $current"
                $changed++
                continue
            }
            if (Set-AppLaunchOptions -Path $config.FullName -Options "") {
                Log "Cleared the old BepInEx/Proton launch option: $($config.FullName)"
                $changed++
            }
            else {
                Log "Launch options already correct: $($config.FullName)"
                $changed++
            }
        }
        catch {
            Log "Could not update $($config.FullName): $($_.Exception.Message)"
        }
    }

    if ($changed -eq 0) {
        Log "Could not update any Steam config."
        Log "Open Steam > CRACK > Properties > Launch Options and clear the field."
        return $false
    }
    return $true
}

Log "CRACK - 8 Hotbar Slots installer"
Log "Log file: $script:LogPath"
Log ""

$payload = Find-Payload -Start $PSScriptRoot
if (-not $payload) {
    Fail "Could not find the package payload (BepInEx\core\BepInEx.dll). Run this from the folder you extracted, or extract the zip again."
}
Log "Package payload: $payload"

$steamRoots = Get-SteamRoots
if ($steamRoots.Count -eq 0) {
    Log "Warning: no Steam installation found in the registry or Program Files."
}

if (-not $GameDir) {
    $GameDir = Find-GameDir -Start $PSScriptRoot -SteamRoots $steamRoots
}

while (-not (Test-GameDir $GameDir)) {
    Log "Could not locate the CRACK game folder automatically."
    $entry = Read-Host "Enter the full path to the CRACK folder (or press Enter to cancel)"
    if (-not $entry) { Fail "Install cancelled; game folder not found." }
    $entry = $entry.Trim('"').Trim()
    if (Test-GameDir $entry) { $GameDir = $entry; break }
    $child = Join-Path $entry "CRACK"
    if (Test-GameDir $child) { $GameDir = $child; break }
    Log "That folder does not contain CRACK_Data, CRACK.exe, or CRACK.x86_64."
}

$GameDir = (Resolve-Path -LiteralPath $GameDir).Path
Log "Game folder: $GameDir"

# Copy first. This must work even if Steam is still open.
try {
    $sourceBepInEx = Join-Path $payload "BepInEx"
    $destBepInEx = Join-Path $GameDir "BepInEx"
    New-Item -ItemType Directory -Path $destBepInEx -Force | Out-Null
    Copy-Item -Path (Join-Path $sourceBepInEx "*") -Destination $destBepInEx -Recurse -Force
    foreach ($file in @("run_bepinex.sh", "libdoorstop.so", ".doorstop_version", "winhttp.dll", "doorstop_config.ini")) {
        $source = Join-Path $payload $file
        if (Test-Path -LiteralPath $source) {
            Copy-Item -LiteralPath $source -Destination $GameDir -Force
        }
    }
}
catch {
    Fail "Copying BepInEx failed: $($_.Exception.Message)"
}

$plugin = Join-Path $GameDir "BepInEx\plugins\CrackHotbar8\CrackHotbar8.dll"
if (-not (Test-Path -LiteralPath $plugin)) {
    Fail "BepInEx was copied, but the plugin DLL is missing. The package may be incomplete."
}
Log "Copied BepInEx and plugin."

if (-not $NoLaunchOptions) {
    $steamRunning = Get-Process -Name steam -ErrorAction SilentlyContinue
    while ($steamRunning) {
        Log ""
        Log "Steam is running. Steam will overwrite its config when it exits, so close"
        Log "Steam completely (Steam > Exit), then continue."
        $answer = Read-Host "Press Enter after closing Steam, or type 'skip'"
        if ($answer -and $answer.Trim().ToLower() -eq "skip") {
            $NoLaunchOptions = $true
            break
        }
        $steamRunning = Get-Process -Name steam -ErrorAction SilentlyContinue
    }
}

if ($NoLaunchOptions) {
    Log "Skipped launch-option editing."
    Log "On Windows no launch option is needed. If you have an old"
    Log "WINEDLLOVERRIDES entry, clear it in Steam > CRACK > Properties > Launch Options."
}
else {
    Log "Checking Steam launch options (Windows needs none)..."
    Invoke-LaunchOptionUpdate -SteamRoots $steamRoots | Out-Null
}

Log ""
Log "Done."
Log "Start Steam and launch CRACK normally."
Log "Check $GameDir\BepInEx\LogOutput.log for:"
Log "  [Info   : CRACK - 8 Hotbar Slots] 8-slot hotbar loaded (limit 8); keys 1-8 select slots 1-8."
exit 0
