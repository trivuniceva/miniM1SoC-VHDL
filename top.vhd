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

	-- reg podesavanja
	signal sCLR      : std_logic;
	signal sCU_REG   : std_logic_vector(1 downto 0); 
	signal sPROG_REG : std_logic;

	-- sinhronizacija
	signal sSTART    : std_logic;
	signal sPROG     : std std_logic;
	signal sCU       : std_logic_vector(1 downto 0);

	signal sSTART_FF : std_logic;
	signal sPROG_FF : std_logic;
	signal sCU_FF : std_logic_vector(1 downto 0);

	-- memorija podataka
	type tRAM is array (0 to 15) of std_logic_vector(15 downto 0);
	signal sRAM : tRAM := (
							0 => x"0203", 
							1 => x"0405",
							2 => x"0106",
							3 => x"0302",
							8 => x"1020",
							9 => x"30FC",
							others => x"0000",
	);

	signal sADDR    : std_logic_vector(3 downto 0);
	signal sWE      : std_logic;
	signal sDATA_LD : std_logic_vector(15 downto 0); 
	signal sDATA_ST : std_logic_vector(15 downto 0);

	-- ROM i dekoder
	signal sTASK    : std_logic_vector(11 downto 0);
	signal sTYPE    : std_logic_vector(1 downto 0); 
	signal sLEN     : std_logic_vector(1 downto 0); 
	signal sSRC     : std_logic_vector(3 downto 0);
	signal sDST     : std_logic_vector(3 downto 0);
	signal sDST_END : std_logic_vector(4 downto 0);
	signal sLAST    : std_logic;
	signal sBAD     : std_logic;
	signal sSEL_MUX : std_logic_vector(1 downto 0);


	-- brojaci
	signal sCYCLES : std_logic_vector(7 downto 0);
	signal sBUSY   : std_logic;
	signal sELEM   : std_logic_vector(1 downto 0);
	signal sPC     : std_logic_vector(2 downto 0);

	signal sBAD           : std_logic;
	signal sTYPE, sLAST   : std_logic_vector(1 downto 0);

	-- NPU
	signal sNPU_EN       : std_logic;
    signal sNPU_PROD     : std_logic_vector(15 downto 0);
    signal sNPU_ACC      : std_logic_vector(15 downto 0);
	signal sNPU_NEXT_ACC : std_logic_vector(15 downto 0);
	signal sNPU_SUM      : std_logic_vector(16 downto 0);
    signal sNPU_SAT      : std_logic;

	-- GPU
	signal sGPU_EN     : std_logic;
	signal sGPU_ACC    : std_logic_vector(15 downto 0);
	signal sGPU_SAT	   : std_logic;
	signal GPU RES 	   : std_logic_vector(15 downto 0);
	signal sGPU_HI     : std_logic_vector(7 downto 0);
	signal sGPU_LO     : std_logic_vector(7 downto 0);
	signal sGPU_SUM_HI : std_logic_vector(8 downto 0); 
	signal sGPU_SUM_LO : std_logic_vector(8 downto 0);

	-- CPU
	signal sCPU_EN       : std_logic;
	signal sCPU_OP       : std_logic;
	signal sCPU_STEP     : std_logic;
	signal sCPU_PROD     : std_logic_vector(15 downto 0);
	signal sCPU_ACC : std_logic_vector(15 downto 0);
	signal sCPU_NEXT_ACC : std_logic_vector(15 downto 0);
	signal sCPU_PIX 	 : std_logic_vector(15 downto 0);
	signal sCPU_RES 	 : std_logic_vector(15 downto 0);
	signal sCPU_SUM      : std_logic_vector(16 downto 0);
	signal sCPU_BYTE     : std_logic_vector(7 downto 0);
	signal sCPU_NEXT_PIX : std_logic_vector(7 downto 0);
    signal sCPU_PIX_SUM  : std_logic_vector(8 downto 0);
    signal sCPU_SAT      : std_logic;


begin

	-------------------------------------------------------------
	-- ulazi
	-------------------------------------------------------------
	-- sinh kroz 2 flip-flopa
	process(iCLK, iRST) begin
		if(iRST = '1') then
			sSTART_FF <= '0';
			sPROG_FF <= '0';
			sCU_FF <= (others => '0');
		elsif(rising_edge(iCLK)) then
			sSTART_FF <= iSTART;
			sPROG_FF <= iPROG;
			sCU_FF <= iCU;
		end if;

	end process;

	process(iCLK, iRST) begin
		if(iRST = '1') then
			sSTART <= '0';
			sPROG <= '0';
			sCU <= (others => '0');
		elsif(rising_edge(iCLK)) then
			sSTART <= sSTART_FF;
			sPROG <= sPROG_FF;
			sCU <= sCU_FF;
		end if;

	end process;
	
	
	-- registar podesavanja
	process(iCLK, iRST) begin
		if(iRST = '1') then
			sCU_REG <= (others => '0');
			sPROG_REG <= '0';
		elsif(rising_edge(iCLK)) then
			if(sCLR = '1') then
				sCU_REG <= sCU;
				sPROG_REG <= sPROG;
			end if;
		end if;
	end process;

	sCLR = '1' when (sSTATE = IDLE and sSTART = '1') else '0';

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
	-- memorija zadataka ROM 8x12
	-------------------------------------------------------------
	process(sPC, sPROG_REG) begin
		if(sPROG = '0') then
			if(sPC = "000") then
				sTASK <= x"70F"; -- 01 11 0000 1111
			elsif(sPC = "001") then
				sTASK <= x"98A"; -- 10 01 1000 1010
			else
				sTASK <= x"000";
			end if;
		else
			if(sPC = "000") then 
				sTASK <= x"880"; -- 10 00 1000 0000
			else 
				sTASK <= x"000";
			end if;
		end if;
	end process;

	-------------------------------------------------------------
	-- dekoder
	-------------------------------------------------------------
	sTYPE <= sTASK(11 downto 10);
	sLEN <= sTASK(9 downto 8);
	sSRC <= sTASK(3 downto 0);

	sLAST <= '1' when sELEM = sLEN else '0';

	-- dozvoljen upisa na adrese 8..15
	sDST_END <= ('0' & sDST) + sLEN;
	sBAD <= '1' when sDST(3) = '0' or(sTYPE = "10" and sDST_END(4) = '1') else '0';

	sSEL_MUX <= "10" when sTYPE = "01" and sCU_REG(1) = '1' else
				"01" when sTYPE = "10" and sCU_REG(0) = '1' else
				"00";

	-------------------------------------------------------------
	-- automat
	-------------------------------------------------------------
	process(iCLK, iRST) begin
		if(iRST = '1') then
			sSTATE = IDLE;
		elsif(rising_edge(iCLK)) then
			sSTATE = sNEXT_STATE;
		end if;
	end process;

	process(sSTATE, ) begin
		case sSTATE is 
			when IDLE =>
				if(iSTART = '1') then
					sNEXT_STATE = FETCH;
				else
					sNEXT_STATE = IDLE;
				end if;

			when FETCH =>
				sNEXT_STATE = DECODE;

			when DECODE =>
				if(sBAD = '1') then
					sNEXT_STATE = ERROR;
				elsif(sTYPE = "00") then
					sNEXT_STATE = DONE;
				else
					sNEXT_STATE = READ;
				end if;

			when READ =>
				sNEXT_STATE = READ;

			when EXEC =>
				if(sSEL_MUX = "00") then
					sNEXT_STATE = EXEC2;
				elsif(sSEL_MUX = "10" and sLAST = '0') then
					sNEXT_STATE = READ;
				else
					sNEXT_STATE = WRITE;
				end if;

			when EXEC2 =>
				if(sTYPE = "01" and sLAST = '0') then
					sNEXT_STATE = READ;
				else
					sNEXT_STATE = WRITE
				end if;

			when WRITE =>
				if(sTYPE = "10" and sLAST = '0') then 
					sNEXT_STATE = READ;
				else
					sNEXT_STATE = FETCH;
				end if;

			when DONE =>
				if(iSTART = '0') then
					sNEXT_STATE = IDLE;
				else
					sNEXT_STATE = DONE;
				end if;

			when ERROR =>
				if(iRST = '1') then
					sNEXT_STATE = IDLE;
				else
					sNEXT_STATE = ERROR;
				end if;

		end case;

	end process;

	-- f-ja izlaza
	oBUSY <= '1' when 
					sSTATE = FETCH or 
					sSTATE = DECODE or 
					sSTATE = READ or
					sSTATE = EXEC or
					sSTATE = EXEC2 or
					sSTATE = WRITE else
					'0';

	oDONE <= '1' when sSTATE = DONE else '0';
	oERR <= '1' when sSTATE = ERROR else '0';
	sWE <= '1' when sSTATE = WRITE else '0';

	oSTATE <= "0000" when sSTATE = IDLE else
			  "0001" when sSTATE = FETCH else
			  "0010" when sSTATE = DECODE else
			  "0011" when sSTATE = READ else
			  "0100" when sSTATE = EXEC else
			  "0101" when sSTATE = EXEC2 else
			  "0110" when sSTATE = WRITE else
			  "0111" when sSTATE = DONE else
			  "1000";

	sCPU_EN <= '1' when ((sSTATE = EXEC or sSTATE = EXEC2) and sSEL_MUX="00") else '0';
	sGPU_EN <= '1' when (sSTATE = EXEC and sSEL_MUX = "01") else '0';
	sNPU_EN <= '1' when (sSTATE = EXEC and sSEL_MUX = "10") else '0';
	sCPU_STEP <= '1' when (sSTATE = EXEC2) else '0';
	sCPU_OP <= sTYPE(1);

	-------------------------------------------------------------
	-- memorija za podatke
	-------------------------------------------------------------
	process(iCLK) begin
		if(rising_edge(iCLK)) then
			if(sWE = '1') then 
				sRAM
			end if;
		end if;

	end process;

	-------------------------------------------------------------
	-- CPU
	-------------------------------------------------------------

	-- reg sCPU_PROD
	process(iCLK, iRST) begin
		if(iRST = '1') then
			sCPU_PROD <= (others => '0');
		elsif(rising_edge(iCLK)) then
			if(sCLR = '1') then
				sCPU_PROD <= (others => '0');
			elsif(sCPU_EN = '1' and sCPU_OP = '0' and sCPU_STEP = '0') then
				sCPU_PROD <= sDATA_LD(15 downto 8) * sDATA_LD(7 downto 0);
			end if;
		end if;
	end process;

	sCPU_SUM <= ('0' & sCPU_ACC) + ('0' & sCPU_PROD);
	sCPU_NEXT_ACC <= x"FFFF" when sCPU_SUM(16) = '1' else sCPU_SUM(15 downto 0);

	-- reg sCPU_ACC
	process(iCLK, iRST) begin
		if(iRST = '1') then
			sCPU_ACC <= (others => '0');
		elsif(rising_edge(iCLK)) then
			if(sCLR = '1') then
				sCPU_ACC <= (others => '0');
			elsif(sCPU_EN = '1' and sCPU_OP = '0' and sCPU_STEP = '1') then
				sCPU_ACC <= sCPU_NEXT_ACC;
			end if;
		end if;
	end process;

	-- pikseli

	-- mux za izbor bajta
	process(sCPU_STEP, sDATA_LD) begin
		if(sCPU_STEP = '0') then
			sCPU_BYTE <= sDATA_LD(15 downto 8);
		else
			sCPU_BYTE <= sDATA_LD(7 downto 0);
		end if;
	end process;

	sCPU_PIX_SUM <= ('0' & sCPU_BYTE) + 5;
	sCPU_NEXT_PIX <= x"FF" when sCPU_PIX_SUM(8) = '1' else sCPU_PIX_SUM(7 downto 0);

	-- reg sCPU_PIX
	process(iCLK, iRST) begin
		if(iRST = '1') then
			sCPU_PIX <= (others => '0');
		elsif(rising_edge(iCLK)) then
			if(sCLR = '1') then
				sCPU_PIX <= (others => '0');
			elsif(sCPU_EN = '1' and sCPU_OP = '1') then
				if(sCPU_STEP = '0') then
					sCPU_PIX(15 downto 8) <= sCPU_NEXT_PIX;
				else
					sCPU_PIX(7 downto 0) <= sCPU_NEXT_PIX;
				end if;
			end if;
		end if;
	end process;

	-- mux
	process(sCPU_OP, sCPU_ACC, sCPU_PIX) begin
		if(sCPU_OP = '0') then
			sCPU_RES <= sCPU_ACC;
		else
			sCPU_RES <= sCPU_PIX;
		end if;
	end process;

	-- zastavica
	-- reg sCPU_SAT
	process(iCLK, iRST) begin
		if(iRST = '1') then
			sCPU_SAT <= '0';
		elsif(rising_edge(iCLK)) then
			if(sCLR = '1') then
				sCPU_SAT <= '0';
			elsif(sCPU_EN = '1') then
				if(sCPU_OP = '0' and sCPU_STEP = '1' and sCPU_SUM(16) = '1') then
					sCPU_SAT <= '1';
				elsif(sCPU_OP = '1' and sCPU_PIX_SUM(8) = '1') then
					sCPU_SAT <= '1';
				end if;
			end if;
		end if;
	end process;
	
	-------------------------------------------------------------
	-- GPU
	-------------------------------------------------------------
	sGPU_SUM_HI <= ('0' & sDATA_LD(15 downto 8)) + 5;
	sGPU_SUM_LO <= ('0' & sDATA_LD(7 downto 0)) + 5;
	sGPU_HI <= x"FF" when sGPU_SUM_HI(8) = '1' else sGPU_SUM_HI(7 downto 0);
	sGPU_LO <= x"FF" when sGPU_SUM_LO(8) = '1' else sGPU_SUM_LO(7 downto 0);

	process(iCLK, iRST) begin
		if(iRST = '1') then
			sGPU_RES <= (others => '0');
			sGPU_SAT <= '0';
		elsif(rising_edge(iCLK)) then
			if(sCLR = '1') then
				sGPU_RES <= (others => '0');
				sGPU_SAT <= '0';
			elsif(sGPU_EN = '1') then
				sGPU_RES <= sGPU_HI & sGPU_LO;

				if(sGPU_SUM_HI(8) = '1' or sGPU_SUM_LO(8) = '1') then
					sGPU_SAT <= '1';
				end if;
			end if;
		end if;
	end process;
	
	-------------------------------------------------------------
	-- NPU
	-------------------------------------------------------------
	sNPU_EN <= '1' when (sSTATE = EXEC and sSEL_MUX = "10") else '0';

	sNPU_PROD <= sDATA_LD(15 downto 8) * sDATA_LD(7 downto 0);
	sNPU_SUM <= ('0' & sNPU_ACC) + ('0' & sNPU_PROD);
	sNPU_NEXT_ACC <= x"FFFF" when sNPU_SUM(16) = '1' else sNPU_SUM(15 downto 0); 

	process(iCLK, iRST) begin
		if(iRST = '1') then
			sNPU_ACC <= (others=> '0');
			sNPU_SAT <= '0';
		elsif(rising_edge(iCLK)) then
			if(sCLR = '1') then
				sNPU_ACC <= (others=> '0');
				sNPU_SAT <= '0';
			elsif(sNPU_EN = '1') then
				sNPU_ACC <= sNPU_NEXT_ACC;
				if(sNPU_SUM(16) = '1') then
					sNPU_SAT <= '1';
				end if;
				
			end if;

		end if;
	end process;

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
	

	oSAT <= sCPU_SAT or sGPU_SAT or sNPU_SAT;
	oCYCLES <= sCYCLES;
	
end architecture structural;
	