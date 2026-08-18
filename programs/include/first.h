* Включаемый файл для основного класса приложения FIRST.H
*-- (c) Edward Tomberg, Yuri Tomberg, INTEX Ltd. 1996 - 1997

#INCLUDE "FOXPRO.H"
#INCLUDE "STRINGS.H"
#INCLUDE "ELEMENTS.H"

#DEFINE qqq datetime()

*-- Библиотеки визуальных классов VCX:
#DEFINE CLASS_LIBS_LOC  "EDCOMMON.VCX"
*-- Файл подсказки
#DEFINE HELP_FILE_LOC "MYHELP.HLP"
*-- Файл инициализации
#DEFINE INI_FILE_LOC  "MAIN.INI"
*-- Процедурный файл 
#DEFINE PROC_FILE_LOC "UTILITY.PRG"

#DEFINE CRLF  CHR(13) + CHR(10)
#DEFINE CR    CHR(13)
#DEFINE TAB    CHR(9)
#DEFINE AERRORARRAY  7

*-- Константы для установки среды
#DEFINE DATE_LOC         "GERMAN"
#DEFINE FIRST_DAY_OF_WEEK_LOC    2
#DEFINE FIRST_WEEK_LOC    1
#DEFINE HOURS_LOC    24
#DEFINE POINT_SYMBOL_LOC    "."
#DEFINE SEPARATOR_LOC    " "
#DEFINE CURRENCY_LOC  "руб." 

*-- Данные константы используются для
*-- индикации статуса текущего файла (таблицы)
#DEFINE FILE_OK    0
#DEFINE FILE_BOF  1
#DEFINE FILE_EOF  2
#DEFINE FILE_CANCEL  3

*-- Константы для идентификации триггера, давшего сбой
*-- используют пятый элемент массива AERROR(), так же как
*-- для ссылки на соответствующий элемент в массиве aErrorMsg[]
*-- сообщений об ошибках
#DEFINE INSERTTRIG  1
#DEFINE UPDATETRIG  2
#DEFINE DELETETRIG  3

*-- Константы для чтения системной регистраци
#DEFINE HKEY_LOCAL_MACHINE      -2147483646  
#DEFINE KEY_SHARED_TOOLS_LOCATION  "Software\Microsoft\Shared Tools Location"
#DEFINE KEY_NTCURRENTVERSION    "Software\Microsoft\Windows NT\CurrentVersion"
#DEFINE KEY_WIN4CURRENTVERSION    "Software\Microsoft\Windows\CurrentVersion"
#DEFINE KEY_QUERY_VALUE        1
#DEFINE ERROR_SUCCESS        0

