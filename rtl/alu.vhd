library IEEE;
use IEEE.std_logic_1164.all;
use IEEE.numeric_std.all;

entity ALU is
    port (
        operando_A    : in  STD_LOGIC_VECTOR(31 downto 0);
        operando_B    : in  STD_LOGIC_VECTOR(31 downto 0);
        ALU_control   : in  std_logic_vector(4 downto 0);
        carry_in      : in  std_logic := '0';
        res_ALU       : out std_logic_vector(31 downto 0);
        zero_flag     : out std_logic;
        carry_flag    : out std_logic;
        sign_flag     : out std_logic;
        overflow_flag : out std_logic
    );
end entity ALU;

architecture Behavioral of ALU is
    signal A                 : unsigned(31 downto 0);
    signal B                 : unsigned(31 downto 0);
    signal res               : unsigned(31 downto 0);
    signal carry_internal    : std_logic := '0';
    signal overflow_internal : std_logic := '0';
begin

    A <= unsigned(operando_A);
    B <= unsigned(operando_B);

    process(A, B, ALU_control, carry_in)
        variable v_temp_res : unsigned(32 downto 0);
        variable v_res      : unsigned(31 downto 0);
        variable v_carry    : std_logic;
        variable v_overflow : std_logic;
    begin
        v_temp_res := (others => '0');
        v_res      := (others => '0');
        v_carry    := '0';
        v_overflow := '0';

        case ALU_control is
            when "00000" => -- ADD
                v_temp_res := ('0' & A) + ('0' & B);
                v_res      := v_temp_res(31 downto 0);
                v_carry    := v_temp_res(32);
                v_overflow := (A(31) and B(31) and (not v_res(31))) or ((not A(31)) and (not B(31)) and v_res(31));
            when "00001" => -- ADC
                v_temp_res := ('0' & A) + ('0' & B) + (to_unsigned(0, 32) & carry_in);
                v_res      := v_temp_res(31 downto 0);
                v_carry    := v_temp_res(32);
                v_overflow := (A(31) and B(31) and (not v_res(31))) or ((not A(31)) and (not B(31)) and v_res(31));
            when "00010" => -- SUB
                v_temp_res := ('0' & A) - ('0' & B);
                v_res      := v_temp_res(31 downto 0);
                v_carry    := v_temp_res(32);
                v_overflow := (A(31) and (not B(31)) and (not v_res(31))) or ((not A(31)) and B(31) and v_res(31));
            when "00011" => -- INC
                v_temp_res := ('0' & A) + 1;
                v_res      := v_temp_res(31 downto 0);
                v_carry    := v_temp_res(32);
                v_overflow := (not A(31)) and v_res(31);
            when "00100" => -- DEC
                v_temp_res := ('0' & A) - 1;
                v_res      := v_temp_res(31 downto 0);
                v_carry    := v_temp_res(32);
                v_overflow := A(31) and (not v_res(31));
            when "00101" => -- MOV
                v_res := B;
            when "00110" => -- LDI
                v_res := B;
            when "00111" => -- AND
                v_res := A and B;
            when "01000" => -- OR
                v_res := A or B;
            when "01001" => -- XOR
                v_res := A xor B;
            when "01010" => -- NAND
                v_res := not (A and B);
            when "01011" => -- NOR
                v_res := not (A or B);
            when "01100" => -- XNOR
                v_res := not (A xor B);
            when "01101" => -- NOT
                v_res := not A;
            when "01110" => -- SHR
                v_res := '0' & A(31 downto 1);
            when "01111" => -- SHL
                v_res := A(30 downto 0) & '0';
            when "10000" => -- ROR
                v_res := A(0) & A(31 downto 1);
            when "10001" => -- ROL
                v_res := A(30 downto 0) & A(31);
            when "10010" => -- CMP
                v_temp_res := ('0' & A) - ('0' & B);
                v_res      := v_temp_res(31 downto 0);
                v_carry    := v_temp_res(32);
                v_overflow := (A(31) and (not B(31)) and (not v_res(31))) or ((not A(31)) and B(31) and v_res(31));
            when "10011" | "10100" => -- ST / LD (cálculo de dirección efectiva)
                v_res := A + B;
            when others =>
                v_res := (others => '0');
        end case;

        res               <= v_res;
        carry_internal    <= v_carry;
        overflow_internal <= v_overflow;
    end process;

    res_ALU       <= std_logic_vector(res);
    zero_flag     <= '1' when res = 0 else '0';
    sign_flag     <= res(31);
    carry_flag    <= carry_internal;
    overflow_flag <= overflow_internal;
end Behavioral;