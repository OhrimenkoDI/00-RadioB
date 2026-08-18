*DO V_PASP WITH 99, .F. 

*----------------------------------------------------------------------------------
*	Подрограмма запроса и вывода выписки из паспорта крана
*----------------------------------------------------------------------------------

PROCEDURE v_pasp
PARAMETERS obslNum, prnStatus

LOCAL aRemont[4]
FOR i=1 TO 4
 aRemont[i] = ""
ENDFOR

SELECT Crane.remont, Crane.remont_met,;
  Crane.rekonstruk, Crane.to;
 FROM client!crane, client!obsled;
 WHERE Crane.num_reg = Obsled.num_reg;
   AND Obsled.num_obsl = obslNum;   
 INTO ARRAY aRemont

SELECT Crane.num_zvd, Crane.num_reg, Crane.num_inv,;
  type_cr.type_cr+" "+Crane.marka AS tip,;
  IIF(EMPTY(Crane.gruz_v),ALLTRIM(STR(Crane.gruz,7,2)),;
  	  ALLTRIM(STR(Crane.gruz,7,2))+"/"+ALLTRIM(STR(Crane.gruz_v,6,2))) AS gruz,;
  Crane.prolet, std_reg.regim AS gr_regima,;
  Crane.v_podem, Crane.v_vylet, Crane.v_crane,;
  Crane.v_telezki, Crane.v_povorot,;
  Crane.metal,;
  STR_PLUS(Crane.n_temper) AS n_temper,;
  STR_PLUS(Crane.v_temper) AS v_temper,;
  Crane.zavod_izg,;
  STR_DATE(Crane.mes_izg, Crane.god_izg) AS data_izg,;
  STR_DATE(Crane.mes_vvoda, Crane.god_vvoda) AS data_vvoda,;
  Crane.place, aRemont[1] AS remont, aRemont[2] AS remont_met,;
  aRemont[3] AS rekonstruk, aRemont[4] AS to, Crane.v_vetra_n,;
  IIF((ALLTRIM(Crane.pozhar)="" OR ALLTRIM(Crane.pozhar)="-") AND;
      (ALLTRIM(Crane.vzryv)="" OR ALLTRIM(Crane.vzryv)="-"), "Нет", "Да ") AS pozh_vzr;
 FROM client!crane, client!obsled, client!type_cr,client!std_reg;
 WHERE Crane.num_reg = Obsled.num_reg;
 	AND crane.num_type_cr = type_cr.num_type_cr;
 	AND crane.num_regim	= std_reg.num_regim;
	AND Obsled.num_obsl = obslNum;   
 INTO CURSOR v_pasp
 
 IF prnStatus = .T.
  REPORT FORM v_pasp TO PRINTER NOCONSOLE
 ELSE
  REPORT FORM v_pasp PREVIEW
*  REPORT FORM v_pasp TO PRINTER PROMPT NOCONSOLE
 ENDIF
 
 RETURN