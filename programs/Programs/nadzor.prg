 DO nadzor WITH 2000, 1, .F.

*----------------------------------------------------------------------------------
*	Подрограмма запроса и вывода справки в ГОСГОРТЕХНАДЗОР
*----------------------------------------------------------------------------------

PROCEDURE nadzor
PARAMETERS god, kvartal, prnStatus

data_kvart = "01." + ALLTRIM(STR(3 * kvartal - 2)) + "."
dStart = CTOD(data_kvart + ALLTRIM(STR(god)))
dEnd = GOMONTH(dStart, 3) - 1 

SELECT crane.num_reg,;
 IIF(EMPTY(crane.remont_met) OR ALLTRIM(crane.remont_met)="Нет", "Нет", "Да ") AS remont;
 FROM client!crane, client!obsled;
 WHERE ALLTRIM(Crane.num_reg) = ALLTRIM(Obsled.num_reg);
  AND Obsled.data_obsl BETWEEN dStart AND dEnd;
UNION;
SELECT Crane.num_reg,;
 "Нет" AS remont;
 FROM client!crane, client!obsled;
 WHERE ALLTRIM(Crane.num_reg) = ALLTRIM(Obsled.num_reg);
  AND Obsled.data_obsl BETWEEN dStart AND dEnd;
 INTO CURSOR nadz_tmp


SELECT type_cr.type_cr AS tip_gpm, Crane.marka, Crane.zavod_izg, Crane.num_zvd, Crane.num_reg,;
  Crane.god_izg, Client.client, Obsled.vid_rabot, Obsled.data_obsl,;
  IIF(Obsled.pervichn,"Первичное","Повторное") AS pervich,;
  nadz_tmp.remont,Res_obsl.zakl_sost,;
IIF(Res_obsl.zakl_sost=2,"++        ",;
 IIF(Res_obsl.zakl_sost=1,"+         ",STR(YEAR(Res_obsl.next_data)-YEAR(Obsled.data_obsl)))) AS srok_prod,;
chlen.fio		AS predsed;
 FROM client!client, client!crane, client!obsled, client!res_obsl, client!prikaz, nadz_tmp, client!chlen, client!type_cr;
 WHERE Crane.nom_client = Client.nom_client;
   AND ALLTRIM(Crane.num_reg) = ALLTRIM(Obsled.num_reg);
   AND ALLTRIM(Crane.num_reg) = ALLTRIM(nadz_tmp.num_reg);
   AND Obsled.num_obsl = Res_obsl.num_obsl;
   AND Obsled.num_prikaz = Prikaz.num_prikaz;
   AND Chlen.num_chlen = Prikaz.main_chlen;
   AND crane.num_type_cr = type_cr.num_type_cr;
   AND Obsled.data_obsl BETWEEN dStart AND dEnd;
 ORDER BY Client.client, type_cr.type_cr, Crane.num_reg;
 INTO TABLE Data\nadzor

= CloseTable("nadz_tmp") 

SELECT Firma.num_doc, god AS god, kvartal AS kvartal,;
  Firma.firma, Firma.mesto, Firma.num_licenz, Firma.data_vyd_l,;
  Firma.srok_lic, Firma.rukovod;
 FROM client!firma;
 INTO TABLE Data\nadzor1

 IF prnStatus = .T.
  REPORT FORM nadzor TO PRINTER NOCONSOLE
 ELSE
  REPORT FORM nadzor PREVIEW
*  REPORT FORM nadzor TO PRINTER PROMPT NOCONSOLE
 ENDIF

RETURN