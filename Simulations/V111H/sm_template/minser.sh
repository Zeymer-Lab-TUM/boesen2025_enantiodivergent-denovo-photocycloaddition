c=3
e=2
while [ $c -le 9 ]
do
echo mdwat"$c".in...
$AMBERHOME/bin/pmemd.cuda -O -i mdwat"$c".in -c eq"$e".rst -p ../ABLE_E116SCS_V111H_0129_salts.prmtop -o eq"$c".out -r eq"$c".rst -ref eq"$e".rst
	c=`expr $c + 1`
	e=`expr $e + 1`
echo done
done
