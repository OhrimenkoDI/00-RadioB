 DO zakl_2 WITH 2124, .F.

*----------------------------------------------------------------------------------
*	Подрограмма запроса и вывода 1-го листа акта
*----------------------------------------------------------------------------------

PROCEDURE zakl_2
PARAMETERS Num_zakluh, prnStatus

* Возврат каретки Использовать &ch


*messagebox(str(Num_zakluh))

LOCAL ar[6,11],i,tipcran,lic

ch=chr(13)+chr(10)

CREATE CURSOR employee (crlic MM)

INSERT INTO employee (crlic);
   VALUES (;
'   Лицензия Федеральной службы по технологическому надзору на право проведения '+;
'экспертизы промышленной безопасности № ДЭ-00-004689(П) от 24.02.2005 г. (проведение экспертизы '+;
'проектной документации на строительство, расширение, реконструкцию, техническое перевооружение, '+;
'консервацию и ликвидацию опасного производственного объекта; технических устройств, применяемых '+;
'на опасном производственном объекте; зданий и сооружений на опасном производственном объекте; '+;
'иных документов, связанных с эксплуатацией опасных производственных объектов). Действительна по 24.02.2010 г.'+ch+;
'   Полис страхования ответственности: Страховая группа "Спасские ворота", серия LQ17/0609/013595 № 1674073, '+;
'срок действия до 14.06.2010 г.'+ch+;
'   Генеральный директор Петров Олег Иванович аттестован в качестве руководителя организации, осуществляющей '+;
'экспертизу в области промышленной безопасности. Удостоверение № 78-020-006 от "17" октября 2006 г. Действительно до "17" октября 2009 г.')


	IF !USED("zakluh")
		USE zakluh IN 0
	ENDIF  

	IF !USED("type_cr")
		USE type_cr IN 0
	ENDIF  

	IF !USED("prikaz")
		USE prikaz IN 0
	ENDIF  

	IF !USED("chlen")
		USE chlen IN 0
	ENDIF  

	IF !USED("crane")
		USE crane IN 0
	ENDIF  
	
* номера экспертов
ar[1,1] = LOOKUP(prikaz.main_chlen,LOOKUP(zakluh.num_prikaz,Num_zakluh,zakluh.Num_zak,'num_zak'),prikaz.num_prikaz,'num_prikaz')
ar[2,1] = LOOKUP(prikaz.chlen_1,LOOKUP(zakluh.num_prikaz,Num_zakluh,zakluh.Num_zak,'num_zak'),prikaz.num_prikaz,'num_prikaz')
ar[3,1] = LOOKUP(prikaz.chlen_2,LOOKUP(zakluh.num_prikaz,Num_zakluh,zakluh.Num_zak,'num_zak'),prikaz.num_prikaz,'num_prikaz')
ar[4,1] = LOOKUP(prikaz.chlen_3,LOOKUP(zakluh.num_prikaz,Num_zakluh,zakluh.Num_zak,'num_zak'),prikaz.num_prikaz,'num_prikaz')
ar[5,1] = LOOKUP(prikaz.chlen_4,LOOKUP(zakluh.num_prikaz,Num_zakluh,zakluh.Num_zak,'num_zak'),prikaz.num_prikaz,'num_prikaz')

* Уровень экспертов
ar[1,2] = LOOKUP(prikaz.main_uroven,LOOKUP(zakluh.num_prikaz,Num_zakluh,zakluh.Num_zak,'num_zak'),prikaz.num_prikaz,'num_prikaz')
ar[2,2] = LOOKUP(prikaz.uroven_1,LOOKUP(zakluh.num_prikaz,Num_zakluh,zakluh.Num_zak,'num_zak'),prikaz.num_prikaz,'num_prikaz')
ar[3,2] = LOOKUP(prikaz.uroven_2,LOOKUP(zakluh.num_prikaz,Num_zakluh,zakluh.Num_zak,'num_zak'),prikaz.num_prikaz,'num_prikaz')
ar[4,2] = LOOKUP(prikaz.uroven_3,LOOKUP(zakluh.num_prikaz,Num_zakluh,zakluh.Num_zak,'num_zak'),prikaz.num_prikaz,'num_prikaz')
ar[5,2] = LOOKUP(prikaz.uroven_4,LOOKUP(zakluh.num_prikaz,Num_zakluh,zakluh.Num_zak,'num_zak'),prikaz.num_prikaz,'num_prikaz')

? rs()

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

* Рег крана
ar[1,6] = alltrim(LOOKUP(zakluh.crane1,Num_zakluh,zakluh.Num_zak,'num_zak'))
ar[2,6] = alltrim(LOOKUP(zakluh.crane2,Num_zakluh,zakluh.Num_zak,'num_zak'))
ar[3,6] = alltrim(LOOKUP(zakluh.crane3,Num_zakluh,zakluh.Num_zak,'num_zak'))
ar[4,6] = alltrim(LOOKUP(zakluh.crane4,Num_zakluh,zakluh.Num_zak,'num_zak'))
ar[5,6] = alltrim(LOOKUP(zakluh.crane5,Num_zakluh,zakluh.Num_zak,'num_zak'))
ar[6,6] = alltrim(LOOKUP(zakluh.crane6,Num_zakluh,zakluh.Num_zak,'num_zak'))


FOR i=1 to 6
* Тип крана
*ar[i,7] = alltrim(LOOKUP(type_cr.type_cr,LOOKUP(crane.num_type_cr,ar[i,6],crane.num_reg,'num_reg'),type_cr.num_type_cr,'num_type_c'))+IIF(type_cr.num_type_cr<>17 and type_cr.num_type_cr<>18,' кран ','')
ar[i,7] = alltrim(LOOKUP(type_cr.kranna, LOOKUP(crane.num_type_cr,ar[i,6],crane.num_reg,'num_reg'),type_cr.num_type_cr,'num_type_c'))


* Зав. номер
ar[i,8] = alltrim(LOOKUP(crane.num_zvd,ar[i,6],crane.num_reg,'num_reg'))

* изготовитель 
ar[i,9] = alltrim(LOOKUP(crane.zavod_izg,ar[i,6],crane.num_reg,'num_reg'))

* Год
ar[i,10]= alltrim(str(LOOKUP(crane.god_izg,ar[i,6],crane.num_reg,'num_reg')))
* ИТОГО

*for i=1 to 6
*  ar[i,6]=regnotreg(ar[i,6])
*endfor

ar[i,11] = '   '+UPPER(LEFT(ar[i,7],1)) + SUBSTR(ar[i,7],2)+;
regnotreg(ar[i,6])+iif(at('зав',regnotreg(ar[i,6]))=0,', зав. № '+ar[i,8],'')+;
' ( изготовитель - '+ar[i,9]+', дата вып. '+IIF(ar[i,10]<>'0',ar[i,10]+'г.','нет данных')+ ', владелец - '
ENDFOR


SELECT ;
 employee.crlic as lic,;
 IIF(zakluh.cr1,ar[1,11],rs())	AS crane1,;
 IIF(zakluh.cr2,ar[2,11],rs())	AS crane2,;
 IIF(zakluh.cr3,ar[3,11],rs())	AS crane3,;
 IIF(zakluh.cr4,ar[4,11],rs())	AS crane4,;
 IIF(zakluh.cr5,ar[5,11],rs())	AS crane5,;
 IIF(zakluh.cr6,ar[6,11],rs())	AS crane6,;
 IIF(prikaz.dog_gp=2,;
  'гарантийное письмо № '	+alltrim(prikaz.num_dog_gp)+' от '+righ('00'+ALLTRIM(str(day(prikaz.date_dog_gp))),2)+'.'+righ('00'+ALLTRIM(str(month(prikaz.date_dog_gp))),2)+'.'+ALLTRIM(str(year(prikaz.date_dog_gp)))+'г.',;
  'договор № '				+alltrim(prikaz.num_dog_gp)+' от '+righ('00'+ALLTRIM(str(day(prikaz.date_dog_gp))),2)+'.'+righ('00'+ALLTRIM(str(month(prikaz.date_dog_gp))),2)+'.'+ALLTRIM(str(year(prikaz.date_dog_gp)))+'г.') AS dog_gp,;
client.client		AS	k_client,;
client.client_k		AS	k_client_k,;
client.inn			AS	k_inn,;
client.p_index		AS	k_p_index,;
client.gorod		AS	k_gorod,;
client.ulica_dom	AS	k_ulica_dom,;
client.rasch_sch	AS	k_rasch_sch,;
client.kor_sch		AS	k_kor_sch,;
client.bik			AS	k_bik,;
client.okpo			AS	k_okpo,;
client.okonx		AS	k_okonx,;
client.bank			AS	k_bank,; 
client.li			AS	k_li,;
client.reestr		AS	k_reestr,;
client.strax		AS	k_strax;
FROM client!zakluh,client!prikaz,client!client;
 WHERE	Num_zakluh = zakluh.num_zak and;
 		zakluh.num_prikaz = prikaz.num_prikaz and;
 		prikaz.num_client = client.nom_client;
 INTO CURSOR zakl_2

create cursor prikt(main_chlen m,chlen_2 m,chlen_3 m,chlen_4 m,chlen_5 m)
INSERT INTO prikt(main_chlen,chlen_2,chlen_3,chlen_4,chlen_5) values;
(IIF(ar[1,1]<>0,ar[1,5],rs()),;
IIF(ar[2,1]<>0,ar[2,5],rs()),;
IIF(ar[3,1]<>0,ar[3,5],rs()),;
IIF(ar[4,1]<>0,ar[4,5],rs()),;
IIF(ar[5,1]<>0,ar[5,5],rs()))

*IIF(ar[1,1]<>0,ar[1,5],rs())	AS main_chlen,;
IIF(ar[2,1]<>0,ar[2,5],rs())	AS chlen_2,;
IIF(ar[3,1]<>0,ar[3,5],rs())	AS chlen_3,;
IIF(ar[4,1]<>0,ar[4,5],rs())	AS chlen_4,;
IIF(ar[5,1]<>0,ar[5,5],rs())	AS chlen_5,;
*

SELECT zakl_2
 
 IF prnStatus = .T.
  REPORT FORM zakl_2 TO PRINTER NOCONSOLE
 ELSE
  REPORT FORM zakl_2 PREVIEW
*  REPORT FORM zakl_2 TO PRINTER PROMPT NOCONSOLE
 ENDIF

* SELECT zakl_2
* USE
 
 RETURN .T.
 
 
 
 