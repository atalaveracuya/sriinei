* ===========================================================================
* 02_diccionario.do  --  ETAPA 2: diccionario de variables por anio
*
* Recorre $RAW/<anio> (todas las carpetas de modulos), abre cada base .dta
* y arma un diccionario en Excel:
*
*   $RAW/<anio>/diccionario_<anio>.xlsx    uno por anio, con hojas:
*       bases      una fila por base: modulo, base, observaciones, variables
*       variables  una fila por variable: modulo, base, posicion, nombre,
*                  tipo, formato, etiqueta, etiqueta de valores, coincide
*       valores    etiquetas de valores (codigo -> texto)
*   $RAW/diccionario_todos.xlsx           todos los anios juntos
*
* La columna "coincide" marca las variables cuyo nombre o etiqueta cumple
* $MARCAR (por ejemplo, latitud y longitud): filtre por ella en Excel.
* Antes corra 01_descargar.do (ETAPA 1).
* ===========================================================================
clear all
set more off

global RAW "D:/BD_INEI/MICRODATOS"
global ANIOS "2014"      // todos: "2014 2015 2016 2017 2018 2019 2021 2022 2023 2024 2025"
global MARCAR "latitud|longitud|^lat|^lon"   // regex; "" = no marcar
global ESTADISTICAS 0    // 1 = cuenta valores no vacios por variable
                         //     (carga cada base completa: mas lento)
global CODIF "windows-1252"  // codificacion de las bases antiguas del INEI

* Las bases .dta guardadas con Stata 13 o anterior (y algunas convertidas
* de SPSS) tienen el texto en Windows-1252, no en Unicode: Stata 14+ las
* muestra con simbolos raros (C?digo, A?O). Este do-file corrige las
* etiquetas al escribir el diccionario, sin tocar las bases. Las bases se
* corrigen en la etapa 1 (01_descargar.do, opcion unicode de sriinei).

* Texto en Windows-1252 -> Unicode (solo si no es Unicode valido)
capture program drop a_unicode
program define a_unicode, rclass
    args texto
    if ustrinvalidcnt(`"`texto'"') {
        return local s = ustrfrom(`"`texto'"', "$CODIF", 1)
    }
    else return local s `"`texto'"'
end

* ---------------------------------------------------------------------------
* Lista archivos (mascara) recorriendo subcarpetas. Devuelve r(archivos).
* ---------------------------------------------------------------------------
capture program drop buscar_archivos
program define buscar_archivos, rclass
    args carpeta mascara
    local encontrados ""
    local fs : dir "`carpeta'" files "`mascara'", respectcase
    foreach f of local fs {
        local encontrados `"`encontrados' "`carpeta'/`f'""'
    }
    local ds : dir "`carpeta'" dirs "*", respectcase
    foreach d of local ds {
        buscar_archivos "`carpeta'/`d'" "`mascara'"
        local encontrados `"`encontrados' `r(archivos)'"'
    }
    return local archivos `"`encontrados'"'
end

tempfile todos_bases todos_vars
local hay_todos 0

foreach a of global ANIOS {
    local carpeta "$RAW/`a'"
    di _n as text "{hline 70}" _n as result "Diccionario `a'" _n as text "{hline 70}"

    buscar_archivos "`carpeta'" "*.dta"
    local archs `"`r(archivos)'"'
    if `"`archs'"' == "" {
        di as error "   sin bases .dta en `carpeta' (corra antes 01_descargar.do)"
        continue
    }

    tempname pb pv
    tempfile t_bases t_vars t_valores
    postfile `pb' int anio str20 modulo str120 base long n_obs int n_vars ///
        str244 etiqueta_base str244 ruta using `t_bases'
    postfile `pv' int anio str20 modulo str120 base int posicion          ///
        str32 variable str10 tipo str12 formato str244 etiqueta           ///
        str32 etiq_valores long n_con_valor str3 coincide str244 ruta     ///
        using `t_vars'
    local hay_valores 0
    local vistos ""

    foreach f of local archs {
        local nombre = substr("`f'", strrpos("`f'", "/") + 1, .)
        * diccionarios generados antes por este do-file: no son bases
        if ustrregexm(ustrlower("`nombre'"), "^diccionario_") continue
        * respaldos de unicode translate (etapa 1): no son bases nuevas
        if strpos(lower("`f'"), "bak.stunicode") continue
        local mod ""
        if ustrregexm("`f'", "([0-9]+-[Mm]odulo[0-9]+)") local mod = ustrregexs(1)
        * misma base repetida dentro del mismo modulo: una sola vez
        local clave "`mod'/`nombre'"
        if `: list clave in vistos' continue
        local vistos `vistos' `clave'

        quietly describe using "`f'"
        local nobs = r(N)
        local nvars = r(k)
        di as text "   `mod'/`nombre'" as result "  `nobs' obs, `nvars' vars"

        if $ESTADISTICAS {
            quietly use "`f'", clear
        }
        else {
            capture quietly use "`f'" in 1, clear
            if _rc quietly use "`f'" if 0, clear
        }
        local etqbase : data label
        a_unicode `"`etqbase'"'
        local etqbase `"`r(s)'"'
        post `pb' (`a') ("`mod'") ("`nombre'") (`nobs') (`nvars') ///
            (`"`etqbase'"') ("`f'")

        local pos 0
        foreach v of varlist _all {
            local ++pos
            local tipo : type `v'
            local fmt  : format `v'
            local etq  : variable label `v'
            a_unicode `"`etq'"'
            local etq `"`r(s)'"'
            local vlab : value label `v'
            local nval = .
            if $ESTADISTICAS {
                quietly count if !missing(`v')
                local nval = r(N)
            }
            local marca ""
            if "$MARCAR" != "" {
                if ustrregexm(ustrlower("`v'"), "$MARCAR") | ///
                   ustrregexm(ustrlower(`"`etq'"'), "$MARCAR") local marca "si"
            }
            post `pv' (`a') ("`mod'") ("`nombre'") (`pos') ("`v'")  ///
                ("`tipo'") ("`fmt'") (`"`etq'"') ("`vlab'") (`nval') ///
                ("`marca'") ("`f'")
        }

        * etiquetas de valores de esta base
        capture quietly uselabel, clear
        if _rc == 0 & _N > 0 {
            quietly replace label = ustrfrom(label, "$CODIF", 1) ///
                if ustrinvalidcnt(label) > 0
            capture drop trunc
            gen int anio = `a'
            gen str20  modulo = "`mod'"
            gen str120 base   = "`nombre'"
            order anio modulo base lname value label
            if `hay_valores' quietly append using `t_valores'
            quietly save `t_valores', replace
            local hay_valores 1
        }
    }
    postclose `pb'
    postclose `pv'

    * --- Excel del anio ---
    local xls "`carpeta'/diccionario_`a'.xlsx"
    use `t_bases', clear
    sort modulo base
    export excel using "`xls'", sheet("bases") firstrow(variables) replace
    if `hay_todos' quietly append using `todos_bases'
    quietly save `todos_bases', replace

    use `t_vars', clear
    if !$ESTADISTICAS drop n_con_valor
    sort modulo base posicion
    export excel using "`xls'", sheet("variables") firstrow(variables) sheetreplace
    if "$MARCAR" != "" {
        quietly count if coincide == "si"
        if r(N) {
            di _n as text "   Variables que coinciden con $MARCAR:"
            list modulo base variable etiqueta if coincide == "si", noobs
        }
        else di as text "   Ninguna variable coincide con $MARCAR"
    }
    if `hay_todos' quietly append using `todos_vars'
    quietly save `todos_vars', replace
    local hay_todos 1

    if `hay_valores' {
        use `t_valores', clear
        sort modulo base lname value
        export excel using "`xls'", sheet("valores") firstrow(variables) sheetreplace
    }
    di as result "   Guardado: `xls'"
}

* ---------------------------------------------------------------------------
* Todos los anios juntos
* ---------------------------------------------------------------------------
if !`hay_todos' {
    di as error _n "No se encontraron bases en ningun anio."
    exit
}
local xls "$RAW/diccionario_todos.xlsx"
use `todos_bases', clear
sort anio modulo base
export excel using "`xls'", sheet("bases") firstrow(variables) replace
di _n as text "Bases por anio:"
tab anio

use `todos_vars', clear
sort anio modulo base posicion
export excel using "`xls'", sheet("variables") firstrow(variables) sheetreplace
save "$RAW/diccionario_todos.dta", replace

if "$MARCAR" != "" {
    di _n as text "{hline 70}" _n "Variables que coinciden con $MARCAR, por anio" _n "{hline 70}"
    list anio modulo base variable tipo etiqueta if coincide == "si", ///
        sepby(anio) noobs abbreviate(10)
}
di as result _n "Guardado: `xls' (y diccionario_todos.dta)"
