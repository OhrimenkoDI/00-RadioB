 DO act1 WITH 7441, .F.

*----------------------------------------------------------------------------------
*	Подрограмма запроса и вывода 1-го листа акта
*----------------------------------------------------------------------------------

PROCEDURE act1
PARAMETERS obslNum, prnStatus

*messagebox(str(obslNum)) 
ch="+chr(13)+chr(10)+"

SELECT Firma.firma, Firma.dolczn, Firma.rukovod, STRSPACE(Firma.num_licenz) AS lic,;
  'Приложение к Заключению экспертизы'&ch'Промышленной безопасности'&ch'На грузоподъемный кран.'+regnotreg(Crane.num_reg)+'.' as dmos01,;
  STRSPACE(DTOC(Firma.data_vyd_l))									AS lic_date,;
  STRSPACE(slog(21,1,Type_cr.rd,1))  									AS doc1,;
  STRSPACE(slog(21,2,Type_cr.rd,2))  									AS doc2,;
  STRSPACE(slog(21,3,Type_cr.rd,3))  									AS doc3,;
  STRSPACE(slog(21,4,Type_cr.rd,4))  									AS doc4,;
  STRSPACE(slog(21,1,ALLTRIM(crane.marka)+IIF(!emptY(crane.num_inv),' инв.№'+ALLTRIM(crane.num_inv),''),5))	AS marka1,;
  STRSPACE(slog(21,2,ALLTRIM(crane.marka)+IIF(!emptY(crane.num_inv),' инв.№'+ALLTRIM(crane.num_inv),''),6))	AS marka2,;
  STRSPACE(Crane.num_reg) 											AS reg_num,;
  STRSPACE(slog(21,1,typecr(type_cr.num_type_cr,type_cr.type_cr),7))	AS tip1,;
  STRSPACE(slog(21,2,typecr(type_cr.num_type_cr,type_cr.type_cr),8))	AS tip2,;
  STRSPACE(Crane.num_zvd) 											AS zvd_num,;
  STRSPACE(Crane.city) 												AS gorod,;
  STRSPACE(Crane.place) 											AS mesto,;
  STRSPACE(Client.client) 											AS nazvan,;
  "№ "+STRSPACE(Prikaz.prikaz)+"о т "+;
  STRSPACE(DTOC(Prikaz.date_prikaz)) AS pri,;
  STRSPACE(IIF(Obsled.pervichn=1,"Первичное",IIF(Obsled.pervichn=2,"Повторное"+IIF(Obsled.pervichnn=0,""," №"+alltrim(str(Obsled.pervichnn))),"Внеочередное"))) AS perv,;
  STRSPACE(Firma.firma) AS f_i_r_m;
 FROM client!firma, client!crane, client!client, client!prikaz, client!type_cr,;
  client!obsled;
 WHERE Prikaz.num_prikaz = Obsled.num_prikaz;
   AND Client.nom_client = Crane.nom_client;
   AND Crane.num_reg = Obsled.num_reg;
   AND Obsled.num_obsl = obslNum;
   AND Type_cr.num_type_cr = Crane.num_type_cr;
 INTO CURSOR act_1
 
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
				ELSE

			*** Провераем наличие у крана хозяина***
				select crane
				locate for crane.num_reg=Obsled.num_reg
				select Client
				CALCULATE count() for nom_client=crane.nom_client
				IF _tally=0
					=MESSAGEBOX('У крана хозяин, которого нет в базе'+chr(13)+;
								'Обратитесь к Диме', 32 , 'Ошибка плохая но нестрашная')
				ENDIF

			*** Провераем наличие типа крана ***
				select crane
				locate for crane.num_reg=Obsled.num_reg
				select Type_cr
				CALCULATE count() for Type_cr=crane.tip_gpm
				IF _tally=0
					=MESSAGEBOX('У крана тип, которого нет в базе'+chr(13)+;
								'Обратитесь к Диме', 32 , 'Ошибка плохая но нестрашная')
				ENDIF
				ENDIF
				
			*** Провераем наличие Приказа ***
				select Prikaz
				CALCULATE count() for num_prikaz =obsled.num_prikaz 
				IF _tally=0
					=MESSAGEBOX('В обследовании незадано номера пиказа'+chr(13)+;
								'Задайте номер приказа', 32 , 'Внесите изменения')
				ENDIF
				
		ELSE	
 IF prnStatus = .T.
  REPORT FORM act_ob_1 TO PRINTER NOCONSOLE
 ELSE
*  SET ReportBehavior 90  
*  REPORT FORM act_ob_1 TO PRINTER PROMPT PREVIEW NOWAIT
  REPORT FORM act_ob_1 PREVIEW
*  REPORT FORM act_ob_1 TO PRINTER PROMPT NOCONSOLE
 ENDIF

ENDIF
 
* SELECT act_1
* USE
 
 RETURN
 
 


 return
 