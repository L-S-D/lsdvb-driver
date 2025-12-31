#!/bin/bash
#
# Uninstall extended DVB headers and restore vanilla headers
#

set -e

HEADER_DST="/usr/include/linux/dvb"
BACKUP_DIR="$HEADER_DST.vanilla"

echo "lsdvb-driver: Uninstalling extended DVB headers"
echo "================================================"
echo ""

# Check if we're root
if [ "$EUID" -ne 0 ]; then
    echo "ERROR: This script must be run as root"
    echo "Usage: sudo $0"
    exit 1
fi

# Remove dpkg-divert
echo "Removing dpkg diversions..."
for header in frontend.h dmx.h; do
    if dpkg-divert --list | grep -q "$HEADER_DST/$header"; then
        dpkg-divert --remove --rename "$HEADER_DST/$header"
        echo "  ✓ Removed protection from $header"
    else
        echo "  - $header not protected"
    fi
done

# Restore vanilla headers from backup if available
if [ -d "$BACKUP_DIR" ]; then
    echo ""
    echo "Restoring vanilla headers from backup..."
    cp "$BACKUP_DIR/frontend.h" "$HEADER_DST/frontend.h"
    cp "$BACKUP_DIR/dmx.h" "$HEADER_DST/dmx.h"
    chmod 644 "$HEADER_DST/frontend.h" "$HEADER_DST/dmx.h"
    echo "  ✓ Restored vanilla headers"
else
    echo ""
    echo "WARNING: No backup found. Reinstalling linux-libc-dev..."
    apt-get install --reinstall linux-libc-dev
fi

echo ""
echo "================================================"
echo "Uninstallation complete!"
echo "Vanilla DVB headers restored."
echo ""
