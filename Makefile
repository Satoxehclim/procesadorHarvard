GHDL      ?= ghdl
GHDLFLAGS ?= --std=93
BUILD_DIR ?= build
TB_ENTITY ?= tb_procesador_harvard
STOP_TIME ?= 200ns
WAVE_VCD  ?= $(BUILD_DIR)/procesador_harvard.vcd
WAVE_GHW  ?= $(BUILD_DIR)/procesador_harvard.ghw

# Orden modular didactico de compilacion (RTL -> Testbench)
RTL_SRCS := \
	rtl/contador_programa.vhd \
	rtl/memoria_de_instrucciones.vhd \
	rtl/decodificador.vhd \
	rtl/banco_de_registros.vhd \
	rtl/extension_signo.vhd \
	rtl/alu.vhd \
	rtl/memoria_datos.vhd \
	rtl/procesador_harvard.vhd

TB_SRCS := \
	tb/tb_procesador_harvard.vhd

.PHONY: all compile analyze elaborate sim wave clean help

all: sim

$(BUILD_DIR):
	@mkdir -p $(BUILD_DIR)

analyze: compile

compile: $(BUILD_DIR)
	@echo "==> Analizando modulos RTL y testbench con GHDL ($(GHDLFLAGS))..."
	$(GHDL) -a $(GHDLFLAGS) --workdir=$(BUILD_DIR) $(RTL_SRCS) $(TB_SRCS)

elaborate: compile
	@echo "==> Elaborando $(TB_ENTITY)..."
	$(GHDL) -e $(GHDLFLAGS) --workdir=$(BUILD_DIR) $(TB_ENTITY)

sim: elaborate
	@echo "==> Simulando $(TB_ENTITY) durante $(STOP_TIME)..."
	$(GHDL) -r $(GHDLFLAGS) --workdir=$(BUILD_DIR) $(TB_ENTITY) \
		--stop-time=$(STOP_TIME) \
		--vcd=$(WAVE_VCD) \
		--wave=$(WAVE_GHW)
	@echo "==> Ondas generadas en: $(WAVE_VCD) y $(WAVE_GHW)"

wave: sim
	gtkwave $(WAVE_GHW) &

clean:
	@echo "==> Limpiando artefactos de compilacion y simulacion..."
	rm -rf $(BUILD_DIR) $(TB_ENTITY) e~$(TB_ENTITY).* *.cf *.o *.vcd *.ghw

help:
	@echo "Targets disponibles:"
	@echo "  make compile    - Analiza todos los archivos VHDL en orden modular"
	@echo "  make elaborate  - Elabora el testbench ($(TB_ENTITY))"
	@echo "  make sim        - Ejecuta la simulacion y genera ondas (.vcd y .ghw)"
	@echo "  make wave       - Ejecuta la simulacion y abre GTKWave"
	@echo "  make clean      - Elimina archivos generados"
