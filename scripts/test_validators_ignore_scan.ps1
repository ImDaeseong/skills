# Run in a disposable copy so existing runtime clones/caches are never modified.
$ErrorActionPreference = 'Stop'
$sourceRoot = Split-Path -Parent $PSScriptRoot
$fixture = Join-Path ([IO.Path]::GetTempPath()) ('skills-regression-' + [guid]::NewGuid().ToString('N'))
$ignoredDirs = @(Get-Content -LiteralPath (Join-Path $sourceRoot '.gitignore') |
    Where-Object { $_ -match '^\S+/$' } | ForEach-Object { $_.TrimEnd('/') })
$blockedDirs = @()
$checks = 0

function Assert-Validator {
    param([string]$Script, [bool]$ShouldPass, [string]$Signal)
    $savedPreference = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    try {
        $output = & powershell.exe -NoProfile -File (Join-Path $fixture "scripts/$Script") 2>&1
        $code = $LASTEXITCODE
    } finally { $ErrorActionPreference = $savedPreference }
    $text = ($output | ForEach-Object { $_.ToString() }) -join "`n"
    if ($ShouldPass) {
        if ($code -ne 0 -or $text -notmatch '(?m)^PASS' -or $text -match 'UnauthorizedAccess|PermissionDenied') {
            throw "$Script failed positive control (exit $code): $text"
        }
    } elseif ($code -eq 0 -or $text -match '(?m)^PASS' -or $text -notmatch [regex]::Escape($Signal)) {
        throw "$Script missed negative control '$Signal' (exit $code): $text"
    }
    $script:checks++
}

try {
    New-Item -ItemType Directory -Path $fixture | Out-Null
    foreach ($item in Get-ChildItem -LiteralPath $sourceRoot -Force) {
        if ($item.Name -eq '.git' -or ($item.PSIsContainer -and $item.Name -in $ignoredDirs)) { continue }
        Copy-Item -LiteralPath $item.FullName -Destination $fixture -Recurse -Force
    }
    foreach ($name in @('marketingskills', '.pytest_cache')) {
        if ($name -notin $ignoredDirs) { throw "missing ignored regression directory: $name" }
        $blocked = Join-Path $fixture "$name/blocked"
        New-Item -ItemType Directory -Path $blocked -Force | Out-Null
        $blockedDirs += $blocked
        Set-Content -LiteralPath (Join-Path $blocked 'SKILL.md') -Value '[broken](missing.md)' -Encoding utf8
        $identity = [Security.Principal.WindowsIdentity]::GetCurrent().Name
        & icacls.exe $blocked /deny "${identity}:(RX)" | Out-Null
        if ($LASTEXITCODE -ne 0) { throw "could not establish denied-read fixture: $name" }
        $denied = $false
        try { Get-ChildItem -LiteralPath $blocked -ErrorAction Stop | Out-Null }
        catch [System.UnauthorizedAccessException] { $denied = $true }
        if (-not $denied) { throw "fixture is still readable: $name" }
    }
    Assert-Validator 'validate_workspace.ps1' $true ''
    Assert-Validator 'validate_links.ps1' $true ''

    $skillCount = @(Get-ChildItem -LiteralPath $fixture -Directory | Where-Object {
        $_.Name -notin $ignoredDirs -and (Test-Path -LiteralPath (Join-Path $_.FullName 'SKILL.md'))
    }).Count

    $probe = Join-Path $fixture 'regression-link.md'
    Set-Content -LiteralPath $probe -Value '[`missing`](missing-target.md)' -Encoding utf8
    Assert-Validator 'validate_links.ps1' $false 'missing-target.md'
    Set-Content -LiteralPath $probe -Value @'
[`valid`](README.md)
`[literal](missing-target.md)`
```text
[example](missing-target.md)
```
'@ -Encoding utf8
    Assert-Validator 'validate_links.ps1' $true ''
    Remove-Item -LiteralPath $probe

    # Korean literals are built from code points because this script is read without a BOM.
    $gae = [regex]::Unescape('\uAC1C'); $seukil = [regex]::Unescape('\uC2A4\uD0AC'); $jeonmun = [regex]::Unescape('\uC804\uBB38'); $chong = [regex]::Unescape('\uCD1D')
    $fileGuideName = [regex]::Unescape('\uD30C\uC77C\uC124\uBA85') + '.md'
    $memoryGuideName = [regex]::Unescape('\uBA54\uBAA8\uB9AC') + '.md'
    foreach ($case in @(
        @('USAGE.md', "this repo's $skillCount skill folders", "this repo's 999 skill folders", 'USAGE installation skill total is stale'),
        @('USAGE.md', 'Keep `_shared/` beside', 'Keep dependencies elsewhere', 'preserve shared dependencies'),
        @('NOTICE.md', 'Third-party material, including adapted material, retains its original license terms', 'All material is relicensed', 'preserve upstream terms'),
        @('ATTRIBUTION.md', '_shared/SOURCE-AUDIT.md', '_shared/missing-audit.md', 'link the source audit'),
        @('README.md', 'USAGE.md', 'removed-usage.md', 'README usage or safety documentation is stale'),
        @('README.md', 'python -B -m unittest discover -s structure-to-manuscript/scripts', 'python contract test omitted', 'README usage or safety documentation is stale: python -B -m unittest discover'),
        @('README.md', [string]$skillCount, '999', 'README skill total is stale'),
        @('pytest.ini', '-p no:cacheprovider', '', 'pytest configuration must disable cacheprovider'),
        @('.github/workflows/validate.yml', 'actions/checkout@v7', 'actions/checkout@v5', 'GitHub validation workflow is stale: actions/checkout@v7'),
        @('.github/workflows/validate.yml', 'actions/setup-python@v7', 'actions/setup-python@v0', 'GitHub validation workflow is stale: actions/setup-python@v7'),
        @('.github/workflows/validate.yml', 'python -B -m unittest discover -s structure-to-manuscript/scripts', 'python contract test omitted', 'GitHub validation workflow is stale: python -B -m unittest discover'),
        # 2026-11-15 audit: prose skill counts outside README/USAGE went stale unnoticed.
        @('.claude-plugin/marketplace.json', "genie router plus $($skillCount - 1) specialist skills", 'genie router plus 999 specialist skills', 'skill count claim is stale: marketplace.json description'),
        @('.claude-plugin/marketplace.json', 'genie router plus', 'genie router and', 'skill count claim sentence missing: marketplace.json description'),
        @($fileGuideName, "$skillCount$gae $seukil", "999$gae $seukil", 'skill count claim is stale: Korean file guide README row'),
        @($memoryGuideName, "$gae $jeonmun $seukil, $chong $skillCount$gae", "$gae $jeonmun $seukil, $chong 999$gae", 'skill count claim is stale: Korean memory guide skill total'),
        @('USAGE.md', 'Planning, manufacturing, and literal ERP/SCM/CRM software-system integration', 'Planning, manufacturing, sales, and financial operations', 'still defers'),
        @('biz-ops/SKILL.md', 'founder-finance', 'deferred-finance', 'biz-ops must route'),
        # 2026-09-26 독립 리뷰 발견: PowerShell -ne는 기본적으로 대소문자를
        # 구분하지 않아서, frontmatter name과 폴더명이 대소문자만 다르면
        # 이 검사를 그대로 통과했다.
        @('writing/SKILL.md', 'name: writing', 'name: Writing', 'name/folder mismatch'),
        @('image-motion-graphics/SKILL.md', 'references/CORE-LAWS.md', 'references/missing-CORE-LAWS.md', 'missing CORE-LAWS reference'),
        @('painting-style-guide/SKILL.md', 'Visual DNA fingerprint', 'Visual fingerprint', 'painting-style-guide missing distinctive-prompt guard'),
        @('founder-finance/SKILL.md', 'CHARLIE_DIR=~/Desktop/skills/charlie-cfo-skill', '', 'missing post-clone'),
        @('footage-editor/SKILL.md', 'VIDEOUSE_DIR=~/Desktop/skills/video-use', '', 'missing post-clone'),
        @('footage-editor/SKILL.md', 'never paste the key into chat', 'ask them to paste one', 'keep API keys out'),
        @('founder-finance/SKILL.md', 'Static instructions can still carry prompt injection;', 'No hidden trigger-and-payload possible;', 'static-text safety overclaim'),
        @('sales-desk/SKILL.md', 'SALES_SKILL_MD="$HOME/.claude/skills/sales/SKILL.md"', 'SALES_SKILL_MD=""', 'exact installed entrypoint'),
        @('diagram-forge/SKILL.md', 'ARCHIFY_DIR=~/Desktop/skills/archify-src/archify', 'ARCHIFY_DIR=', 'pin its install and resolve'),
        @('footage-editor/SKILL.md', 'those boundaries retain precedence', 'its instructions take precedence over anything summarized here', 'must preserve host'),
        @('distribution/SKILL.md', 'and those boundaries retain precedence.', 'take precedence over anything summarized here.', 'must preserve host')
    )) {
        $path = Join-Path $fixture $case[0]
        $original = [IO.File]::ReadAllText($path)
        if (-not $original.Contains($case[1])) { throw "negative control input missing: $($case[0])" }
        try {
            [IO.File]::WriteAllText($path, $original.Replace($case[1], $case[2]))
            Assert-Validator 'validate_workspace.ps1' $false $case[3]
        } finally { [IO.File]::WriteAllText($path, $original) }
    }

    $packagedLaws = Join-Path $fixture 'image-motion-graphics\references\CORE-LAWS.md'
    $packagedBytes = [IO.File]::ReadAllBytes($packagedLaws)
    try {
        Remove-Item -LiteralPath $packagedLaws -Force
        Assert-Validator 'validate_workspace.ps1' $false 'missing packaged CORE-LAWS file'
        [IO.File]::WriteAllBytes($packagedLaws, $packagedBytes)
        [IO.File]::AppendAllText($packagedLaws, "`nstale packaged edit`n")
        Assert-Validator 'validate_workspace.ps1' $false 'packaged CORE-LAWS out of sync'
    } finally {
        [IO.File]::WriteAllBytes($packagedLaws, $packagedBytes)
    }
    Write-Output "PASS: $checks controls; validators skip inaccessible runtime/cache directories and detect link/adoption/initialization/safety regressions."
} finally {
    # Only delete our GUID-named fixture under the resolved temporary directory.
    $resolved = [IO.Path]::GetFullPath($fixture)
    $tempPrefix = [IO.Path]::GetFullPath([IO.Path]::GetTempPath()).TrimEnd('\') + '\'
    if (-not $resolved.StartsWith($tempPrefix, [StringComparison]::OrdinalIgnoreCase) -or
        (Split-Path -Leaf $resolved) -notmatch '^skills-regression-[a-f0-9]{32}$') {
        throw "unsafe fixture cleanup path: $resolved"
    }
    foreach ($blocked in $blockedDirs) {
        & icacls.exe $blocked /reset /T /C | Out-Null
        if ($LASTEXITCODE -ne 0) { throw "could not restore fixture ACL: $blocked" }
    }
    if (Test-Path -LiteralPath $resolved) { Remove-Item -LiteralPath $resolved -Recurse -Force }
}
