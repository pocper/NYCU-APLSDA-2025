#
TARGET = main
ALT_DEVICE_FAMILY = soc_cv_av
#
CROSS_COMPILE = arm-linux-gnueabihf-
CC = $(CROSS_COMPILE)gcc
#
INC  = -I ${SOCEDS_DEST_ROOT}/ip/altera/hps/altera_hps/hwlib/include
INC += -I ${SOCEDS_DEST_ROOT}/ip/altera/hps/altera_hps/hwlib/include/$(ALT_DEVICE_FAMILY)
#
CFLAGS  = -D $(ALT_DEVICE_FAMILY)
CFLAGS += -static -g -Wall
LDFLAGS = -g -Wall  


build: $(TARGET)
$(TARGET): main.o 
	$(CC) $(LDFLAGS)   $^ -o $@  
%.o : %.c
	$(CC) $(CFLAGS) $(INC) -c $< -o $@

.PHONY: clean
clean:
	rm -f $(TARGET) *.a *.o *~ 

