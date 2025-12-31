#!/bin/bash
#
# Install extended DVB headers for lsdvb-driver
# This allows userspace applications to use neumoDVB extensions
#

set -e

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
HEADER_SRC="$SCRIPT_DIR/include/uapi/linux/dvb"
HEADER_DST="/usr/include/linux/dvb"
BACKUP_DIR="$HEADER_DST.vanilla"

echo "lsdvb-driver: Installing extended DVB headers"
echo "=============================================="
echo ""

# Check if we're root
if [ "$EUID" -ne 0 ]; then
    echo "ERROR: This script must be run as root"
    echo "Usage: sudo $0"
    exit 1
fi

# Backup vanilla headers (first time only)
if [ ! -d "$BACKUP_DIR" ]; then
    echo "Backing up vanilla headers to $BACKUP_DIR..."
    cp -a "$HEADER_DST" "$BACKUP_DIR"
    echo "  ✓ Backup created"
else
    echo "Vanilla headers already backed up in $BACKUP_DIR"
fi

# Use dpkg-divert to prevent package manager from overwriting
echo ""
echo "Configuring dpkg to preserve custom headers..."
for header in frontend.h dmx.h; do
    if ! dpkg-divert --list | grep -q "$HEADER_DST/$header"; then
        dpkg-divert --add --rename --divert "$HEADER_DST/$header.dist" "$HEADER_DST/$header"
        echo "  ✓ Protected $header from package updates"
    else
        echo "  - $header already protected"
    fi
done

# Install extended headers
echo ""
echo "Installing extended headers..."
cp "$HEADER_SRC/frontend.h" "$HEADER_DST/frontend.h"
cp "$HEADER_SRC/dmx.h" "$HEADER_DST/dmx.h"
echo "  ✓ Installed frontend.h (with neumoDVB extensions)"
echo "  ✓ Installed dmx.h (with T2-MI/BBFrames support)"

# Set permissions
chmod 644 "$HEADER_DST/frontend.h" "$HEADER_DST/dmx.h"

echo ""
echo "=============================================="
echo "Installation complete!"
echo ""
echo "Extended DVB features now available:"
echo "  - Blindscan (DTV_SCAN, DTV_ALGORITHM)"
echo "  - Spectrum analysis (DTV_SPECTRUM)"
echo "  - Extended frontend info (FE_GET_EXTENDED_INFO)"
echo "  - T2-MI/BBFrames demux support"
echo "  - Additional modulation modes (APSK_*, QAM_1024, etc.)"
echo ""
echo "To restore vanilla headers:"
echo "  sudo $SCRIPT_DIR/uninstall-headers.sh"
echo ""
