#
# Makefile for the kernel DVB frontend device drivers.
#

# Enable all modules for out-of-tree build
CONFIG_DVB_DRXK := m
CONFIG_DVB_LNBP21 := m
CONFIG_DVB_STV090x := m
CONFIG_DVB_STV6110x := m
CONFIG_DVB_STV0367DD := m
CONFIG_DVB_TDA18212DD := m
CONFIG_DVB_TDA18271C2DD := m
CONFIG_DVB_CXD2843 := m
CONFIG_DVB_STV6111 := m
CONFIG_DVB_STV0910 := m
CONFIG_DVB_LNBH25 := m
CONFIG_DVB_LNBH29 := m
CONFIG_DVB_MXL5XX := m
CONFIG_DVB_CXD2099 := m
CONFIG_DVB_STID135 := m
CONFIG_DVB_CYPRESS_FIRMWARE := m
CONFIG_DVB_CXD2878 := m
CONFIG_DVB_GX1133 := m
CONFIG_DVB_M88RS6060 := m
CONFIG_DVB_MXL58X := m
CONFIG_DVB_TAS2101 := m
CONFIG_DVB_TAS2971 := m
CONFIG_DVB_STV091X := m
CONFIG_DVB_RTL2830 := m
CONFIG_DVB_RTL2832 := m
CONFIG_DVB_RTL2832_SDR := m

# Digital Devices frontends
EXTRA_CFLAGS += -DCONFIG_DVB_LNBP21
EXTRA_CFLAGS += -DCONFIG_DVB_STV090x
EXTRA_CFLAGS += -DCONFIG_DVB_STV6110x
EXTRA_CFLAGS += -DCONFIG_DVB_STV0367DD
EXTRA_CFLAGS += -DCONFIG_DVB_TDA18212DD
EXTRA_CFLAGS += -DCONFIG_DVB_TDA18271C2DD
EXTRA_CFLAGS += -DCONFIG_DVB_CXD2843
EXTRA_CFLAGS += -DCONFIG_DVB_STV6111
EXTRA_CFLAGS += -DCONFIG_DVB_STV0910
EXTRA_CFLAGS += -DCONFIG_DVB_LNBH25
EXTRA_CFLAGS += -DCONFIG_DVB_LNBH29
EXTRA_CFLAGS += -DCONFIG_DVB_MXL5XX
EXTRA_CFLAGS += -DCONFIG_DVB_CXD2099

# TBS frontends
EXTRA_CFLAGS += -DCONFIG_DVB_STID135
EXTRA_CFLAGS += -DCONFIG_DVB_CXD2878
EXTRA_CFLAGS += -DCONFIG_DVB_GX1133
EXTRA_CFLAGS += -DCONFIG_DVB_M88RS6060
EXTRA_CFLAGS += -DCONFIG_DVB_MXL58X
EXTRA_CFLAGS += -DCONFIG_DVB_TAS2101
EXTRA_CFLAGS += -DCONFIG_DVB_TAS2971
EXTRA_CFLAGS += -DCONFIG_DVB_STV091X

EXTRA_CFLAGS += -DDBVALS

ccflags-y += $(EXTRA_CFLAGS)
ccflags-y += -I$(src)
ccflags-y += -I$(src)/../dvb-usb-v2

# Multi-file frontends
drxk-objs := drxk_hard.o
obj-$(CONFIG_DVB_CYPRESS_FIRMWARE) += cypress_firmware.o
obj-$(CONFIG_DVB_DRXK) += drxk.o

m88rs6060-objs := m88rs6060_drv.o m88rs6060_fft.o m88rs6060_si5351.o neumo-scan.o
obj-$(CONFIG_DVB_M88RS6060) += m88rs6060.o
CFLAGS_m88rs6060_si5351.o := -Wno-unused-function

stv091x-objs := stv091x_chip.o stv091x_drv.o
obj-$(CONFIG_DVB_STV091X) += stv091x.o
CFLAGS_stv091x_chip.o := -Wno-unused-function
CFLAGS_stv091x_drv.o := -Wno-unused-function

# Digital Devices frontends
obj-$(CONFIG_DVB_LNBP21) += lnbp21.o
obj-$(CONFIG_DVB_STV090x) += stv090x.o
obj-$(CONFIG_DVB_STV6110x) += stv6110x.o
obj-$(CONFIG_DVB_CXD2099) += cxd2099.o
obj-$(CONFIG_DVB_TDA18271C2DD) += tda18271c2dd.o
obj-$(CONFIG_DVB_STV0367DD) += stv0367dd.o
obj-$(CONFIG_DVB_TDA18212DD) += tda18212dd.o
obj-$(CONFIG_DVB_CXD2843) += cxd2843.o
obj-$(CONFIG_DVB_STV6111) += stv6111.o
obj-$(CONFIG_DVB_STV0910) += stv0910.o
obj-$(CONFIG_DVB_LNBH25) += lnbh25.o
obj-$(CONFIG_DVB_LNBH29) += lnbh29.o
obj-$(CONFIG_DVB_MXL5XX) += mxl5xx.o

# TBS frontends
obj-$(CONFIG_DVB_STID135) += stid135/
obj-$(CONFIG_DVB_CXD2878) += cxd2878.o
obj-$(CONFIG_DVB_GX1133) += gx1133.o
obj-$(CONFIG_DVB_MXL58X) += mxl58x.o

# Disable strict warnings for TBS legacy drivers (must come before obj-$(CONFIG) lines)
CFLAGS_cxd2878.o := -Wno-unused-function -Wno-switch -Wno-unused-variable -Wno-unused-value -Wno-discarded-qualifiers -Wno-enum-compare
CFLAGS_mxl58x.o := -Wno-unused-function -Wno-enum-compare -Wno-misleading-indentation -Wno-unused-variable -Wno-implicit-fallthrough -Wno-discarded-qualifiers -Wno-format
CFLAGS_gx1133.o := -Wno-unused-function -Wno-switch -Wno-enum-compare -Wno-unused-label -Wno-misleading-indentation -Wno-uninitialized
CFLAGS_tas2101.o := -Wno-unused-function -Wno-enum-compare -Wno-unused-label -Wno-switch
CFLAGS_tas2971.o := -Wno-unused-function -Wno-enum-compare -Wno-unused-label -Wno-unused-variable

obj-$(CONFIG_DVB_TAS2101) += tas2101.o
obj-$(CONFIG_DVB_TAS2971) += tas2971.o

# RTL USB DVB frontends
obj-$(CONFIG_DVB_RTL2830) += rtl2830.o
obj-$(CONFIG_DVB_RTL2832) += rtl2832.o
obj-$(CONFIG_DVB_RTL2832_SDR) += rtl2832_sdr.o
