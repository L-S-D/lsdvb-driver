# SPDX-License-Identifier: GPL-2.0
#
# Makefile for the kernel DVB device drivers.
# lsdvb-driver: out-of-tree build from deeptho/linux_media
#

# Build everything unconditionally for out-of-tree
dvb-core-objs := dvbdev.o dmxdev.o dvb_demux.o dmxdev-sysfs.o \
		 dvb_ca_en50221.o dvb_frontend.o dvb_net.o \
		 dvb_ringbuffer.o dvb_vb2.o dvb_math.o

obj-m += dvb-core.o

# Enable DVB VB2 memory mapping support
# Note: Include paths handled by top-level Makefile via NOSTDINC_FLAGS
ccflags-y += -DCONFIG_DVB_MMAP=1
