 DO ras_res WITH 3646

*-----------------------------------------------------------------------------------
*	Подрограмма запроса и вывода оценки остаточного ресурса							
*-----------------------------------------------------------------------------------

PROCEDURE ras_res
PARAMETERS obslNum, prnStatus
* Возврат каретки Использовать &ch
	ch="+chr(13)+chr(10)+"
str=''
sp=13

SELECT Obsled.t_god,;
	Obsled.cikl_sut,;
	Obsled.q_0,;
	Obsled.q_025,;
	Obsled.q_05,;
 	100.0-(Obsled.q_0+Obsled.q_025+Obsled.q_05) AS q_075,;
	crane.srok_slug,;
	crane.num_regim,;
	Std_reg.regim,;
	Crane.god_vvoda,;
	crane.num_reg AS num_regcrane,;
	crane.num_type_cr AS num_type_cr,;
	year(Obsled.data_obsl)-Crane.god_vvoda AS srok_exp;
  FROM client!crane, client!obsled, client!Std_reg;
 WHERE	Crane.num_reg = Obsled.num_reg;
		AND Obsled.num_obsl = obslNum;
		AND Std_reg.Num_regim = crane.num_regim;
 INTO CURSOR tm1

num_reg=tm1.num_regim

if (num_reg=13)or(num_reg=14)or(num_reg>23)
 messagebox('Задайте режим работы крана!')
 return .F.
endif

if num_reg=9
num_reg=2
endif

if num_reg=10
num_reg=5
endif

if num_reg=11
num_reg=7
endif

if num_reg=12
num_reg=8
ENDIF

if (num_reg>=1) and (num_reg<=8)
num_reg=num_reg+14                 && Паспортный режим работы крана
ENDIF


vKpas =num_reg-14        && Паспортный режим работы крана

do case
	case vKpas>=1 and vKpas<=2 
		vKrrr=3
	case vKpas=3
		vKrrr=5
	case vKpas>=4 and vKpas<=5
		vKrrr=7
	case vKpas>=6 and vKpas<=7
		vKrrr=8
	case vKpas>=8
		vKrrr=9
endcase

if tm1.god_vvoda<1870
 messagebox('Задайте год ввода крана в эксплуатацию!')
 return .F.
endif

vCf = tm1.srok_exp*tm1.t_god*tm1.cikl_sut
vCfs=" = "+ALLTRIM(STR(tm1.srok_exp))+" x "+ALLTRIM(STR(tm1.t_god))+;
   " x "+ALLTRIM(STR(tm1.cikl_sut))+" = "+ALLTRIM(STR(vCf))

vT=(0.00195 * tm1.q_0 + 0.05273 * tm1.q_025 + 0.24414 * tm1.q_05 + 0.66992 * tm1.q_075) / 100.0
vTs="T = 0,00195 x "+ALLTRIM(STR(tm1.q_0/100,5,2))+;
   "  + 0,05273 x "+ALLTRIM(STR(tm1.q_025/100,5,2))+;
   "  + 0,24414 x "+ALLTRIM(STR(tm1.q_05/100,5,2))+;
   "  + 0,66992 x "+ALLTRIM(STR(tm1.q_075/100,5,2))+;
   "  = "+ALLTRIM(STR(vT,8,6))

* Клас нагружения в зависимости от Коэф. распределения нагрузок
vQ =klass_nagr(vT,.T.)
vQs=klass_nagr(vT,.F.)

* Хер знает какой расчет класса использования в зависимости от
* класса нагружения и некоторого коэф. vKrrr который тоже
* х. знает как зависит от режима работы
vCpas=vKrrr-vQ+2
if vCpas>9
vCpas=9

ENDIF

* Максимальное число циклов при заданном классе использования
vCpas=isp_to_sikl(vCpas)

regim_rabot = ""
cikl = 0
T = 0
DO GR_REG WITH tm1.srok_slug, tm1.t_god, tm1.cikl_sut, tm1.q_0, tm1.q_025,;
			  tm1.q_05, tm1.q_075, regim_rabot, cikl, T
vKnorm=Regtmp.gr_reg

DO GR_REG WITH tm1.srok_exp, tm1.t_god, tm1.cikl_sut, tm1.q_0, tm1.q_025,;
			  tm1.q_05, tm1.q_075, regim_rabot, cikl, T
vKfakt=Regtmp.gr_reg

DIMENSION mstr[14]

vKnorm=ktoa(vKnorm)
vKfakt=ktoa(vKfakt)
vsvKrrr=alltrim(str(vKrrr))+'K'
vsvKrrr=ktoa(vsvKrrr)

vsKpas='A'+alltrim(str(vKpas))   && Паспортный режим работы крана по ИСО

vMaxCikl=MAX_cikl(vsKpas,vQs)

vResurs  = vMaxCikl - vcf
vsResurs = 	ALLTRIM(STR(vMaxCikl ))+ " - "+ALLTRIM(STR(vcf))+;
   			" = " + ALLTRIM(STR(vResurs))+ " циклов."


*mstr[1]='Приложение к Заключению экспертизы'&ch'Промышленной безопасности'&ch'На грузоподъемный кран. Рег. №'+alltrim(tm1.num_regcrane)
mstr[1]='Оценка остаточного ресурса крана'+regnotreg(tm1.num_regcrane)
*********************************************************************************
*'1. Согласно справке о характере работы крана режим работы на базе нормативного срока службы - '
mstr[2]='1. Согласно расчету по данным справки владельца о характере работы крана (см. Приложение 3), режим крана на базе нормативного срока службы - '+;
alltrim(vKnorm)+' . Паспортный режим работы крана - '+alltrim(tm1.regim)+'.'
********************************************************************************
mstr[3]='2. Оцениваем фактическую группу классификации (режима) по ИСО 4301/1.'+;
''&ch'     Полное число циклов работы крана за весь срок службы эксплуатации (с '+alltrim(str(tm1.god_vvoda))+'г.):'
*********************************************************************************
mstr[4]='C = N1*N2*N3'+vCfs+','
*********************************************************************************
mstr[5]='где: 	N1 = '+ALLTRIM(STR(tm1.srok_exp))+' - полный срок службы крана, лет;'&ch space(sp)+'N2 = '+ALLTRIM(STR(tm1.t_god))+' - количество суток работы крана за год;'&ch space(sp)+'N3 = '+ALLTRIM(STR(tm1.cikl_sut))+' - количество циклов работы крана в сутки;'
*********************************************************************************
mstr[6]=vCfs
*********************************************************************************
mstr[7]='По ИСО 4301/1 рассчитанное количество циклов соответствует классу использования '+klass_isp(vCf)+'.'&ch;
     'Режим нагружения согласно расчету по данным справки владельца (см.     Приложение 3) - '+Klass_Nagr(vT)+'.'
*********************************************************************************
*mstr[8]='*) В расчете группы режима работы используются обозначения ИСО 4301/1, поскольку в паспортах кранов, отработавших нормативный срок, режим работы указывается по ГОСТ, а не по ИСО 4301/1.'
mstr[8]=''

mstr[11]='В соответствии с таблицей 3 ИСО 4301/1 при классе использования '+klass_isp(vCf)+' и режиме нагружения '+Klass_Nagr(vT)+' фактическая группа режима крана - '+alltrim(vKfakt)+'.'


IF (tm1.num_type_cr=1) or (tm1.num_type_cr=2)
  if vCpas>=vCf
*	mstr[9]='3. В связи с не достижением расчетной группой классификации граничных значений согласно табл.1 Приложения 35 РД10-112-5-97 ('+vsvKrrr+') проверка несущих элементов на сопротивление усталости не требуется.'
	mstr[9]='3. В связи с не достижением расчетной группой классификации граничных значений, проверка несущих элементов на сопротивление усталости не требуется.'
*	mstr[10]='Вывод: в соответствии с п.3.13.3 Рд10-112-5-97 расчетная оценка остаточного ресурса не требуется, и кран может быть допущен к эксплуатации до следующего обследования.'
	mstr[10]='Вывод: расчетная оценка остаточного ресурса не требуется, и кран может быть допущен к эксплуатации до следующего обследования.'
  else
*	mstr[9]='3. В связи с достижением расчетной группой классификации граничных значений согласно табл.1 Приложения 35 РД10-112-5-97, требуется оценка остаточного ресурса крана с проверкой несущих элементов на сопротивление усталости.'
	mstr[9]='3. В связи с достижением расчетной группой классификации граничных значений, требуется оценка остаточного ресурса крана с проверкой несущих элементов на сопротивление усталости.'
*	mstr[10]='Вывод: в соответствии с п.3.13.3 Рд10-112-5-97 требуется расчетная оценка остаточного ресурса.'
	mstr[10]='Вывод: требуется расчетная оценка остаточного ресурса.'
    messagebox('Внимание, требуется расчет ресурса !!!')
  ENDIF
ELSE
  if vResurs >=0
	mstr[9]='3. Максимальное количество циклов нагружения для группы режима крана '+;
	    vsKpas+' составляет '+ALLTRIM(STR(vMaxCikl ))+' при классе использования '+;
	    klass_isp(vCf)+', следовательно, остаточный ресурс основных '+;
	    'металлоконструкций крана составляет:'&ch'       '+vsResurs
	mstr[10]='Вывод: расчетная оценка ресурса не требуется, кран может быть допущен к эксплуатации до следующего обследования.'
  else
	mstr[9]='3. Максимальное количество циклов нагружения для группы режима крана '+;
	    vsKpas+' составляет '+ALLTRIM(STR(vMaxCikl ))+' при классе использования '+;
	    klass_isp(vCf)+', следовательно, остаточный ресурс основных '+;
	    'металлоконструкций крана составляет:'&ch'       '+vsResurs
	mstr[10]='Вывод: требуется оценка ресурса, кран неможет быть допущен к эксплуатации до следующего обследования.'
    messagebox('Внимание, требуется расчет ресурса !!!')
  ENDIF
ENDIF




*!*	clear
*!*	? mstr[1]
*!*	? mstr[2]
*!*	? mstr[3]
*!*	? mstr[4]
*? mstr[5]
*? mstr[6]
*!*	? mstr[7]
*!*	? mstr[8]
*!*	? mstr[9]
*!*	? mstr[10]
*!*	? mstr[11]
*!*	? mstr[12]

CREATE CURSOR rep(;
dmos01 m,;
dmos02 m,;
dmos03 m,;
dmos04 m,;
dmos05 m,;
dmos06 m,;
dmos07 m,;
dmos08 m,;
dmos09 m,;
dmos10 m,;
dmos11 m,;
dmos12 m)

INSERT INTO rep FROM ARRAY mstr
select rep

REPORT FORM resurs PREVIEW
*REPORT FORM resurs TO PRINTER PROMPT NOCONSOLE

return
*********************************************
**********************************************

vC = tm1.srok_slug*tm1.t_god*tm1.cikl_sut
vCs="C = "+ALLTRIM(STR(tm1.srok_slug))+" x "+ALLTRIM(STR(tm1.t_god))+;
   " x "+ALLTRIM(STR(tm1.cikl_sut))+" = "+ALLTRIM(STR(vC))
clear
? vC,vCS

vCf = tm1.srok_exp*tm1.t_god*tm1.cikl_sut
vCfs="C = "+ALLTRIM(STR(tm1.srok_exp))+" x "+ALLTRIM(STR(tm1.t_god))+;
   " x "+ALLTRIM(STR(tm1.cikl_sut))+" = "+ALLTRIM(STR(vCf))
? vCf,vCfs

vCspas='C'+str(vCpas,1)

? vKpas
? vQ
? vCpas
? vC
? vCf


return

 
function klass_isp()
PARAMETERS a,t
DO CASE
	CASE a<1.60e4
		b=0
		bs='U0'
	CASE a<3.20e4
		b=1
		bs='U1'
	CASE a<6.30e4
		b=2
		bs='U2'
	CASE a<1.25e5
		b=3
		bs='U3'
	CASE a<2.50e5
		b=4
		bs='U4'
	CASE a<5.00e5
		b=5
		bs='U5'
	CASE a<1.00e6
		b=6
		bs='U6'
	CASE a<2.00e6
		b=7
		bs='U7'
	CASE a<4.00e6
		b=8
		bs='U8'
	OTHERWISE
		b=9	
		bs='U9'
ENDCASE
do case 
	CASE t
		return b
	OTHERWISE
		return bs	
ENDCASE
return


function Klass_Nagr()
PARAMETERS a,t
DO CASE
	CASE a<0.125
		b=1
		bs='Q1'
	CASE a<0.250
		b=2
		bs='Q2'
	CASE a<0.500
		b=3
		bs='Q3'
	OTHERWISE
		b=4
		bs='Q4'
ENDCASE
do case 
	CASE t
		return b
	OTHERWISE
		return bs	
ENDCASE
return

function isp_to_sikl()
PARAMETERS a
DO CASE
	CASE a=0
		return 1.6e4
	CASE a=1
		return 3.2e4
	CASE a=2
		return 6.3e4
	CASE a=3
		return 1.25e5
	CASE a=4
		return 2.5e5
	CASE a=5
		return 5e5
	CASE a=6
		return 1e6
	CASE a=7
		return 2e6
	CASE a=8
		return 4e6
	OTHERWISE
		return 1e100
ENDCASE


RETURN



*---------------------------------------------------
*	Процедура расчета максимального числа цыклов для
* заданного режима работы и класса использования      
*---------------------------------------------------
function MAX_cikl
	PARAMETERS n_sKpas,n_Qs

	SELECT class_is.cikl_max;
	 FROM client!class_is, client!grup_reg;
	 WHERE grup_reg.q = n_Qs;
	   AND grup_reg.gr_reg = n_sKpas;
	   AND class_is.c = grup_reg.c;
	 INTO ARRAY cikl_max

RETURN cikl_max[1]


