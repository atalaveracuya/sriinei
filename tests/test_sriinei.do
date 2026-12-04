* ===========================================================================
* test_sriinei.do  --  pruebas de sriinei que NO necesitan internet
*
* Ejecutar desde la carpeta raiz del repositorio:
*     do tests/test_sriinei.do
* Termina sin error si todas las pruebas pasan.
* ===========================================================================
clear all
* usar la version de sriinei de este repositorio, no una instalada
capture confirm file "sriinei.ado"
if _rc {
    di as error "Ejecute este do-file desde la carpeta raiz del repositorio:"
    di as error `"  cd "ruta/a/sriinei"  y luego  do tests/test_sriinei.do"'
    di as error "Carpeta actual: `c(pwd)'"
    exit 601
}
adopath ++ "`c(pwd)'"
cscript "sriinei: pruebas sin internet" adofile sriinei

* confirmar que se esta probando la version del repositorio
quietly findfile sriinei.ado
local usado "`r(fn)'"
mata: st_local("esperado", pathjoin(st_global("c(pwd)"), "sriinei.ado"))
foreach x in usado esperado {
    local `x' = subinstr(lower("``x''"), char(92), "/", .)
    local `x' = subinstr("``x''", "//", "/", .)
}
if "`usado'" != "`esperado'" {
    di as error "Se esta usando `usado'"
    di as error "en vez de `esperado'."
    exit 459
}

local dir "`c(tmpdir)'/sriinei_test"
capture mkdir "`dir'"

* Registro falso de "ya descargado" para COD-ModuloN y formato
capture program drop marca_falsa
program define marca_falsa
    args carpeta archivo tipo
    tempname fh
    file open `fh' using "`carpeta'/.sriinei_`archivo'_`tipo'.txt", ///
        write text replace
    file write `fh' "prueba" _n
    file close `fh'
end

* --- 1) tipo() invalido -> error 198 ---------------------------------------
rcof `"noisily sriinei, codencuesta(1) modulo(1) tipo(xls) destino("`dir'")"' == 198
rcof `"noisily sriinei, codencuesta(1) modulo(1) tipo(stata xls) destino("`dir'")"' == 198
rcof `"noisily sriinei, codencuesta(1) modulo(1) tipo(xls stata) destino("`dir'")"' == 198

* --- 2) falta una opcion obligatoria o modulo() invalido -> 198/121 --------
rcof `"noisily sriinei, codencuesta(1) modulo(1) tipo(stata)"' == 198
rcof `"noisily sriinei, codencuesta(1) modulo(abc) tipo(stata) destino("`dir'")"' == 121

* --- 2b) codencuesta(): falta, abreviada, o junto con codigo() -------------
rcof `"noisily sriinei, modulo(1) tipo(stata) destino("`dir'")"' == 198
rcof `"noisily sriinei, codencuesta(1) codigo(1) modulo(1) tipo(stata) destino("`dir'")"' == 198
rcof `"noisily sriinei, codencuesta(0) modulo(1) tipo(stata) destino("`dir'")"' == 198

* --- 3) nounzip no se combina con convertir/unicode -> 198 -----------------
rcof `"noisily sriinei, codencuesta(1) modulo(1) tipo(spss) destino("`dir'") nounzip convertir"' == 198

* --- 4) modulo ya descargado: se omite sin descargar ------------------------
marca_falsa "`dir'" "1-Modulo1" "STATA"
sriinei, codencuesta(1) modulo(1) tipo(stata) destino("`dir'")
assert r(N_omitidos) == 1 & r(N_descargados) == 0 & r(N_fallidos) == 0
assert "`r(tipo)'" == "STATA"
assert "`r(modulos_omitidos)'" == "1"

* --- 4b) codenc() (abreviada) y codigo() (version anterior) funcionan igual
sriinei, codenc(1) modulo(1) tipo(stata) destino("`dir'")
assert r(N_omitidos) == 1
sriinei, codigo(1) modulo(1) tipo(stata) destino("`dir'")
assert r(N_omitidos) == 1

* --- 5) tipo() no distingue mayusculas -------------------------------------
sriinei, codencuesta(1) modulo(1) tipo(STATA) destino("`dir'")
assert r(N_omitidos) == 1

* --- 6) varios formatos: se usa el primero que ya este descargado ----------
marca_falsa "`dir'" "1-Modulo2" "SPSS"
sriinei, codencuesta(1) modulo(2) tipo(stata spss) destino("`dir'")
assert "`r(tipo)'" == "SPSS"

* --- 7) varios modulos (numlist); el modulo 1 coincide con el PRIMER
*        formato de la lista y el 2 con el segundo ---------------------------
sriinei, codencuesta(1) modulo(1/2) tipo(stata spss) destino("`dir'")
assert r(N_omitidos) == 2
assert "`r(modulos_omitidos)'" == "1 2"
sriinei, codencuesta(1) modulo(1) tipo(stata spss) destino("`dir'")
assert "`r(tipo)'" == "STATA" & r(N_omitidos) == 1

* --- 8) subcarpeta: el registro se busca en destino/COD-ModuloN ------------
capture mkdir "`dir'/1-Modulo3"
marca_falsa "`dir'/1-Modulo3" "1-Modulo3" "STATA"
sriinei, codencuesta(1) modulo(3) tipo(stata) destino("`dir'") subcarpeta
assert r(N_omitidos) == 1
local c `"`r(carpetas)'"'
assert `: word count `c'' == 1
* sriinei devuelve las rutas con "/" (en Windows c(tmpdir) usa "\")
local esperado = subinstr("`dir'/1-Modulo3", char(92), "/", .)
assert `"`: word 1 of `c''"' == "`esperado'"

* --- 9) con nounzip, se revisa el propio .zip -------------------------------
tempname fh
file open `fh' using "`dir'/1-Modulo4.zip", write text replace
file write `fh' "prueba" _n
file close `fh'
sriinei, codencuesta(1) modulo(4) tipo(csv) destino("`dir'") nounzip
assert r(N_omitidos) == 1

* --- 10) destino con barras invertidas y barra final -------------------------
local dir_win = subinstr("`dir'", "/", char(92), .) + char(92)
sriinei, codencuesta(1) modulo(1) tipo(stata) destino("`dir_win'")
assert r(N_omitidos) == 1

* (La creacion de carpetas con varios niveles se prueba en la prueba real
*  con descarga: los programas internos de sriinei no se pueden llamar
*  desde fuera del .ado.)

* --- 11) no cambia la base en memoria ------------------------------------
sysuse auto, clear
sriinei, codencuesta(1) modulo(1) tipo(stata) destino("`dir'")
assert _N == 74
assert "`c(filename)'" != ""

* --- limpieza ---------------------------------------------------------------
foreach f in ".sriinei_1-Modulo1_STATA.txt" ".sriinei_1-Modulo2_SPSS.txt" ///
    "1-Modulo4.zip" "1-Modulo3/.sriinei_1-Modulo3_STATA.txt" {
    capture erase "`dir'/`f'"
}
foreach d in "1-Modulo3" "" {
    capture rmdir "`dir'/`d'"
}

di as result _n "Todas las pruebas pasaron."
