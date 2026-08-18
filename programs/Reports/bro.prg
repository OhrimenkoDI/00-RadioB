SELECT Prikaz.num_prikaz, Chlen.fio, Chlen_a.fio, Chlen_b.fio, Chlen_c.fio, Chlen_d.fio;
 FROM  client!prikaz,;
 		client!chlen,;
 		client!chlen Chlen_a,;
    	client!chlen Chlen_b,;
    	client!chlen Chlen_c,;
    	client!chlen Chlen_d;
   WHERE 		Prikaz.chlen_4 = Chlen_d.num_chlen ;
			AND Prikaz.chlen_3 = Chlen_c.num_chlen ;
			AND Prikaz.chlen_2 = Chlen_b.num_chlen ;
			AND Prikaz.chlen_1 = Chlen_a.num_chlen ;
			AND Chlen.num_chlen = Prikaz.main_chlen;
   INTO CURSOR tmp




return

DEFINE WINDOW output FROM 2,1 TO 13,75 CLOSE  FLOAT MINIMIZE GROW SHADOW ZOOM FONT "TimesNewRoman Cur" , 10

SELECT Obsled
BROWSE window output NOWAIT

SELECT Res_obsl
BROWSE window output NOWAIT

SELECT Doc
BROWSE window output NOWAIT

SELECT Sniczen
BROWSE window output NOWAIT

SELECT Defekt
BROWSE window output NOWAIT

SELECT Regim
BROWSE window output NOWAIT
