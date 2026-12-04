* ===========================================================================
* test_sriinei.do  --  pruebas de sriinei que NO necesitan internet
*
* Ejecutar desde la carpeta raiz del repositorio:
*     do tests/test_sriinei.do
* Termina sin error si todas las pruebas pasan.
* ===========================================================================
clear all
* usar la version de sriinei de este repositorio, no una instalada
adopath ++ "`c(pwd)'"
cscript "sriinei: pruebas sin internet" adofile sriinei

local dir "`c(tmpdir)'/sriinei_test"
capture mkdir "`dir'"

* --- 1) tipo() invalido -> error 198 ---------------------------------------
rcof `"noisily sriinei, codigo(1) modulo(1) tipo(xls) destino("`dir'")"' == 198

* --- 2) falta una opcion obligatoria -> error 198 --------------------------
rcof `"noisily sriinei, codigo(1) modulo(1) tipo(stata)"' == 198

* --- 3) modulo ya descargado (existe el registro): se omite sin descargar --
tempname fh
file open `fh' using "`dir'/.sriinei_1-Modulo1_STATA.txt", write text replace
file write `fh' "prueba" _n
file close `fh'
rcof `"noisily sriinei, codigo(1) modulo(1) tipo(stata) destino("`dir'")"' == 0

* --- 4) con nounzip, se revisa el propio .zip --------------------------------
file open `fh' using "`dir'/1-Modulo1.zip", write text replace
file write `fh' "prueba" _n
file close `fh'
rcof `"noisily sriinei, codigo(1) modulo(1) tipo(csv) destino("`dir'") nounzip"' == 0

* --- 5) tipo() no distingue mayusculas -------------------------------------
rcof `"noisily sriinei, codigo(1) modulo(1) tipo(STATA) destino("`dir'")"' == 0

* limpieza
capture erase "`dir'/.sriinei_1-Modulo1_STATA.txt"
capture erase "`dir'/1-Modulo1.zip"
capture rmdir "`dir'"

di as result _n "Todas las pruebas pasaron."
