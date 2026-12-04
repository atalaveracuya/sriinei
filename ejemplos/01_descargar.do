* ===========================================================================
* 01_descargar.do  --  ETAPA 1: descargar y preparar las bases
*
* Para cada anio, en $RAW/<anio>/<COD>-Modulo<N>/:
*   - descarga y descomprime cada modulo
*   - convierte SPSS/DBF a .dta                       (opcion convertir)
*   - corrige tildes y enies de las bases antiguas    (opcion unicode)
*
* Despues corra 02_diccionario.do (ETAPA 2).
* Requiere sriinei v1.1.0 o posterior. Convertir .sav requiere Stata 16+.
* Ejecute el do-file COMPLETO (no por partes).
* ===========================================================================
clear all
set more off

global RAW "D:/BD_INEI/MICRODATOS"

* --- Que descargar: "anio codigo_encuesta formato modulos" ----------------
* Datos de la pagina "Consulta por Encuesta" del portal (ENA, periodo anual):
*   codigo_encuesta = columna "Codigo Encuesta"
*   modulos         = columna "Codigo Modulo", como numlist de Stata:
*                     772/787 947  = del 772 al 787, y el 947
*   formato         = stata, spss o dbf (el que ofrezca el portal ese anio)
* 2014-2016 solo ofrecen SPSS y DBF: se usa spss (conserva las etiquetas).
* 2024 y 2025 usan los mismos numeros de modulo (1893-1913) pero distinto
* codigo de encuesta (973 y 1036): el codigo es lo que los distingue.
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

* Para descargar solo algunos anios NO comente lineas de la lista: use
* global ANIOS. Vacio ("") = todos los anios de la lista.
global ANIOS "2014"

* ---------------------------------------------------------------------------
* Si la lista queda con una sola linea, Stata le quita las comillas y la
* separaria en palabras: volver a ponerlas.
local primero : word 1 of `descargas'
if wordcount(`"`primero'"') == 1 local descargas `""`descargas'""'
local anios_pedidos $ANIOS
local resumen ""

foreach d of local descargas {
    * tabs o espacios especiales (copiados de la web) -> espacio normal
    local d = strtrim(ustrregexra(`"`d'"', "[\s\u00a0]+", " "))
    local anio : word 1 of `d'
    local cod  : word 2 of `d'
    local tipo : word 3 of `d'
    local nw : word count `d'
    local mods ""
    forvalues w = 4/`nw' {
        local x : word `w' of `d'
        local mods `mods' `x'
    }
    if "`anios_pedidos'" != "" & !`: list anio in anios_pedidos' continue

    di _n as text "{hline 70}" _n as result "`anio'" as text ///
        ": encuesta `cod', modulos `mods' (`tipo')" _n "{hline 70}"
    capture noisily sriinei, codencuesta(`cod') modulo(`mods') tipo(`tipo') ///
        destino("$RAW/`anio'") subcarpeta convertir unicode
    if _rc {
        local resumen `"`resumen' "`anio': error r(`=_rc')""'
        continue
    }
    local txt "`anio': `r(N_descargados)' descargados, `r(N_omitidos)' ya estaban"
    if r(N_fallidos) local txt "`txt', fallaron: `r(modulos_fallidos)'"
    local resumen `"`resumen' "`txt'""'
}

di _n as text "{hline 70}" _n "RESUMEN ETAPA 1" _n "{hline 70}"
foreach r of local resumen {
    di as text "  `r'"
}
di as text _n "Siguiente paso: 02_diccionario.do"
