 DO act2 WITH 3040

*----------------------------------------------------------------------------------
*	Подрограмма запроса и вывода 2-го листа акта
*----------------------------------------------------------------------------------

PROCEDURE act2
PARAMETERS obslNum, prnStatus

SELECT Obsled.t_god, Obsled.cikl_sut, Obsled.q_0, Obsled.q_025, Obsled.q_05,;
 100.0-(Obsled.q_0+Obsled.q_025+Obsled.q_05) AS q_075,;
 Crane.srok_slug;
 FROM client!crane, client!obsled;
 WHERE	Crane.num_reg = Obsled.num_reg;
		AND Obsled.num_obsl = obslNum;
 INTO CURSOR act2tmp

regim_rabot = ""
* ? '1',regim_rabot
DO GR_REG WITH act2tmp.srok_slug, act2tmp.t_god, act2tmp.cikl_sut, act2tmp.q_0, act2tmp.q_025,;
			  act2tmp.q_05, act2tmp.q_075, regim_rabot
* ? '2',regim_rabot

SELECT *;
	FROM client!obsled;
	WHERE	Obsled.num_obsl = obslNum;
	INTO CURSOR act2tmp

SELECT crane.*,;
		type_cr.type_cr,;
		std_reg.regim 		AS gr_regima;
	FROM client!crane,client!type_cr,client!std_reg;
	WHERE	crane.num_reg = act2tmp.num_reg;
		AND	crane.num_type_cr = type_cr.num_type_cr;
		AND crane.num_regim	=	std_reg.num_regim;
	INTO CURSOR act3tmp
	
	
SELECT   STRSPACE(slog(21,1,typecr(act3tmp.num_type_cr,act3tmp.type_cr)))	AS tip,;
	  STRSPACE(act3tmp.marka) 						AS marka,;
	IIF(act3tmp.god_izg=0, "н е т   д а н н ы х", STRSPACE(STR(act3tmp.god_izg))) 			AS data_iz_year,;
	IIF(act3tmp.mes_izg=0, "", STRSPACE(STR_day(act3tmp.mes_izg))) 	AS data_iz_day,;
	STRSPACE(act3tmp.gr_regima) 				AS regim,;
	STRSPACE(act3tmp.climat) 					AS climat,;
	STRSPACE(act3tmp.veter) 					AS veter,;
	act3tmp.l_temper			 				AS l_temp,;
	STRPLUS(act3tmp.n_temper) 					AS n_temp,;
	STRPLUS(act3tmp.v_temper) 					AS v_temp,;
	STRSPACE(act3tmp.seismic) 					AS seism,;
	STRSPACE(act3tmp.pozhar) 					AS pozhar,;
	STRSPACE(act3tmp.vzryv) 					AS vzryv,;
	STRSPACE(act2tmp.vid_rabot) 				AS vid_rab,;
	act2tmp.l_temper_f			 				AS l_temp_f,;
	STRPLUS(act2tmp.n_temper_f) 				AS n_temp_f,;
	STRPLUS(act2tmp.v_temper_f) 				AS v_temp_f,;
	STRSPACE(act2tmp.hmu_f) 					AS hmu_f,;
	STRSPACE(act2tmp.veter_f) 					AS veter_f,;
	STRSPACE(act2tmp.seismic_f) 				AS seism_f,;
	STRSPACE(act2tmp.sreda) 					AS sreda,;
	STRSPACE(IIF(act2tmp.sootv_pass, "да", "нет")) AS sootv,;
	STRSPACE(IIF(!act2tmp.sootv_pass,act2tmp.prim_sootv,'')) 		AS prim_sootv,;
	IIF(act2tmp.regim,regim_rabot,STRSPACE(+act3tmp.gr_regima))		AS regim_f;
 FROM act3tmp,act2tmp;
 INTO CURSOR act_2
 
 
 
 
	IF _TALLY=0
			=MESSAGEBOX('Нехватило параметров')
			select obsled
			locate for obsled.num_obsl=obslNum
			*** Провераем наличие крана ***
				select crane
				CALCULATE count() for num_reg=obsled.num_reg
				IF _tally=0
					=MESSAGEBOX('В обследовании задан номер крана, которого нет в базе'+chr(13)+;
								'Обратитесь к Диме', 32 , 'Ошибка плохая но нестрашная')
				ENDIF
	ELSE	
	

 IF prnStatus = .T.
  REPORT FORM act_ob_2 TO PRINTER NOCONSOLE
 ELSE
  REPORT FORM act_ob_2 PREVIEW
*  REPORT FORM act_ob_2 TO PRINTER PROMPT NOCONSOLE
 ENDIF
				ENDIF

SELECT act_2
USE
SELECT act2tmp
USE
SELECT act3tmp
USE

RETURN