* ===========================================================================
* 01_descargar.do  --  ETAPA 1: descargar y descomprimir
*
* Para cada anio:
*   - crea la carpeta  $RAW/<anio>
*   - descarga cada modulo en su propia carpeta  $RAW/<anio>/<COD>-Modulo<N>
*     y lo descomprime (con sriinei)
*   - si el formato es SPSS o DBF, convierte esos archivos a .dta
*
* Despues corra 02_diccionario.do (ETAPA 2).
* Requiere sriinei v1.0.2 o posterior. Convertir .sav requiere Stata 16+;
* convertir .dbf, Stata 15+.
* Ejecute el do-file COMPLETO (no por partes).
* ===========================================================================
clear all
set more off

global RAW "D:/BD_INEI/MICRODATOS"

* --- Que descargar: "anio codigo_encuesta formato modulos" ----------------
* Datos de la pagina "Consulta por Encuesta" del portal:
*   codigo_encuesta = columna "Codigo Encuesta"
*   modulos         = columna "Codigo Modulo", como numlist de Stata:
*                     772/787 947  = del 772 al 787, y el 947
*   formato         = stata, spss o dbf (el que ofrezca el portal ese anio)
* 2014-2016 solo ofrecen SPSS y DBF: se usa spss (conserva las etiquetas).
* 2020: no incluido; si existe en el portal, agregue su linea.
* 2024 y 2025 usan los mismos numeros de modulo (1893-1913) pero distinto
* codigo de encuesta (973 y 1036): el codigo es lo que los distingue.
*
* Para descargar solo algunos anios NO comente lineas de la lista: use
* global ANIOS. Vacio ("") = todos los anios de la lista.
global ANIOS "2014"

* Corregir tildes y enies dentro de las bases .dta antiguas (guardadas en
* Windows-1252 en vez de Unicode; Stata 14+ las muestra como C?digo, A?O).
* Usa unicode translate y deja un respaldo en bak.stunicode de cada carpeta.
* Las bases que ya estan en Unicode no se tocan.
global TRADUCIR 1
global CODIF "windows-1252"
*
local descargas ///
    "2014 505 spss 772/787 947" ///
    "2015 506 spss 788/809 1007" ///
    "2016 579 spss 1122/1144" ///
    "2017 615 stata 1315/1337" ///
    "2018 650 stata 1450/1473" ///
    "2019 701 stata 1529/1551" ///
    "2021 868 stata 1793/1813" ///
    "2022 844 stata 1737/1760" ///
    "2023 922 stata 1828/1848" ///
    "2024 973 stata 1893/1913" ///
    "2025 1036 stata 1893/1913"

* ---------------------------------------------------------------------------
* Programas
* ---------------------------------------------------------------------------
* Descarga un modulo en su carpeta; si falla, limpia y devuelve r(rc)
capture program drop sriinei_uno
program define sriinei_uno, rclass
    args carpeta_anio codigo m tipo
    local dest "`carpeta_anio'/`codigo'-Modulo`m'"
    capture noisily sriinei, codigo(`codigo') modulo(`m') ///
        tipo(`tipo') destino("`dest'")
    local rc = _rc
    if `rc' {
        capture erase "`dest'/`codigo'-Modulo`m'.zip"
        capture rmdir "`dest'"
    }
    return scalar rc = `rc'
end

* Lista archivos (mascara) recorriendo subcarpetas. Devuelve r(archivos).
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

* Pasa a Unicode las bases .dta antiguas de cada carpeta (y subcarpetas)
capture program drop traducir_unicode
program define traducir_unicode
    args carpeta
    buscar_archivos "`carpeta'" "*.dta"
    local fs `"`r(archivos)'"'
    local dirs ""
    foreach f of local fs {
        if strpos(lower("`f'"), "bak.stunicode") continue
        local d = substr("`f'", 1, strrpos("`f'", "/") - 1)
        if !`: list d in dirs' local dirs `"`dirs' "`d'""'
    }
    local pwd_actual "`c(pwd)'"
    clear
    foreach d of local dirs {
        quietly cd "`d'"
        quietly unicode encoding set "$CODIF"
        di as text "   `d'"
        capture noisily unicode translate *.dta
        if _rc di as error "   no se pudo traducir (r(" _rc "))"
    }
    quietly cd "`pwd_actual'"
end

* Convierte .sav / .dbf a .dta (mismo nombre, misma carpeta)
capture program drop convertir_a_dta
program define convertir_a_dta
    args carpeta
    foreach ext in sav dbf {
        buscar_archivos "`carpeta'" "*.`ext'"
        local fs `"`r(archivos)'"'
        foreach f of local fs {
            local dta = substr("`f'", 1, strlen("`f'") - 4) + ".dta"
            capture confirm file "`dta'"
            if _rc == 0 continue
            if "`ext'" == "sav" & c(stata_version) < 16 {
                di as error "   `f': convertir .sav requiere Stata 16+ (se omite)"
                continue
            }
            if "`ext'" == "dbf" & c(stata_version) < 15 {
                di as error "   `f': convertir .dbf requiere Stata 15+ (se omite)"
                continue
            }
            if "`ext'" == "sav" capture noisily import spss using "`f'", clear
            else                capture noisily import dbase using "`f'", clear
            if _rc {
                di as error "   no se pudo convertir `f'"
                continue
            }
            quietly save "`dta'"
            di as text "   convertido: " as result "`dta'"
        }
    }
end

* ---------------------------------------------------------------------------
* Descarga
* ---------------------------------------------------------------------------
capture mkdir "$RAW"
local resumen ""

* Si la lista queda con una sola linea, Stata le quita las comillas y la
* separaria en palabras: volver a ponerlas.
local primero : word 1 of `descargas'
if wordcount(`"`primero'"') == 1 local descargas `""`descargas'""'
local anios_pedidos $ANIOS

foreach d of local descargas {
    * tabs o espacios especiales (copiados de la web) -> espacio normal
    local d = ustrregexra(`"`d'"', "[\s\u00a0]+", " ")
    local d = strtrim(`"`d'"')
    local nw : word count `d'
    local anio : word 1 of `d'
    local cod  : word 2 of `d'
    local tipo = lower(word(`"`d'"', 3))
    local mods ""
    forvalues w = 4/`nw' {
        local x : word `w' of `d'
        local mods `mods' `x'
    }
    * solo los anios pedidos en global ANIOS
    if "`anios_pedidos'" != "" & !`: list anio in anios_pedidos' continue
    capture confirm integer number `anio'
    local r1 = _rc
    capture confirm integer number `cod'
    if `r1' | _rc | `nw' < 4 | !inlist("`tipo'", "stata", "spss", "dbf") {
        di as error `"Linea mal escrita en 'descargas': [`d']"'
        di as error "Debe ser: anio codigo_encuesta formato modulos (p.ej. 2014 505 spss 772/787 947)"
        continue
    }
    capture numlist "`mods'", integer
    if _rc {
        di as error "`anio': la lista de modulos [`mods'] no es valida"
        continue
    }
    local lista `r(numlist)'
    local nmods : word count `lista'

    * carpeta del anio
    local carpeta "$RAW/`anio'"
    capture mkdir "`carpeta'"
    mata: st_local("existe", strofreal(direxists("`carpeta'")))
    if !`existe' {
        di as error "No se pudo crear la carpeta `carpeta'"
        continue
    }

    di _n as text "{hline 70}" _n as result "`anio': encuesta `cod', `nmods' modulos (`tipo')" ///
        _n as text "Carpeta: `carpeta'" _n "{hline 70}"
    local ok ""
    local fallidos ""
    foreach m of local lista {
        sriinei_uno "`carpeta'" `cod' `m' `tipo'
        if r(rc) local fallidos `fallidos' `m'
        else     local ok `ok' `m'
    }

    if inlist("`tipo'", "spss", "dbf") {
        di as text _n "Convirtiendo a .dta..."
        convertir_a_dta "`carpeta'"
    }

    if $TRADUCIR {
        di as text _n "Corrigiendo tildes y enies (unicode translate)..."
        traducir_unicode "`carpeta'"
    }

    local nok : word count `ok'
    local nfa : word count `fallidos'
    local txt "`anio': `nok' de `nmods' modulos listos"
    if `nfa' local txt "`txt'; fallaron: `fallidos'"
    local resumen `"`resumen' "`txt'""'
}

di _n as text "{hline 70}" _n "RESUMEN ETAPA 1" _n "{hline 70}"
foreach r of local resumen {
    di as text "  `r'"
}
di as text _n "Siguiente paso: 02_diccionario.do"
