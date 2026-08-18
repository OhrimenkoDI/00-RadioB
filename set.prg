PARAMETER deb
SET DATE TO GERMAN
SET CENTURY ON
SET DELETED ON
SET SAFETY OFF
SET EXACT OFF
SET EXCLUSIVE OFF
SET TALK OFF
set POINT to ',' 
SET ENGINEBEHAVIOR 70


*****************************
*SET EXCLUSIVE ON
*!*	SET DELETE OFF
************************
PUBLIC pdir,pdirfile

pdirfile=tpath()+'\data\file'
pdir=tpath()

p=tpath()


IF !deb
*   Отладка *
clear
? 'Отладка Crane'
ENDIF

? tpath()

SET DEFAULT TO p+''

SET PROCEDURE TO 'PROGRAMS\PROGRAMS\Main_lib_001.prg'

ON SHUTDOWN fexit()
SET TEXTMERGE ON
ON ERROR do ErrorHandler with ERROR(),MESSAGE(),MESSAGE(1),LINENO(),PROGRAM(),SYS(16)


s=	p+"\programs\Forms;"+;
	p+"\data;"+;
	p+"\data\client;"+;
	p+"\programs\Bitmaps;"+;
	p+"\programs\Reports;"+;
	p+"\programs\include;"+;
	p+"\programs\programs;"+;
	p+"\DATA\datafile;"
	
*? s

SET PATH TO s+""
OPEN DATABASE p+"\DATA\datafile\fileoff.dbc"
UPDATE fileoff!const SET filedir = lower(p)+'\fileoff' WHERE .T.
OPEN DATABASE p+"\data\RadioB.dbc"

*? p+"\data\client\client.dbc"

DECLARE STRING micon 		IN 'fileoff.dll' STRING
DECLARE integer runshell 	IN 'fileoff.dll' STRING
DECLARE STRING oldfilename 	IN 'fileoff.dll'
DECLARE STRING filecpy  	IN 'fileoff.dll' STRING,STRING
DECLARE integer CopyDir		IN 'fileoff.dll' STRING,STRING
DECLARE integer DelDir		IN 'fileoff.dll' STRING
DECLARE STRING getdocumpath IN 'fileoff.dll'



CD getdocumpath()



function tpath()
*RETURN '\\kushnareva\Intech\crane'
return left(sys(16,0),rat('\',sys(16,0))-1)