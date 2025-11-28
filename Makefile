ASM=nasm

SRC_DIR=src
BUILD_DIR=zig-out/bin

$(BUILD_DIR)/main_floppy.img: $(BUILD_DIR)/main.bin
	cp $(BUILD_DIR)/main.bin $(BUILD_DIR)/main_floppy.img
	truncate -s 1440K $(BUILD_DIR)/main_floppy.img

$(BUILD_DIR)/main.bin: $(SRC_DIR)/boot.asm
	$(ASM) src/boot.asm -f bin -o $(BUILD_DIR)/main.bin