DO zakl_4 WITH 3031, .F.,.T.
*----------------------------------------------------------------------------------
*	Подрограмма запроса и вывода 1-го листа акта
*----------------------------------------------------------------------------------

PROCEDURE zakl_4
PARAMETERS Num_zakluh, prnStatus,aktcomp
*messagebox(str(Num_zakluh))

LOCAL ar[6,6],arch[5,3],i,rd_count,cr_count
ch=chr(13)+chr(10)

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

	IF !USED("obsled")
		USE obsled IN 0
	ENDIF  

	IF !USED("spis_doc")
		USE spis_doc IN 0
	ENDIF  
	
* номера экспертов
arch[1,1] = LOOKUP(prikaz.main_chlen,LOOKUP(zakluh.num_prikaz,Num_zakluh,zakluh.Num_zak,'num_zak'),prikaz.num_prikaz,'num_prikaz')
arch[2,1] = LOOKUP(prikaz.chlen_1,LOOKUP(zakluh.num_prikaz,Num_zakluh,zakluh.Num_zak,'num_zak'),prikaz.num_prikaz,'num_prikaz')
arch[3,1] = LOOKUP(prikaz.chlen_2,LOOKUP(zakluh.num_prikaz,Num_zakluh,zakluh.Num_zak,'num_zak'),prikaz.num_prikaz,'num_prikaz')
arch[4,1] = LOOKUP(prikaz.chlen_3,LOOKUP(zakluh.num_prikaz,Num_zakluh,zakluh.Num_zak,'num_zak'),prikaz.num_prikaz,'num_prikaz')
arch[5,1] = LOOKUP(prikaz.chlen_4,LOOKUP(zakluh.num_prikaz,Num_zakluh,zakluh.Num_zak,'num_zak'),prikaz.num_prikaz,'num_prikaz')

* Имя экспертов
arch[1,2] = LOOKUP(chlen.fio,arch[1,1],chlen.num_chlen,'num_chlen')
arch[2,2] = LOOKUP(chlen.fio,arch[2,1],chlen.num_chlen,'num_chlen')
arch[3,2] = LOOKUP(chlen.fio,arch[3,1],chlen.num_chlen,'num_chlen')
arch[4,2] = LOOKUP(chlen.fio,arch[4,1],chlen.num_chlen,'num_chlen')
arch[5,2] = LOOKUP(chlen.fio,arch[5,1],chlen.num_chlen,'num_chlen')

* Имя экспертов
arch[1,3] = 'Председатель комисии:  __________________  ' + arch[1,2]
arch[2,3] = '           Члены комисии:  __________________  ' + arch[2,2]
arch[3,3] = '                                        __________________  ' + arch[3,2]
arch[4,3] = '                                        __________________  ' + arch[4,2]
arch[5,3] = '                                        __________________  ' + arch[5,2]

*  STRSPACE(slog(21,1,Type_cr.rd))  									AS doc1,;
*  STRSPACE(slog(21,2,Type_cr.rd))  									AS doc2,;
*  STRSPACE(slog(21,3,Type_cr.rd))  									AS doc3,;
*  STRSPACE(slog(21,4,Type_cr.rd))  									AS doc4,;


SELECT  DISTINCT iif(EMPTY(Type_cr.doc),type_cr.rd,Type_cr.doc)		AS rd,;
 type_cr.rd_text,;
 type_cr.num_type_cr;
 FROM client!crane, client!zakluh, client!type_cr;
 WHERE	zakluh.num_zak = Num_zakluh;
 	AND	type_cr.num_type_cr = crane.num_type_cr;
 	AND	(zakluh.crane1 = crane.num_reg;
 	OR	zakluh.crane2 = crane.num_reg;
 	OR	zakluh.crane3 = crane.num_reg;
 	OR	zakluh.crane4 = crane.num_reg;
 	OR	zakluh.crane5 = crane.num_reg;
 	OR	zakluh.crane6 = crane.num_reg);
 INTO array rd_ar

rd_count = _tally

SELECT  DISTINCT type_cr.rd AS rdact1,;
 type_cr.rd_text,;
 type_cr.num_type_cr;
 FROM client!crane, client!zakluh, client!type_cr;
 WHERE	zakluh.num_zak = Num_zakluh;
 	AND	type_cr.num_type_cr = crane.num_type_cr;
 	AND	(zakluh.crane1 = crane.num_reg;
 	OR	zakluh.crane2 = crane.num_reg;
 	OR	zakluh.crane3 = crane.num_reg;
 	OR	zakluh.crane4 = crane.num_reg;
 	OR	zakluh.crane5 = crane.num_reg;
 	OR	zakluh.crane6 = crane.num_reg);
 INTO array rd_ar_act1

rd_count_act1 = _tally
act1=''
IF rd_count<>0 then
  act1=rd_ar[1,1]
ENDIF


* Рег крана
ar[1,1] = alltrim(LOOKUP(zakluh.crane1,Num_zakluh,zakluh.Num_zak,'num_zak'))
ar[2,1] = alltrim(LOOKUP(zakluh.crane2,Num_zakluh,zakluh.Num_zak,'num_zak'))
ar[3,1] = alltrim(LOOKUP(zakluh.crane3,Num_zakluh,zakluh.Num_zak,'num_zak'))
ar[4,1] = alltrim(LOOKUP(zakluh.crane4,Num_zakluh,zakluh.Num_zak,'num_zak'))
ar[5,1] = alltrim(LOOKUP(zakluh.crane5,Num_zakluh,zakluh.Num_zak,'num_zak'))
ar[6,1] = alltrim(LOOKUP(zakluh.crane6,Num_zakluh,zakluh.Num_zak,'num_zak'))

tipcran=LOOKUP(type_cr.num_type_cr,LOOKUP(crane.num_type_cr,ar[1,1],crane.num_reg,'num_reg'),type_cr.num_type_cr,'num_type_c')

for i=1 to 6
  ar[i,1]=regnotreg(ar[i,1])
endfor

* Отменили все РД оставили толко одно новое
*!*	FOR i=1 to 6
*!*	IF (rd_count>=i)and(rd_ar[i,3]=tipcran)
*!*		* РД крана
*!*		ar[i,2] = rd_ar[i,1]
*!*		* РД описание крана
*!*		ar[i,3] = rd_ar[i,2]
*!*	ELSE
*!*		* РД крана
*!*		ar[i,2] = ''
*!*		* РД описание крана
*!*		ar[i,3] = ''
*!*	ENDIF
*!*	ENDFOR

FOR i=1 to 6
	ar[i,2]=''
	ar[i,3]=''
ENDFOR


ar[1,2]='РД 03-484-02'
ar[1,3]='Положение о порядке продления срока безопасной эксплуатации технических устройств, оборудования и сооружений на опасных производственных объектах.'

* Отменили все РД оставили толко одно новое



cr_count= 	IIF(zakluh.cr1,1,0)+;
			IIF(zakluh.cr2,1,0)+;
			IIF(zakluh.cr3,1,0)+;
 			IIF(zakluh.cr4,1,0)+;
 			IIF(zakluh.cr5,1,0)+;
 			IIF(zakluh.cr6,1,0)

* IIF(cr_count=1,'№ ','№№ ')+;

SELECT ;
 tipcran 							AS tip,;
 zakluh.zakl1						AS zakl1,;
 fzakl2(zakluh.zakl2)+'         '	AS zakl2,;
 zakluh.zakl3						AS zakl3,;
 IIF(zakluh.cr1,     ar[1,1],SPACE(20))+;
 IIF(zakluh.cr2,', '+ar[2,1],SPACE(20))+;
 IIF(zakluh.cr3,', '+ar[3,1],SPACE(20))+;
 IIF(zakluh.cr4,', '+ar[4,1],SPACE(20))+;
 IIF(zakluh.cr5,', '+ar[5,1],SPACE(20))+;
 IIF(zakluh.cr6,', '+ar[6,1],SPACE(20)) AS crane,;
 IIF(arch[1,1]<>0,arch[1,3],rs())	AS main_chlen,;
 IIF(arch[2,1]<>0,arch[2,3],rs())	AS chlen_2,;
 IIF(arch[3,1]<>0,arch[3,3],rs())	AS chlen_3,;
 IIF(arch[4,1]<>0,arch[4,3],rs())	AS chlen_4,;
 IIF(arch[5,1]<>0,arch[5,3],rs())	AS chlen_5,;
 IIF(!EMPTY(ar[1,2]),'   '+alltrim(ar[1,2])+' '+ar[1,3],rs()) AS rd1,;
 IIF(!EMPTY(ar[2,2]),'   '+alltrim(ar[2,2]+ar[2,3])+' ',rs()) AS rd2,;
 IIF(!EMPTY(ar[3,2]),'   '+alltrim(ar[3,2]+ar[3,3])+' ',rs()) AS rd3,;
 IIF(!EMPTY(ar[4,2]),'   '+alltrim(ar[4,2]+ar[4,3])+' ',rs()) AS rd4,;
 IIF(!EMPTY(ar[5,2]),'   '+alltrim(ar[5,2]+ar[5,3])+' ',rs()) AS rd5,;
 IIF(!EMPTY(ar[6,2]),'   '+alltrim(ar[6,2]+ar[6,3])+' ',rs()) AS rd6,;
 IIF(!EMPTY(act1)   ,'   '+act1+' '                    ,rs()) AS rdt,;
 IIF(zakluh.prik_vl,	'Лупа складная 10-ти кратного увеличения  ГОСТ 25706.'	,rs())	AS prik_vl,;
 IIF(zakluh.spravk_r,	'Металлическая линейка ГОСТ 427-75.'	,rs())	AS spravk_r,;
 IIF(zakluh.vypisk_p,	'Штангенциркуль зав.№ 8167 ГОСТ 19282-75.'	,rs())	AS vypisk_p,;
 IIF(zakluh.act_isp,	'Нивелир 4Н-2КЛ зав.№ 01976.'	,rs())	AS act_isp,;
 IIF(zakluh.rels_put,	'Набор щупов.'	,rs())	AS rels_put,;
 IIF(zakluh.niv_balok,	'Фотоаппарат.'	,rs())	AS niv_balok,;
 IIF(zakluh.tolmer,		'Толщиномер ультразвуковой Булат 1М, зав.№1608, свидетельство о поверке № 0020602, срок действия до 18.02.2010 г.;'+ch+;
                        'преобразователь П-112-10,0-6/2 А-01, зав.№484, свидетельство о поверке № 0020601, срок действия до 18.02.2010 г.'	,rs())	AS tolmer,;
 IIF(zakluh.defskop,	'Дефектоскоп УД2-12 зав.№8270, дата поверки 18.02.09г.'	,rs())	AS defskop,;
 IIF(aktcomp,        	'Акт комплексного обследования'	,rs())  as qaktcomp;
 FROM client!zakluh;
 WHERE	Num_zakluh = zakluh.num_zak;
 INTO CURSOR zakl_4

 IF prnStatus = .T.
  REPORT FORM zakl_4 TO PRINTER NOCONSOLE
 ELSE
  REPORT FORM zakl_4 PREVIEW
*  REPORT FORM zakl_4 TO PRINTER PROMPT NOCONSOLE
 ENDIF

* SELECT zakl_4
* USE
 
 RETURN .T.