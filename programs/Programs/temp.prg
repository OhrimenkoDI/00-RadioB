st1=alltrim('со')
st2=st1

SELECT f.name,f.numfil,f.comment,f.filename,f.fulder; 
	FROM fileoff!filelist f;
where	(f.numcra = (2))and;
		(iif(empty(st1),.t.,at(lower(st1),lower(f.name))<>0) or;
 		 iif(empty(st2),.t.,at(lower(st2),lower(f.comment))<>0));
	ORDER BY 1 ASC;
	into cursor qwqw
*	INTO ARRAY this.ar
