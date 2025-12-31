# SPDX-License-Identifier: GPL-2.0
#
# Makefile for dvb-usb-v2 subsystem
# Adapted for out-of-tree build with custom dvb-core
#

# DVB USB v2 core
dvb_usb_v2-objs := dvb_usb_core.o dvb_usb_urb.o usb_urb.o
obj-m += dvb_usb_v2.o

# Individual USB DVB drivers
dvb-usb-af9015-objs := af9015.o
obj-m += dvb-usb-af9015.o

dvb-usb-af9035-objs := af9035.o
obj-m += dvb-usb-af9035.o

dvb-usb-anysee-objs := anysee.o
obj-m += dvb-usb-anysee.o

dvb-usb-au6610-objs := au6610.o
obj-m += dvb-usb-au6610.o

dvb-usb-az6007-objs := az6007.o
obj-m += dvb-usb-az6007.o

dvb-usb-ce6230-objs := ce6230.o
obj-m += dvb-usb-ce6230.o

dvb-usb-ec168-objs := ec168.o
obj-m += dvb-usb-ec168.o

dvb-usb-lmedm04-objs := lmedm04.o
obj-m += dvb-usb-lmedm04.o

dvb-usb-gl861-objs := gl861.o
obj-m += dvb-usb-gl861.o

dvb-usb-mxl111sf-objs += mxl111sf.o mxl111sf-phy.o mxl111sf-i2c.o
dvb-usb-mxl111sf-objs += mxl111sf-gpio.o
obj-m += dvb-usb-mxl111sf.o
obj-m += mxl111sf-demod.o
obj-m += mxl111sf-tuner.o

dvb-usb-rtl28xxu-objs := rtl28xxu.o
obj-m += dvb-usb-rtl28xxu.o

dvb-usb-dvbsky-objs := dvbsky.o
obj-m += dvb-usb-dvbsky.o

dvb-usb-zd1301-objs := zd1301.o
obj-m += dvb-usb-zd1301.o

# Include paths for frontends and tuners
ccflags-y += -I$(src)/../dvb-frontends
ccflags-y += -I$(src)/../tuners

# Define CONFIG options for drivers being built
ccflags-y += -DCONFIG_DVB_USB_MXL111SF=1
