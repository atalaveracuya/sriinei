* ===========================================================================
* test_sriinei_dic.do  --  pruebas de sriinei_dic (no necesitan internet)
*
* Ejecutar desde la carpeta raiz del repositorio:
*     do tests/test_sriinei_dic.do
* Termina sin error si todas las pruebas pasan.
* ===========================================================================
clear all
capture confirm file "sriinei_dic.ado"
if _rc {
    di as error "Ejecute este do-file desde la carpeta raiz del repositorio:"
    di as error `"  cd "ruta/a/sriinei"  y luego  do tests/test_sriinei_dic.do"'
    di as error "Carpeta actual: `c(pwd)'"
    exit 601
}
adopath ++ "`c(pwd)'"
cscript "sriinei_dic: pruebas" adofile sriinei_dic

* confirmar que se esta probando la version del repositorio
quietly findfile sriinei_dic.ado
local usado "`r(fn)'"
mata: st_local("esperado", pathjoin(st_global("c(pwd)"), "sriinei_dic.ado"))
foreach x in usado esperado {
    local `x' = subinstr(lower("``x''"), char(92), "/", .)
    local `x' = subinstr("``x''", "//", "/", .)
}
if "`usado'" != "`esperado'" {
    di as error "Se esta usando `usado'"
    di as error "en vez de `esperado'."
    exit 459
}

* ---------------------------------------------------------------------------
* Datos de prueba (carpeta nueva en cada corrida)
*   1-Modulo1/a.dta              3 variables: id, lat ("Latitud"), x
*                                (etiqueta en Windows-1252: "C?digo")
*   1-Modulo1/copia/a.dta        la misma base: se cuenta una sola vez
*   1-Modulo1/bak.stunicode/a.dta respaldo: se ignora
*   2-Modulo5/b.dta              2 variables, 0 observaciones
*   2-Modulo5/malo.dta           no es una base: va a la hoja errores
* ---------------------------------------------------------------------------
local hora = subinstr("`c(current_time)'", ":", "", .)
local dir "`c(tmpdir)'/sriinei_dic_`hora'_`=floor(1e6*runiform())'"
local dir = subinstr("`dir'", char(92), "/", .)
local dir = subinstr("`dir'", "//", "/", .)
foreach d in "" /1-Modulo1 /1-Modulo1/copia /1-Modulo1/bak.stunicode /2-Modulo5 {
    mkdir "`dir'`d'"
}

local codigo = "C" + char(243) + "digo"      // bytes Windows-1252
local si     = "S" + char(237)
clear
set obs 3
gen id  = _n
gen lat = -12.05
gen x   = 1
label variable lat "Latitud"
label variable x "`codigo'"
label define sn 1 "`si'" 2 "No"
label values x sn
save "`dir'/1-Modulo1/a.dta"
save "`dir'/1-Modulo1/copia/a.dta"
save "`dir'/1-Modulo1/bak.stunicode/a.dta"

clear
gen v1 = .
gen str5 v2 = ""
save "`dir'/2-Modulo5/b.dta"

tempname fh
file open `fh' using "`dir'/2-Modulo5/malo.dta", write text replace
file write `fh' "esto no es una base de Stata" _n
file close `fh'

* --- 1. conteos, buscar, codificacion y clear -----------------------------
sysuse auto, clear
sriinei_dic, carpeta("`dir'") buscar("latitud|^lat") clear
assert r(N_bases) == 2
assert r(N_variables) == 5
assert r(N_errores) == 1
assert r(N_encontradas) == 1
assert "`r(variables_encontradas)'" == "lat"
assert _N == 5
assert encontrada == "si" if variable == "lat"
assert encontrada == ""   if variable != "lat"
assert etiqueta == "C" + uchar(243) + "digo" if variable == "x"
assert etiq_valores == "sn" if variable == "x"
assert modulo == "1-Modulo1" if base == "a.dta"
assert modulo == "2-Modulo5" if base == "b.dta"
assert grupo == substr("`dir'", strrpos("`dir'", "/") + 1, .)
assert posicion[1] == 1 & variable[1] == "id"
di as result "ok 1: conteos, buscar, codificacion, clear"

* --- 2. sin clear: los datos en memoria no cambian ------------------------
sysuse auto, clear
sriinei_dic, carpeta("`dir'") grupo(2014)
assert _N == 74
confirm variable make
assert "`r(grupo)'" == "2014"
di as result "ok 2: datos en memoria intactos"

* --- 3. barras invertidas y / final --------------------------------------
local dirwin = subinstr("`dir'", "/", char(92), .) + char(92)
sriinei_dic, carpeta("`dirwin'")
assert "`r(carpeta)'" == "`dir'"
assert r(N_bases) == 2
di as result "ok 3: ruta normalizada"

* --- 4. excel: replace y append ------------------------------------------
local xls "`dir'/dic.xlsx"
sriinei_dic, carpeta("`dir'") excel("`xls'") grupo(2014) buscar("lat")
confirm file "`xls'"
assert "`r(excel)'" == "`xls'"
rcof `"sriinei_dic, carpeta("`dir'") excel("`xls'")"' == 602
sriinei_dic, carpeta("`dir'") excel("`xls'") grupo(2014) replace
sriinei_dic, carpeta("`dir'") excel("`xls'") grupo(2015) append
import excel using "`xls'", sheet("variables") firstrow clear
assert _N == 10
count if grupo == "2015"
assert r(N) == 5
import excel using "`xls'", sheet("bases") firstrow allstring clear
assert _N == 4
import excel using "`xls'", sheet("valores") firstrow allstring clear
assert _N == 4
assert texto == "S" + uchar(237) if valor == "1"
import excel using "`xls'", sheet("errores") firstrow allstring clear
assert _N == 2
* sin extension: se agrega .xlsx
sriinei_dic, carpeta("`dir'") excel("`dir'/otro")
confirm file "`dir'/otro.xlsx"
di as result "ok 4: excel replace / append"

* --- 5. saving(): la base guardada no se lee como base nueva -------------
sriinei_dic, carpeta("`dir'") saving("`dir'/dic")
confirm file "`dir'/dic.dta"
sriinei_dic, carpeta("`dir'") saving("`dir'/dic") append
assert r(N_bases) == 2
use "`dir'/dic.dta", clear
assert _N == 10
local m : char _dta[sriinei_dic]
assert "`m'" == "1"
* sin saving() tambien se reconoce (por su marca) y no se cuenta
sriinei_dic, carpeta("`dir'")
assert r(N_bases) == 2
di as result "ok 5: saving"

* --- 6. estadisticas --------------------------------------------------------
sriinei_dic, carpeta("`dir'") estadisticas clear
confirm variable n_con_valor
assert n_con_valor == 3 if variable == "lat"
assert n_con_valor == 0 if base == "b.dta"
di as result "ok 6: estadisticas"

* --- 6b. buscar() sin distinguir mayusculas ni tildes ----------------------
sriinei_dic, carpeta("`dir'") buscar("^LAT")
assert "`r(variables_encontradas)'" == "lat"
sriinei_dic, carpeta("`dir'") buscar("codigo")
assert "`r(variables_encontradas)'" == "x"
local codmay = "C" + uchar(211) + "DIGO"     // "CÓDIGO"
sriinei_dic, carpeta("`dir'") buscar("`codmay'")
assert "`r(variables_encontradas)'" == "x"
sriinei_dic, carpeta("`dir'") buscar("^v(?![0-9])")
assert r(N_encontradas) == 0
sriinei_dic, carpeta("`dir'") buscar("^v1(?![0-9])")
assert "`r(variables_encontradas)'" == "v1"
di as result "ok 6b: buscar() sin mayusculas ni tildes"

* --- 7. errores de sintaxis -------------------------------------------------
rcof `"sriinei_dic, carpeta("`dir'") excel("`xls'") replace append"' == 198
rcof `"sriinei_dic, carpeta("`dir'") append"' == 198
rcof `"sriinei_dic, carpeta("`dir'/no_existe")"' == 601
rcof `"sriinei_dic, carpeta("`dir'") excel("`dir'/dic.csv")"' == 198
rcof `"sriinei_dic, carpeta("`dir'") codificacion(no-existe-123)"' == 198
rcof `"sriinei_dic"' == 198
mkdir "`dir'/vacia"
rcof `"sriinei_dic, carpeta("`dir'/vacia")"' == 2000
di as result "ok 7: errores"

di as result _n "Todas las pruebas de sriinei_dic pasaron."
di as text "Archivos de prueba en `dir' (puede borrarlos)."
