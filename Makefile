# Name of the project
PROJECT = main

# Boot Stage 2 code files
BOOT2DIR = bootloader
BOOT2 = bootloader_stage2
COMPCRC = crc32
CRCVALUE = crc

# Linker Script
LNKSCRIPT = link.ld

# Project layout
SRCDIR  = src
INCDIR  = include

# Directory to create temporary build files in
BUILDDIR = build
BUILDBOOT2DIR = $(BUILDDIR)/$(BOOT2DIR)

# Compilation related variables
TOOLCHAIN = arm-none-eabi-
GCC = $(TOOLCHAIN)gcc
CXX = $(TOOLCHAIN)g++
DMP = $(TOOLCHAIN)objdump
CPY = $(TOOLCHAIN)objcopy

GCCFLAGS ?= -mcpu=cortex-m0plus -mthumb -O2 -g -ffreestanding -fno-builtin
CFLAGS   ?= $(GCCFLAGS)
CXXFLAGS ?= $(GCCFLAGS) -fno-exceptions -fno-rtti -fno-unwind-tables -fno-asynchronous-unwind-tables
LNKFLAGS ?= -T $(LNKSCRIPT) -nostdlib -lgcc

# --------------------------------------------------------------------
# Sources / objects
# --------------------------------------------------------------------

# All C sources that are part of the final image
SRCS_C = $(wildcard $(SRCDIR)/*.c) \
         $(BOOT2DIR)/$(BOOT2).c \
         $(BUILDBOOT2DIR)/$(CRCVALUE).c

# Turn each C source into an object in build/
OBJS_C = $(SRCS_C:%.c=$(BUILDDIR)/%.o)

# C++ main object
MAIN_CPP = main.cpp
MAIN_O   = $(BUILDDIR)/main.o

# Default target
build: makeDir \
       $(BUILDBOOT2DIR)/$(BOOT2).elf \
       $(BUILDBOOT2DIR)/$(CRCVALUE).c \
       $(BUILDDIR)/$(PROJECT).elf \
       $(BUILDDIR)/$(PROJECT).uf2 \
       copyUF2

makeDir:
	mkdir -p $(BUILDDIR)
	mkdir -p $(BUILDBOOT2DIR)

# --------------------------------------------------------------------
# Bootloader stage 2
# --------------------------------------------------------------------

$(BUILDBOOT2DIR)/$(BOOT2).elf: $(BOOT2DIR)/$(BOOT2).c
	$(GCC) $(BOOT2DIR)/$(BOOT2).c $(CFLAGS) -I$(INCDIR) -I$(BOOT2DIR) $(LNKFLAGS) -o $@
	$(DMP) -hSD $@ > $(BUILDBOOT2DIR)/$(BOOT2).objdump

# --------------------------------------------------------------------
# CRC generator
# --------------------------------------------------------------------

$(BUILDBOOT2DIR)/$(CRCVALUE).c: $(BUILDBOOT2DIR)/$(BOOT2).elf $(BOOT2DIR)/$(COMPCRC).py
	$(CPY) -O binary $(BUILDBOOT2DIR)/$(BOOT2).elf $(BUILDBOOT2DIR)/$(BOOT2).bin
	python3 $(BOOT2DIR)/$(COMPCRC).py $(BUILDBOOT2DIR)/$(BOOT2).bin

# --------------------------------------------------------------------
# Compilation rules
# --------------------------------------------------------------------

# Compile all C sources into build/... .o
$(BUILDDIR)/%.o: %.c
	@mkdir -p $(dir $@)
	$(GCC) $(CFLAGS) -I$(INCDIR) -I$(BOOT2DIR) -c $< -o $@

# Compile C++ main.cpp into build/main.o
$(MAIN_O): $(MAIN_CPP)
	@mkdir -p $(dir $@)
	$(CXX) $(CXXFLAGS) -I$(INCDIR) -I$(BOOT2DIR) -c $< -o $@

# --------------------------------------------------------------------
# Final link:
# --------------------------------------------------------------------

$(BUILDDIR)/$(PROJECT).elf: $(MAIN_O) $(OBJS_C) $(LNKSCRIPT)
	$(GCC) $(CFLAGS) -I$(INCDIR) -I$(BOOT2DIR) \
	    $(MAIN_O) $(OBJS_C) \
	    $(LNKFLAGS) -o $@
	$(DMP) -hSD $@ > $(BUILDDIR)/$(PROJECT).objdump

# --------------------------------------------------------------------
# UF2 generation
# --------------------------------------------------------------------

$(BUILDDIR)/$(PROJECT).uf2: $(BUILDDIR)/$(PROJECT).elf
	$(CPY) -O binary $< $(BUILDDIR)/$(PROJECT).bin
	picotool uf2 convert -t bin $(BUILDDIR)/$(PROJECT).bin $@

copyUF2: $(BUILDDIR)/$(PROJECT).uf2
	cp $(BUILDDIR)/$(PROJECT).uf2 ./$(PROJECT).uf2

clean:
	rm -rf $(BUILDDIR) $(PROJECT).uf2

run: build $(PROJECT).uf2
	picotool load $(PROJECT).uf2
	picotool reboot

convert:
	@echo "Nothing to convert (placeholder target)"
	