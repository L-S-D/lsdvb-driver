# lsdvb-driver

Out-of-tree Linux DVB driver package with extended API support for blindscan, spectrum analysis, and multi-stream reception.

## Credits

This driver is based on the excellent work by [deeptho](https://github.com/deeptho/linux_media), who developed the neumoDVB blindscan drivers and extended DVB API. The original linux_media repository provides the foundation for advanced DVB-S2/S2X features including:

- Blindscan support for satellite tuning
- Spectrum analysis capabilities
- Multi-stream (ISI) reception with internal demuxing
- T2-MI stream extraction
- BBFrame output for GSE/Generic streams

## Features

- **No media_build required** - Builds directly against kernel headers
- **Automatic kernel source download** - Downloads vanilla DVB sources from kernel.org when not available locally
- Extended frontend API with blindscan and spectrum support
- Multi-stream demux with `DMX_SET_STID_STREAM` and `DMX_SET_T2MI_STREAM`
- Memory-mapped buffers with DMABUF export support
- Support for TBS PCIe cards (tbsecp3 driver)
- Support for stid135-based tuners (TBS 6909X, 6903X, etc.)
- Support for Digital Devices cards (ddbridge driver)

## Supported Kernels

Currently tested on:
- Linux 6.14.x
- Linux 6.15.x
- Linux 6.16.x
- Linux 6.17.x
- Linux 6.18.x

## Hardware Testing

**Tested hardware:**
- TBS 6909-X2

**Note:** This driver is still in development and needs more testing before being considered production-ready. Use at your own risk.

## Building

### Quick Build (all modules)

```bash
# Install kernel headers if not present
apt install linux-headers-$(uname -r)

# Build
make -j$(nproc)

# Install
sudo make install

# Load modules
sudo modprobe tbsecp3
```

### Interactive Configuration

Use the driver selection tool for interactive configuration with hardware detection:

```bash
./driver-select.sh
```

Features:
- Cursor-based navigation (arrow keys, Space to toggle)
- Automatic hardware detection (PCI/USB device IDs)
- 9 device categories (TBS, Digital Devices, RTL2832U, DVBSky, etc.)
- Profile system (save/load configurations in `.config/profiles/`)
- Kernel source selection (running kernel, specific version, or custom path)
- **Automatic download of vanilla kernel DVB sources** when full kernel source is not available

### Automatic Kernel Source Download

When building on systems with only kernel headers (no full source), `driver-select.sh` will automatically download the required vanilla DVB sources (dvb-frontends, tuners, dvb-usb-v2) from the Linux kernel git repository. This uses git sparse-checkout for minimal download size.

The downloaded vanilla sources are merged with the TBS/DD-specific drivers included in this repository.

## Unloading Stock Modules

If the stock kernel DVB modules are loaded, you may need to unload them first:

```bash
sudo rmmod dvb_usb_rtl28xxu dvb_usb_v2 dvb_core 2>/dev/null
sudo modprobe tbsecp3
```

## Directory Structure

```
lsdvb-driver/
├── dvb-core/       # DVB core with extended demux API
├── dvb-frontends/  # Frontend drivers (stid135, stv0910, etc.)
├── tuners/         # Tuner drivers
├── tbsecp3/        # TBS PCIe bridge driver
├── dvb-usb-v2/     # USB DVB adapter support
├── ddbridge/       # Digital Devices bridge driver
└── include/        # Extended DVB headers
```

## License

This driver package contains code under various licenses including GPL-2.0. See individual source files for specific license information.

## Contributing

Bug reports and contributions are welcome. Please note that extensive testing on different hardware configurations is particularly needed.
