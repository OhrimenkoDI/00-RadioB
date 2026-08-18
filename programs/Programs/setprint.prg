clear
basedir="d:\docum\2007-odi\programs\intech\crane\programs\reports\"
n=0
CLOSE TABLES all

DO setdef WITH "act_isp.frx"
DO setdef WITH "act_ob_1.frx"
DO setdef WITH "act_ob_2.frx"
DO setdef WITH "act_ob_3.frx"
DO setdef WITH "act_ob_4.frx"
DO setdef WITH "nadzor.frx"
DO setdef WITH "predlog.frx"
DO setdef WITH "prikaz.frx"
DO setdef WITH "reg-obl.frx"
DO setdef WITH "reg-spb.frx"
DO setdef WITH "regim.frx"
DO setdef WITH "reshen.frx"
DO setdef WITH "resurs.frx"
DO setdef WITH "v_defekt.frx"
DO setdef WITH "v_pasp.frx"
DO setdef WITH "zakl_1.frx"
DO setdef WITH "zakl_1.frx"
DO setdef WITH "zakl_2.frx"
DO setdef WITH "zakl_3.frx"
DO setdef WITH "zakl_4.frx"


PROCEDURE setdef
PARAMETERS rep
  rep=basedir+rep
  n=n+1
  ? n,rep
  USE &rep IN 0
  LOCATE FOR Objtype = 1 AND Objcode = 53
  REPLACE Expr WITH ""
  REPLACE Tag2 WITH ""
  REPLACE Tag WITH ""
  use

RETURN

