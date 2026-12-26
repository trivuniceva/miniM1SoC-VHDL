library ieee;
use ieee.std_logic_1164.all;
use ieee.std_logic_unsigned.all;


entity miniM1SoC is
	port ( 
			iCLK    : in  std_logic;
			iRST    : in  std_logic;
			iSTART  : in  std_logic;
			iCU     : in  std_logic_vector(1 downto 0);
			iPROG   : in  std_logic;
			oBUSY   : out std_logic;
			oDONE   : out std_logic;
			oERR    : out std_logic;
			oSAT    : out std_logic;
			oSTATE  : out std_logic_vector(3 downto 0);
			oRESULT : out std_logic_vector(7 downto 0);
			oCYCLES : out std_logic_vector(7 downto 0)
			
	);
    
end entity miniM1SoC;

architecture structural of miniM1SoC is

	type tSTATE is (IDLE, FETCH, DECODE, READ, EXEC, EXEC2, WRITE, DONE, ERROR);
	signal sSTATE, sNEXT_STATE : tSTATE;

	signal sCLR    : std_logic;
	signal sCYCLES : std_logic_vector(7 downto 0);
	signal sBUSY   : std_logic;
	signal sELEM   : std_logic_vector(1 downto 0);
	signal sPC     : std_logic_vector(2 downto 0);



begin

	-------------------------------------------------------------
	-- ulazi
	-------------------------------------------------------------

	-------------------------------------------------------------
	-- brojaci
	-------------------------------------------------------------

	-- brojac zadataka
	process(iCLK, iRST) begin
		if(iRST = '1') then
			signal sPC <= (others => '0');
		elsif(rising_edge(iCLK)) then
			if(sCLR = '1') then
				signal sPC <= (others => '0');
			elsif(sSTATE = WRITE and sNEXT_STATE = FETCH) then
				sPC <= sPC + 1;
			end if;
		end if;
	end process;

	-- brojac reci
	process(iCLK, iRST) begin
		if(iRST = '1') then
			sELEM <= (others => '0');
		elsif(rising_edge(iCLK)) then
			if(sSTATE = DECODE) then
				sELEM <= (others => '0');
			elsif(sNEXT_STATE = READ) then
				sELEM <= sELEM + 1;
			end if;
		end if;
	end process;

	-- brojac taktova
	process(iCLK, iRST) begin
		if(iRST = '1') then
			sCYCLES <= (others => '0');
		elsif(rising_edge(iCLK)) then
			if(sCLR = '1') then
				sCYCLES <= (others => '0');
			elsif(sBUSY = '1') then
				sCYCLES <= sCYCLES + 1; 
			end if;
		end if;
	end process;

	-------------------------------------------------------------
	-- memorija zadataka
	-------------------------------------------------------------

	-------------------------------------------------------------
	-- dekoder
	-------------------------------------------------------------
	
	-------------------------------------------------------------
	-- automat
	-------------------------------------------------------------
	
	-------------------------------------------------------------
	-- memorija za podatke
	-------------------------------------------------------------
	
	-------------------------------------------------------------
	-- CPU
	-------------------------------------------------------------

	
	-------------------------------------------------------------
	-- GPU
	-------------------------------------------------------------
	
	-------------------------------------------------------------
	-- NPU
	-------------------------------------------------------------
	
	-------------------------------------------------------------
	-- multiplekser i izlazi
	-------------------------------------------------------------
	process(sSEL_MUX, sCPU_RES, sGPU_RES, sNPU_RES) begin
		if(sSEL_MUX = "00") then
			sDATA_ST <= sCPU_RES;
		elsif(sSEL_MUX = "01") then
			sDATA_ST <= sGPU_RES;
		elsif(sSEL_MUX = "10") then
			sDATA_ST <= sNPU_RES;
		else
			sDATA_ST <= x"0000";
		end if;
	end process;
	
	
	
end architecture structural;
	