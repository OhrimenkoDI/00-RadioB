 DO act4 WITH 4251, .F.

*----------------------------------------------------------------------------------
*	Подрограмма запроса и вывода 4-го листа акта
*----------------------------------------------------------------------------------

PROCEDURE act4
PARAMETERS resNum, prnStatus

*messagebox(str(resNum))


DIMENSION pr[22]

	IF !USED("res_obsl")
		USE res_obsl IN 0
	ENDIF  




*список приложений
pr[01]= iif(LOOKUP(res_obsl.ved_def		,resNum,res_obsl.num_res,'num_res'),'Ведомость дефектов.','')
pr[02]= iif(LOOKUP(res_obsl.spravk_r		,resNum,res_obsl.num_res,'num_res'),'Справка о характере работы крана.','')
pr[03]= iif(LOOKUP(res_obsl.ras_de_r		,resNum,res_obsl.num_res,'num_res'),'Расчет действительного режима работы крана.','')
pr[04]= iif(LOOKUP(res_obsl.os_res		,resNum,res_obsl.num_res,'num_res'),'Оценка остаточного ресурса крана.','')
pr[05]= iif(LOOKUP(res_obsl.akt_pol_tex	,resNum,res_obsl.num_res,'num_res'),'Акт полного технического освидетельствования крана.','')
pr[06]= iif(LOOKUP(res_obsl.akt_bolt 	,resNum,res_obsl.num_res,'num_res'),'Акт обследования болтовых соединений.','')

pr[07]= iif(LOOKUP(res_obsl.pr07 	,resNum,res_obsl.num_res,'num_res'),'Распоряжение заказчика о проведении обследования крана.','')	+iif(LOOKUP(res_obsl.pz07 	,resNum,res_obsl.num_res,'num_res'),'*','')
pr[08]= iif(LOOKUP(res_obsl.pr08 	,resNum,res_obsl.num_res,'num_res'),'Приказ ЗАО "ИНТЕХ" о назначении комиссии.','')				+iif(LOOKUP(res_obsl.pz08 	,resNum,res_obsl.num_res,'num_res'),'*','')
pr[09]= iif(LOOKUP(res_obsl.pr09 	,resNum,res_obsl.num_res,'num_res'),'Выписка из паспорта крана.','')								+iif(LOOKUP(res_obsl.pz08 	,resNum,res_obsl.num_res,'num_res'),'*','')
pr[10]= iif(LOOKUP(res_obsl.pr10 	,resNum,res_obsl.num_res,'num_res'),'Сведения о ремонтах крана и замене каната.','')				+iif(LOOKUP(res_obsl.pz10 	,resNum,res_obsl.num_res,'num_res'),'*','')
pr[11]= iif(LOOKUP(res_obsl.pr11 	,resNum,res_obsl.num_res,'num_res'),'Акт проверки устройств и приборов безопасности крана.','')		+iif(LOOKUP(res_obsl.pz11 	,resNum,res_obsl.num_res,'num_res'),'*','')
pr[12]= iif(LOOKUP(res_obsl.pr12 	,resNum,res_obsl.num_res,'num_res'),'Заключение о состоянии кранового пути.','')					+iif(LOOKUP(res_obsl.pz12 	,resNum,res_obsl.num_res,'num_res'),'*','')
pr[13]= iif(LOOKUP(res_obsl.pr13 	,resNum,res_obsl.num_res,'num_res'),'Согласованные мероприятия для экспертизы крана.','')			+iif(LOOKUP(res_obsl.pz13 	,resNum,res_obsl.num_res,'num_res'),'*','')
pr[14]= iif(LOOKUP(res_obsl.pr14 	,resNum,res_obsl.num_res,'num_res'),'Акт проведения статических и динамических испытаний.','')		+iif(LOOKUP(res_obsl.pz14 	,resNum,res_obsl.num_res,'num_res'),'*','')
pr[15]= iif(LOOKUP(res_obsl.pr15 	,resNum,res_obsl.num_res,'num_res'),'Схема и таблица нивелировки главных балок.','')				+iif(LOOKUP(res_obsl.pz15 	,resNum,res_obsl.num_res,'num_res'),'*','')
pr[16]= iif(LOOKUP(res_obsl.pr16 	,resNum,res_obsl.num_res,'num_res'),'Акт наладки приборов и устройств безопасности.','')			+iif(LOOKUP(res_obsl.pz16 	,resNum,res_obsl.num_res,'num_res'),'*','')
pr[17]= iif(LOOKUP(res_obsl.pr17 	,resNum,res_obsl.num_res,'num_res'),'Акт наладки гидрооборудования.','')							+iif(LOOKUP(res_obsl.pz17 	,resNum,res_obsl.num_res,'num_res'),'*','')
pr[18]= iif(LOOKUP(res_obsl.pr18 	,resNum,res_obsl.num_res,'num_res'),'Акт проверки сопротивления изоляции.','')						+iif(LOOKUP(res_obsl.pz18 	,resNum,res_obsl.num_res,'num_res'),'*','')
pr[19]= iif(LOOKUP(res_obsl.pr19 	,resNum,res_obsl.num_res,'num_res'),'Копия лицензии ЗАО "ИНТЕХ".','')								+iif(LOOKUP(res_obsl.pz19 	,resNum,res_obsl.num_res,'num_res'),'*','')
pr[20]= iif(LOOKUP(res_obsl.pr20 	,resNum,res_obsl.num_res,'num_res'),'Копия свидетельства об аккредитации.','')						+iif(LOOKUP(res_obsl.pz20 	,resNum,res_obsl.num_res,'num_res'),'*','')
pr[21]= iif(LOOKUP(res_obsl.pr21 	,resNum,res_obsl.num_res,'num_res'),'Cхема однобалочного крана.','')								+iif(LOOKUP(res_obsl.pz21 	,resNum,res_obsl.num_res,'num_res'),'*','')
pr[22]= iif(LOOKUP(res_obsl.pr22 	,resNum,res_obsl.num_res,'num_res'),'Заключение по результатам ультразвукового и визуального контроля.','')
 
maxn=22
i=1
j=0
DO WHILE (i<=maxn)
if !empty(pr[i])
	if pr[i]='*'
     pr[i]=''
    ENDIF
endif

	if empty(pr[i])
	    adel(pr,i)
	    j=j+1
	else
		i=i+1
	endif
	if (j>maxn)
		EXIT
	endif
ENDDO

for i=1 to maxn do
 if !empty(pr[i])
 	pr[i]=str(i)+'. '+pr[i]
 endif
ENDFOR

IF !empty(pr[16])
  MESSAGEBOX('Общее количество документов превышает 16 шт. Это плохо!!! Напечатается только 15 шт. Сообщите Диме!!!')
ENDIF

SELECT IIF(EMPTY(res_obsl.snig_gruz),"",STRSPACE(STR(res_obsl.snig_gruz, 6, 2))) AS snig_gruz,;
  IIF(EMPTY(res_obsl.n_temp_sn),"",STRPLUS(res_obsl.n_temp_sn)) AS n_temp_sn,;
  IIF(EMPTY(res_obsl.v_temp_sn),"",STRPLUS(res_obsl.v_temp_sn)) AS v_temp_sn,;
  IIF(EMPTY(res_obsl.drugie_sn),"",STRSPACE(res_obsl.drugie_sn)) AS drugie_sn41,;
  IIF(EMPTY(res_obsl.nextdatesn),"",STRSPACE(STR_day(MONTH(res_obsl.nextdatesn)))) AS next_m_sn,;
  IIF(EMPTY(res_obsl.nextdatesn),"",STRSPACE(STR(YEAR(res_obsl.nextdatesn)))) AS next_g_sn;
 FROM client!crane, client!res_obsl, client!obsled, ;
  client!prikaz;
 WHERE Crane.num_reg = Obsled.num_reg;
   AND Obsled.num_obsl = Res_obsl.num_obsl;
   AND Obsled.num_prikaz = Prikaz.num_prikaz;
   AND Res_obsl.num_res = resNum;
 INTO ARRAY aSniczen
 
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

 
 
SELECT aSniczen[1] AS snig_gruz,;
  aSniczen[2] AS n_temp_sn,;
  aSniczen[3] AS v_temp_sn,;
  aSniczen[4] AS drugie_sn,;
  aSniczen[5] AS next_m_sn,;
  aSniczen[6] AS next_g_sn,;
  IIF(Obsled.ostat_res, STRSPACE("Да"), STRSPACE("Нет")) AS ostat_res,;
  txtsn1, txtsn2, valsn1, valsn2,;
;
IIF(act_xx.predsed  <>"Нет",STRSPACE(ALLTRIM(act_xx.predsed)),"")	AS predsed,;
IIF(act_xx.chlen1	<>"Нет",STRSPACE(ALLTRIM(act_xx.chlen1)),"")	AS chlen1,;
IIF(act_xx.chlen2	<>"Нет",STRSPACE(ALLTRIM(act_xx.chlen2)),"")	AS chlen2,;
IIF(act_xx.chlen3	<>"Нет",STRSPACE(ALLTRIM(act_xx.chlen3)),"")	AS chlen3,;
IIF(act_xx.chlen4	<>"Нет",STRSPACE(ALLTRIM(act_xx.chlen4)),"")	AS chlen4,;
;
 pr[1]	as	pr1,;
 pr[2]	as	pr2,;
 pr[3]	as	pr3,;
 pr[4]	as	pr4,;
 pr[5]	as	pr5,;
 pr[6]	as	pr6,;
 pr[7]	as	pr7,;
 pr[8]	as	pr8,;
 pr[9]	as	pr9,;
 pr[10]	as	pr10,;
 pr[11]	as	pr11,;
 pr[12]	as	pr12,;
 pr[13]	as	pr13,;
 pr[14]	as	pr14,;
 pr[15]	as	pr15;
;
 FROM	client!crane,;
 		client!res_obsl,;
 		client!obsled,;
		client!prikaz;
;
 WHERE	Crane.num_reg = Obsled.num_reg;
		AND Obsled.num_obsl = Res_obsl.num_obsl;
		AND Obsled.num_prikaz = Prikaz.num_prikaz;
		AND Res_obsl.num_res = resNum;
 INTO CURSOR act_4
 
 IF prnStatus = .T.
  REPORT FORM act_ob_4 TO PRINTER NOCONSOLE
 ELSE
  REPORT FORM act_ob_4 PREVIEW
*  REPORT FORM act_ob_4 TO PRINTER PROMPT NOCONSOLE
 ENDIF
 
RETURN