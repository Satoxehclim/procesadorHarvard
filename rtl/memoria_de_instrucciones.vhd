library IEEE;
use IEEE.std_logic_1164.all;
use STD.textio.all;
use IEEE.numeric_std.all;

entity memoria_de_instrucciones is
    generic(
        ROM_FILE : string := "programs/datos.bin"
    );
    port(
        pc_actual   : in  STD_LOGIC_VECTOR(8 downto 0);
        instruccion : out STD_LOGIC_VECTOR(31 downto 0)
    );
end memoria_de_instrucciones;

architecture Behavioral of memoria_de_instrucciones is
    type rom_type is array (0 to 511) of STD_LOGIC_VECTOR(31 downto 0);

    impure function init_rom_from_file(filename : string) return rom_type is
        file archivo_rom   : text open read_mode is filename;
        variable rom_line  : line;
        variable rom_value : bit_vector(31 downto 0);
        variable temp_rom  : rom_type := (others => (others => '0'));
    begin
        for i in rom_type'range loop
            exit when endfile(archivo_rom);
            readline(archivo_rom, rom_line);
            if rom_line'length >= 32 then
                read(rom_line, rom_value);
                temp_rom(i) := to_stdlogicvector(rom_value);
            end if;
        end loop;
        return temp_rom;
    end function;

    signal rom : rom_type := init_rom_from_file(ROM_FILE);
begin
    instruccion <= rom(to_integer(unsigned(pc_actual)));
end Behavioral;