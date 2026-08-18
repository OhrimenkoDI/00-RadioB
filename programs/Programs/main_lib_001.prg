* удаляет нули в конце
FUNCTION rz()
PARAMETERS st
IF TYPE('st')<>'C'
RETURN st
ENDIF

IF right(st,1)='0'
	st=LEFT(st,LEN(st)-1)
ENDIF
IF right(st,1)='0'
	st=LEFT(st,LEN(st)-1)
ENDIF
IF right(st,1)='0'
	st=LEFT(st,LEN(st)-1)
ENDIF
IF right(st,1)=',' OR right(st,1)='.'
	st=LEFT(st,LEN(st)-1)
ENDIF
RETURN st


FUNCTION retdata()&&возвращает различные данные для указанного заключения
PARAMETERS Num_zakluh,p

LOCAL bo,ar[5]
*Num_zakluh=zakluh.Num_zak

* Наличее крана
bo = LOOKUP(zakluh.cr1,Num_zakluh,zakluh.Num_zak,'num_zak')
IF NOT bo
	RETURN '???'
ENDIF

* Рег крана
ar[1] = LOOKUP(zakluh.crane1,Num_zakluh,zakluh.Num_zak,'num_zak')

* Номер клиента
ar[2] = LOOKUP(crane.nom_client,ar[1],crane.num_reg,'num_reg')

* страховка
ar[3] = LOOKUP(client.strax,ar[2],client.nom_client,'nom_client')

* реестр
ar[4] = LOOKUP(client.reestr,ar[2],client.nom_client,'nom_client')

DO CASE
	CASE p=1
		RETURN regnotreg(ar[1])
	CASE p=2
		RETURN ar[3]
	CASE p=3
		RETURN ar[4]
	OTHERWISE '???'
ENDCASE

******************

FUNCTION normst() && Нормализует строку, убирает пробелы, -, " и прочие знаки
PARAMETERS p
DO CASE
	case type('p')='N' 
	  st=str(p)
	case type('p')='C' 
	  st=p
endcase
 st=LOWER(st)
 st=STRTRAN(st,'_','')
 st=STRTRAN(st,'/','')
 st=STRTRAN(st,'\','')
 st=STRTRAN(st,'(','')
 st=STRTRAN(st,')','')
 st=STRTRAN(st,'-','')
 st=STRTRAN(st,'+','')
 st=STRTRAN(st,'*','')
 st=STRTRAN(st,'"','')
 st=STRTRAN(st,"'",'')
 st=STRTRAN(st,' ','')
RETURN st


PROCEDURE ErrorHandler
PARAMETERS err,mes,mes1,lineNumber,ProgName,FileName
LOCAL st
SET TEXTMERGE TO pdir+"\error.lst" additive
\**********<<TRANSFORM(DATETIME())>>***********
\Номер ошибки: <<TRANSFORM(err)>>
\Описание ошибки: <<mes>>
\Локализация ошибки:
\	оператор: <<mes1>>
\	номер строки: <<lineNumber>>
\	имя программы: <<ProgName>>
\	имя файла: <<FileName>>
\*******************************
FCLOSE(_text)

ch=chr(13)+chr(10)

st='В программе обнаружена ошибка, сообщите администратору программы.'+ch
st=st+'Номер ошибки: '+TRANSFORM(err)+ch
st=st+'Описание ошибки: '+mes+ch
st=st+'Локализация ошибки:'+ch
st=st+'	оператор: '+mes1+ch
st=st+'	номер строки: '+TRANSFORM(lineNumber)+ch
st=st+'	имя программы: '+ProgName+ch
st=st+'	имя файла: '+FileName+ch
MESSAGEBOX(st)



ENDPROC


function fexit()
     CLEAR EVENTS 
       CLEAR ALL
   QUIT 
return

FUNCTION msg
parameters st
if empty(st)
 st=""
endif
RETURN MESSAGEBOX(st,0+64,'Каны')

FUNCTION sp254
parameters st
st=left(st+space(254),254)
RETURN st


function regnotreg
parameters st
if empty(st)
 return st
endif
st=alltrim(st)
 if (at('зав',st)=0)and(at('инв',st)=0)
   st=' рег. № '+st
 else
   st=' '+st  
 endif
return st


function typecr
parameters tcr,stcr
DO CASE
	CASE (tcr=17)
		Return ''+alltrim(stcr)
	CASE (tcr>=1)and(tcr<=13)
		Return 'кран '+alltrim(stcr)
	CASE (tcr=14)
		Return 'кран на '+alltrim(stcr)
	CASE (tcr>=15)and(tcr<=21)
		Return 'кран '+alltrim(stcr)
	CASE (tcr>=22)and(tcr<=27)
		Return ''+alltrim(stcr)
	OTHERWISE
		Return 'кран '+alltrim(stcr)
ENDCASE

FUNCTION konk
PARAMETERS tup
DO CASE
	CASE (tup=18) or (tup=17) or (tup=24)
		return ' '
	OTHERWISE
		Return ' кран '
ENDCASE
return

FUNCTION fzakl2
PARAMETERS zzz
DO CASE
	CASE zzz=1
		RETURN 'исправном состоянии'
	CASE zzz=2
		RETURN 'работоспособном  состоянии'
	CASE zzz=3
		RETURN 'неработоспособном  состоянии'
	CASE zzz=4
		RETURN 'неисправном  состоянии'
ENDCASE
ENDFUN

FUNCTION rs
RETURN SPACE(254)
*'          '


*---------------------------------------------------
*	Функция добавления пробелов между буквами
*---------------------------------------------------
FUNCTION STRSPACE
	PARAMETERS sText
	
	IF EMPTY(sText)
	 RETURN ""
	ENDIF
	
	sText0 = ALLTRIM(sText)
	iLen = LEN(sText0)
	sNewText = ""
	i = 1
	DO WHILE i<=iLen
		sNewText = sNewText + SUBSTR(sText0,i,1) + chr(32)
		i = i + 1
	ENDDO
RETURN sNewText


*---------------------------------------------------
*	Функция преобразования int в string c добавлением
*	знака плюс и пробелов между буквами
*---------------------------------------------------
FUNCTION STRPLUS
PARAMETERS iNum
LOCAL sText
DO CASE
	CASE iNum>0
		sText = "+ " + STRSPACE(STR(iNum))
	CASE iNum<0
		sText = STRSPACE(STR(iNum))
	OTHERWISE
		sText = "± 0"
ENDCASE
RETURN sText

*---------------------------------------------------
*	Функция открытия таблицы
*---------------------------------------------------
FUNCTION OpenTable
	PARAMETERS cName
  	
	IF !USED(cName)
	 USE &cName SHARED IN 0
	 SELECT &cName
	ELSE
	 SELECT &cName
	ENDIF

ENDFUNC

*---------------------------------------------------
*	Функция открытия новой таблицы
*---------------------------------------------------
FUNCTION OpenNewTable
	PARAMETERS cName
  	
	IF !USED(cName)
	 USE &cName IN 0 SHARED
	 SELECT &cName
	ELSE
	 SELECT &cName
	ENDIF

ENDFUNC

*---------------------------------------------------
*	Функция закрытия таблицы
*---------------------------------------------------
FUNCTION CloseTable
	PARAMETERS cName
  	
	IF USED(cName)
	 SELECT &cName
	 USE
	ENDIF
	
ENDFUNC


*---------------------------------------------------
*	Функция преобразования int в string c добавлением
*	знака плюс
*---------------------------------------------------
FUNCTION STR_PLUS
	PARAMETERS iNum
  	
  	LOCAL sText
  	IF iNum>0
  	 sText = "+" + STR(iNum)
  	ELSE
  	 IF iNum<0
  	  sText = STR(iNum)
  	 ELSE
  	  sText = "0"
  	 ENDIF
  	ENDIF
  	
RETURN sText

*---------------------------------------------------
*	Функция возвращает месяц и год в текстовой форме 
*	(на русском) по номеру месяца и года
*---------------------------------------------------
FUNCTION STR_DATE
PARAMETERS nMonth, nYear
 DECLARE strMonth[12]
 strMonth[1] = "январь" 
 strMonth[2] = "февраль"
 strMonth[3] = "март"
 strMonth[4] = "апрел"  
 strMonth[5] = "май" 
 strMonth[6] = "июнь"   
 strMonth[7] = "июль"  
 strMonth[8] = "август"   
 strMonth[9] = "сентябрь"   
 strMonth[10] = "октябрь"    
 strMonth[11] = "ноябрь"    
 strMonth[12] = "декабрь"
 str_month = ""
 str_year = ""    
 IF nMonth>=1 AND nMonth<=12
  str_month = strMonth[nMonth] + " "
 ENDIF
 IF nYear>=1
  str_year = ALLTRIM(STR(nYear)) + " г."
 ENDIF
 str_date = str_month + str_year
 RETURN str_date













*---------------------------------------------------
FUNCTION STR_day
PARAMETERS dDate
DO CASE
	CASE TYPE("dDate")="D"
		nMonth = MONTH(dDate)
	CASE TYPE("dDate")="N"
		nMonth = dDate
	OTHERWISE
		nMonth = 1
ENDCASE

IF (nMonth<1) OR (nMonth>12)
	return ""
ENDIF

 DECLARE strMonth[12]
 strMonth[1] = "январь" 
 strMonth[2] = "февраль"
 strMonth[3] = "март"
 strMonth[4] = "апрель"  
 strMonth[5] = "май" 
 strMonth[6] = "июнь"   
 strMonth[7] = "июль"  
 strMonth[8] = "август"   
 strMonth[9] = "сентябрь"   
 strMonth[10] = "октябрь"    
 strMonth[11] = "ноябрь"    
 strMonth[12] = "декабрь"

 RETURN strMonth[nMonth]
 
*---------------------------------------------------
 
*---------------------------------------------------
*	Функция возвращает месяц в родительном падеже 
*	в текстовой форме (на русском) по номеру месяца
*--------------------------------------------------- 
FUNCTION CMonthRus
PARAMETERS dDate
DO CASE
	CASE TYPE("dDate")="D"
		nMonth = MONTH(dDate)
	CASE TYPE("dDate")="N"
		nMonth = dDate
	OTHERWISE
		nMonth = 1
ENDCASE

IF (nMonth<1) OR (nMonth>12)
	return ""
ENDIF

 DECLARE strMonth[12]
 strMonth[1] = "января" 
 strMonth[2] = "февраля"
 strMonth[3] = "марта"
 strMonth[4] = "апреля"  
 strMonth[5] = "мая" 
 strMonth[6] = "июня"   
 strMonth[7] = "июля"  
 strMonth[8] = "августа"   
 strMonth[9] = "сентября"   
 strMonth[10] = "октября"    
 strMonth[11] = "ноября"    
 strMonth[12] = "декабря"    
 
 RETURN strMonth[nMonth]
 

*-----------------------------------------------------------------------------
*	Функция возвращает макс. № результатов обследования крана + 1
*	и записывает новый макс. № результатов обследования крана в Client!Max_num
*----------------------------------------------------------------------------- 
FUNCTION add_res_ob
local num(1)
SELECT Max_num.max_res_ob;
	FROM Client!Max_num;
	INTO ARRAY num
num(1) = num(1) + 1
UPDATE Client!Max_num;
	SET max_res_ob=num
RETURN num(1)


**************** Функция очищает все до первой кавычки и все после последней кавычки
	Function del_kav
		lparameters st
		IF PARAMETER()<>1 OR type("st")<>"C" OR AT('"',st)=0 or RAT('"',st)=0 or AT('"',st)=RAT('"',st)
			RETURN st
		ENDIF
		RETURN alltrim(substr(st,AT('"',st)+1,RAT('"',st)-AT('"',st)-1))+'                                '

**************** Функция очищает все до первой кавычки и все после последней кавычки


******************************************************************************************
******    Функция разбавает строчку на строки заданной длинны и возвращает нужную	******
******************************************************************************************
Function slog
parameters dlinst,nomst,strr,test

Local ARRAY stroc[100]
Local n,i
	
FOR i=1 To 100
 stroc[i]=""
ENDFOR

i=0
strr=alltrim(strr)+' '

DO WHILE len(strr)>0
i=i+1

DO CASE 
	CASE (AT("-",LEFT(strr,dlinst))<>0) OR (AT(" ",LEFT(strr,dlinst+1))<>0)
		IF  RAT("-",LEFT(strr,dlinst))>RAT(" ",LEFT(strr,dlinst+1))
			n=RAT("-",LEFT(strr,dlinst))
		ELSE
			n=RAT(" ",LEFT(strr,dlinst+1))
		ENDIF
OTHERWISE
		n=dlinst
ENDCASE		

stroc[i]=alltrim(LEFT(strr,n))
strr=LTRIM(SUBSTR(strr,n+1))

ENDDO


RETURN stroc[nomst]
******************************************************************************************
******    Функция разбавает строчку на строки заданной длинны и возвращает нужную	******
******************************************************************************************
