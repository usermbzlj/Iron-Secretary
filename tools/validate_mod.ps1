[CmdletBinding()]
param(
    [string]$ModRoot = '',
    [string]$GameRoot = 'D:\SteamLibrary\steamapps\common\Hearts of Iron IV'
)

if (-not $ModRoot) { $ModRoot = Join-Path (Split-Path -Parent $PSScriptRoot) 'iron_secretary' }

$ErrorActionPreference = 'Stop'
$failures = [System.Collections.Generic.List[string]]::new()
$checks = [System.Collections.Generic.List[string]]::new()

function Add-Check([string]$Message) {
    $checks.Add($Message)
}

function Add-Failure([string]$Message) {
    $failures.Add($Message)
}

function Test-ClausewitzBraces([string]$Path) {
    $text = [System.IO.File]::ReadAllText($Path)
    $depth = 0
    $inQuote = $false
    $inComment = $false
    $line = 1
    $lastOpenLine = 0

    for ($index = 0; $index -lt $text.Length; $index++) {
        $char = $text[$index]
        if ($char -eq "`n") {
            $line++
            $inComment = $false
            continue
        }
        if ($inComment) { continue }
        if (-not $inQuote -and $char -eq '#') {
            $inComment = $true
            continue
        }
        if ($char -eq '"') {
            $inQuote = -not $inQuote
            continue
        }
        if ($inQuote) { continue }
        if ($char -eq '{') {
            $depth++
            $lastOpenLine = $line
        }
        elseif ($char -eq '}') {
            $depth--
            if ($depth -lt 0) {
                Add-Failure "$Path has an unexpected closing brace at line $line"
                return
            }
        }
    }

    if ($inQuote) { Add-Failure "$Path ends inside a quoted string" }
    if ($depth -ne 0) { Add-Failure "$Path has $depth unclosed brace(s); last opening line $lastOpenLine" }
}

if (-not (Test-Path -LiteralPath $ModRoot -PathType Container)) {
    throw "Mod root does not exist: $ModRoot"
}

$scriptFiles = Get-ChildItem -LiteralPath $ModRoot -Recurse -File |
    Where-Object { $_.Extension -in '.txt', '.mod' }
foreach ($file in $scriptFiles) {
    Test-ClausewitzBraces $file.FullName
}
Add-Check "Clausewitz brace and quote scan: $($scriptFiles.Count) files"

$descriptor = Join-Path $ModRoot 'descriptor.mod'
if (-not (Test-Path -LiteralPath $descriptor)) {
    Add-Failure 'descriptor.mod is missing'
}
else {
    $descriptorText = [System.IO.File]::ReadAllText($descriptor)
    foreach ($needle in @('version="2.1.0"', 'supported_version="1.19.*"', 'name="Iron Secretary')) {
        if (-not $descriptorText.Contains($needle)) { Add-Failure "descriptor.mod is missing: $needle" }
    }
    Add-Check 'Descriptor metadata and supported version'
}

$localisationFiles = Get-ChildItem -LiteralPath (Join-Path $ModRoot 'localisation') -Recurse -Filter '*.yml' -File
$localisationMaps = @{}
foreach ($file in $localisationFiles) {
    $bytes = [System.IO.File]::ReadAllBytes($file.FullName)
    if ($bytes.Length -lt 3 -or $bytes[0] -ne 0xEF -or $bytes[1] -ne 0xBB -or $bytes[2] -ne 0xBF) {
        Add-Failure "$($file.FullName) must be UTF-8 with BOM"
    }
    $text = [System.IO.File]::ReadAllText($file.FullName)
    $header = ($text -split "`r?`n", 2)[0]
    if ($header -notmatch '^l_(english|simp_chinese):$') {
        Add-Failure "$($file.FullName) has an invalid language header: $header"
    }
    $keys = [regex]::Matches($text, '(?m)^\s+([A-Za-z0-9_.-]+):') | ForEach-Object { $_.Groups[1].Value }
    $duplicates = $keys | Group-Object | Where-Object Count -gt 1
    foreach ($duplicate in $duplicates) {
        Add-Failure "$($file.FullName) has duplicate localisation key: $($duplicate.Name)"
    }
    $localisationMaps[$header.TrimEnd(':')] = [System.Collections.Generic.HashSet[string]]::new([string[]]$keys)
}
Add-Check "UTF-8 BOM, headers and duplicate localisation keys: $($localisationFiles.Count) files"

$requiredKeys = [System.Collections.Generic.HashSet[string]]::new()
$decisionText = [System.IO.File]::ReadAllText((Join-Path $ModRoot 'common\decisions\ais_decisions.txt'))
$decisionIds = [regex]::Matches($decisionText, '(?m)^\t(ais_[a-z0-9_]+)\s*=\s*\{') | ForEach-Object { $_.Groups[1].Value }
$repeatableDecisionCount = ([regex]::Matches($decisionText, '(?m)^\t\tfire_only_once\s*=\s*no\s*$')).Count
if ($repeatableDecisionCount -ne $decisionIds.Count) {
    Add-Failure "All Secretary decisions must be repeatable; found $repeatableDecisionCount fire_only_once guards for $($decisionIds.Count) decisions"
}
if ($decisionText -match 'ais_manual_cycle_cooldown') {
    Add-Failure 'Manual review still uses a fixed cooldown instead of the director idempotency guards'
}
foreach ($id in @('ais_secretary_category') + $decisionIds) {
    [void]$requiredKeys.Add($id)
    [void]$requiredKeys.Add("${id}_desc")
}
foreach ($relativePath in @('common\ideas\ais_ideas.txt', 'common\unit_medals\ais_unit_medals.txt')) {
    $content = [System.IO.File]::ReadAllText((Join-Path $ModRoot $relativePath))
    $ids = [regex]::Matches($content, '(?m)^\t\t?(ais_[a-z0-9_]+)\s*=\s*\{') | ForEach-Object { $_.Groups[1].Value }
    foreach ($id in $ids) {
        [void]$requiredKeys.Add($id)
        [void]$requiredKeys.Add("${id}_desc")
    }
}
$buildingPath = Join-Path $ModRoot 'common\buildings\ais_buildings.txt'
if (Test-Path -LiteralPath $buildingPath) {
    $buildingContent = [System.IO.File]::ReadAllText($buildingPath)
    $buildingIds = [regex]::Matches($buildingContent, '(?m)^\t(ais_[a-z0-9_]+)\s*=\s*\{') | ForEach-Object { $_.Groups[1].Value }
    foreach ($id in $buildingIds) {
        [void]$requiredKeys.Add($id)
        [void]$requiredKeys.Add("${id}_desc")
    }
}
else {
    Add-Failure 'Railway engineering construction building is missing'
}
$eventText = [System.IO.File]::ReadAllText((Join-Path $ModRoot 'events\ais_events.txt'))
$eventIds = [regex]::Matches($eventText, '(?m)^\s*id\s*=\s*(ais\.\d+)') | ForEach-Object { $_.Groups[1].Value }
foreach ($id in $eventIds) {
    foreach ($suffix in @('t', 'd', 'a')) { [void]$requiredKeys.Add("$id.$suffix") }
}
$scriptedLocalisationPath = Join-Path $ModRoot 'common\scripted_localisation\ais_scripted_localisation.txt'
if (Test-Path -LiteralPath $scriptedLocalisationPath) {
    $scriptedLocalisationText = [System.IO.File]::ReadAllText($scriptedLocalisationPath)
    $scriptedLocalisationKeys = [regex]::Matches($scriptedLocalisationText, '(?m)^\s*localization_key\s*=\s*([A-Za-z0-9_.-]+)') |
        ForEach-Object { $_.Groups[1].Value }
    foreach ($key in $scriptedLocalisationKeys) { [void]$requiredKeys.Add($key) }
}
else {
    Add-Failure 'Scripted localisation for the construction dashboard is missing'
}
foreach ($language in @('l_english', 'l_simp_chinese')) {
    if (-not $localisationMaps.ContainsKey($language)) {
        Add-Failure "Missing localisation language: $language"
        continue
    }
    foreach ($key in $requiredKeys) {
        if (-not $localisationMaps[$language].Contains($key)) {
            Add-Failure "$language is missing localisation key: $key"
        }
    }
}
Add-Check "English and Simplified Chinese localisation coverage: $($requiredKeys.Count) required keys"

if (Test-Path -LiteralPath $GameRoot -PathType Container) {
    $interfaceRoot = Join-Path $GameRoot 'interface'
    $interfaceText = [System.Text.StringBuilder]::new()
    foreach ($gfxFile in Get-ChildItem -LiteralPath $interfaceRoot -Filter '*.gfx' -File) {
        [void]$interfaceText.AppendLine([System.IO.File]::ReadAllText($gfxFile.FullName))
    }
    $allModText = ($scriptFiles | ForEach-Object { [System.IO.File]::ReadAllText($_.FullName) }) -join "`n"
    $gfxIds = [regex]::Matches($allModText, 'GFX_(?:decision|report_event|medal)_[A-Za-z0-9_]+') |
        ForEach-Object Value | Sort-Object -Unique
    foreach ($gfxId in $gfxIds) {
        if (-not $interfaceText.ToString().Contains($gfxId)) {
            Add-Failure "Game interface does not define sprite: $gfxId"
        }
    }
    foreach ($ideaPicture in @('generic_army_war_college', 'generic_railroads')) {
        if (-not $interfaceText.ToString().Contains("GFX_idea_$ideaPicture")) {
            Add-Failure "Game interface does not define idea picture: GFX_idea_$ideaPicture"
        }
    }
    Add-Check "Referenced game sprites: $($gfxIds.Count + 2) definitions"

    $effectDocs = [System.IO.File]::ReadAllText((Join-Path $GameRoot 'documentation\effects_documentation.md'))
    $triggerDocs = [System.IO.File]::ReadAllText((Join-Path $GameRoot 'documentation\triggers_documentation.md'))
    foreach ($effect in @('add_building_construction', 'add_to_array', 'build_railway', 'clear_array', 'clear_variable', 'create_import', 'for_each_scope_loop', 'get_sorted_scored_countries_temp', 'get_supply_vehicles_temp', 'meta_effect', 'remove_building')) {
        if (-not $effectDocs.Contains("## $effect")) { Add-Failure "Installed game does not document required effect: $effect" }
    }
    foreach ($trigger in @('can_build_railway', 'days_since_last_strategic_bombing', 'divisions_in_state', 'free_building_slots', 'has_railway_connection', 'has_railway_level', 'is_controlled_by', 'num_of_civilian_factories_available_for_projects')) {
        if (-not $triggerDocs.Contains("## $trigger")) { Add-Failure "Installed game does not document required trigger: $trigger" }
    }
    Add-Check 'Critical effects and triggers exist in the installed game documentation'
}
else {
    Add-Check "Game path unavailable; skipped installed-game API and sprite checks: $GameRoot"
}

$directorPath = Join-Path $ModRoot 'common\scripted_effects\ais_construction_director.txt'
$onActionsPath = Join-Path $ModRoot 'common\on_actions\ais_on_actions.txt'
$tokensPath = Join-Path $ModRoot 'common\synchronized_dynamic_tokens\ais_tokens.txt'
if (-not (Test-Path -LiteralPath $directorPath)) {
    Add-Failure 'Construction director implementation is missing'
}
else {
    $directorText = [System.IO.File]::ReadAllText($directorPath)
    $policyNeedles = @(
        'ais_run_construction_cycle = {',
        'num_of_civilian_factories_available_for_projects',
        'set_temp_variable = { ais_capacity_threshold = 15 }',
        'set_temp_variable = { ais_capacity_threshold = 10 }',
        'set_temp_variable = { ais_capacity_threshold = 5 }',
        'NOT = { has_state_flag = ais_selected_this_cycle }',
        'set_state_flag = ais_selected_this_cycle',
        'clr_state_flag = ais_selected_this_cycle',
        'set_temp_variable = { ais_projects_remaining = ais_railway_fill_remaining }',
        'set_country_flag = ais_rail_only_pass',
        'set_temp_variable = { ais_projects_remaining = ais_portfolio_projects_remaining }',
        'has_railway_connection = {',
        'can_build_railway = {',
        'check_variable = { ais_supply_hubs_built < 2 }',
        'check_variable = { ais_supply_hubs_built < 4 }',
        'check_variable = { ais_supply_hubs_built < 6 }',
        'check_variable = { ais_refineries_built < 3 }',
        'days_since_last_strategic_bombing < 30',
        'get_supply_vehicles_temp = { var = ais_train_stock type = train }',
        'get_supply_vehicles_temp = { var = ais_truck_stock type = truck }',
        'ais_reconcile_parallel_railway_projects = {',
        'add_building_construction = { type = ais_railway_engineering_project level = 1 instant_build = no }',
        'remove_building = { type = ais_railway_engineering_project level = 1 }',
        'set_variable = { ais_parallel_railway_limit = 1 }',
        'set_variable = { ais_parallel_railway_limit = 2 }',
        'set_variable = { ais_parallel_railway_limit = 3 }',
        'has_state_flag = ais_railway_project_connection',
        'has_state_flag = ais_railway_project_upgrade',
        'free_building_slots = { building = ais_railway_engineering_project size > 0 }',
        'ais_eligible_project_evaluations',
        'ais_cycle_best_score',
        'ais_last_cycle_below_score'
    )
    foreach ($needle in $policyNeedles) {
        if (-not $directorText.Contains($needle)) { Add-Failure "Construction safety contract is missing: $needle" }
    }
    foreach ($type in 1..9) {
        if (-not $directorText.Contains("set_variable = { ROOT.ais_best_project_type = $type }")) {
            Add-Failure "Construction director is missing project type $type"
        }
    }
    $queueCount = ([regex]::Matches($directorText, 'add_building_construction\s*=')).Count
    $slotGuardCount = ([regex]::Matches($directorText, 'free_building_slots\s*=')).Count
    if ($queueCount -ne 9) { Add-Failure "Construction director must have exactly 9 queued building executors; found $queueCount" }
    if ($slotGuardCount -lt 9) { Add-Failure "Every queued building class needs a free-slot guard; found $slotGuardCount" }
    if ($directorText -match 'instant_build\s*=\s*yes') { Add-Failure 'Construction director contains forbidden instant building construction' }
    if ($directorText -match 'ais_railway_global_cooldown|add_timed_idea|consumer_goods_factor') { Add-Failure 'Railway scheduling still contains a fixed cooldown or synthetic economic burden' }
    if ($directorText -match 'ROOT\s*=\s*\{\s*check_variable\s*=\s*\{\s*ais_best_project_score\s*<\s*PREV\.ais_project_score') {
        Add-Failure 'Construction scoring uses the broken nested ROOT/PREV writeback pattern'
    }
    $directScoreWritebacks = ([regex]::Matches($directorText, 'set_variable\s*=\s*\{\s*ROOT\.ais_best_project_score\s*=\s*ais_project_score\s*\}')).Count
    if ($directScoreWritebacks -ne 9) { Add-Failure "Each project type needs a direct state-to-country score writeback; found $directScoreWritebacks" }
    if (-not $directorText.Contains('set_variable = { ais_best_project_score = -10000 }')) { Add-Failure 'Best-project accumulator must be a persistent country variable for cross-scope reliability' }
    if (([regex]::Matches($directorText, '(?m)^\t\tclear_variable\s*=\s*ais_')).Count -ne 9) { Add-Failure 'State scoring variables are not fully cleared after each state evaluation' }
    if ($directorText -match 'this\.ais_(pressure|frontline|rear_line|project_score|infrastructure_deficit|air_base_deficit|factory_density|industry_)') { Add-Failure 'State scoring still uses unreliable explicitly-scoped temp-style variable references' }

    $hubSection = $directorText.Substring($directorText.IndexOf('# Type 2:'), $directorText.IndexOf('# Type 3:') - $directorText.IndexOf('# Type 2:'))
    if (-not $hubSection.Contains('check_variable = { ais_rear_line_state = 1 }')) { Add-Failure 'Supply hubs are not structurally restricted to the rear line' }
    if (-not $hubSection.Contains('free_building_slots = { building = supply_node size > 0 }')) { Add-Failure 'Supply hubs lack a free-slot guard' }
    $airSection = $directorText.Substring($directorText.IndexOf('# Type 4:'), $directorText.IndexOf('# Type 5:') - $directorText.IndexOf('# Type 4:'))
    if (-not $airSection.Contains('check_variable = { ais_rear_line_state = 1 }')) { Add-Failure 'Air bases are not structurally restricted to the rear line' }
    $industrySection = $directorText.Substring($directorText.IndexOf('# Type 6:'), $directorText.IndexOf('# Type 8:') - $directorText.IndexOf('# Type 6:'))
    if (($industrySection -split 'is_core_of = ROOT').Count -lt 3) { Add-Failure 'Civilian and military factories must both be core-state only' }
    $railUpgradeSection = $directorText.Substring($directorText.IndexOf('# Type 9:'), $directorText.IndexOf('# Type 2:') - $directorText.IndexOf('# Type 9:'))
    foreach ($level in 2..4) {
        if (-not $railUpgradeSection.Contains("has_railway_level = { state = var:ais_evaluated_state level = $level }")) {
            Add-Failure "Railway policy is missing corridor level target $level"
        }
    }
    if ($buildingContent -notmatch 'base_cost\s*=\s*3400') { Add-Failure 'Railway engineering token cost is not the reviewed 3400 construction points' }
    if ($buildingContent -notmatch 'state_max\s*=\s*1') { Add-Failure 'Railway engineering token must be limited to one per state' }
    if ($buildingContent -notmatch 'shares_slots\s*=\s*yes') { Add-Failure 'Railway engineering token must reserve a real state slot so queue and cancellation state remain observable' }
    if ($buildingContent -notmatch 'only_display_if_exists\s*=\s*yes' -or $buildingContent -notmatch 'always_shown\s*=\s*yes' -or $buildingContent -match 'is_buildable\s*=\s*no') {
        Add-Failure 'Railway token must stay hidden when absent while remaining engine-available for its scriptable construction slot'
    }
    if (-not (Test-Path -LiteralPath $tokensPath) -or -not ([System.IO.File]::ReadAllText($tokensPath).Contains('ais_railway_engineering_project'))) {
        Add-Failure 'Railway building-level dynamic token is not registered for deterministic multiplayer use'
    }
    $ideaText = [System.IO.File]::ReadAllText((Join-Path $ModRoot 'common\ideas\ais_ideas.txt'))
    if ($ideaText -match 'consumer_goods_factor\s*=') { Add-Failure 'Legacy railway burden still changes consumer goods' }
    Add-Check 'Construction Director 2.1 parallel queue, commissioning, cancellation and no-burden safety contract'
}

if (Test-Path -LiteralPath $onActionsPath) {
    $onActionsText = [System.IO.File]::ReadAllText($onActionsPath)
    if (([regex]::Matches($onActionsText, 'ais_run_construction_cycle\s*=\s*yes')).Count -ne 1) {
        Add-Failure 'Monthly on_action must invoke the unified construction director exactly once'
    }
    if ($onActionsText -match 'ais_run_(logistics|air)_cycle\s*=\s*yes') {
        Add-Failure 'Monthly on_action still invokes a legacy split construction cycle'
    }
    if (-not $onActionsText.Contains('ais_reconcile_parallel_railway_projects = yes')) {
        Add-Failure 'Monthly runtime does not reconcile queued railway projects after automation is disabled'
    }
    Add-Check 'Unified monthly runtime path and retired v1 isolation'
}

if ($failures.Count -gt 0) {
    Write-Host "Iron Secretary validation FAILED ($($failures.Count) issue(s))" -ForegroundColor Red
    foreach ($failure in $failures) { Write-Host "  [FAIL] $failure" -ForegroundColor Red }
    exit 1
}

Write-Host 'Iron Secretary validation PASSED' -ForegroundColor Green
foreach ($check in $checks) { Write-Host "  [PASS] $check" -ForegroundColor Green }
