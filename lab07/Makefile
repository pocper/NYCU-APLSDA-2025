ALT_DEVICE_FAMILY = soc_cv_av
HWLIBS_ROOT = c:/intelFPGA/20.1/embedded/ip/altera/hps/altera_hps/hwlib

CFLAGS  = -D $(ALT_DEVICE_FAMILY)
CFLAGS += -g -Wall -std=c99

INC  = -I $(HWLIBS_ROOT)/include
INC += -I $(HWLIBS_ROOT)/include/$(ALT_DEVICE_FAMILY)

CC = arm-linux-gnueabihf-gcc

SRC = $(wildcard *.c)
OBJ = $(addsuffix .o,$(basename $(SRC)))

main: $(OBJ)
	@ $(CC) $(LDFLAGS) $^ -o $@
	@ rm *.o

%.o : %.c
	@ $(CC) $(CFLAGS) $(INC) -c $< -o $@


.PHONY: clean
clean:
	@rm -f ./*.a ./*.o main