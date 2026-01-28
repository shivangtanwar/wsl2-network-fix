# Automated WSL2 Network Performance Fix Scripts

This directory contains automated scripts to apply all the fixes from the main README that resulted in 60x faster download speeds and 3x faster upload speeds.

## Quick Start

### For Windows 10/11 Users

**Step 1: Run Windows-side fixes (PowerShell as Administrator)**
```powershell
# Download and run the script
cd path\to\wsl2-network-fix\automated-scripts
.\fix-wsl2-network-windows.ps1
```

**Step 2: Run WSL-side fixes (inside WSL2)**
```bash
# Copy the script to WSL (if needed)
cp /mnt/c/path/to/wsl2-network-fix/automated-scripts/wsl2-fix-linux.sh ~/

# Run it with sudo
sudo bash ~/wsl2-fix-linux.sh
```

**Step 3: Restart WSL**
```powershell
# In PowerShell
wsl --shutdown
```

**Step 4: Test the results!**

---

## What These Scripts Do

### Windows Script (`fix-wsl2-network-windows.ps1`)

Applies the following fixes that had the biggest performance impact:

1. **Disables LSO (Large Send Offload)** on WSL network adapter
   - This was the #1 most impactful fix (10 Mbps → 155 Mbps)
   - LSO causes packet processing delays on virtual adapters

2. **Disables RSC (Receive Segment Coalescing)** on WSL adapter
   - Improves download stability and consistency
   
3. **Disables IPv6 binding** on WSL adapter
   - Prevents broken IPv6 from causing timeouts

**Requirements:**
- Windows 10 or Windows 11
- WSL2 installed and started at least once
- PowerShell running as Administrator

### WSL Script (`wsl2-fix-linux.sh`)

Applies the following WSL-side optimizations:

1. **Disables TSO (TCP Segmentation Offload)** on eth0
   - Improves upload speed by 3x (5.27 Mbps → 16.55 Mbps)
   
2. **Sets IPv4 preference** in /etc/gai.conf
   - Fixes 5-second DNS timeouts (5.09s → 0.08s)
   
3. **Configures custom DNS servers** (1.1.1.1, 8.8.8.8)
   - Fast, reliable DNS resolution
   
4. **Auto-applies TSO fix on boot** via /etc/wsl.conf
   - Makes the fix persistent across WSL restarts

**Requirements:**
- WSL2 with Ubuntu, Debian, or other Debian-based distribution
- sudo privileges
- ethtool (script will auto-install if missing)

---

## Expected Results

Based on the main README findings:

| Metric | Before | After | Improvement |
|--------|--------|-------|-------------|
| Download Speed | 2.20 Mbps | 131 Mbps | **60x faster** |
| Upload Speed | 3.01 Mbps | 14.7 Mbps | **5x faster** |
| DNS Resolution | 5.09s | 0.08s | **63x faster** |
| **Efficiency vs Windows** | 141x slower | **~100% parity** | Fixed! |

**Real-world impact:**
- Docker builds complete in minutes instead of hours
- Package installations are instant
- LLM token streaming (OpenCode, ChatGPT, etc.) matches Windows speed
- Git clones are fast
- No more network lag in WSL2

---

## Detailed Usage

### Windows Script

```powershell
# Option 1: Run directly
cd automated-scripts
.\fix-wsl2-network-windows.ps1

# Option 2: Run from any location
PowerShell -ExecutionPolicy Bypass -File "C:\path\to\fix-wsl2-network-windows.ps1"
```

**What it does:**
1. Checks if running as Administrator
2. Finds your WSL network adapter automatically
3. Shows current LSO/RSC settings
4. Applies all fixes
5. Verifies the changes
6. Shuts down WSL

**Error handling:**
- Gracefully handles missing WSL adapter (guides you to start WSL first)
- Skips settings that don't apply to your adapter
- Shows clear error messages with solutions

### WSL Script

```bash
# Option 1: Run from the repository
cd /mnt/c/path/to/wsl2-network-fix/automated-scripts
sudo bash wsl2-fix-linux.sh

# Option 2: Copy to home directory first
cp /mnt/c/path/to/wsl2-network-fix/automated-scripts/wsl2-fix-linux.sh ~/
sudo bash ~/wsl2-fix-linux.sh

# Option 3: Make it executable and run
chmod +x wsl2-fix-linux.sh
sudo ./wsl2-fix-linux.sh
```

**What it does:**
1. Checks for root privileges
2. Installs ethtool if needed
3. Backs up existing /etc/wsl.conf
4. Creates optimized /etc/wsl.conf
5. Sets IPv4 preference
6. Configures DNS
7. Applies TSO fix immediately
8. Shows verification output

**Error handling:**
- Checks for sudo before making changes
- Backs up existing configuration
- Gracefully handles missing network interfaces
- Provides clear next steps

---

## Troubleshooting

### "WSL adapter not found" error

**Cause:** WSL2 hasn't created the network adapter yet.

**Solution:**
1. Open a WSL terminal: `wsl`
2. Let it fully start
3. Exit WSL: `exit`
4. Run the Windows script again

### "Permission denied" error

**Windows script:**
- Right-click PowerShell → "Run as Administrator"

**WSL script:**
- Use `sudo bash wsl2-fix-linux.sh`

### Settings don't persist after reboot

**Windows settings persist automatically.**

**WSL settings:** The boot command in /etc/wsl.conf applies TSO fix on every WSL start. If it's not working:
1. Check `/etc/wsl.conf` exists and has the `[boot]` command
2. Run `wsl --shutdown` in PowerShell
3. Start WSL again

### Speed still slow after applying fixes

1. **Verify Windows fixes applied:**
```powershell
Get-NetAdapterAdvancedProperty -Name "vEthernet*WSL*" | Where-Object {$_.DisplayName -like "*Large Send*" -or $_.DisplayName -like "*Recv Segment*"}
```
Should show all "Disabled"

2. **Verify WSL fixes applied:**
```bash
ethtool -k eth0 | grep tcp-segmentation-offload
```
Should show "off"

3. **Test DNS speed:**
```bash
time curl -I https://www.google.com
```
Should be < 0.1 seconds

4. **Check if other issues are present:**
- VPN active? (can interfere)
- Corporate proxy/firewall?
- Windows Update pending?

---

## Reverting Changes

### Windows

```powershell
# Re-enable LSO
Set-NetAdapterAdvancedProperty -Name "vEthernet (WSL)" -DisplayName "Large Send Offload Version 2 (IPv4)" -DisplayValue "Enabled"
Set-NetAdapterAdvancedProperty -Name "vEthernet (WSL)" -DisplayName "Large Send Offload Version 2 (IPv6)" -DisplayValue "Enabled"

# Re-enable RSC
Set-NetAdapterAdvancedProperty -Name "vEthernet (WSL)" -DisplayName "Recv Segment Coalescing (IPv4)" -DisplayValue "Enabled"
Set-NetAdapterAdvancedProperty -Name "vEthernet (WSL)" -DisplayName "Recv Segment Coalescing (IPv6)" -DisplayValue "Enabled"

# Re-enable IPv6
Enable-NetAdapterBinding -Name "vEthernet (WSL)" -ComponentID ms_tcpip6

# Restart WSL
wsl --shutdown
```

### WSL

```bash
# Re-enable TSO
sudo ethtool -K eth0 tso on

# Remove boot command from wsl.conf
sudo nano /etc/wsl.conf
# (Remove the 'command' line from [boot] section)

# Restore auto-generated DNS
# Edit /etc/wsl.conf and set: generateResolvConf = true
sudo chattr -i /etc/resolv.conf  # Remove immutable flag
```

Then restart WSL: `wsl --shutdown` in PowerShell

---

## How It Works

### The Root Cause

WSL2 networking has several known issues:

1. **LSO/RSC on virtual adapters:** Hardware offload features don't work properly on virtualized network adapters, causing packet processing delays
2. **IPv6 broken:** IPv6 fails silently, causing 5-second timeouts before falling back to IPv4
3. **TSO on internal interface:** Causes upload speed degradation
4. **WSL2 localhost relay:** Uses blocking I/O that affects streaming protocols

### The Fix

These scripts disable the problematic features and configure optimal settings, eliminating the virtualization overhead bottleneck.

---

## Contributing

Found an issue or have an improvement? Please open an issue or PR!

**This contribution by:** Jack ([@bitgineer](https://github.com/bitgineer))  
**Based on research by:** shivangtanwar ([@shivangtanwar](https://github.com/shivangtanwar))  
**Original repository:** [shivangtanwar/wsl2-network-fix](https://github.com/shivangtanwar/wsl2-network-fix)

---

## License

Same as the parent repository. See [LICENSE](../LICENSE) if available.

---

## Additional Resources

- Main README with detailed troubleshooting: [../README.md](../README.md)
- WSL GitHub Issues: https://github.com/microsoft/WSL/issues
- Microsoft WSL Documentation: https://docs.microsoft.com/en-us/windows/wsl/

---

**Last updated:** January 27, 2026
