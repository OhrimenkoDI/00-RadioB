 DO act3 WITH 6979, .F.

*----------------------------------------------------------------------------------
*	Подрограмма запроса и вывода 3-го листа акта
*----------------------------------------------------------------------------------

PROCEDURE act3
PARAMETERS resNum, prnStatus
*messagebox(str(resNum))

SELECT r.*,c.num_reg,c.num_type_cr as num_type_cr;
	FROM client!Res_obsl r, client!obsled o, client!crane c;
	WHERE	r.num_res = resNum ;
		AND r.num_obsl = o.num_obsl;
		AND o.num_reg = c.num_reg;
	INTO CURSOR tmp1

SELECT tmp1.num_type_cr,;
  'Исполнение - '+alltrim(tmp1.isp)+', длина стрелы - '+alltrim(tmp1.dlin)+;
  ', грузоподъемность - '+alltrim(tmp1.gruz)+'.' as for_sk_only,;
	STRSPACE(tmp1.ob_sost) AS ob_sost,;
  STRSPACE(CHRTRAN(STR(tmp1.kol_defect	,2), ' ', '0')) AS kol_defect,;
  STRSPACE(CHRTRAN(STR(tmp1.kol_nemedl	,2), ' ', '0')) AS kol_nemedl,;
  STRSPACE(CHRTRAN(STR(tmp1.kol_mesjac	,2), ' ', '0')) AS kol_mesjac,;
  STRSPACE(CHRTRAN(STR(tmp1.kol_to		,2), ' ', '0')) AS kol_to,;
  STRSPACE(CHRTRAN(STR(tmp1.kol_ustr	,2), ' ', '0')) AS kol_ustr,;
  STRSPACE(STR(tmp1.mas_stat_g, 6, 3)) AS mas_stat_g,;
  STRSPACE(STR(tmp1.mas_stat_v, 6, 3)) AS mas_stat_v,;
  STRSPACE(STR(tmp1.mas_din_g, 6, 3)) AS mas_din_g,;
  STRSPACE(STR(tmp1.mas_din_v, 6, 3)) AS mas_din_v,;
  IIF(tmp1.zakl_sost = 1 AND !EMPTY(tmp1.next_data), STRSPACE(STR(YEAR(tmp1.next_data))), "") AS next_god,;
  IIF(tmp1.zakl_sost = 1 AND !EMPTY(tmp1.next_data), STRSPACE(STR_day(tmp1.next_data)), "") AS next_mes,;
  IIF(tmp1.zakl_sost = 2, "+", "") AS remont,;
  IIF(tmp1.zakl_sost = 3, "+", "") AS spisanie;
 FROM tmp1;
 INTO CURSOR act_3

 IF prnStatus = .T.
  REPORT FORM act_ob_3 TO PRINTER NOCONSOLE
 ELSE
  REPORT FORM act_ob_3 PREVIEW
*  REPORT FORM act_ob_3 TO PRINTER PROMPT NOCONSOLE
 ENDIF

SELECT tmp1
USE

RETURN