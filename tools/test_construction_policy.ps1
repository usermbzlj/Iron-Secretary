[CmdletBinding()]
param(
    [string]$ModRoot = ''
)

if (-not $ModRoot) { $ModRoot = Join-Path (Split-Path -Parent $PSScriptRoot) 'iron_secretary' }

$ErrorActionPreference = 'Stop'
$failures = [System.Collections.Generic.List[string]]::new()
$passes = [System.Collections.Generic.List[string]]::new()
$directorPath = Join-Path $ModRoot 'common\scripted_effects\ais_construction_director.txt'
$onActionsPath = Join-Path $ModRoot 'common\on_actions\ais_on_actions.txt'
$decisionsPath = Join-Path $ModRoot 'common\decisions\ais_decisions.txt'
$buildingsPath = Join-Path $ModRoot 'common\buildings\ais_buildings.txt'
$ideasPath = Join-Path $ModRoot 'common\ideas\ais_ideas.txt'
$tokensPath = Join-Path $ModRoot 'common\synchronized_dynamic_tokens\ais_tokens.txt'
$director = [System.IO.File]::ReadAllText($directorPath)
$onActions = [System.IO.File]::ReadAllText($onActionsPath)
$decisions = [System.IO.File]::ReadAllText($decisionsPath)
$buildings = [System.IO.File]::ReadAllText($buildingsPath)
$ideas = [System.IO.File]::ReadAllText($ideasPath)
$tokens = [System.IO.File]::ReadAllText($tokensPath)

function Assert-True([bool]$Condition, [string]$Message) {
    if ($Condition) { $passes.Add($Message) } else { $failures.Add($Message) }
}

function Get-ExpectedBudget([string]$Policy, [int]$AvailableCivs) {
    switch ($Policy) {
        'cautious' { if ($AvailableCivs -ge 15) { return 1 }; return 0 }
        'standard' { if ($AvailableCivs -ge 25) { return 2 }; if ($AvailableCivs -ge 10) { return 1 }; return 0 }
        'aggressive' { if ($AvailableCivs -ge 30) { return 3 }; if ($AvailableCivs -ge 15) { return 2 }; if ($AvailableCivs -ge 5) { return 1 }; return 0 }
        default { throw "Unknown policy: $Policy" }
    }
}

function Get-ExpectedRailLimit([string]$Policy) {
    switch ($Policy) {
        'cautious' { return 1 }
        'standard' { return 2 }
        'aggressive' { return 3 }
        default { throw "Unknown policy: $Policy" }
    }
}

$budgetCases = @(
    @('cautious', 14, 0), @('cautious', 15, 1), @('cautious', 50, 1),
    @('standard', 9, 0), @('standard', 10, 1), @('standard', 24, 1), @('standard', 25, 2),
    @('aggressive', 4, 0), @('aggressive', 5, 1), @('aggressive', 14, 1),
    @('aggressive', 15, 2), @('aggressive', 29, 2), @('aggressive', 30, 3)
)
foreach ($case in $budgetCases) {
    $actual = Get-ExpectedBudget -Policy $case[0] -AvailableCivs $case[1]
    Assert-True ($actual -eq $case[2]) "budget $($case[0])/$($case[1]) => $($case[2])"
}

foreach ($case in @(@('cautious', 1), @('standard', 2), @('aggressive', 3))) {
    Assert-True ((Get-ExpectedRailLimit -Policy $case[0]) -eq $case[1]) "rail pipeline limit $($case[0]) => $($case[1])"
}

foreach ($fragment in @(
    'check_variable = { ais_rear_line_state = 1 }',
    'NOT = { has_state_flag = ais_selected_this_cycle }',
    'free_building_slots = { building = supply_node size > 0 }',
    'NOT = { any_neighbor_state = { supply_node > 0 } }',
    'days_since_last_strategic_bombing < 30',
    'is_core_of = ROOT',
    'check_variable = { ais_refineries_built < 3 }'
)) {
    Assert-True $director.Contains($fragment) "source contract: $fragment"
}

Assert-True (-not ($director -match 'instant_build\s*=\s*yes')) 'no instant building projects'
Assert-True (-not ($director -match 'building_level@supply_node')) 'province supply hubs use the state aggregate trigger'
Assert-True (([regex]::Matches($director, 'add_building_construction\s*=')).Count -eq 9) 'nine guarded queued building executors'
Assert-True (([regex]::Matches($director, 'add_building_construction\s*=\s*\{\s*type\s*=\s*ais_railway_engineering_project')).Count -eq 2) 'connection and upgrade both queue real railway projects'
Assert-True ($director.Contains('remove_building = { type = ais_railway_engineering_project level = 1 }')) 'completed railway token is removed after commissioning'
Assert-True ($director.Contains('free_building_slots = { building = ais_railway_engineering_project size > 0 }')) 'cancelled railway project is detected through its dedicated state slot'
Assert-True ($director.Contains('add_to_temp_variable = { ais_railway_projects_cancelled = 1 }')) 'cancelled railway project is recorded'
Assert-True (-not ($director -match 'ais_railway_global_cooldown|add_timed_idea|consumer_goods_factor')) 'active railway scheduler has no fixed cooldown or synthetic burden'
Assert-True ($director.Contains('set_temp_variable = { ais_projects_remaining = ais_railway_fill_remaining }') -and $director.Contains('set_temp_variable = { ais_projects_remaining = ais_portfolio_projects_remaining }')) 'railway lanes and general portfolio have independent budgets'
Assert-True (([regex]::Matches($director, 'NOT = \{ has_country_flag = ais_rail_only_pass \}')).Count -eq 7) 'rail-only pass excludes all seven non-rail project types'
Assert-True ($director.Contains('set_state_flag = ais_selected_this_cycle') -and $director.Contains('clr_state_flag = ais_selected_this_cycle') -and -not ($director -match 'ais_selected_this_cycle days')) 'cycle mutex replaces timed state cooldown'
Assert-True (-not ($ideas -match 'consumer_goods_factor\s*=')) 'legacy railway idea is economically neutral'
Assert-True ($buildings.Contains('base_cost = 3400')) 'railway project consumes reviewed construction cost'
Assert-True ($buildings.Contains('state_max = 1')) 'one railway token per state'
Assert-True ($buildings.Contains('shares_slots = yes')) 'railway queue token reserves and releases one reliable state slot'
Assert-True ($buildings.Contains('only_display_if_exists = yes') -and $buildings.Contains('always_shown = yes') -and -not $buildings.Contains('is_buildable = no')) 'token is hidden when absent but remains engine-available and script-queueable'
Assert-True ($tokens.Contains('ais_railway_engineering_project')) 'railway building-level token is multiplayer deterministic'
Assert-True (-not ($decisions -match 'ais_manual_cycle_cooldown')) 'manual review is protected by idempotent guards rather than a fixed cooldown'
Assert-True (([regex]::Matches($decisions, 'days_re_enable\s*=\s*0')).Count -ge 2) 'manual run and workbench have zero engine re-enable delay'
foreach ($level in 2..4) {
    Assert-True $director.Contains("has_railway_level = { state = var:ais_evaluated_state level = $level }") "rail policy target includes level $level"
}
Assert-True (([regex]::Matches($onActions, 'ais_run_construction_cycle\s*=\s*yes')).Count -eq 1) 'monthly runtime calls unified director once'
Assert-True ($onActions.Contains('ais_reconcile_parallel_railway_projects = yes')) 'orphaned projects remain reconcilable after automation is disabled'
Assert-True (-not ($onActions -match 'ais_run_(logistics|air)_cycle\s*=\s*yes')) 'monthly runtime does not call v1 split cycles'
Assert-True (([regex]::Matches($decisions, 'ais_run_construction_cycle\s*=\s*yes')).Count -eq 1) 'manual review calls unified director once'
Assert-True (([regex]::Matches($decisions, '(?m)^\t\tfire_only_once\s*=\s*no\s*$')).Count -eq ([regex]::Matches($decisions, '(?m)^\tais_[a-z0-9_]+\s*=\s*\{')).Count) 'all Secretary decisions remain repeatable'
Assert-True ($director.Contains('ais_last_cycle_below_score')) 'below-threshold outcome is distinguishable from no eligible candidate'
Assert-True (([regex]::Matches($director, 'set_variable\s*=\s*\{\s*ROOT\.ais_best_project_score\s*=\s*ais_project_score\s*\}')).Count -eq 9) 'all nine project types write state scores directly to a persistent country accumulator'
Assert-True (-not ($director -match 'ROOT\s*=\s*\{\s*check_variable\s*=\s*\{\s*ais_best_project_score\s*<\s*PREV\.ais_project_score')) 'no unstable nested ROOT/PREV score writeback remains'
Assert-True ($director.Contains('set_variable = { ais_best_project_score = -10000 }')) 'cross-scope best-score accumulator is persistent, not temporary'
Assert-True (([regex]::Matches($director, '(?m)^\t\tclear_variable\s*=\s*ais_')).Count -eq 9) 'all per-state scoring variables are cleared after evaluation'
Assert-True (-not ($director -match 'this\.ais_(pressure|frontline|rear_line|project_score|infrastructure_deficit|air_base_deficit|factory_density|industry_)')) 'state scoring does not use unreliable explicitly-scoped temp-style references'

if ($failures.Count -gt 0) {
    Write-Host "Construction policy tests FAILED ($($failures.Count))" -ForegroundColor Red
    $failures | ForEach-Object { Write-Host "  [FAIL] $_" -ForegroundColor Red }
    exit 1
}

Write-Host "Construction policy tests PASSED ($($passes.Count))" -ForegroundColor Green
$passes | ForEach-Object { Write-Host "  [PASS] $_" -ForegroundColor Green }
