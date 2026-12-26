# Windows setup. Runs in Windows PowerShell 5.1 too, so it works before
# PowerShell 7 is installed:
#   powershell -ExecutionPolicy Bypass -File setup\windows.ps1
# Safe to re-run. -SkipInstall only links the configs.
#
# Prerequisite: Visual Studio (any edition, or its Build Tools) with the MSVC
# C++ x64 tools. Without them the tools that compile C are skipped; re-run
# the setup once they are installed.
param(
    [switch]$SkipInstall,
    [string]$ProfilePath = (Join-Path ([Environment]::GetFolderPath('MyDocuments')) 'PowerShell\Microsoft.PowerShell_profile.ps1'),
    [string]$GitConfigPath = (Join-Path $HOME '.gitconfig'),
    [string]$NvimDir = (Join-Path $env:LOCALAPPDATA 'nvim')
)
$ErrorActionPreference = 'Stop'
$dotfiles = Split-Path $PSScriptRoot -Parent

$vswhere = Join-Path ${env:ProgramFiles(x86)} 'Microsoft Visual Studio\Installer\vswhere.exe'
$hasMsvc = (Test-Path $vswhere) -and
    [bool](& $vswhere -products * -requires Microsoft.VisualStudio.Component.VC.Tools.x86.x64 -property installationPath)
# Rust's default Windows toolchain and tree-sitter-cli (nvim-treesitter builds
# parsers with it) both need a C compiler.
$needMsvc = @(
    'Rustlang.Rustup'
    'tree-sitter.tree-sitter-cli'
)

if (-not $SkipInstall) {
    $packages = @(
        'Git.Git'
        'Microsoft.PowerShell'
        'Neovim.Neovim'
        'BurntSushi.ripgrep.MSVC'
        'junegunn.fzf'
        'sharkdp.bat'
        'dandavison.delta'
        'JesseDuffield.lazygit'
        'GitHub.cli'
        'jqlang.jq'
        'DEVCOM.JetBrainsMonoNerdFont'
    )
    if ($hasMsvc) { $packages += $needMsvc }

    foreach ($id in $packages) {
        Write-Host "== $id"
        # winget exits non-zero when the package is already installed
        winget install --id $id --exact --source winget --accept-package-agreements --accept-source-agreements
    }

    # pick up the PATH entries the installers added
    $env:Path = [Environment]::GetEnvironmentVariable('Path', 'Machine') + ';' + [Environment]::GetEnvironmentVariable('Path', 'User')

    # modules for PowerShell 7, which keeps its own module folder
    pwsh -NoProfile -Command {
        foreach ($m in 'posh-git', 'PSFzf') {
            if (-not (Get-Module -ListAvailable $m)) { Install-Module $m -Scope CurrentUser -Force }
        }
    }
}

# neovim config
if (-not (Test-Path $NvimDir)) {
    git clone https://github.com/YKPAIHELIb/config_nvim $NvimDir
}

# git: ~/.gitconfig keeps the machine's own settings and [user]; the shared
# file goes last so its personal-repo [user] override wins.
$gitInclude = (Join-Path $dotfiles 'git\gitconfig') -replace '\\', '/'
$gitConfig = if (Test-Path $GitConfigPath) { Get-Content $GitConfigPath -Raw } else { '' }
if ($gitConfig -notmatch [regex]::Escape($gitInclude)) {
    Add-Content $GitConfigPath "`n[include]`n`tpath = $gitInclude"
    Write-Host "Added the dotfiles include to $GitConfigPath"
}

# bin/ on the user PATH; git runs bin/git-<name> as `git <name>`
$bin = Join-Path $dotfiles 'bin'
$userPath = [string][Environment]::GetEnvironmentVariable('Path', 'User')
if (($userPath -split ';') -notcontains $bin) {
    [Environment]::SetEnvironmentVariable('Path', (($userPath.TrimEnd(';'), $bin) -join ';').TrimStart(';'), 'User')
    Write-Host "Added $bin to the user PATH"
}

# editor for git and other tools
if (-not [Environment]::GetEnvironmentVariable('EDITOR', 'User')) {
    [Environment]::SetEnvironmentVariable('EDITOR', 'nvim', 'User')
    Write-Host 'Set the user EDITOR variable to nvim'
}

# VsVim reads ~/vsvimrc; it sources the shared file. A ~/vsvimrc that does
# not source it is kept as vsvimrc.bak.
$vsvimrc = Join-Path $HOME 'vsvimrc'
$vsvimShared = Join-Path $dotfiles 'vsvim\vsvimrc'
$vsvimSource = "source $vsvimShared"
$vsvimText = if (Test-Path $vsvimrc) { Get-Content $vsvimrc -Raw } else { '' }
if ($vsvimText -notmatch [regex]::Escape($vsvimSource)) {
    if (Test-Path $vsvimrc) { Move-Item -Force $vsvimrc "$vsvimrc.bak" }
    Set-Content $vsvimrc @($vsvimSource, "nnoremap <leader>vs :edit $vsvimShared<CR>")
    Write-Host "Pointed $vsvimrc at the dotfiles vsvimrc"
}

# PowerShell 7 profile: dot-sources the shared profile; machine-only lines
# can stay around it
$profileLine = ". '$(Join-Path $dotfiles 'powershell\profile.ps1')'"
New-Item -ItemType Directory -Force -Path (Split-Path $ProfilePath) | Out-Null
$profileText = if (Test-Path $ProfilePath) { Get-Content $ProfilePath -Raw } else { '' }
if ($profileText -notmatch [regex]::Escape($profileLine)) {
    Add-Content $ProfilePath "`n$profileLine"
    Write-Host "Added the dotfiles profile to $ProfilePath"
}

Write-Host ''
if (-not $SkipInstall -and -not $hasMsvc) {
    # A Rust already on PATH works with its own toolchain; only report what is missing.
    $skipped = $needMsvc | Where-Object { -not ($_ -eq 'Rustlang.Rustup' -and (Get-Command rustc -ErrorAction SilentlyContinue)) }
    if ($skipped) {
        Write-Warning ("No Visual Studio C++ tools found, so these were skipped: $($skipped -join ', '). " +
            'Install Visual Studio with the MSVC C++ x64 tools, then re-run this setup.')
    }
}
Write-Host 'Done. The manual steps are in README.md.'
