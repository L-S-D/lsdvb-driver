CONFIG_DVB_TBSECP3 := m

tbsecp3-objs	:= tbsecp3-core.o tbsecp3-cards.o tbsecp3-i2c.o tbsecp3-dma.o tbsecp3-dvb.o tbsecp3-ca.o tbsecp3-asi.o

obj-$(CONFIG_DVB_TBSECP3) += tbsecp3.o

ccflags-y += -I$(src)/../tuners
ccflags-y += -I$(src)/../dvb-core
ccflags-y += -I$(src)/../dvb-frontends
ccflags-y += -I$(src)/../dvb-frontends/stid135
