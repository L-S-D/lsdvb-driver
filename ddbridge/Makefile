#
# Makefile for the ddbridge device driver
# lsdvb-driver: out-of-tree build from dddvb GitHub (latest)
#

ddbridge-objs = ddbridge-main.o ddbridge-hw.o ddbridge-i2c.o ddbridge-ns.o \
                ddbridge-modulator.o ddbridge-core.o ddbridge-io.o ddbridge-ci.o \
                ddbridge-max.o ddbridge-mci.o ddbridge-sx8.o ddbridge-m4.o \
                dvb_netstream.o

# Build unconditionally for out-of-tree
obj-m += ddbridge.o

# Include paths for out-of-tree build
ccflags-y += -I$(src)/../dvb-core/
ccflags-y += -I$(src)/../dvb-frontends/
ccflags-y += -I$(src)/../tuners/

