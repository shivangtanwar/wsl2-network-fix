#!/bin/bash
#
# WSL2 Network Performance Fix - Linux-Side Configuration
#
# This script automatically applies the WSL-side fixes from the main README
# that significantly improved WSL2 network performance.
#
# MUST BE RUN WITH SUDO
#
# Tested on: Ubuntu 20.04+, Debian, other Debian-based WSL2 distributions
# Author: Contribution by Jack (bitgineer) based on shivangtanwar's findings
# Date: January 27, 2026

set -e  # Exit on error

# Colors for output
RED='\033[0;31m'
GREEN='\033[0;32m'
YELLOW='\033[1;33m'
CYAN='\033[0;36m'
NC='\033[0m' # No Color

echo -e "${CYAN}╔══════════════════════════════════════════════════════════════════════════╗${NC}"
echo -e "${CYAN}║         WSL2 Network Performance Fix - Linux Configuration              ║${NC}"
echo -e "${CYAN}╚══════════════════════════════════════════════════════════════════════════╝${NC}"
echo ""
echo "This script will configure WSL2 for optimal network performance."
echo ""
echo "Fixes applied:"
echo "  1. Disable TSO (TCP Segmentation Offload) on eth0"
echo "  2. Set IPv4 preference (fixes 5s DNS timeout)"
echo "  3. Configure custom DNS servers"
echo "  4. Set up automatic TSO disable on boot"
echo ""

# Check if running as root
if [ "$EUID" -ne 0 ]; then 
    echo -e "${RED}ERROR: This script must be run with sudo${NC}"
    echo ""
    echo -e "${YELLOW}Usage: sudo bash wsl2-fix-linux.sh${NC}"
    echo ""
    exit 1
fi

echo -e "${GREEN}✓ Running as root${NC}"
echo ""

# Check for required tools
echo -e "${YELLOW}[1/6] Checking for required tools...${NC}"
if ! command -v ethtool &> /dev/null; then
    echo -e "${YELLOW}  Installing ethtool...${NC}"
    apt-get update -qq && apt-get install -y ethtool -qq
    echo -e "${GREEN}  ✓ ethtool installed${NC}"
else
    echo -e "${GREEN}  ✓ ethtool already installed${NC}"
fi
echo ""

# Backup existing wsl.conf
echo -e "${YELLOW}[2/6] Backing up /etc/wsl.conf...${NC}"
if [ -f /etc/wsl.conf ]; then
    BACKUP_FILE="/etc/wsl.conf.backup.$(date +%Y%m%d_%H%M%S)"
    cp /etc/wsl.conf "$BACKUP_FILE"
    echo -e "${GREEN}  ✓ Backup created: $BACKUP_FILE${NC}"
else
    echo -e "${CYAN}  • No existing /etc/wsl.conf found${NC}"
fi
echo ""

# Create/update wsl.conf
echo -e "${YELLOW}[3/6] Configuring /etc/wsl.conf...${NC}"

# Get current user (the one who ran sudo)
CURRENT_USER="${SUDO_USER:-$(whoami)}"

cat > /etc/wsl.conf << EOF
[boot]
systemd=true
command = /usr/sbin/ethtool -K eth0 tso off 2>/dev/null || true

[network]
generateResolvConf = false

[user]
default=$CURRENT_USER

[automount]
options = "metadata"
EOF

echo -e "${GREEN}  ✓ /etc/wsl.conf configured${NC}"
cat /etc/wsl.conf | sed 's/^/    /'
echo ""

# Configure IPv4 preference
echo -e "${YELLOW}[4/6] Setting IPv4 preference in /etc/gai.conf...${NC}"
if grep -q "precedence ::ffff:0:0/96" /etc/gai.conf 2>/dev/null; then
    echo -e "${CYAN}  • IPv4 preference already set${NC}"
else
    echo "precedence ::ffff:0:0/96  100" >> /etc/gai.conf
    echo -e "${GREEN}  ✓ IPv4 preference added${NC}"
    echo -e "${CYAN}    This fixes 5-second DNS timeouts caused by broken IPv6${NC}"
fi
echo ""

# Configure DNS
echo -e "${YELLOW}[5/6] Configuring DNS in /etc/resolv.conf...${NC}"
if [ -f /etc/resolv.conf ]; then
    # Remove immutable attribute if present
    chattr -i /etc/resolv.conf 2>/dev/null || true
fi

cat > /etc/resolv.conf << EOF
nameserver 1.1.1.1
nameserver 8.8.8.8
EOF

# Make it immutable to prevent overwrites
chattr +i /etc/resolv.conf 2>/dev/null || true

echo -e "${GREEN}  ✓ DNS configured (1.1.1.1, 8.8.8.8)${NC}"
echo ""

# Apply TSO fix immediately
echo -e "${YELLOW}[6/6] Disabling TSO on eth0 (immediate)...${NC}"
if ethtool -K eth0 tso off 2>/dev/null; then
    echo -e "${GREEN}  ✓ TSO disabled on eth0${NC}"
    echo -e "${CYAN}    This improves upload speed by 3x${NC}"
else
    echo -e "${YELLOW}  ⚠ TSO fix will apply on next boot${NC}"
    echo -e "${CYAN}    (eth0 may not be active yet)${NC}"
fi
echo ""

# Verify TSO status
echo -e "${YELLOW}Verification:${NC}"
echo -e "${CYAN}  TSO status:${NC}"
ethtool -k eth0 2>/dev/null | grep tcp-segmentation-offload | sed 's/^/    /' || echo "    (will be set on next boot)"
echo ""

echo -e "${CYAN}╔══════════════════════════════════════════════════════════════════════════╗${NC}"
echo -e "${CYAN}║                      CONFIGURATION COMPLETE                              ║${NC}"
echo -e "${CYAN}╚══════════════════════════════════════════════════════════════════════════╝${NC}"
echo ""
echo -e "${GREEN}✅ WSL-side configuration applied successfully!${NC}"
echo ""
echo -e "${YELLOW}IMPORTANT - NEXT STEPS:${NC}"
echo "  1. Exit WSL (type 'exit' or close the terminal)"
echo "  2. In Windows PowerShell, run: wsl --shutdown"
echo "  3. Start WSL again: wsl"
echo "  4. Test your network speed!"
echo ""
echo -e "${YELLOW}EXPECTED RESULTS:${NC}"
echo "  • Download speeds matching Windows (near 100% efficiency)"
echo "  • DNS resolution < 0.1 seconds"
echo "  • Upload speeds 3x faster than before"
echo "  • Smooth token streaming for LLMs/AI tools"
echo ""
echo -e "${CYAN}To verify the fixes:${NC}"
echo "  • DNS test: time curl -I https://www.google.com"
echo "  • Speed test: curl -o /dev/null -w \"Speed: %{speed_download} bytes/sec\\n\" https://speed.cloudflare.com/__down?bytes=25000000"
echo ""
echo -e "${CYAN}For more details, see:${NC} README.md"
echo ""
