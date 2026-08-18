 DO reshen WITH 99, .F.,1
* DO reshen WITH 85, .F.,0
* DO reshen WITH 90, .F.

*----------------------------------------------------------------------------------
*	Подрограмма запроса и вывода 1-го листа акта
*----------------------------------------------------------------------------------

PROCEDURE reshen
PARAMETERS Num_zakluh, prnStatus, gde
LOCAL ar[6,3],txt1,txt2,txt3,countcr,txt,txtend

	IF !USED("zakluh")
		USE zakluh IN 0
	ENDIF  

	IF !USED("type_cr")
		USE type_cr IN 0
	ENDIF  

	IF !USED("prikaz")
		USE prikaz IN 0
	ENDIF  

	IF !USED("client")
		USE client IN 0
	ENDIF  

	IF !USED("crane")
		USE crane IN 0
	ENDIF  
	IF !USED("firma")
		USE firma IN 0
	ENDIF
	
	if gde=1  
txtend= '      По результатам рассмотрения принято решение о '+;
		'соответствии заключения экспертизы промышленной безопасности '+;
		'предьявляемым требованиям и об его утверждении.'

txt1='      Управление по технологическому и экологическому надзору Федеральной службы по '+;
	 'экологическому, технологическому и атомному надзору по Ленинградской области '+;
	 'рассмотрело заключение экспертизы промышленной на '+;
	 'безопасности на '
	 
txt2=' выданное ЗАО "ИНТЕХ" (лицензия № ДЭ-00-004689(П) от 24.02.2005.), представленное '

txt3=' и зарегистрировало его за №20 ТУ-______________2006 г.'
a= txt1+txt2+txt3

* Рег крана
ar[1,1] = alltrim(LOOKUP(zakluh.crane1,Num_zakluh,zakluh.Num_zak,'num_zak'))
ar[2,1] = alltrim(LOOKUP(zakluh.crane2,Num_zakluh,zakluh.Num_zak,'num_zak'))
ar[3,1] = alltrim(LOOKUP(zakluh.crane3,Num_zakluh,zakluh.Num_zak,'num_zak'))
ar[4,1] = alltrim(LOOKUP(zakluh.crane4,Num_zakluh,zakluh.Num_zak,'num_zak'))
ar[5,1] = alltrim(LOOKUP(zakluh.crane5,Num_zakluh,zakluh.Num_zak,'num_zak'))
ar[6,1] = alltrim(LOOKUP(zakluh.crane6,Num_zakluh,zakluh.Num_zak,'num_zak'))

seek Num_zakluh in 'zakluh' order tag num_zak
seek zakluh.num_prikaz in 'prikaz' order tag num_prikaz
seek prikaz.num_client in 'client' order tag nom_client

countcr=IIF(zakluh.cr1,1,0)+IIF(zakluh.cr2,1,0)+IIF(zakluh.cr3,1,0)+IIF(zakluh.cr4,1,0)+IIF(zakluh.cr5,1,0)+IIF(zakluh.cr6,1,0)

* Тип крана
if countcr<2
	ar[1,2] = alltrim(LOOKUP(type_cr.type_cr ,LOOKUP(crane.num_type_cr,ar[1,1],crane.num_reg,'num_reg'),type_cr.num_type_cr,'num_type_c'))+IIF(type_cr.num_type_cr<>17 and type_cr.num_type_cr<>18,' кран ',' ')
else
	ar[1,2] = alltrim(LOOKUP(type_cr.type_crs,LOOKUP(crane.num_type_cr,ar[1,1],crane.num_reg,'num_reg'),type_cr.num_type_cr,'num_type_c'))+IIF(type_cr.num_type_cr<>17 and type_cr.num_type_cr<>18,' краны ',' ')
endif

txt=txt1+ar[1,2]+'рег.'+;
	IIF(countcr>1,' №№ ',' № ')+;
	IIF(zakluh.cr1,ar[1,1]+', ','')+;
	IIF(zakluh.cr2,ar[2,1]+', ','')+;
	IIF(zakluh.cr3,ar[3,1]+', ','')+;
	IIF(zakluh.cr4,ar[4,1]+', ','')+;
	IIF(zakluh.cr5,ar[5,1]+', ','')+;
	IIF(zakluh.cr6,ar[6,1]+', ','')+;
	IIF(countcr>1,' отработавшие',' отработавший')+;
	txt2+alltrim(client.client)+txt3+chr(13)+txtend

txt1='Руководителю '+alltrim(client.client)+chr(13)+;
	alltrim(str(client.p_index))+', '+alltrim(client.gorod)+','+chr(13)+alltrim(client.ulica_dom)

seek 1 in 'client' order tag nom_client
txt2='Руководителю '+alltrim(client.client)+chr(13)+;
	alltrim(str(client.p_index))+', '+alltrim(client.gorod)+', '+alltrim(client.ulica_dom)

CREATE CURSOR rep ;
   (res M, resend m, hed1 m,hed2 m,hedend m)
appen blank in rep

replace res with txt,resend with txtend,hed1 with txt1,hed2 with txt2,;
	hedend with firma.nah_ggth in 'rep'



select 'rep'

     REPORT FORM reg-obl PREVIEW
*     REPORT FORM reg-obl TO PRINTER PROMPT NOCONSOLE
  endif

if gde=0
  
txtend= '      По результатам рассмотрения принято решение о '+;
		'соответствии заключения экспертизы промышленной безопасности '+;
		'предьявляемым требованиям и об его утверждении.'

txt1='      Управление Северо-Западного округа Госгортехнадзора '+;
	 'России рассмотрело заключение экспертизы промышленной '+;
	 'безопасности на '
	 
txt2=' нормативный срок службы, выданное ЗАО "ИНТЕХ", представленное '

txt3=' и зарегистрировало его за №_________________________'
a= txt1+txt2+txt3

* Рег крана
ar[1,1] = alltrim(LOOKUP(zakluh.crane1,Num_zakluh,zakluh.Num_zak,'num_zak'))
ar[2,1] = alltrim(LOOKUP(zakluh.crane2,Num_zakluh,zakluh.Num_zak,'num_zak'))
ar[3,1] = alltrim(LOOKUP(zakluh.crane3,Num_zakluh,zakluh.Num_zak,'num_zak'))
ar[4,1] = alltrim(LOOKUP(zakluh.crane4,Num_zakluh,zakluh.Num_zak,'num_zak'))
ar[5,1] = alltrim(LOOKUP(zakluh.crane5,Num_zakluh,zakluh.Num_zak,'num_zak'))
ar[6,1] = alltrim(LOOKUP(zakluh.crane6,Num_zakluh,zakluh.Num_zak,'num_zak'))

seek Num_zakluh in 'zakluh' order tag num_zak
seek zakluh.num_prikaz in 'prikaz' order tag num_prikaz
seek prikaz.num_client in 'client' order tag nom_client

countcr=IIF(zakluh.cr1,1,0)+IIF(zakluh.cr2,1,0)+IIF(zakluh.cr3,1,0)+IIF(zakluh.cr4,1,0)+IIF(zakluh.cr5,1,0)+IIF(zakluh.cr6,1,0)

* Тип крана
if countcr<2
	ar[1,2] = alltrim(LOOKUP(type_cr.type_cr ,LOOKUP(crane.num_type_cr,ar[1,1],crane.num_reg,'num_reg'),type_cr.num_type_cr,'num_type_c'))+IIF(type_cr.num_type_cr<>17 and type_cr.num_type_cr<>18,' кран ',' ')
else
	ar[1,2] = alltrim(LOOKUP(type_cr.type_crs,LOOKUP(crane.num_type_cr,ar[1,1],crane.num_reg,'num_reg'),type_cr.num_type_cr,'num_type_c'))+IIF(type_cr.num_type_cr<>17 and type_cr.num_type_cr<>18,' краны ',' ')
endif

txt=txt1+ar[1,2]+'рег.'+;
	IIF(countcr>1,' №№ ',' № ')+;
	IIF(zakluh.cr1,ar[1,1]+', ','')+;
	IIF(zakluh.cr2,ar[2,1]+', ','')+;
	IIF(zakluh.cr3,ar[3,1]+', ','')+;
	IIF(zakluh.cr4,ar[4,1]+', ','')+;
	IIF(zakluh.cr5,ar[5,1]+', ','')+;
	IIF(zakluh.cr6,ar[6,1]+', ','')+;
	IIF(countcr>1,' отработавшие',' отработавший')+;
	txt2+alltrim(client.client)+txt3+chr(13)+txtend

txt1='Руководителю '+alltrim(client.client)+chr(13)+;
	alltrim(str(client.p_index))+', '+alltrim(client.gorod)+','+chr(13)+alltrim(client.ulica_dom)

seek 1 in 'client' order tag nom_client
txt2='Руководителю '+alltrim(client.client)+chr(13)+;
	alltrim(str(client.p_index))+', '+alltrim(client.gorod)+', '+alltrim(client.ulica_dom)

CREATE CURSOR rep ;
   (res M, resend m, hed1 m,hed2 m,hedend m)
appen blank in rep

replace res with txt,resend with txtend,hed1 with txt1,hed2 with txt2,;
	hedend with firma.nah_ggth in 'rep'



select 'rep'


     REPORT FORM reg-spb PREVIEW

  endif

* SELECT zakl_2
* USE
 
 RETURN .T.
 
 