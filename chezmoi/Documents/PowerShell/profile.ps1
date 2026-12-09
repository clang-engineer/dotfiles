# PowerShell 7 profile shared by all terminal hosts.
# Target: $HOME\Documents\PowerShell\profile.ps1 ($PROFILE.CurrentUserAllHosts)

# ──────────────────────────────────────────────────────────────────
# Encoding (UTF-8) — for both console and redirects
# ──────────────────────────────────────────────────────────────────
chcp 65001 > $null
$OutputEncoding = [System.Text.Encoding]::UTF8
[Console]::InputEncoding  = [System.Text.UTF8Encoding]::new()
[Console]::OutputEncoding = [System.Text.UTF8Encoding]::new()

# Remove the Windows curl alias → use the real curl.exe
Remove-Item Alias:curl -ErrorAction SilentlyContinue

# Force scoop shims to the front of PATH
$shim = "$env:USERPROFILE\scoop\shims"
if (-not ($env:PATH -split ';' | Where-Object { $_ -eq $shim })) {
    $env:PATH = "$shim;$env:PATH"
}

$env:HERDR_NAV_PASSTHROUGH_RE = '^harlequin$'
$env:OPENCODE_EXPERIMENTAL_BACKGROUND_SUBAGENTS = 'true'
if ($env:SSH_CONNECTION) {
    $env:EDITOR = 'vim'
} else {
    $env:EDITOR = 'nvim'
}

$configHome = if ($env:XDG_CONFIG_HOME) { $env:XDG_CONFIG_HOME } else { Join-Path $HOME '.config' }
$configPath = Join-Path $configHome 'db/harlequin.toml'
if (-not $env:HARLEQUIN_CONFIG_PATH -and (Test-Path -LiteralPath $configPath -PathType Leaf)) {
    $env:HARLEQUIN_CONFIG_PATH = $configPath
}
$configPath = Join-Path $configHome 'db/vertica.ini'
if (-not $env:VERTICAINI -and (Test-Path -LiteralPath $configPath -PathType Leaf)) {
    $env:VERTICAINI = $configPath
}

# ──────────────────────────────────────────────────────────────────
# Directory jump — zoxide (z / zi)
# ──────────────────────────────────────────────────────────────────
if (Get-Command zoxide -ErrorAction SilentlyContinue) {
    zoxide init powershell | Out-String | Invoke-Expression
}

if (Get-Command mise -ErrorAction SilentlyContinue) {
    mise activate pwsh | Out-String | Invoke-Expression
}

# ──────────────────────────────────────────────────────────────────
# Completion / history — PSReadLine
#   Interactive sessions only (avoid polluting non-interactive child process stderr)
# ──────────────────────────────────────────────────────────────────
if (-not [Console]::IsOutputRedirected -and -not [Console]::IsInputRedirected) {
    # Predictive input requires PSReadLine 2.2 or newer.
    Import-Module PSReadLine -MinimumVersion 2.2.0 -ErrorAction SilentlyContinue
    if ((Get-Module PSReadLine).Version -ge [version]'2.2.0') {
        Set-PSReadLineOption -PredictionSource History
        Set-PSReadLineOption -PredictionViewStyle ListView
    }
}

# ──────────────────────────────────────────────────────────────────
# fzf integration — PSFzf
#   Ctrl+T file select, Ctrl+R history
# ──────────────────────────────────────────────────────────────────
if (Get-Command fzf -ErrorAction SilentlyContinue) {
    if (Get-Module -ListAvailable PSFzf) {
        Import-Module PSFzf
        Set-PsFzfOption -PSReadlineChordProvider 'Ctrl+t' -PSReadlineChordReverseHistory 'Ctrl+r'
    }

    # FZF default command (uses fd)
    if (Get-Command fd -ErrorAction SilentlyContinue) {
        $env:FZF_DEFAULT_COMMAND = 'fd --type f --exclude .git'
        $env:FZF_CTRL_T_COMMAND  = $env:FZF_DEFAULT_COMMAND
        $env:FZF_ALT_C_COMMAND   = 'fd --type d'
    }
    $env:FZF_DEFAULT_OPTS = '--height 40% --layout=reverse --border'
}

# ──────────────────────────────────────────────────────────────────
# Modern CLI aliases — only if the tool is installed
# ──────────────────────────────────────────────────────────────────
if (Get-Command 'bat' -ErrorAction SilentlyContinue) {
    Remove-Item 'Alias:cat' -ErrorAction SilentlyContinue
    Set-Alias -Name 'cat' -Value 'bat' -Option AllScope
}
if (Get-Command 'eza' -ErrorAction SilentlyContinue) {
    Remove-Item 'Alias:ls' -ErrorAction SilentlyContinue
    Set-Alias -Name 'ls' -Value 'eza' -Option AllScope
}
# PowerShell alias에는 인수를 넣을 수 없으므로 컴파일러는 함수로 감싼다.
if (Get-Command g++.exe -ErrorAction SilentlyContinue) {
    function g++ {
        if ($MyInvocation.ExpectingInput) {
            $input | & g++.exe '-std=c++17' @args
        } else {
            & g++.exe '-std=c++17' @args
        }
    }
}
if (Get-Command clang++.exe -ErrorAction SilentlyContinue) {
    function clang++ {
        if ($MyInvocation.ExpectingInput) {
            $input | & clang++.exe '-std=c++17' @args
        } else {
            & clang++.exe '-std=c++17' @args
        }
    }
}
if (Get-Command eza -ErrorAction SilentlyContinue) {
    function ll { eza -lh --git --group-directories-first --icons @args }
    function la { eza -lah --git --group-directories-first --icons @args }
    function lt { eza -T -L 2 --git-ignore --icons @args }
}

# ──────────────────────────────────────────────────────────────────
# Suggest similar command candidates on a typo.
#   Search for similar names among PATH executables + cmdlets/functions/aliases
# ──────────────────────────────────────────────────────────────────
$ExecutionContext.InvokeCommand.CommandNotFoundAction = {
    param($CommandName, $EventArgs)
    $candidates = Get-Command "*$CommandName*" -ErrorAction SilentlyContinue |
        Select-Object -ExpandProperty Name -Unique |
        Select-Object -First 5
    if ($candidates) {
        Write-Host "Did you mean: $($candidates -join ', ')?" -ForegroundColor Yellow
    }
}

# ──────────────────────────────────────────────────────────────────
# Secrets (tokens, credentials) — local-only file
# ──────────────────────────────────────────────────────────────────
if (Test-Path "$HOME\.secrets.ps1") { . "$HOME\.secrets.ps1" }

# 프롬프트는 로컬 환경을 불러온 뒤 대화형 터미널에서만 초기화한다.
if (-not [Console]::IsOutputRedirected -and -not [Console]::IsInputRedirected) {
    if (Get-Command starship -ErrorAction SilentlyContinue) {
        starship init powershell | Out-String | Invoke-Expression
    }
}
