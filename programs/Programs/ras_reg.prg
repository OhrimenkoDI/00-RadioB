 DO ras_reg WITH 3646

*----------------------------------------------------------------------------------
*	Подрограмма запроса и вывода расчета режима работы
*----------------------------------------------------------------------------------

PROCEDURE ras_reg
PARAMETERS obslNum, prnStatus
*messagebox(str(obslNum))

SELECT Obsled.t_god, Obsled.cikl_sut, Obsled.q_0, Obsled.q_025, Obsled.q_05,;
 100.0-(Obsled.q_0+Obsled.q_025+Obsled.q_05) AS q_075,;
 crane.srok_slug,;
 Crane.god_vvoda AS qq;
 FROM client!crane, client!obsled;
 WHERE	Crane.num_reg = Obsled.num_reg;
		AND Obsled.num_obsl = obslNum;
 INTO CURSOR ras_reg


regim_rabot = ""
cikl = 0
T = 0

DO GR_REG WITH srok_slug, ras_reg.t_god, ras_reg.cikl_sut, ras_reg.q_0, ras_reg.q_025,;
			  ras_reg.q_05, ras_reg.q_075, regim_rabot, cikl, T

SELECT regnotreg(Crane.num_reg) AS num_reg, Client.client,;
  Crane.srok_slug AS srok, ras_reg.t_god, ras_reg.cikl_sut,;
  ALLTRIM(STR(crane.srok_slug))+" x "+ALLTRIM(STR(ras_reg.t_god))+;
  " x "+ALLTRIM(STR(ras_reg.cikl_sut))+" = "+;
  ALLTRIM(STR(cikl)) AS cikl,;
  regtmp.c,;
  ras_reg.q_0/100 AS q_0, ras_reg.q_025/100 AS q_025,;
  ras_reg.q_05/100 AS q_05, ras_reg.q_075/100 AS q_075,;
  "T = 0,00195 x "+ALLTRIM(STR(ras_reg.q_0/100,5,3))+;
  " + 0,05273 x "+ALLTRIM(STR(ras_reg.q_025/100,5,3))+;
  " + 0,24414 x "+ALLTRIM(STR(ras_reg.q_05/100,5,3))+;
  " + 0,66992 x "+ALLTRIM(STR(ras_reg.q_075/100,5,3))+;
  " = "+ALLTRIM(STR(T,8,6)) AS T,;
  regtmp.q,;
  ktoa(regtmp.gr_reg) as gr_reg,;
  ktoa(regtmp.reg) as reg,;
  chlen.fio		AS predsed;
 FROM client!client, client!crane, client!obsled, client!prikaz, client!chlen , ras_reg, regtmp;
 WHERE Crane.nom_client = Client.nom_client;
	AND Chlen.num_chlen = Prikaz.main_chlen;
   AND Crane.num_reg = Obsled.num_reg;
   AND Obsled.num_prikaz = Prikaz.num_prikaz;
   AND Obsled.num_obsl = obslNum;
 INTO CURSOR raschreg

 IF prnStatus = .T.
  REPORT FORM regim TO PRINTER NOCONSOLE
 ELSE
  REPORT FORM regim PREVIEW
*  REPORT FORM regim TO PRINTER PROMPT NOCONSOLE
 ENDIF

RETURN
 