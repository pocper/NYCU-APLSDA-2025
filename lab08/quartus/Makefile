all:
	@sopcinfo2swinfo --input=soc_system.sopcinfo --output=soc_system.swinfo
	@swinfo2header --swinfo soc_system.swinfo --single ../hps_c/hps_0.h --module hps_0 --silent
	@rm -f soc_system.swinfo