DO zakl_3 WITH 2961, .F. ,0,0

*----------------------------------------------------------------------------------
*	Подрограмма запроса и вывода 1-го листа акта
*----------------------------------------------------------------------------------

PROCEDURE zakl_3
PARAMETERS Num_zakluh,prnStatus,aktcomp,aktzamizol
LOCAL ar[6,8],i,tipcran,p6[18]

*messagebox(str(Num_zakluh))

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

	IF !USED("Obsled")
		USE Obsled IN 0
	ENDIF  

* Рег крана
ar[1,1] = alltrim(LOOKUP(zakluh.crane1,Num_zakluh,zakluh.Num_zak,'num_zak'))
ar[2,1] = alltrim(LOOKUP(zakluh.crane2,Num_zakluh,zakluh.Num_zak,'num_zak'))
ar[3,1] = alltrim(LOOKUP(zakluh.crane3,Num_zakluh,zakluh.Num_zak,'num_zak'))
ar[4,1] = alltrim(LOOKUP(zakluh.crane4,Num_zakluh,zakluh.Num_zak,'num_zak'))
ar[5,1] = alltrim(LOOKUP(zakluh.crane5,Num_zakluh,zakluh.Num_zak,'num_zak'))
ar[6,1] = alltrim(LOOKUP(zakluh.crane6,Num_zakluh,zakluh.Num_zak,'num_zak'))

*список заключений
p6[1]=alltrim(LOOKUP(zakluh.p61,Num_zakluh,zakluh.Num_zak,'num_zak'))
p6[2]=alltrim(LOOKUP(zakluh.p62,Num_zakluh,zakluh.Num_zak,'num_zak'))
p6[3]=alltrim(LOOKUP(zakluh.p63,Num_zakluh,zakluh.Num_zak,'num_zak'))
p6[4]=alltrim(LOOKUP(zakluh.p64,Num_zakluh,zakluh.Num_zak,'num_zak'))
p6[5]=alltrim(LOOKUP(zakluh.p65,Num_zakluh,zakluh.Num_zak,'num_zak'))
p6[6]=alltrim(LOOKUP(zakluh.p66,Num_zakluh,zakluh.Num_zak,'num_zak'))
p6[7]=alltrim(LOOKUP(zakluh.p67,Num_zakluh,zakluh.Num_zak,'num_zak'))
p6[8]=alltrim(LOOKUP(zakluh.p68,Num_zakluh,zakluh.Num_zak,'num_zak'))
p6[9]=''
p6[10]=''
p6[11]=''
p6[12]=''
p6[13]=''
p6[14]=''
p6[15]=''
p6[16]=''
p6[17]=''
p6[18]=''

i=1
j=0
DO WHILE (i<=10)
	if empty(p6[i])
	    adel(p6,i)
	    j=j+1
	else
		i=i+1
	endif
	if (j>9)
		EXIT
	endif
ENDDO

for i=1 to 8 do
 if !empty(p6[i])
 	p6[i]='6.'+str(i,1)+'. '+p6[i]
 endif
endfor




tipcran=LOOKUP(type_cr.num_type_cr,LOOKUP(crane.num_type_cr,ar[1,1],crane.num_reg,'num_reg'),type_cr.num_type_cr,'num_type_c')

FOR i=1 to 6
	* Тип крана
*	ar[i,2] = alltrim(LOOKUP(type_cr.type_cr,LOOKUP(crane.num_type_cr,ar[i,1],crane.num_reg,'num_reg'),type_cr.num_type_cr,'num_type_c'))
    ar[i,2] = alltrim(LOOKUP(type_cr.kranna, LOOKUP(crane.num_type_cr,ar[i,1],crane.num_reg,'num_reg'),type_cr.num_type_cr,'num_type_c'))
	* Грузоподьемность крана
	ar[i,3] = alltrim(str(LOOKUP(crane.gruz,ar[i,1],crane.num_reg,'num_reg'),5,2))
	* Марка крана
	ar[i,8] = alltrim(LOOKUP(crane.marka,ar[i,1],crane.num_reg,'num_reg'))
	
	
	
	* Грузоподьемность крана
	gruz_g=LOOKUP(crane.gruz,  ar[i,1],crane.num_reg,'num_reg')
	gruz_v=LOOKUP(crane.gruz_v,ar[i,1],crane.num_reg,'num_reg')
	Sgruz_g=alltrim(str(gruz_g,6,2))
	Sgruz_v=iif(empty(gruz_v),'','/'+alltrim(str(gruz_v,6,2)))
ar[i,3] = Sgruz_g+Sgruz_v

	
	* установлен
	ar[i,4] = alltrim(LOOKUP(crane.place,ar[i,1],crane.num_reg,'num_reg'))
	* Предназначен
		SELECT Obsled
		SET FILTER TO Obsled.num_prikaz=Prikaz.num_prikaz
	ar[i,5] = alltrim(LOOKUP(obsled.vid_rabot,ar[i,1],obsled.num_reg,'num_reg'))
		SELECT Obsled
		SET FILTER TO
	* Итого
*	ar[i,6] = ar[i,2]+IIF(tipcran<>17 and tipcran<>18,' кран','')+' г/п '+ar[i,3]+' т;'+regnotreg(ar[i,1])+IIF(!EMPTY(ar[i,4]),'; место установки - '+ar[i,4],'')+iif(!empty(ar[i,5]),'; вид работ - '+ar[i,5],'')+'.'
	ar[i,6] = ar[i,2]+' г/п '+ar[i,3]+' т;';
	+IIF(!EMPTY(ar[i,8]),' марка крана '+ar[i,8]+';','');
	+regnotreg(ar[i,1])+IIF(!EMPTY(ar[i,4]),'; место установки - '+ar[i,4],'')+iif(!empty(ar[i,5]),'; вид работ - '+ar[i,5],'')+'.'

*****************************************
	
	* Докум
	ar[i,7] = 'Документация'+IIF(tipcran<>17 and tipcran<>18,' крана',' подъемника')+regnotreg(ar[i,1])+' находится в '+IIF(zakluh.edok1,'удовлетворительном','неудовлетворительном')+' состоянии.'
ENDFOR

create cursor temp6 (p1 m,p2 m,p3 m,p4 m,p5 m,p6 m,p7 m,p8 m)
		INSERT INTO temp6 (p1,p2,p3,p4,p5,p6,p7,p8) values;
			(p6[1],p6[2],p6[3],p6[4],p6[5],p6[6],p6[7],p6[8])



SELECT ;
 IIF(zakluh.cr1,UPPER(LEFT(ar[1,6],1)) + SUBSTR(ar[1,6],2),rs())	AS crane1,;
 IIF(zakluh.cr2,UPPER(LEFT(ar[2,6],1)) + SUBSTR(ar[2,6],2),rs())	AS crane2,;
 IIF(zakluh.cr3,UPPER(LEFT(ar[3,6],1)) + SUBSTR(ar[3,6],2),rs())	AS crane3,;
 IIF(zakluh.cr4,UPPER(LEFT(ar[4,6],1)) + SUBSTR(ar[4,6],2),rs())	AS crane4,;
 IIF(zakluh.cr5,UPPER(LEFT(ar[5,6],1)) + SUBSTR(ar[5,6],2),rs())	AS crane5,;
 IIF(zakluh.cr6,UPPER(LEFT(ar[6,6],1)) + SUBSTR(ar[6,6],2),rs())	AS crane6,;
 IIF(tipcran<>17 and tipcran<>18,'кран','подъемник') AS crpdi,;
 IIF(tipcran<>17 and tipcran<>18,'крана','подъемника') AS crpd,;
 IIF(tipcran<>17 and tipcran<>18,'крановщика','машиниста') AS crmh,;
 IIF(zakluh.cr1,regnotreg(ar[1,1]),rs())	AS rcr1,;
 IIF(zakluh.cr1,ar[1,7],rs())	AS dcrane1,;
 IIF(zakluh.cr2,ar[2,7],rs())	AS dcrane2,;
 IIF(zakluh.cr3,ar[3,7],rs())	AS dcrane3,;
 IIF(zakluh.cr4,ar[4,7],rs())	AS dcrane4,;
 IIF(zakluh.cr5,ar[5,7],rs())	AS dcrane5,;
 IIF(zakluh.cr6,ar[6,7],rs())	AS dcrane6,;
 tipcran	as	tip,;
 zakluh.p4	as	p4,;
 temp6.p1	as	p61,;
 temp6.p2	as	p62,;
 temp6.p3	as	p63,;
 temp6.p4	as	p64,;
 temp6.p5	as	p65,;
 temp6.p6	as p66,;
 temp6.p7	as	p67,;
 temp6.p8	as	p68,;
 aktzamizol as aktzamizol ,;
 aktcomp as aktcomp;
 FROM client!zakluh;
 WHERE	Num_zakluh = zakluh.num_zak;
 INTO CURSOR zakl_3

* (zakl_3.tip=1)or(zakl_3.tip=2)or(zakl_3.tip=3)or(zakl_3.tip=6)or(zakl_3.tip=9)or(zakl_3.tip=11)or(zakl_3.tip=12)or(zakl_3.tip=19)

select temp6 
use

SELECT zakl_3

 IF prnStatus = .T.
  REPORT FORM zakl_3 TO PRINTER NOCONSOLE
 ELSE
  REPORT FORM zakl_3 PREVIEW
*  REPORT FORM zakl_3 TO PRINTER PROMPT NOCONSOLE
 ENDIF

* SELECT zakl_3
* USE
 
 RETURN .T.