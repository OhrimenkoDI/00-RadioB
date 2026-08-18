* DO V_DEFEKT WITH 57, .F.

*----------------------------------------------------------------------------------
*	Подрограмма запроса и вывода ведомости дефектов крана
*----------------------------------------------------------------------------------

PROCEDURE v_defekt
PARAMETERS resNum, prnStatus

SELECT ;
chlen.fio		AS predsed,;
chlen_a.fio		AS chlen1,;
chlen_b.fio		AS chlen2,;
chlen_c.fio		AS chlen3,;
chlen_d.fio		AS chlen4;
 FROM	client!res_obsl,;
 		client!obsled,;
		client!prikaz,;
   		client!chlen ,;
   		client!chlen Chlen_a,;
    	client!chlen Chlen_b,;
    	client!chlen Chlen_c,;
    	client!chlen Chlen_d;
;
 WHERE		Prikaz.chlen_4 = Chlen_d.num_chlen ;
		AND Prikaz.chlen_3 = Chlen_c.num_chlen ;
		AND Prikaz.chlen_2 = Chlen_b.num_chlen ;
		AND Prikaz.chlen_1 = Chlen_a.num_chlen ;
		AND Chlen.num_chlen = Prikaz.main_chlen;
		AND Obsled.num_obsl = Res_obsl.num_obsl;
		AND Obsled.num_prikaz = Prikaz.num_prikaz;
		AND Res_obsl.num_res = resNum;
INTO CURSOR act_xx



SELECT ALLTRIM(STR(DAY( obsled.data_obsl)))			AS day_ob,;
  		CMonthRus( obsled.data_obsl)				AS momth_ob,;
		ALLTRIM(STR(YEAR( obsled.data_obsl))) 		AS year_ob,;
		type_cr.type_cr+" "+ crane.marka 				AS tip,;
		crane.num_zvd,  crane.num_reg,;
		ALLTRIM( crane.zavod_izg)+", "+STR_DATE( crane.mes_izg,  crane.god_izg) AS zavod_izg,;
		ALLTRIM(client.client)+", "+client.gorod AS client,;
IIF(act_xx.predsed  <>"Нет",act_xx.predsed,"")	AS predsed,;
IIF(act_xx.chlen1	<>"Нет",act_xx.chlen1,"")	AS chlen1,;
IIF(act_xx.chlen2	<>"Нет",act_xx.chlen2,"")	AS chlen2,;
IIF(act_xx.chlen3	<>"Нет",act_xx.chlen3,"")	AS chlen3,;
IIF(act_xx.chlen4	<>"Нет",act_xx.chlen4,"")	AS chlen4;
		FROM client!obsled,client!crane,client!prikaz,client!client,client!type_cr;
		WHERE 	res_obsl.num_res	=	resNum;
			AND	obsled.num_obsl		=	res_obsl.num_obsl;
			AND	crane.num_reg		=	obsled.num_reg;
			AND	client.nom_client	=	crane.nom_client;
			AND crane.num_type_cr	=	type_cr.num_type_cr;
			AND	prikaz.num_prikaz	=	obsled.num_prikaz;
		INTO CURSOR v_defekt1




SELECT Defekt.uzel, Defekt.detal AS name_elem, Defekt.opisanie, Defekt.word,;
  Defekt.zakl_ustran AS zakl_ustr, Defekt.sroki;
 FROM client!defekt;
 WHERE Defekt.num_res = resNum;
 ORDER BY Defekt.uzel, Defekt.detal;
 INTO CURSOR v_defekt

 IF prnStatus = .T.
  REPORT FORM v_defekt TO PRINTER NOCONSOLE
 ELSE
  REPORT FORM v_defekt PREVIEW
*  REPORT FORM v_defekt TO PRINTER PROMPT NOCONSOLE
 ENDIF
 
 RETURN