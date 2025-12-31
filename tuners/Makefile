# Tuners Makefile for lsdvb-driver out-of-tree build
# Only builds tuners needed for DVB (excludes legacy TV tuners)

TUNER_MODULES :=

# DVB tuners commonly used
ifneq ($(wildcard $(src)/si2157.c),)
  CONFIG_MEDIA_TUNER_SI2157 := m
  TUNER_MODULES += si2157.o
endif
ifneq ($(wildcard $(src)/r820t.c),)
  CONFIG_MEDIA_TUNER_R820T := m
  TUNER_MODULES += r820t.o
endif
ifneq ($(wildcard $(src)/tda18271-fe.c),)
  CONFIG_MEDIA_TUNER_TDA18271 := m
  tda18271-objs := tda18271-maps.o tda18271-common.o tda18271-fe.o
  TUNER_MODULES += tda18271.o
endif
ifneq ($(wildcard $(src)/xc5000.c),)
  CONFIG_MEDIA_TUNER_XC5000 := m
  TUNER_MODULES += xc5000.o
endif
ifneq ($(wildcard $(src)/xc4000.c),)
  CONFIG_MEDIA_TUNER_XC4000 := m
  TUNER_MODULES += xc4000.o
endif
ifneq ($(wildcard $(src)/xc2028.c),)
  CONFIG_MEDIA_TUNER_XC2028 := m
  TUNER_MODULES += xc2028.o
endif
ifneq ($(wildcard $(src)/tda18212.c),)
  CONFIG_MEDIA_TUNER_TDA18212 := m
  TUNER_MODULES += tda18212.o
endif
ifneq ($(wildcard $(src)/tda18218.c),)
  CONFIG_MEDIA_TUNER_TDA18218 := m
  TUNER_MODULES += tda18218.o
endif
ifneq ($(wildcard $(src)/tda18250.c),)
  CONFIG_MEDIA_TUNER_TDA18250 := m
  TUNER_MODULES += tda18250.o
endif
ifneq ($(wildcard $(src)/tda827x.c),)
  CONFIG_MEDIA_TUNER_TDA827X := m
  TUNER_MODULES += tda827x.o
endif
ifneq ($(wildcard $(src)/tda8290.c),)
  CONFIG_MEDIA_TUNER_TDA8290 := m
  TUNER_MODULES += tda8290.o
endif
ifneq ($(wildcard $(src)/tda9887.c),)
  CONFIG_MEDIA_TUNER_TDA9887 := m
  TUNER_MODULES += tda9887.o
endif
ifneq ($(wildcard $(src)/mt2060.c),)
  CONFIG_MEDIA_TUNER_MT2060 := m
  TUNER_MODULES += mt2060.o
endif
ifneq ($(wildcard $(src)/mt2063.c),)
  CONFIG_MEDIA_TUNER_MT2063 := m
  TUNER_MODULES += mt2063.o
endif
ifneq ($(wildcard $(src)/mt20xx.c),)
  CONFIG_MEDIA_TUNER_MT20XX := m
  TUNER_MODULES += mt20xx.o
endif
ifneq ($(wildcard $(src)/mt2131.c),)
  CONFIG_MEDIA_TUNER_MT2131 := m
  TUNER_MODULES += mt2131.o
endif
ifneq ($(wildcard $(src)/mt2266.c),)
  CONFIG_MEDIA_TUNER_MT2266 := m
  TUNER_MODULES += mt2266.o
endif
ifneq ($(wildcard $(src)/qt1010.c),)
  CONFIG_MEDIA_TUNER_QT1010 := m
  TUNER_MODULES += qt1010.o
endif
ifneq ($(wildcard $(src)/mxl5005s.c),)
  CONFIG_MEDIA_TUNER_MXL5005S := m
  TUNER_MODULES += mxl5005s.o
endif
ifneq ($(wildcard $(src)/mxl5007t.c),)
  CONFIG_MEDIA_TUNER_MXL5007T := m
  TUNER_MODULES += mxl5007t.o
endif
ifneq ($(wildcard $(src)/fc0011.c),)
  CONFIG_MEDIA_TUNER_FC0011 := m
  TUNER_MODULES += fc0011.o
endif
ifneq ($(wildcard $(src)/fc0012.c),)
  CONFIG_MEDIA_TUNER_FC0012 := m
  TUNER_MODULES += fc0012.o
endif
ifneq ($(wildcard $(src)/fc0013.c),)
  CONFIG_MEDIA_TUNER_FC0013 := m
  TUNER_MODULES += fc0013.o
endif
ifneq ($(wildcard $(src)/fc2580.c),)
  CONFIG_MEDIA_TUNER_FC2580 := m
  TUNER_MODULES += fc2580.o
endif
ifneq ($(wildcard $(src)/e4000.c),)
  CONFIG_MEDIA_TUNER_E4000 := m
  TUNER_MODULES += e4000.o
endif
ifneq ($(wildcard $(src)/it913x.c),)
  CONFIG_MEDIA_TUNER_IT913X := m
  TUNER_MODULES += it913x.o
endif
ifneq ($(wildcard $(src)/max2165.c),)
  CONFIG_MEDIA_TUNER_MAX2165 := m
  TUNER_MODULES += max2165.o
endif
ifneq ($(wildcard $(src)/mc44s803.c),)
  CONFIG_MEDIA_TUNER_MC44S803 := m
  TUNER_MODULES += mc44s803.o
endif
ifneq ($(wildcard $(src)/m88rs6000t.c),)
  CONFIG_MEDIA_TUNER_M88RS6000T := m
  TUNER_MODULES += m88rs6000t.o
endif
ifneq ($(wildcard $(src)/tea5761.c),)
  CONFIG_MEDIA_TUNER_TEA5761 := m
  TUNER_MODULES += tea5761.o
endif
ifneq ($(wildcard $(src)/tea5767.c),)
  CONFIG_MEDIA_TUNER_TEA5767 := m
  TUNER_MODULES += tea5767.o
endif

# TBS-specific tuners
ifneq ($(wildcard $(src)/av201x.c),)
  CONFIG_MEDIA_TUNER_AV201X := m
  TUNER_MODULES += av201x.o
endif
ifneq ($(wildcard $(src)/mxl603.c),)
  CONFIG_MEDIA_TUNER_MXL603 := m
  TUNER_MODULES += mxl603.o
endif
ifneq ($(wildcard $(src)/rda5816.c),)
  CONFIG_MEDIA_TUNER_RDA5816 := m
  TUNER_MODULES += rda5816.o
endif
ifneq ($(wildcard $(src)/stv6120.c),)
  CONFIG_MEDIA_TUNER_STV6120 := m
  TUNER_MODULES += stv6120.o
endif
ifneq ($(wildcard $(src)/r848.c),)
  CONFIG_MEDIA_TUNER_R848 := m
  TUNER_MODULES += r848.o
endif
ifneq ($(wildcard $(src)/r850.c),)
  CONFIG_MEDIA_TUNER_R850 := m
  TUNER_MODULES += r850.o
endif

obj-m := $(TUNER_MODULES)

ccflags-y += -I$(src)/../dvb-frontends

# Define CONFIG_ macros so IS_REACHABLE() works in headers
ccflags-y += -DCONFIG_MEDIA_TUNER_SI2157_MODULE
ccflags-y += -DCONFIG_MEDIA_TUNER_R820T_MODULE
ccflags-y += -DCONFIG_MEDIA_TUNER_TDA18271_MODULE
ccflags-y += -DCONFIG_MEDIA_TUNER_XC5000_MODULE
ccflags-y += -DCONFIG_MEDIA_TUNER_XC4000_MODULE
ccflags-y += -DCONFIG_MEDIA_TUNER_XC2028_MODULE
ccflags-y += -DCONFIG_MEDIA_TUNER_TDA18212_MODULE
ccflags-y += -DCONFIG_MEDIA_TUNER_TDA18218_MODULE
ccflags-y += -DCONFIG_MEDIA_TUNER_TDA18250_MODULE
ccflags-y += -DCONFIG_MEDIA_TUNER_TDA827X_MODULE
ccflags-y += -DCONFIG_MEDIA_TUNER_TDA8290_MODULE
ccflags-y += -DCONFIG_MEDIA_TUNER_TDA9887_MODULE
ccflags-y += -DCONFIG_MEDIA_TUNER_MT2060_MODULE
ccflags-y += -DCONFIG_MEDIA_TUNER_MT2063_MODULE
ccflags-y += -DCONFIG_MEDIA_TUNER_MT20XX_MODULE
ccflags-y += -DCONFIG_MEDIA_TUNER_MT2131_MODULE
ccflags-y += -DCONFIG_MEDIA_TUNER_MT2266_MODULE
ccflags-y += -DCONFIG_MEDIA_TUNER_QT1010_MODULE
ccflags-y += -DCONFIG_MEDIA_TUNER_MXL5005S_MODULE
ccflags-y += -DCONFIG_MEDIA_TUNER_MXL5007T_MODULE
ccflags-y += -DCONFIG_MEDIA_TUNER_FC0011_MODULE
ccflags-y += -DCONFIG_MEDIA_TUNER_FC0012_MODULE
ccflags-y += -DCONFIG_MEDIA_TUNER_FC0013_MODULE
ccflags-y += -DCONFIG_MEDIA_TUNER_FC2580_MODULE
ccflags-y += -DCONFIG_MEDIA_TUNER_E4000_MODULE
ccflags-y += -DCONFIG_MEDIA_TUNER_IT913X_MODULE
ccflags-y += -DCONFIG_MEDIA_TUNER_MAX2165_MODULE
ccflags-y += -DCONFIG_MEDIA_TUNER_MC44S803_MODULE
ccflags-y += -DCONFIG_MEDIA_TUNER_M88RS6000T_MODULE
ccflags-y += -DCONFIG_MEDIA_TUNER_TEA5761_MODULE
ccflags-y += -DCONFIG_MEDIA_TUNER_TEA5767_MODULE
ccflags-y += -DCONFIG_MEDIA_TUNER_AV201X_MODULE
ccflags-y += -DCONFIG_MEDIA_TUNER_MXL603_MODULE
ccflags-y += -DCONFIG_MEDIA_TUNER_RDA5816_MODULE
ccflags-y += -DCONFIG_MEDIA_TUNER_STV6120_MODULE
ccflags-y += -DCONFIG_MEDIA_TUNER_R848_MODULE
ccflags-y += -DCONFIG_MEDIA_TUNER_R850_MODULE

# Suppress warnings for legacy drivers
CFLAGS_r848.o := -Wno-unused-function -Wno-unused-variable
CFLAGS_r850.o := -Wno-unused-function -Wno-unused-variable
CFLAGS_mxl603.o := -Wno-unused-function -Wno-unused-variable
