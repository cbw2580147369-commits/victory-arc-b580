# Copy this file to config.ps1 and edit the paths.
# Everything the launcher needs lives here; nothing is hard-coded in the scripts.

# --- paths -----------------------------------------------------------------

# The VIctory tree you built (the one that renders the account picker, see NOTES.md)
$VictoryTree = 'C:\victory-fork'

# Release or diagnostics binary inside that tree
$VictoryExe  = Join-Path $VictoryTree 'target\release\victory.exe'
# $VictoryExe = Join-Path $VictoryTree 'target\diag\victory.exe'    # needs DRED, see docs/DIAGNOSTICS.md

# Your copy of the Xbox build (game_scarlett_master.exe lives here)
$GameExe     = 'D:\Games\GTA6.Xbox.v1.0.2.1\game_scarlett_master.exe'

# These two must survive between runs: the shader cache is what makes menus render
$CacheDir    = 'C:\victory-data\cache'
$DataDir     = 'C:\victory-data\data'

# Where the launcher writes the run log
$LogPath     = 'C:\victory-data\victory-play.log'

# --- switches --------------------------------------------------------------

# Hashes of shader programs that hang the Intel driver on this machine.
# Comma-separated, 16 hex digits each. Empty string = skip nothing.
$SkipPipelines = 'c1488f485ad606fb'

# 1 for diagnostics builds (breadcrumbs on device removal), 0 otherwise
$Dred          = 0

# --- launcher behaviour ----------------------------------------------------

# How many launches to try before giving up
$MaxAttempts   = 6

# A run counts as "reached the world" when the window title reports at least this many draws
$WorldDraws    = 1000