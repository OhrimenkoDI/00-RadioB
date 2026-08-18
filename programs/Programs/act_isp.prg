* DO act_isp WITH 99 ,.F.

*----------------------------------------------------------------------------------
*	Подрограмма запроса и вывода акта стат. и динам. испытаний
*----------------------------------------------------------------------------------

PROCEDURE act_isp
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

SELECT ALLTRIM(type_cr.type_cr)+IIF(type_cr.num_type_cr<>18 and type_cr.num_type_cr<>17,' кран ','') AS tip_gpm,;
 Crane.num_zvd, Crane.num_reg,;
 ALLTRIM(Crane.zavod_izg);
 +". "+IIF(LEN(ALLTRIM(STR(Crane.mes_izg)))=1,"0"+ALLTRIM(STR(Crane.mes_izg))+".",ALLTRIM(STR(Crane.mes_izg)));
 +ALLTRIM(STR(Crane.god_izg)) AS zavod_izg,;
 ALLTRIM(Client.client) AS client,;
 Res_obsl.mas_stat_g, Res_obsl.mas_stat_v, Res_obsl.mas_din_g, Res_obsl.mas_din_v,;
 Res_obsl.zakl_ispyt,;
IIF(act_xx.predsed  <>"Нет",act_xx.predsed,"")	AS predsed,;
IIF(act_xx.chlen1	<>"Нет",act_xx.chlen1,"")	AS chlen1,;
IIF(act_xx.chlen2	<>"Нет",act_xx.chlen2,"")	AS chlen2,;
IIF(act_xx.chlen3	<>"Нет",act_xx.chlen3,"")	AS chlen3,;
IIF(act_xx.chlen4	<>"Нет",act_xx.chlen4,"")	AS chlen4;
 FROM client!crane, client!client, client!obsled, client!res_obsl, client!prikaz,client!type_cr;
 WHERE Client.nom_client = Crane.nom_client;
   AND Crane.num_reg = Obsled.num_reg;
	AND Prikaz.num_prikaz = Obsled.num_prikaz ;   
	AND Obsled.num_obsl = Res_obsl.num_obsl;
	AND type_cr.num_type_cr = crane.num_type_cr;
	AND Res_obsl.num_res = resNum;
 INTO CURSOR act_isp
 
 IF prnStatus = .T.
  REPORT FORM act_isp TO PRINTER NOCONSOLE
 ELSE
  REPORT FORM act_isp PREVIEW
*  REPORT FORM act_isp TO PRINTER PROMPT NOCONSOLE
 ENDIF
 
 RETURN