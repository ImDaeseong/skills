param(
    [string]$Root = (Split-Path -Parent $PSScriptRoot),
    [datetime]$AsOfDate = (Get-Date).Date
)

$errors = [System.Collections.Generic.List[string]]::new()

$behaviorValidation = & powershell.exe -NoProfile -File (Join-Path $PSScriptRoot 'validate_behavior_and_dependencies.ps1') -Root $Root 2>&1
if ($LASTEXITCODE -ne 0) {
    $behaviorValidation | ForEach-Object { Write-Error $_ }
    throw 'behavior and dependency validation failed'
}

# Exclude gitignored runtime-dependency clones (e.g. last30days/, marketingskills/) from
# the workspace scan - these are third-party skills cloned on demand per README, not this
# workspace's own skills, and must not be validated against this repo's own policy.
$gitignorePath = Join-Path $Root '.gitignore'
$ignoredTopLevelDirs = @()
if (Test-Path -LiteralPath $gitignorePath) {
    $ignoredTopLevelDirs = Get-Content -LiteralPath $gitignorePath |
        Where-Object { $_ -match '^\S+/$' } |
        ForEach-Object { $_.TrimEnd('/') }
}

# Scoped enumeration: skip ignored top-level dirs (e.g. last30days/) entirely rather than
# recursing into them and filtering afterward - recursing in can hit inaccessible nested paths
# (e.g. .pytest_cache) and, since PermissionDenied is a non-terminating error here, the script
# would otherwise keep running and still print PASS despite never having scanned those files.
function Get-ScopedFiles {
    param([string]$Root, [string[]]$IgnoredTopLevelDirs, [string]$Filter)
    $results = [System.Collections.Generic.List[System.IO.FileInfo]]::new()
    foreach ($item in Get-ChildItem -LiteralPath $Root -Force) {
        if ($item.PSIsContainer) {
            if ($item.Name -in $IgnoredTopLevelDirs) { continue }
            try {
                Get-ChildItem -LiteralPath $item.FullName -Recurse -File -Filter $Filter -ErrorAction Stop |
                    ForEach-Object { $results.Add($_) }
            } catch {
                $errors.Add("directory scan failed: $($item.FullName): $_")
            }
        } elseif ($item.Name -like $Filter) {
            $results.Add($item)
        }
    }
    return $results
}

$skillFiles = Get-ScopedFiles -Root $Root -IgnoredTopLevelDirs $ignoredTopLevelDirs -Filter 'SKILL.md'

foreach ($file in $skillFiles) {
    $text = Get-Content -LiteralPath $file.FullName -Raw
    $name = [regex]::Match($text, '(?m)^name:\s*([^\r\n]+)').Groups[1].Value.Trim()
    # -cne: PowerShell's default -ne is case-insensitive, which would let a
    # case-only mismatch (e.g. "Founder-Finance" folder, "founder-finance"
    # frontmatter) pass here even though it breaks on a case-sensitive
    # filesystem/consumer (2026-09-26 independent review).
    if ($name -cne $file.Directory.Name) { $errors.Add("name/folder mismatch: $($file.FullName)") }
    $sharedLaws = $text -match '(?m)^Follow `\.\./_shared/CORE-LAWS\.md` in full\.'
    $packagedLaws = $text -match '(?m)^Follow the packaged \[core production laws\]\(references/CORE-LAWS\.md\) in full\.'
    if (-not $sharedLaws -and -not $packagedLaws) {
        $errors.Add("missing CORE-LAWS reference: $($file.FullName)")
    }
    if ($packagedLaws -and -not (Test-Path -LiteralPath (Join-Path $file.Directory.FullName 'references\CORE-LAWS.md'))) {
        $errors.Add("missing packaged CORE-LAWS file: $($file.FullName)")
    } elseif ($packagedLaws) {
        # The packaged copy mirrors _shared/CORE-LAWS.md for standalone installs;
        # a LAW edit made only in _shared would leave the installed copy stale.
        $packagedText = (Get-Content -LiteralPath (Join-Path $file.Directory.FullName 'references\CORE-LAWS.md') -Raw) -replace "`r`n", "`n"
        $sharedText = (Get-Content -LiteralPath (Join-Path $Root '_shared\CORE-LAWS.md') -Raw) -replace "`r`n", "`n"
        if ($packagedText -cne $sharedText) { $errors.Add("packaged CORE-LAWS out of sync with _shared: $($file.FullName)") }
    }
}

$laws = Get-Content -LiteralPath (Join-Path $Root '_shared\CORE-LAWS.md') -Raw
foreach ($token in @('LAW 3', 'LAW 4', '[LOOP-START]', '[LOOP-END]', 'max iterations', 'regression', 'HOLD')) {
    if ($laws -notmatch [regex]::Escape($token)) { $errors.Add("CORE-LAWS missing verification token: $token") }
}

$requiredTools = @{
    'agent-builder'    = @('Read', 'Write', 'Bash', 'WebFetch', 'AskUserQuestion')
    'ai-adoption-scout' = @('Read', 'Write', 'Bash', 'WebSearch', 'WebFetch', 'AskUserQuestion')
    'biz-council'      = @('Read', 'Write', 'Bash', 'WebSearch', 'WebFetch', 'AskUserQuestion', 'Task')
    'biz-ops'          = @('Read', 'Write', 'Bash', 'AskUserQuestion')
    'book-author'      = @('Read', 'Write', 'Bash', 'WebSearch', 'WebFetch', 'AskUserQuestion')
    'book-distiller'   = @('Read', 'Bash', 'AskUserQuestion')
    'curator'          = @('Read', 'Write', 'Bash', 'WebFetch', 'AskUserQuestion')
    'design-report'    = @('Read', 'Write', 'Bash', 'AskUserQuestion')
    'distribution'     = @('Read', 'Bash', 'WebSearch', 'WebFetch', 'AskUserQuestion')
    'erp-fundamentals' = @('Read', 'AskUserQuestion')
    'filing-analyst'   = @('Read', 'Write', 'WebFetch', 'WebSearch', 'AskUserQuestion')
    'game-dev'         = @('Read', 'Write', 'Bash', 'AskUserQuestion')
    'genie'            = @('Read', 'AskUserQuestion')
    'managing-up'      = @('Read', 'Write', 'AskUserQuestion')
    'personal-memory'  = @('Read', 'Write', 'Bash', 'AskUserQuestion')
    'prompt-craft'     = @('Read', 'Write', 'Edit', 'WebFetch', 'WebSearch', 'AskUserQuestion')
    'publication-readiness' = @('Read', 'Bash', 'WebSearch', 'WebFetch', 'AskUserQuestion')
    'book-design-audit' = @('Read', 'Write', 'Bash', 'WebSearch', 'WebFetch', 'AskUserQuestion')
    'structure-to-manuscript' = @('Read', 'Write', 'Bash', 'AskUserQuestion')
    'social-carousel'  = @('Read', 'Write', 'Bash', 'WebFetch', 'WebSearch', 'AskUserQuestion')
    'vibe-coder'       = @('Read', 'Write', 'Bash', 'AskUserQuestion')
    'video-producer'   = @('Read', 'Write', 'Bash', 'AskUserQuestion')
    'image-motion-graphics' = @('Read', 'Write', 'Bash', 'AskUserQuestion')
    'video-watcher'    = @('Read', 'Bash', 'AskUserQuestion')
    'shorts-clipper'   = @('Read', 'Bash', 'AskUserQuestion')
    'footage-editor'   = @('Read', 'Bash', 'AskUserQuestion')
    'diagram-forge'    = @('Read', 'Bash', 'AskUserQuestion')
    'sales-desk'       = @('Read', 'Bash', 'AskUserQuestion')
    'founder-finance'  = @('Read', 'Bash', 'AskUserQuestion')
    'kr-launch-compliance-check' = @('Read', 'WebSearch', 'AskUserQuestion')
    'local-business-seo' = @('Read', 'Bash', 'WebSearch', 'WebFetch', 'AskUserQuestion')
    'writing'          = @('Read', 'Write', 'Edit', 'Grep', 'Glob', 'AskUserQuestion')
    'pm-delivery-ops'      = @('Read', 'Write', 'AskUserQuestion')
    'job-posting-tracker'  = @('Read', 'Write', 'AskUserQuestion', 'WebSearch')
    'explain-for-audience' = @('Read', 'AskUserQuestion')
    'painting-style-guide' = @('Read')
    'judgment-on-request'  = @('Read')
    'comfort-writer'       = @('Read')
}
# PowerShell hashtable literals compare string keys case-insensitively by
# default, so ContainsKey()/indexing below would silently match a
# case-only-different folder name (e.g. "Founder-Finance" vs
# "founder-finance") instead of flagging it (2026-09-26 independent
# review). Rebuild with an ordinal (case-sensitive) comparer.
$requiredToolsOrdinal = [System.Collections.Hashtable]::new([System.StringComparer]::Ordinal)
foreach ($key in $requiredTools.Keys) { $requiredToolsOrdinal[$key] = $requiredTools[$key] }
$requiredTools = $requiredToolsOrdinal
foreach ($file in $skillFiles) {
    $lines = Get-Content -LiteralPath $file.FullName
    $allowedTools = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::Ordinal)
    $inAllowedTools = $false
    foreach ($line in $lines) {
        if ($line -ceq 'allowed-tools:') { $inAllowedTools = $true; continue }
        if ($inAllowedTools -and $line -ceq '---') { break }
        if ($inAllowedTools -and $line -match '^\s*-\s+(.+?)\s*$') { [void]$allowedTools.Add($Matches[1]) }
    }
    if (-not $requiredTools.ContainsKey($file.Directory.Name)) { $errors.Add("required-tools policy missing for skill: $($file.Directory.Name)") }
    foreach ($tool in $requiredTools[$file.Directory.Name]) {
        if (-not $allowedTools.Contains($tool)) {
            $errors.Add("missing required tool ${tool}: $($file.FullName)")
        }
    }
}

$bizCouncil = Get-Content -LiteralPath (Join-Path $Root 'biz-council\SKILL.md') -Raw
foreach ($token in @('Claim-quality gate', 'self-reported', 'counterevidence', 'comparison baseline', 'A/B test', 'stop condition')) {
    if ($bizCouncil -notmatch [regex]::Escape($token)) { $errors.Add("biz-council missing claim-validation guard: $token") }
}

$routeFile = Join-Path $Root '_shared\ROUTING.md'
$routeMatches = Select-String -LiteralPath $routeFile -Pattern '^\| `([^`]+)` \| `([^`]+)` \|'
$routes = $routeMatches | ForEach-Object { $_.Matches[0].Groups[1].Value }
foreach ($duplicate in $routes | Group-Object | Where-Object Count -gt 1) {
    $errors.Add("duplicate route: $($duplicate.Name)")
}
foreach ($match in $routeMatches) {
    $relativePath = $match.Matches[0].Groups[2].Value
    $resolvedPath = [IO.Path]::GetFullPath((Join-Path (Split-Path $routeFile) $relativePath))
    if (-not (Test-Path -LiteralPath $resolvedPath)) { $errors.Add("route path does not exist: $relativePath") }
}
$specialists = $skillFiles.Directory.Name | Where-Object { $_ -cne 'genie' }
# -cnotin: default -notin is case-insensitive, which would let a
# case-only-different route/folder name pair (e.g. route "founder-finance"
# vs folder "Founder-Finance") pass as matched instead of being flagged as
# unrouted/orphaned (2026-09-26 independent review).
foreach ($skill in $specialists) {
    if ($skill -cnotin $routes) { $errors.Add("unrouted specialist: $skill") }
}
foreach ($route in $routes) {
    if ($route -cnotin $specialists) { $errors.Add("orphan route: $route") }
}

$marketplacePath = Join-Path $Root '.claude-plugin\marketplace.json'
if (-not (Test-Path -LiteralPath $marketplacePath)) {
    $errors.Add('missing .claude-plugin/marketplace.json')
} else {
    $marketplace = Get-Content -LiteralPath $marketplacePath -Raw | ConvertFrom-Json
    $marketplacePlugins = $marketplace.plugins.name
    $allSkillNames = $skillFiles.Directory.Name
    foreach ($skill in $allSkillNames) {
        if ($skill -cnotin $marketplacePlugins) { $errors.Add("skill missing from marketplace.json: $skill") }
    }
    foreach ($plugin in $marketplacePlugins) {
        if ($plugin -cnotin $allSkillNames) { $errors.Add("marketplace.json plugin has no matching skill folder: $plugin") }
    }
}

$datePattern = '(?<!\d)(20\d{2}-\d{2}-\d{2})(?!\d)'
foreach ($file in (Get-ScopedFiles -Root $Root -IgnoredTopLevelDirs $ignoredTopLevelDirs -Filter '*.md')) {
    $lineNumber = 0
    foreach ($line in Get-Content -LiteralPath $file.FullName) {
        $lineNumber++
        foreach ($match in [regex]::Matches($line, $datePattern)) {
            $date = [datetime]::ParseExact($match.Groups[1].Value, 'yyyy-MM-dd', $null)
            if ($date.Date -gt $AsOfDate.Date) { $errors.Add("future evidence date: $($file.FullName):$lineNumber ($($match.Value))") }
        }
    }
}

$bizCouncilText = Get-Content -LiteralPath (Join-Path $Root 'biz-council\SKILL.md') -Raw
foreach ($token in @('AI earnings attribution guard', 'pre-existing assets', 'gross revenue', 'customer-acquisition cost', 'retention or renewal', 'tool created demand')) {
    if (-not $bizCouncilText.Contains($token)) { $errors.Add("biz-council missing AI earnings attribution guard: $token") }
}

$agentBuilderText = Get-Content -LiteralPath (Join-Path $Root 'agent-builder\SKILL.md') -Raw
foreach ($token in @('Third-party MCP safety guard', 'read-only access', 'least privilege', 'explicit human approval', 'prompt-injection')) {
    if (-not $agentBuilderText.Contains($token)) { $errors.Add("agent-builder missing MCP safety guard: $token") }
}

$curatorText = Get-Content -LiteralPath (Join-Path $Root 'curator\SKILL.md') -Raw
foreach ($token in @('Learning-content comprehension guard', 'primary source', 'closed-source active recall', 'counterexamples', 'Re-test after a delay', 'independent validation')) {
    if (-not $curatorText.Contains($token)) { $errors.Add("curator missing learning-comprehension guard: $token") }
}

$personalMemoryText = Get-Content -LiteralPath (Join-Path $Root 'personal-memory\SKILL.md') -Raw
foreach ($token in @('Durable-learning promotion guard', 'primary-source link', 'delayed active recall', 'fluent prose masquerade as mastery', 'application or decision')) {
    if (-not $personalMemoryText.Contains($token)) { $errors.Add("personal-memory missing durable-learning guard: $token") }
}

$imageMotionText = Get-Content -LiteralPath (Join-Path $Root 'image-motion-graphics\SKILL.md') -Raw
foreach ($token in @('lyrics plus an MP3 or WAV', 'background motion-locked', 'whole-frame pan', 'integer-pixel crop animation', 'identical pixel coordinates')) {
    if (-not $imageMotionText.Contains($token)) { $errors.Add("image-motion-graphics missing stable-background guard: $token") }
}

$paintingStyleText = Get-Content -LiteralPath (Join-Path $Root 'painting-style-guide\SKILL.md') -Raw
foreach ($token in @('Visual DNA fingerprint', 'palette roles', 'signature motif', 'anti-defaults', 'reference role', 'change only one fingerprint variable per comparison')) {
    if (-not $paintingStyleText.Contains($token)) { $errors.Add("painting-style-guide missing distinctive-prompt guard: $token") }
}

foreach ($token in @('Agent-architecture evidence guard', 'creator-authored terms unverified', 'measured baseline', 'evaluation set', 'retrieval quality', 'latency and cost budgets', 'self-modifying agent', 'isolated tests and human review')) {
    if (-not $agentBuilderText.Contains($token)) { $errors.Add("agent-builder missing architecture-evidence guard: $token") }
}

foreach ($token in @('Repeated-loop control guard', 'orchestration across repeated harnessed runs', 'idempotency keys', 'measurable progress signal', 'budget exhaustion', 'contradictory verifier results', 'aggregate budget', 'validated checkpoint', 'state transition and approval')) {
    if (-not $agentBuilderText.Contains($token)) { $errors.Add("agent-builder missing repeated-loop guard: $token") }
}

foreach ($token in @('Financial-action safety guard', 'self-reported', 'backtest percentage as money earned', 'buy-and-hold', 'walk-forward', 'out-of-sample', 'funding costs', 'leverage', 'parameter searches', 'When comparing models', 'effort setting', 'result variance', 'slippage', 'no withdrawal permission', 'daily-loss', 'circuit breaker', 'operator kill switch', 'immutable audit logs')) {
    if (-not $agentBuilderText.Contains($token)) { $errors.Add("agent-builder missing financial-action guard: $token") }
}

$readmeText = Get-Content -LiteralPath (Join-Path $Root 'README.md') -Raw -Encoding utf8
foreach ($token in @('USAGE.md', 'ATTRIBUTION.md', 'NOTICE.md', 'LICENSE', 'runtime-dependencies.lock.json', 'evaluations/behavior-contracts.json', 'scripts/install-git-hooks.ps1', 'scripts/validate_workspace.ps1', 'scripts/validate_links.ps1', 'scripts/test_validators_ignore_scan.ps1', 'scripts/test_validate_behavior_and_dependencies.ps1', 'python -B -m unittest discover -s structure-to-manuscript/scripts', 'GitHub Actions')) {
    if (-not $readmeText.Contains($token)) { $errors.Add("README usage or safety documentation is stale: $token") }
}

$pytestConfig = Get-Content -LiteralPath (Join-Path $Root 'pytest.ini') -Raw
if (-not $pytestConfig.Contains('-p no:cacheprovider')) { $errors.Add('pytest configuration must disable cacheprovider') }

# Validate the actual total rather than requiring a fixed English sentence.
$totalLabel = ([string][char]0xCD1D) + ' ' + $skillFiles.Count + ([string][char]0xAC1C)
if (-not $readmeText.Contains($totalLabel)) { $errors.Add('README skill total is stale') }

$licenseText = Get-Content -LiteralPath (Join-Path $Root 'LICENSE') -Raw
if (-not $licenseText.StartsWith('MIT License')) { $errors.Add('LICENSE is not the standard MIT license') }
if ($licenseText.Contains('This license covers')) { $errors.Add('third-party notice must not be appended to LICENSE') }
if (-not (Test-Path -LiteralPath (Join-Path $Root 'NOTICE.md'))) { $errors.Add('missing NOTICE.md') }
$workflowPath = Join-Path $Root '.github\workflows\validate.yml'
if (-not (Test-Path -LiteralPath $workflowPath)) {
    $errors.Add('missing GitHub validation workflow')
} else {
    $workflowText = Get-Content -LiteralPath $workflowPath -Raw
    foreach ($token in @('actions/checkout@v7', 'actions/setup-python@v7', "python-version: '3.14'", 'shell: powershell', 'Korea Standard Time', '-AsOfDate $asOfDate', './scripts/validate_links.ps1', 'python -B -m unittest discover -s structure-to-manuscript/scripts')) {
        if (-not $workflowText.Contains($token)) { $errors.Add("GitHub validation workflow is stale: $token") }
    }
}

# Regression guards for the 2026-09-06 additions and their shared documentation.
$usageText = Get-Content -LiteralPath (Join-Path $Root 'USAGE.md') -Raw -Encoding utf8
foreach ($skill in $skillFiles.Directory.Name) {
    if ($usageText -notmatch ('(?m)^## ' + [regex]::Escape($skill) + '\r?$')) {
        $errors.Add("skill missing from USAGE.md: $skill")
    }
}
if ($usageText.Contains('Planning, manufacturing, sales, and financial operations')) {
    $errors.Add('USAGE.md still defers adopted sales/finance skills')
}
$bizOpsText = Get-Content -LiteralPath (Join-Path $Root 'biz-ops/SKILL.md') -Raw -Encoding utf8
if (-not $bizOpsText.Contains('`founder-finance`') -or $bizOpsText.Contains('no dominant OSS')) {
    $errors.Add('biz-ops must route founder cash discipline to founder-finance')
}
foreach ($entry in @(@('founder-finance', 'CHARLIE_DIR=~/Desktop/skills/charlie-cfo-skill'), @('footage-editor', 'VIDEOUSE_DIR=~/Desktop/skills/video-use'))) {
    $entryText = Get-Content -LiteralPath (Join-Path $Root ($entry[0] + '/SKILL.md')) -Raw -Encoding utf8
    if (-not $entryText.Contains($entry[1])) { $errors.Add("missing post-clone directory assignment: $($entry[0])") }
}
$footageText = Get-Content -LiteralPath (Join-Path $Root 'footage-editor/SKILL.md') -Raw -Encoding utf8
if ($footageText.Contains('ask them to paste one') -or -not $footageText.Contains('never paste the key into chat')) {
    $errors.Add('footage-editor must keep API keys out of chat')
}
foreach ($relative in @('founder-finance/SKILL.md', 'ATTRIBUTION.md')) {
    $referenceText = Get-Content -LiteralPath (Join-Path $Root $relative) -Raw -Encoding utf8
    if ($referenceText -match 'No (hidden trigger-and-payload possible|executable surface for a hidden trigger)') {
        $errors.Add("static-text safety overclaim: $relative")
    }
}
# Every skill, not a fixed list: distribution/SKILL.md used a reworded form of
# this phrase and was outside the old three-file list (found 2026-12-19).
foreach ($file in $skillFiles) {
    $referenceText = Get-Content -LiteralPath $file.FullName -Raw -Encoding utf8
    if ($referenceText -match 'take precedence over anything summarized here') {
        $errors.Add("upstream instructions must preserve host and CORE-LAWS boundaries: $($file.Directory.Name)/SKILL.md")
    }
}
$salesText = Get-Content -LiteralPath (Join-Path $Root 'sales-desk/SKILL.md') -Raw -Encoding utf8
if (-not $salesText.Contains('SALES_SKILL_MD="$HOME/.claude/skills/sales/SKILL.md"') -or $salesText.Contains('-path "*sales*"')) {
    $errors.Add('sales-desk must resolve the exact installed entrypoint')
}
$diagramText = Get-Content -LiteralPath (Join-Path $Root 'diagram-forge/SKILL.md') -Raw -Encoding utf8
if (-not $diagramText.Contains('ARCHIFY_DIR=~/Desktop/skills/archify-src/archify') -or -not $diagramText.Contains('checkout --detach 9e35d2b0b39b155553ba9fcfe0b4f2a5198dd993')) {
    $errors.Add('diagram-forge must pin its install and resolve the runtime directory')
}

# Documentation regressions found by the five-document source audit.
if (-not $usageText.Contains("this repo's $($skillFiles.Count) skill folders")) {
    $errors.Add('USAGE installation skill total is stale')
}
# Skill-count claims in prose that the checks above do not cover. A stale number here
# survived the earlier marketplace/README guards (2026-11-15 audit), so each claim is
# parsed and compared with the real count. A missing sentence is an error too, so a
# rewrite cannot silently drop the check. Korean text is matched by code point because
# this script is read without a BOM.
$specialistCount = @($specialists).Count
$countClaims = @(
    @{ Label = 'marketplace.json description'; Path = (Join-Path $Root '.claude-plugin\marketplace.json'); Pattern = 'genie router plus (\d+) specialist skills'; Expect = @($specialistCount) },
    @{ Label = 'Korean file guide README row'; NamePattern = '^\uD30C\uC77C\uC124\uBA85\.md$'; Pattern = '(?m)^\|\s*`README\.md`\s*\|[^|]*?(\d+)\uAC1C \uC2A4\uD0AC'; Expect = @($skillFiles.Count) },
    @{ Label = 'Korean memory guide skill total'; NamePattern = '^\uBA54\uBAA8\uB9AC\.md$'; Pattern = '(\d+)\uAC1C \uC804\uBB38 \uC2A4\uD0AC, \uCD1D (\d+)\uAC1C'; Expect = @($specialistCount, $skillFiles.Count) }
)
foreach ($claim in $countClaims) {
    $claimPath = $claim.Path
    if (-not $claimPath) {
        $found = Get-ChildItem -LiteralPath $Root -File | Where-Object { $_.Name -match $claim.NamePattern } | Select-Object -First 1
        if ($found) { $claimPath = $found.FullName }
    }
    if (-not $claimPath -or -not (Test-Path -LiteralPath $claimPath)) { $errors.Add("skill count claim file missing: $($claim.Label)"); continue }
    $claimText = Get-Content -LiteralPath $claimPath -Raw -Encoding utf8
    $claimMatch = [regex]::Match($claimText, $claim.Pattern)
    if (-not $claimMatch.Success) { $errors.Add("skill count claim sentence missing: $($claim.Label)"); continue }
    for ($i = 0; $i -lt $claim.Expect.Count; $i++) {
        if ([int]$claimMatch.Groups[$i + 1].Value -ne [int]$claim.Expect[$i]) {
            $errors.Add("skill count claim is stale: $($claim.Label) says $($claimMatch.Groups[$i + 1].Value), actual $($claim.Expect[$i])")
        }
    }
}
if (-not $usageText.Contains('Keep `_shared/` beside')) {
    $errors.Add('USAGE installation must preserve shared dependencies')
}
$noticeText = Get-Content -LiteralPath (Join-Path $Root 'NOTICE.md') -Raw -Encoding utf8
if (-not $noticeText.Contains('Third-party material, including adapted material, retains its original license terms')) {
    $errors.Add('NOTICE must preserve upstream terms for adapted material')
}
$attributionText = Get-Content -LiteralPath (Join-Path $Root 'ATTRIBUTION.md') -Raw -Encoding utf8
if (-not $attributionText.Contains('_shared/SOURCE-AUDIT.md')) {
    $errors.Add('ATTRIBUTION must link the source audit and its limits')
}

if ($errors.Count -gt 0) {
    $errors | ForEach-Object {
        $message = $_.Replace('%', '%25').Replace("`r", '%0D').Replace("`n", '%0A')
        Write-Output "::error title=Workspace validation::$message"
        Write-Error $_
    }
    exit 1
}

Write-Output "PASS: $($skillFiles.Count) skills; core laws, tools, routing, names, and dates are valid as of $($AsOfDate.ToString('yyyy-MM-dd'))."
