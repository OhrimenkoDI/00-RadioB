 DO prikaz WITH 1364, .F.

*----------------------------------------------------------------------------------
*	Подрограмма запроса и вывода приказа
*----------------------------------------------------------------------------------

PROCEDURE prikaz
PARAMETERS prikNum, prnStatus

*MESSAGEBOX(STR(prikNum))

LOCAL ar[6,11]

	IF !USED("chlen")
		USE chlen IN 0
	ENDIF  

	IF !USED("prikaz")
		USE prikaz IN 0
	ENDIF  



* номера экспертов
ar[1,1] = LOOKUP(prikaz.main_chlen,Prikaz.num_prikaz,prikaz.num_prikaz,'num_prikaz')
ar[2,1] = LOOKUP(prikaz.chlen_1,Prikaz.num_prikaz,prikaz.num_prikaz,'num_prikaz')
ar[3,1] = LOOKUP(prikaz.chlen_2,Prikaz.num_prikaz,prikaz.num_prikaz,'num_prikaz')
ar[4,1] = LOOKUP(prikaz.chlen_3,Prikaz.num_prikaz,prikaz.num_prikaz,'num_prikaz')
ar[5,1] = LOOKUP(prikaz.chlen_4,Prikaz.num_prikaz,prikaz.num_prikaz,'num_prikaz')

* Уровень экспертов
ar[1,2] = LOOKUP(prikaz.main_uroven,Prikaz.num_prikaz,prikaz.num_prikaz,'num_prikaz')
ar[2,2] = LOOKUP(prikaz.uroven_1,Prikaz.num_prikaz,prikaz.num_prikaz,'num_prikaz')
ar[3,2] = LOOKUP(prikaz.uroven_2,Prikaz.num_prikaz,prikaz.num_prikaz,'num_prikaz')
ar[4,2] = LOOKUP(prikaz.uroven_3,Prikaz.num_prikaz,prikaz.num_prikaz,'num_prikaz')
ar[5,2] = LOOKUP(prikaz.uroven_4,Prikaz.num_prikaz,prikaz.num_prikaz,'num_prikaz')
* Имя экспертов
ar[1,3] = LOOKUP(chlen.fio,ar[1,1],chlen.num_chlen,'num_chlen')
ar[2,3] = LOOKUP(chlen.fio,ar[2,1],chlen.num_chlen,'num_chlen')
ar[3,3] = LOOKUP(chlen.fio,ar[3,1],chlen.num_chlen,'num_chlen')
ar[4,3] = LOOKUP(chlen.fio,ar[4,1],chlen.num_chlen,'num_chlen')
ar[5,3] = LOOKUP(chlen.fio,ar[5,1],chlen.num_chlen,'num_chlen')

* Имя экспертов
ar[1,4] = LOOKUP(chlen.opisan,ar[1,1],chlen.num_chlen,'num_chlen')
ar[2,4] = LOOKUP(chlen.opisan,ar[2,1],chlen.num_chlen,'num_chlen')
ar[3,4] = LOOKUP(chlen.opisan,ar[3,1],chlen.num_chlen,'num_chlen')
ar[4,4] = LOOKUP(chlen.opisan,ar[4,1],chlen.num_chlen,'num_chlen')
ar[5,4] = LOOKUP(chlen.opisan,ar[5,1],chlen.num_chlen,'num_chlen')

* ИТОГО
ar[1,5] = '   '+alltrim(ar[1,3])+' - председатель комиссии, '	+STRTRAN(alltrim(ar[1,4]),'XXX',alltrim(str(ar[1,2]))+'-го уровня')
ar[2,5] = '   '+alltrim(ar[2,3])+' - член комиссии, '			+STRTRAN(alltrim(ar[2,4]),'XXX',alltrim(str(ar[2,2]))+'-го уровня')
ar[3,5] = '   '+alltrim(ar[3,3])+' - член комиссии, '			+STRTRAN(alltrim(ar[3,4]),'XXX',alltrim(str(ar[3,2]))+'-го уровня')
ar[4,5] = '   '+alltrim(ar[4,3])+' - член комиссии, '			+STRTRAN(alltrim(ar[4,4]),'XXX',alltrim(str(ar[4,2]))+'-го уровня')
ar[5,5] = '   '+alltrim(ar[5,3])+' - член комиссии, '			+STRTRAN(alltrim(ar[5,4]),'XXX',alltrim(str(ar[5,2]))+'-го уровня')




SELECT Prikaz.prikaz						AS num_prikaz,;
 ALLTRIM(STR(DAY(Prikaz.date_prikaz)))		AS day_pr,;
 CMonthRus(Prikaz.date_prikaz)				AS momth_pr,;
 ALLTRIM(STR(YEAR(Prikaz.date_prikaz)))		AS year_pr,;
 ALLTRIM(STR(DAY(Prikaz.date_begin)))		AS day_beg,;
 CMonthRus(Prikaz.date_begin)				AS momth_beg,;
 ALLTRIM(STR(YEAR(Prikaz.date_begin)))		AS year_beg,;
 ALLTRIM(STR(DAY(Prikaz.date_end)))			AS day_end,;
 CMonthRus(Prikaz.date_end)					AS momth_end,;
 ALLTRIM(STR(YEAR(Prikaz.date_end)))		AS year_end,;
 Prikaz.v_sootvet							AS v_sootvet,;
;
 Prikaz.dog_gp								AS dog_gp,;
 ALLTRIM(Prikaz.num_dog_gp)					AS num_dog_gp,;
 ALLTRIM(STR(DAY(Prikaz.date_dog_gp)))		AS dog_gp_day,;
 CMonthRus(Prikaz.date_dog_gp)				AS dog_gp_month,;
 ALLTRIM(STR(YEAR(Prikaz.date_dog_gp)))		AS dog_gp_year,;
;
 sp254(ALLTRIM(Client.client)+". г. "+ALLTRIM(Client.gorod)) AS client,;
 Firma.dolczn, Firma.firma, Firma.rukovod;
 FROM	client!prikaz,;
		client!client,;
		client!firma;
WHERE 	Prikaz.num_prikaz = prikNum;
		AND	Prikaz.num_client = client.nom_client;
INTO CURSOR prik

create cursor prikt(predsed m,chlen_2 m,chlen_3 m,chlen_4 m,chlen_5 m)
INSERT INTO prikt(predsed,chlen_2,chlen_3,chlen_4,chlen_5) values;
(IIF(ar[1,1]<>0,ar[1,5],rs()),;
IIF(ar[2,1]<>0,ar[2,5],rs()),;
IIF(ar[3,1]<>0,ar[3,5],rs()),;
IIF(ar[4,1]<>0,ar[4,5],rs()),;
IIF(ar[5,1]<>0,ar[5,5],rs()))

* 	AS predsed,;
 IIF(ar[2,1]<>0,ar[2,5],rs())	AS chlen_2,;
 IIF(ar[3,1]<>0,ar[3,5],rs())	AS chlen_3,;
 IIF(ar[4,1]<>0,ar[4,5],rs())	AS chlen_4,;
 IIF(ar[5,1]<>0,ar[5,5],rs())	AS chlen_5,;
*

SELECT prik 
IF !v_sootvet
	SELECT type_cr.type_cr AS tip_gpm,;
	 Crane.marka,;
	 Crane.num_zvd,;
	 Crane.num_reg;
	FROM client!prikaz, client!obsled, client!crane, type_cr;
	WHERE Prikaz.num_prikaz = prikNum;
	   AND Prikaz.num_prikaz = Obsled.num_prikaz;
	   AND Crane.num_reg = Obsled.num_reg;
	   AND type_cr.num_type_cr = crane.num_type_cr;
	ORDER BY type_cr.type_cr, Crane.marka, Crane.num_reg;
	INTO CURSOR prik1
ELSE
	SELECT "В соответствии с графиком заказчика" AS tip_gpm,;
			""	AS	marka,;
			""	AS	num_zvd,;
			""	AS	num_reg;
	FROM prik;
	INTO CURSOR prik1
ENDIF

 
 IF prnStatus = .T.
  REPORT FORM prikaz TO PRINTER NOCONSOLE
 ELSE
  REPORT FORM prikaz PREVIEW
*  REPORT FORM prikaz TO PRINTER PROMPT NOCONSOLE
 ENDIF
 
RETURN