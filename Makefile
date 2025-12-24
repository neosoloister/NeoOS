# Makefile
ASM      := nasm
QEMU     := qemu-system-i386

BUILD    := build
BOOT_SRC := src/boot/boot.asm
BOOT_BIN := $(BUILD)/boot.bin
DISK_IMG := $(BUILD)/disk.img

.PHONY: all clean run

all: $(DISK_IMG)

$(BOOT_BIN): $(BOOT_SRC)
	@mkdir -p $(BUILD)
	$(ASM) -f bin $< -o $@
	@# sanity check: must be exactly 512 bytes
	@test $$(stat -c%s $(BOOT_BIN)) -eq 512

$(DISK_IMG): $(BOOT_BIN)
	@mkdir -p $(BUILD)
	@# create a small raw image (1.44MB)
	dd if=/dev/zero of=$(DISK_IMG) bs=512 count=2880 status=none
	@# write boot sector to LBA 0
	dd if=$(BOOT_BIN) of=$(DISK_IMG) conv=notrunc bs=512 count=1 status=none

run: $(DISK_IMG)
	$(QEMU) -drive format=raw,file=$(DISK_IMG)

clean:
	rm -rf $(BUILD)