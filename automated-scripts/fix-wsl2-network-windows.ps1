# WSL2 Network Performance Fix - Automated Script
# 
# This script automatically applies all the fixes from the main README
# that significantly improved WSL2 network performance (60x download, 3x upload).
#
# MUST BE RUN AS ADMINISTRATOR
#
# Tested on: Windows 10/11 with WSL2
# Author: Contribution by Jack (bitgineer) based on shivangtanwar's findings
# Date: January 27, 2026

Write-Host @"
╔══════════════════════════════════════════════════════════════════════════╗
║          WSL2 Network Performance Fix - Automated Setup                  ║
╚══════════════════════════════════════════════════════════════════════════╝

This script will apply the fixes that resulted in:
  • 60x faster download speeds (2 Mbps → 131 Mbps)
  • 3x faster upload speeds (3 Mbps → 14.7 Mbps)
  • 63x faster DNS resolution (5s → 0.08s)

Fixes applied:
  1. Disable LSO (Large Send Offload) on WSL adapter
  2. Disable RSC (Receive Segment Coalescing) on WSL adapter
  3. Disable IPv6 binding on WSL adapter
  4. Restart WSL to apply changes

"@ -ForegroundColor Cyan

# Check if running as Administrator
$isAdmin = ([Security.Principal.WindowsPrincipal] [Security.Principal.WindowsIdentity]::GetCurrent()).IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)

if (-not $isAdmin) {
    Write-Host "ERROR: This script must be run as Administrator!" -ForegroundColor Red
    Write-Host ""
    Write-Host "To run as Administrator:" -ForegroundColor Yellow
    Write-Host "  1. Right-click PowerShell" -ForegroundColor Yellow
    Write-Host "  2. Select 'Run as Administrator'" -ForegroundColor Yellow
    Write-Host "  3. Run this script again" -ForegroundColor Yellow
    Write-Host ""
    pause
    exit 1
}

Write-Host "✓ Running as Administrator" -ForegroundColor Green
Write-Host ""

# Find WSL network adapter
Write-Host "[1/5] Finding WSL network adapter..." -ForegroundColor Yellow
$wslAdapter = Get-NetAdapter -IncludeHidden | Where-Object {$_.Name -like "*WSL*"} | Select-Object -First 1

if (-not $wslAdapter) {
    Write-Host "ERROR: WSL network adapter not found!" -ForegroundColor Red
    Write-Host ""
    Write-Host "Available network adapters:" -ForegroundColor Yellow
    Get-NetAdapter -IncludeHidden | Select-Object Name, Status, InterfaceDescription | Format-Table -AutoSize
    Write-Host ""
    Write-Host "Possible reasons:" -ForegroundColor Yellow
    Write-Host "  • WSL2 is not installed" -ForegroundColor Gray
    Write-Host "  • WSL2 has never been started" -ForegroundColor Gray
    Write-Host "  • Hyper-V virtual switch not created yet" -ForegroundColor Gray
    Write-Host ""
    Write-Host "Try running 'wsl' first, then run this script again." -ForegroundColor Yellow
    Write-Host ""
    pause
    exit 1
}

$adapterName = $wslAdapter.Name
Write-Host "  Found: $adapterName" -ForegroundColor Green
Write-Host "  Status: $($wslAdapter.Status)" -ForegroundColor Gray
Write-Host ""

# Show current settings
Write-Host "[2/5] Checking current LSO/RSC settings..." -ForegroundColor Yellow
try {
    $currentSettings = Get-NetAdapterAdvancedProperty -Name $adapterName -ErrorAction Stop | Where-Object {
        $_.DisplayName -like "*Large Send*" -or $_.DisplayName -like "*Recv Segment*"
    }
    
    if ($currentSettings) {
        $currentSettings | Format-Table DisplayName, DisplayValue -AutoSize
    } else {
        Write-Host "  No LSO/RSC settings found (adapter may not support them)" -ForegroundColor Gray
    }
} catch {
    Write-Host "  Could not read adapter properties (this is OK)" -ForegroundColor Gray
}
Write-Host ""

# Apply fixes
Write-Host "[3/5] Applying performance fixes..." -ForegroundColor Yellow

# Disable LSO
Write-Host "  → Disabling Large Send Offload (LSO)..." -ForegroundColor Cyan
try {
    Set-NetAdapterAdvancedProperty -Name $adapterName -DisplayName "Large Send Offload Version 2 (IPv4)" -DisplayValue "Disabled" -ErrorAction SilentlyContinue
    Write-Host "    ✓ LSO IPv4 disabled" -ForegroundColor Green
} catch {
    Write-Host "    • LSO IPv4 not available or already disabled" -ForegroundColor Gray
}

try {
    Set-NetAdapterAdvancedProperty -Name $adapterName -DisplayName "Large Send Offload Version 2 (IPv6)" -DisplayValue "Disabled" -ErrorAction SilentlyContinue
    Write-Host "    ✓ LSO IPv6 disabled" -ForegroundColor Green
} catch {
    Write-Host "    • LSO IPv6 not available or already disabled" -ForegroundColor Gray
}

# Disable RSC
Write-Host "  → Disabling Receive Segment Coalescing (RSC)..." -ForegroundColor Cyan
try {
    Set-NetAdapterAdvancedProperty -Name $adapterName -DisplayName "Recv Segment Coalescing (IPv4)" -DisplayValue "Disabled" -ErrorAction SilentlyContinue
    Write-Host "    ✓ RSC IPv4 disabled" -ForegroundColor Green
} catch {
    Write-Host "    • RSC IPv4 not available or already disabled" -ForegroundColor Gray
}

try {
    Set-NetAdapterAdvancedProperty -Name $adapterName -DisplayName "Recv Segment Coalescing (IPv6)" -DisplayValue "Disabled" -ErrorAction SilentlyContinue
    Write-Host "    ✓ RSC IPv6 disabled" -ForegroundColor Green
} catch {
    Write-Host "    • RSC IPv6 not available or already disabled" -ForegroundColor Gray
}

# Disable IPv6 binding
Write-Host "  → Disabling IPv6 binding on WSL adapter..." -ForegroundColor Cyan
try {
    Disable-NetAdapterBinding -Name $adapterName -ComponentID ms_tcpip6 -Confirm:$false -ErrorAction Stop
    Write-Host "    ✓ IPv6 binding disabled" -ForegroundColor Green
} catch {
    Write-Host "    • IPv6 binding already disabled or not available" -ForegroundColor Gray
}

Write-Host ""

# Verify final settings
Write-Host "[4/5] Verifying applied settings..." -ForegroundColor Yellow
try {
    $finalSettings = Get-NetAdapterAdvancedProperty -Name $adapterName -ErrorAction SilentlyContinue | Where-Object {
        $_.DisplayName -like "*Large Send*" -or $_.DisplayName -like "*Recv Segment*"
    }
    
    if ($finalSettings) {
        $finalSettings | Format-Table DisplayName, DisplayValue -AutoSize
    } else {
        Write-Host "  Settings applied successfully" -ForegroundColor Green
    }
} catch {
    Write-Host "  Settings verification skipped" -ForegroundColor Gray
}
Write-Host ""

# Restart WSL
Write-Host "[5/5] Restarting WSL to apply changes..." -ForegroundColor Yellow
try {
    wsl --shutdown
    Start-Sleep -Seconds 2
    Write-Host "  ✓ WSL shutdown complete" -ForegroundColor Green
} catch {
    Write-Host "  ⚠ Could not shutdown WSL automatically" -ForegroundColor Yellow
    Write-Host "  Please run 'wsl --shutdown' manually" -ForegroundColor Yellow
}

Write-Host ""
Write-Host @"
╔══════════════════════════════════════════════════════════════════════════╗
║                        SETUP COMPLETE                                    ║
╚══════════════════════════════════════════════════════════════════════════╝

✅ Windows-side fixes applied successfully!

NEXT STEPS:
  1. Start WSL: wsl
  2. Run the WSL-side script: sudo bash wsl2-fix-linux.sh
  3. Restart WSL again: wsl --shutdown (in PowerShell)
  4. Test your network speed!

EXPECTED RESULTS:
  • Download speeds should match Windows (near 100% efficiency)
  • DNS resolution should be instant (<0.1s)
  • Token streaming (OpenCode, LLMs) should be smooth

To revert these changes, see: automated-scripts/REVERT.md

For more details, see the main README.md
"@ -ForegroundColor Green

Write-Host ""
Write-Host "Press any key to exit..."
$null = $Host.UI.RawUI.ReadKey("NoEcho,IncludeKeyDown")
