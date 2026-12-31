# Procesador de Arquitectura Harvard (32 bits en VHDL)

[![VHDL CI (GHDL)](https://github.com/Satoxehclim/procesadorHarvard/actions/workflows/ci.yml/badge.svg)](https://github.com/Satoxehclim/procesadorHarvard/actions/workflows/ci.yml)

Implementación modular y didáctica de un **procesador monociclo de 32 bits con arquitectura Harvard** descrito en **VHDL (estándar VHDL-93)** y verificado mediante simulación con **GHDL** y **GTKWave**.

> **Contexto educativo:** Este repositorio nació como material práctico durante **asesorías de Arquitectura de Computadoras para estudiantes de la UAM Azcapotzalco**. El procesador se construyó de manera incremental, diseñando y explicando cada bloque funcional de forma aislada antes de integrarlo en el datapath completo.

---

## Características técnicas verificadas

| Especificación | Detalle |
|---|---|
| **Arquitectura** | **Harvard** (memorias y buses de instrucciones y datos físicamente separados) |
| **Ancho de palabra** | **32 bits** (tanto instrucciones como datos) |
| **Contador de Programa (PC)** | 9 bits (`0` a `511`), incremento secuencial `+1` y salto relativo `PC + offset` |
| **Memoria de Instrucciones (ROM)** | 512 × 32 bits, lectura combinacional inicializada desde [`programs/datos.bin`](programs/datos.bin) |
| **Memoria de Datos (RAM)** | 1024 × 32 bits, escritura síncrona y lectura combinacional (direccionada por los 10 LSB) |
| **Banco de Registros** | 32 registros × 32 bits (`R0`–`R31`), 2 puertos de lectura (`A`, `B`) y 1 de escritura (`C`); `R0` cableado a `0` |
| **ALU** | 32 bits, operaciones aritméticas, lógicas, desplazamientos, rotaciones, comparación y cálculo de dirección efectiva |
| **Banderas de estado** | `Zero (Z)`, `Carry (C)`, `Sign (S)` y `Overflow (V)` registradas en el top para `ADC` y saltos condicionales |
| **Conjunto de instrucciones (ISA)** | 30 opcodes decodificados (5 bits: `00000`–`11101`) |
| **Lenguaje / Simulación** | VHDL-93 · GHDL · GTKWave |
| **Placa FPGA objetivo** | `[PENDIENTE]` |
| **Archivo de constraints (pines/reloj)** | `[PENDIENTE]` |

---

## Diagrama de bloques (Arquitectura Harvard)

El diseño separa explícitamente el camino de **instrucciones** (ROM + PC) del camino de **datos** (RAM de datos), conectados a través del banco de registros, la unidad de control y la ALU:

```mermaid
flowchart LR
    subgraph INSTR["Camino de Instrucciones (Harvard)"]
        PC["Contador de Programa<br/>contador_programa.vhd (9 bits)"]
        ROM["Memoria de Instrucciones (ROM)<br/>memoria_de_instrucciones.vhd<br/>512 x 32 bits"]
        PC -->|"pc_o [8:0]"| ROM
    end

    subgraph CTRL["Unidad de Control y Decodificacion"]
        DEC["Decodificador<br/>decodificador.vhd"]
        EXT["Extension de Signo<br/>extension_signo.vhd"]
        FLAGS["Registro de Banderas<br/>Z, C, S, V + Logica de Salto"]
    end

    subgraph EXEC["Camino de Datos (Datapath)"]
        RF["Banco de Registros<br/>banco_de_registros.vhd<br/>32 x 32 bits (R0 = 0)"]
        MUX_B{"MUX B<br/>sel_b"}
        ALU["ALU (32 bits)<br/>alu.vhd"]
        RAM["Memoria de Datos (RAM)<br/>memoria_datos.vhd<br/>1024 x 32 bits"]
        MUX_WB{"MUX Write-Back<br/>mem_read / is_branch"}
    end

    ROM -->|"opcode [4:0], bit_control_b [15]"| DEC
    ROM -->|"instruccion [31:0]"| EXT
    ROM -->|"dir_A [14:10], dir_B [20:16], dir_C [9:5]"| RF

    DEC -->|"read_reg, write_reg"| RF
    DEC -->|"sel_b"| MUX_B
    DEC -->|"ALU_control [4:0]"| ALU
    DEC -->|"mem_read, mem_write"| RAM
    DEC -->|"is_branch, ALU_control"| FLAGS

    RF -->|"dato_A [31:0]"| ALU
    RF -->|"dato_B [31:0]"| MUX_B
    RF -->|"dato_B [31:0] (dato a guardar)"| RAM
    EXT -->|"inmediato [31:0]"| MUX_B
    EXT -->|"offset [8:0]"| PC

    MUX_B -->|"operando_B [31:0]"| ALU
    ALU -->|"res_ALU [31:0] (direccion / resultado)"| RAM
    ALU -->|"res_ALU [31:0]"| MUX_WB
    ALU -->|"Z, C, S, V"| FLAGS
    FLAGS -->|"carry_in"| ALU
    FLAGS -->|"branch_taken"| PC

    RAM -->|"dato_mem [31:0]"| MUX_WB
    PC -->|"pc_o [8:0]"| MUX_WB
    MUX_WB -->|"dato_C [31:0]"| RF
```

---

## Recorrido modular paso a paso

Los módulos están organizados y se compilan en el orden lógico en que se construye y enseña el procesador:

1. **Contador de Programa — [`rtl/contador_programa.vhd`](rtl/contador_programa.vhd)**
   Mantiene la dirección actual de la instrucción en un registro de 9 bits (`pc_reg`). Con `reset_i = '1'` vuelve a `0`; en cada flanco de subida de `clk_i` avanza `PC + 1` o realiza un salto relativo `PC + pc_i` cuando `isbranch_i = '1'`.
2. **Memoria de Instrucciones (ROM) — [`rtl/memoria_de_instrucciones.vhd`](rtl/memoria_de_instrucciones.vhd)**
   Almacena hasta 512 instrucciones de 32 bits. Se inicializa al arrancar la simulación leyendo palabras binarias de 32 bits desde `ROM_FILE` (por defecto [`programs/datos.bin`](programs/datos.bin)) mediante `STD.textio`, rellenando las posiciones restantes con ceros.
3. **Decodificador (Unidad de Control) — [`rtl/decodificador.vhd`](rtl/decodificador.vhd)**
   Traduce el `opcode` de 5 bits y el bit `bit_control_b` en las señales de control del datapath: `ALU_control`, `read_reg`, `write_reg`, `mem_read`, `mem_write`, `is_branch` y `sel_b`.
4. **Banco de Registros — [`rtl/banco_de_registros.vhd`](rtl/banco_de_registros.vhd)**
   Implementa 32 registros de propósito general de 32 bits con lectura combinacional doble (`dato_A`, `dato_B`) habilitada por `read_reg` y escritura síncrona (`dato_C`) habilitada por `write_reg`. Protege `R0` (`ZERO_REG = 0`) para que su valor permanezca siempre en cero.
5. **Extensión de Signo — [`rtl/extension_signo.vhd`](rtl/extension_signo.vhd)**
   Extrae el campo inmediato de la instrucción según su `opcode` (16, 17, 22 o 27 bits) y replica el bit de signo (`instruccion_i(31)`) hasta completar 32 bits.
6. **Unidad Aritmético-Lógica (ALU) — [`rtl/alu.vhd`](rtl/alu.vhd)**
   Ejecuta operaciones de 32 bits sobre `operando_A` y `operando_B` (con entrada opcional `carry_in` para `ADC`) y genera `res_ALU` junto con las 4 banderas combinacionales: `zero_flag`, `carry_flag`, `sign_flag` y `overflow_flag`.
7. **Memoria de Datos (RAM) — [`rtl/memoria_datos.vhd`](rtl/memoria_datos.vhd)**
   Proporciona 1024 palabras de 32 bits independientes de la memoria de instrucciones. Escribe en flanco positivo de reloj cuando `mem_write = '1'` y lee combinacionalmente cuando `mem_read = '1'`, usando `dir_mem_i(9 downto 0)`.
8. **Integración Top-Level — [`rtl/procesador_harvard.vhd`](rtl/procesador_harvard.vhd)**
   Conecta los 7 bloques anteriores junto con los multiplexores del datapath (`MUX B`, `Mem-to-Reg` y selección de escritura), el registro síncrono de banderas y la lógica de evaluación de saltos condicionales e incondicionales.
9. **Banco de Pruebas — [`tb/tb_procesador_harvard.vhd`](tb/tb_procesador_harvard.vhd)**
   Instancia `procesador_harvard`, genera un reloj de 10 ns (100 MHz virtuales) y aplica un pulso de `reset` inicial de 20 ns para inspeccionar la ejecución del programa cargado en ROM.

---

## Formato de instrucción y conjunto de instrucciones (ISA)

### Distribución de campos (32 bits)

```text
 31                 21 20   16  15  14   10 9     5 4      0
+---------------------+-------+----+-------+-------+--------+
|   Inmediato / 0s    | dir_B | cb | dir_A | dir_C | opcode |
+---------------------+-------+----+-------+-------+--------+
```

- **`opcode` `[4:0]`**: código de operación (5 bits).
- **`dir_C` `[9:5]`**: registro destino (`Rd`).
- **`dir_A` `[14:10]`**: registro fuente A (`Ra`).
- **`cb` (`bit_control_b`) `[15]`**: selecciona operando B (`0` = registro `Rb`, `1` = inmediato) en operaciones aritmético-lógicas que admiten ambos modos.
- **`dir_B` `[20:16]`**: registro fuente B (`Rb`).
- **Inmediato** (extendido con signo en [`rtl/extension_signo.vhd`](rtl/extension_signo.vhd)):
  - `bits [31:16]` (16 bits) en `ADD`, `ADC`, `AND`, `OR`, `XOR`, `NAND`, `NOR`, `XNOR`.
  - `bits [31:15]` (17 bits) en `LDI`.
  - `bits [31:10]` (22 bits) en `ST`, `LD`.
  - `bits [31:5]` (27 bits) en instrucciones de salto (`JMP`–`JNZ`).

### Tabla de opcodes soportados

| Opcode (bin) | Mnemonico | Categoría | Descripción | Señales principales |
| :---: | :---: | :--- | :--- | :--- |
| `00000` | `ADD` | Aritmética | Suma `A + B` (registro o inmediato) | `read_reg`, `write_reg`, `sel_b = cb` |
| `00001` | `ADC` | Aritmética | Suma con acarreo `A + B + C` | `read_reg`, `write_reg`, `sel_b = cb` |
| `00010` | `SUB` | Aritmética | Resta `A - B` | `read_reg`, `write_reg` |
| `00011` | `INC` | Aritmética | Incremento `A + 1` | `read_reg`, `write_reg` |
| `00100` | `DEC` | Aritmética | Decremento `A - 1` | `read_reg`, `write_reg` |
| `00101` | `MOV` | Transferencia | Copia operando `B` a destino | `read_reg`, `write_reg` |
| `00110` | `LDI` | Transferencia | Carga inmediato extendido de 17 bits | `read_reg`, `write_reg`, `sel_b = 1` |
| `00111` | `AND` | Lógica | `A AND B` (registro o inmediato) | `read_reg`, `write_reg`, `sel_b = cb` |
| `01000` | `OR` | Lógica | `A OR B` (registro o inmediato) | `read_reg`, `write_reg`, `sel_b = cb` |
| `01001` | `XOR` | Lógica | `A XOR B` (registro o inmediato) | `read_reg`, `write_reg`, `sel_b = cb` |
| `01010` | `NAND` | Lógica | `NOT (A AND B)` | `read_reg`, `write_reg`, `sel_b = cb` |
| `01011` | `NOR` | Lógica | `NOT (A OR B)` | `read_reg`, `write_reg`, `sel_b = cb` |
| `01100` | `XNOR` | Lógica | `NOT (A XOR B)` | `read_reg`, `write_reg`, `sel_b = cb` |
| `01101` | `NOT` | Lógica | Complemento a uno `NOT A` | `read_reg`, `write_reg` |
| `01110` | `SHR` | Desplazamiento | Desplazamiento lógico a la derecha (1 bit) | `read_reg`, `write_reg` |
| `01111` | `SHL` | Desplazamiento | Desplazamiento lógico a la izquierda (1 bit) | `read_reg`, `write_reg` |
| `10000` | `ROR` | Rotación | Rotación a la derecha (1 bit) | `read_reg`, `write_reg` |
| `10001` | `ROL` | Rotación | Rotación a la izquierda (1 bit) | `read_reg`, `write_reg` |
| `10010` | `CMP` | Comparación | Resta `A - B` para actualizar banderas sin escribir registro | `read_reg` |
| `10011` | `ST` | Memoria | Almacena dato en RAM en dirección `A + offset` | `read_reg`, `mem_write`, `sel_b = 1` |
| `10100` | `LD` | Memoria | Carga dato de RAM desde dirección `A + offset` | `read_reg`, `write_reg`, `mem_read`, `sel_b = 1` |
| `10101` | `JMP` | Salto | Salto relativo incondicional | `is_branch`, `sel_b = 1` |
| `10110` | `JC` | Salto | Salto si `Carry = 1` | `is_branch`, `sel_b = 1` |
| `10111` | `JNC` | Salto | Salto si `Carry = 0` | `is_branch`, `sel_b = 1` |
| `11000` | `JS` | Salto | Salto si `Sign = 1` | `is_branch`, `sel_b = 1` |
| `11001` | `JNS` | Salto | Salto si `Sign = 0` | `is_branch`, `sel_b = 1` |
| `11010` | `JV` | Salto | Salto si `Overflow = 1` | `is_branch`, `sel_b = 1` |
| `11011` | `JNV` | Salto | Salto si `Overflow = 0` | `is_branch`, `sel_b = 1` |
| `11100` | `JZ` | Salto | Salto si `Zero = 1` | `is_branch`, `sel_b = 1` |
| `11101` | `JNZ` | Salto | Salto si `Zero = 0` | `is_branch`, `sel_b = 1` |

*(Los códigos `11110` y `11111` permanecen libres).*

### Programa de prueba incluido ([`programs/datos.bin`](programs/datos.bin))

Contiene 7 instrucciones binarias de 32 bits orientadas a verificar las operaciones aritméticas básicas de la ALU y el incremento del PC:
1. `ADD R1, R0, #0x5D5D` (`00000`, `cb = 1`) → resultado esperado `0x00005D5D`
2. `ADD R1, R0, R29` (`00000`, `cb = 0`) → resultado esperado `0x00000000` (`Z = 1`)
3. `ADC R1, R0, #0x5D5D` (`00001`, `cb = 1`) → resultado esperado `0x00005D5D`
4. `ADC R1, R0, R29` (`00001`, `cb = 0`) → resultado esperado `0x00000000` (`Z = 1`)
5. `SUB R1, R0, R29` (`00010`) → resultado esperado `0x00000000` (`Z = 1`)
6. `INC R1, R0` (`00011`) → resultado esperado `0x00000001`
7. `DEC R1, R0` (`00100`) → resultado esperado `0xFFFFFFFF` (`C = 1`, `S = 1`)

---

## Estructura del repositorio

```text
procesadorHarvard/
├── .github/
│   └── workflows/
│       └── ci.yml                       # Integración continua con GHDL
├── rtl/
│   ├── contador_programa.vhd            # 1. Contador de Programa (PC)
│   ├── memoria_de_instrucciones.vhd     # 2. Memoria de Instrucciones (ROM)
│   ├── decodificador.vhd                # 3. Unidad de Control / Decodificador
│   ├── banco_de_registros.vhd           # 4. Banco de Registros (32 x 32)
│   ├── extension_signo.vhd              # 5. Extensor de Signo
│   ├── alu.vhd                          # 6. Unidad Aritmético-Lógica (ALU)
│   ├── memoria_datos.vhd                # 7. Memoria de Datos (RAM)
│   └── procesador_harvard.vhd           # 8. Módulo Top-Level (integración)
├── tb/
│   └── tb_procesador_harvard.vhd        # Banco de pruebas del procesador
├── programs/
│   └── datos.bin                        # Programa de prueba en binario (32 bits/línea)
├── Makefile                             # Automatización de compilación y simulación
├── .gitignore                           # Exclusión de artefactos generados
└── README.md
```

---

## Compilación, simulación y formas de onda

### Requisitos
- **GHDL** (simulador VHDL open-source)
- **GNU Make**
- **GTKWave** (opcional, para visualización interactiva de ondas)

En sistemas Debian/Ubuntu:
```bash
sudo apt-get update && sudo apt-get install -y ghdl gtkwave make
```

### Uso rápido con `Makefile`

```bash
# 1. Analizar todos los archivos VHDL en orden modular
make compile

# 2. Elaborar el testbench
make elaborate

# 3. Ejecutar la simulación (200 ns por defecto) y generar archivos de onda (.vcd y .ghw)
make sim

# (Opcional) Cambiar duración de la simulación
make sim STOP_TIME=500ns

# 4. Abrir las formas de onda en GTKWave
make wave

# 5. Limpiar artefactos generados en build/
make clean
```

### Comandos manuales equivalentes con GHDL

```bash
mkdir -p build
ghdl -a --std=93 --workdir=build \
  rtl/contador_programa.vhd \
  rtl/memoria_de_instrucciones.vhd \
  rtl/decodificador.vhd \
  rtl/banco_de_registros.vhd \
  rtl/extension_signo.vhd \
  rtl/alu.vhd \
  rtl/memoria_datos.vhd \
  rtl/procesador_harvard.vhd \
  tb/tb_procesador_harvard.vhd

ghdl -e --std=93 --workdir=build tb_procesador_harvard
ghdl -r --std=93 --workdir=build tb_procesador_harvard \
  --stop-time=200ns \
  --vcd=build/procesador_harvard.vcd \
  --wave=build/procesador_harvard.ghw

gtkwave build/procesador_harvard.ghw
```

> **Tip para GTKWave:** Al abrir `build/procesador_harvard.ghw`, expande `tb_procesador_harvard -> uut` y agrega señales como `pc_o_w`, `instruccion_w`, `alu_control_w`, `dato_a_w`, `dato_b_seleccionado_w`, `res_alu_w` y las banderas (`zero_flag_w`, `carry_flag_w`, `sign_flag_w`, `overflow_flag_w`) para seguir paso a paso la ejecución de cada instrucción.

---

## Trabajo futuro / `[PENDIENTE]`

- `[PENDIENTE]` Especificación de placa FPGA objetivo y archivo de restricciones de pines/reloj para síntesis física.
- `[PENDIENTE]` Ensamblador o script auxiliar para traducir programas en lenguaje ensamblador propio al formato binario de [`programs/datos.bin`](programs/datos.bin).
- `[PENDIENTE]` Testbenches unitarios con aserciones automáticas (`assert`) por cada módulo (ALU, banco de registros, saltos condicionales y acceso a RAM).
