* a="перегрузка штучныqх грузов и применение метода конечных элементов в теории"
* d=20

? slog(d,1,a),len(slog(d,1,a))
? slog(d,2,a),len(slog(d,2,a))
? slog(d,3,a),len(slog(d,3,a))
? slog(d,4,a),len(slog(d,4,a))
? slog(d,5,a),len(slog(d,5,a))
? slog(d,6,a),len(slog(d,6,a))
? slog(d,7,a),len(slog(d,7,a))
? slog(d,8,a),len(slog(d,8,a))
? slog(d,9,a),len(slog(d,9,a))

Function slog
parameters dlinst,nomst,strr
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