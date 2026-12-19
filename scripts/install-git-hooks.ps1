# Installs this repo's local git hooks. Not run automatically (hooks in .git/hooks/
# are never tracked by git), so run this once after cloning.

$ErrorActionPreference = "Stop"

# Marker identifying a hook installed by this script, so a re-run can safely overwrite
# its own prior install without destroying an unrelated hook a user wrote by hand.
$marker = "# installed-by: skills/scripts/install-git-hooks.ps1"

# `git rev-parse --git-path hooks/pre-commit` (not a hardcoded ".git/hooks/pre-commit")
# resolves the real hook location per Git's own rules: a linked worktree's `.git` is a
# file, not a directory, pointing at a shared gitdir elsewhere, and `core.hooksPath` can
# redirect hooks entirely. A hardcoded path silently installs into the wrong place (or a
# nonexistent one) in either case.
$hookPath = git rev-parse --git-path hooks/pre-commit
if ($LASTEXITCODE -ne 0 -or -not $hookPath) {
    throw "Could not resolve the pre-commit hook path via 'git rev-parse --git-path hooks/pre-commit'."
}

if (Test-Path -LiteralPath $hookPath) {
    $existing = Get-Content -LiteralPath $hookPath -Raw
    if ($existing -notlike "*$marker*") {
        throw "An existing pre-commit hook at '$hookPath' was not installed by this script and would be destroyed by continuing. Back it up or merge its contents manually, then re-run this script."
    }
}

$hookContent = @"
#!/bin/sh
$marker
# Security guard: block commits that introduce a real-looking secret
# (see scripts/check_no_example_secrets.ps1). This repo is a public GitHub
# mirror, so exposure risk here is higher than a private repo's.
powershell.exe -NoProfile -File scripts/check_no_example_secrets.ps1
if [ `$? -ne 0 ]; then
    echo ""
    echo "pre-commit: secret scan failed (see above). Remove the flagged value before committing."
    exit 1
fi

# Regression guard: block commits that reintroduce future-dated evidence labels,
# broken CORE-LAWS references, unrouted skills, or permission mismatches
# (see scripts/validate_workspace.ps1 -- caught 47 future-dated "checked" labels once already).
powershell.exe -NoProfile -File scripts/validate_workspace.ps1
if [ `$? -ne 0 ]; then
    echo ""
    echo "pre-commit: workspace validation failed (see above). Fix the flagged entries before committing."
    exit 1
fi

powershell.exe -NoProfile -File scripts/validate_links.ps1
if [ `$? -ne 0 ]; then
    echo ""
    echo "pre-commit: link validation failed (see above). Fix the flagged links before committing."
    exit 1
fi

# Supply-chain guard: block commits while a runtime clone on disk sits off its
# locked commit, or a wrapper stops enforcing the lock
# (see scripts/validate_behavior_and_dependencies.ps1).
powershell.exe -NoProfile -File scripts/validate_behavior_and_dependencies.ps1
if [ `$? -ne 0 ]; then
    echo ""
    echo "pre-commit: dependency lock validation failed (see above). Move the clone back to its pin, or update the lock and wrapper together."
    exit 1
fi

# Security guard: block commits with an unacknowledged OWASP/CWE-mapped
# security or network hotspot (see scripts/check_security_hotspots.ps1).
powershell.exe -NoProfile -File scripts/check_security_hotspots.ps1
if [ `$? -ne 0 ]; then
    echo ""
    echo "pre-commit: security/network hotspot found (see above). Fix it or add a same-line qa:allow with a reason."
    exit 1
fi
"@

# A custom core.hooksPath can point at a directory that doesn't exist yet (nothing
# creates it automatically) -- Set-Content then fails with DirectoryNotFoundException
# instead of writing the hook.
$hookDir = Split-Path -Parent $hookPath
if ($hookDir -and -not (Test-Path -LiteralPath $hookDir)) {
    New-Item -ItemType Directory -Path $hookDir -Force | Out-Null
}

# -Encoding utf8 (Windows PowerShell 5.1) writes a UTF-8 BOM by default. A BOM before the
# "#!/bin/sh" shebang breaks it -- git then fails with a misleading "cannot spawn ... No such
# file or directory" that looks like a missing-executable-bit problem but isn't. Use ascii (the
# hook content is pure ASCII) to guarantee no BOM.
Set-Content -Path $hookPath -Value $hookContent -Encoding ascii -NoNewline

# Validate through Git itself. Looking up bash.exe can select Windows' WSL app alias instead
# of Git for Windows' bundled shell and falsely report success without a usable hook.
git hook run pre-commit
if ($LASTEXITCODE -ne 0) {
    throw "Installed pre-commit hook failed its validation run."
}

Write-Host "Installed pre-commit hook at $hookPath"
Write-Host "Verify: powershell.exe -NoProfile -File scripts/check_no_example_secrets.ps1"
Write-Host "Verify: powershell.exe -NoProfile -File scripts/validate_workspace.ps1"
Write-Host "Verify: powershell.exe -NoProfile -File scripts/check_security_hotspots.ps1"
