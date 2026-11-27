#requires -Version 7.0

# --- Native command argument passing (PS7.3+): cleaner quoting for rg/fzf/etc. ---
$PSNativeCommandArgumentPassing = 'Standard'

# oh-my-posh init pwsh --config "$env:POSH_THEMES_PATH/capr4n.omp.json" | Invoke-Expression
Import-Module posh-git

Set-PSReadLineKeyHandler -Key UpArrow   -Function HistorySearchBackward
Set-PSReadLineKeyHandler -Key DownArrow -Function HistorySearchForward

# --- ripgrep config ---
$env:RIPGREP_CONFIG_PATH = Join-Path $env:APPDATA 'ripgrep\config'
if (-not (Test-Path $env:RIPGREP_CONFIG_PATH)) {
    New-Item -ItemType Directory -Force -Path (Split-Path $env:RIPGREP_CONFIG_PATH) | Out-Null
    @(
        '--glob=!node_modules'
        '--glob=!.git'
        '--glob=!*.min.js'
        '--smart-case'
    ) | Set-Content -Path $env:RIPGREP_CONFIG_PATH -Encoding utf8
}

# --- fzf integration ---
Import-Module PSFzf
Set-PsFzfOption -PSReadlineChordProvider 'Ctrl+t'
Set-PsFzfOption -TabExpansion

Set-PSReadLineKeyHandler -Key Ctrl+y -ScriptBlock {
    Invoke-FzfPsReadlineHandlerHistory
    [Microsoft.PowerShell.PSConsoleReadLine]::AcceptLine()
}

# Ctrl+R: live grep with ripgrep regex
function Get-LiveGrepSelection {
    $rg = 'rg --column --line-number --no-heading --color=always --smart-case'
    & fzf `
        --ansi `
        --disabled `
        --query='' `
        --prompt='live-grep> ' `
        --header='type to search (regex, ripgrep)' `
        "--bind=change:reload:$rg {q} . ; cd ." `
        --delimiter=':' `
        --preview='bat --color=always --style=numbers --highlight-line {2} {1}' `
        --preview-window='up,60%,border-bottom,+{2}+3/3'
}

Set-PSReadLineKeyHandler -Key Ctrl+r -ScriptBlock {
    [Microsoft.PowerShell.PSConsoleReadLine]::RevertLine()
    $selection = Get-LiveGrepSelection
    if ($selection) {
        $parts = $selection -split ':', 4
        $file  = $parts[0]
        $line  = $parts[1]
        $cmd   = "nvim `"+$line`" `"$file`""
        [Microsoft.PowerShell.PSConsoleReadLine]::Insert($cmd)
        [Microsoft.PowerShell.PSConsoleReadLine]::AcceptLine()
    } else {
        [Microsoft.PowerShell.PSConsoleReadLine]::InvokePrompt()
    }
}

# Ctrl+F: fuzzy over all file contents
function Get-FuzzyContentSelection {
    $approxFiles = (& rg --files . | Measure-Object).Count
    if ($approxFiles -gt 5000) {
        $answer = Read-Host "About to fuzzy-load $approxFiles files. Continue? (y/N)"
        if ($answer -notmatch '^[yY]') { return $null }
    }
    & rg --line-number --no-heading --color=always --with-filename '' . |
        & fzf --ansi `
              --prompt='fuzzy-content> ' `
              --delimiter=':' `
              --preview='bat --color=always --style=numbers --highlight-line {2} {1}' `
              --preview-window='up,60%,border-bottom,+{2}+3/3'
}

Set-PSReadLineKeyHandler -Key Ctrl+f -ScriptBlock {
    [Microsoft.PowerShell.PSConsoleReadLine]::RevertLine()
    $selection = Get-FuzzyContentSelection
    if ($selection) {
        $parts = $selection -split ':', 4
        $file  = $parts[0]
        $line  = $parts[1]
        $cmd   = "nvim `"+$line`" `"$file`""
        [Microsoft.PowerShell.PSConsoleReadLine]::Insert($cmd)
        [Microsoft.PowerShell.PSConsoleReadLine]::AcceptLine()
    } else {
        [Microsoft.PowerShell.PSConsoleReadLine]::InvokePrompt()
    }
}

# === codediff.nvim wrappers ===

# cdiff — ad-hoc two-target compare (files or directories)
function cdiff {
  [CmdletBinding()]
  param(
      [Parameter(Position=0)][string]$Left,
      [Parameter(Position=1)][string]$Right,
      [string]$Ext = 'txt'
  )
  if (-not $Left -and -not $Right) {
      nvim -c "CodeDiffScratch $Ext"
      return
  }
  if (-not $Left -or -not $Right) {
      throw 'cdiff: provide two paths, or none (none = blank canvas).'
  }
  $sub = if ((Test-Path $Left -PathType Container) -and (Test-Path $Right -PathType Container)) { 'dir' } else { 'file' }
  $L = $Left  -replace ' ', '\ '
  $R = $Right -replace ' ', '\ '
  nvim -c "CodeDiff $sub $L $R"
}

# gdiff — review git changes via codediff's explorer
function gdiff {
  [CmdletBinding()]
  param([Parameter(ValueFromRemainingArguments)][string[]]$Refs)
  $cmd = if ($Refs) { "CodeDiff $($Refs -join ' ')" } else { 'CodeDiff' }
  nvim -c $cmd
}

function gconf { Push-Location $HOME; nvim .gitconfig; Pop-Location }
function nvimconf { Push-Location "$HOME\AppData\Local\nvim"; nvim; Pop-Location }
