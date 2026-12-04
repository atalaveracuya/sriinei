* ===========================================================================
* 02_diccionario.do  --  ETAPA 2: diccionario de variables por anio
*
* Con sriinei_dic recorre $RAW/<anio> (todas las carpetas de modulos) y
* arma un diccionario en Excel:
*
*   $RAW/<anio>/diccionario_<anio>.xlsx   uno por anio
*   $RAW/diccionario_todos.xlsx           todos los anios juntos
*   $RAW/diccionario_todos.dta            lo mismo (hoja variables) en Stata
*
* Hojas: bases (una fila por base), variables (una fila por variable),
* valores (etiquetas de valores) y errores (archivos que no se pudieron leer).
* La columna "coincide" marca las variables cuyo nombre o etiqueta cumple
* MARCAR (por ejemplo, latitud y longitud): filtre por ella en Excel.
*
* Antes corra 01_descargar.do (ETAPA 1). Requiere sriinei 1.1.0 o posterior
* (que incluye sriinei_dic). Ayuda: help sriinei_dic_es
* ===========================================================================
clear all
set more off

global RAW "D:/BD_INEI/MICRODATOS"
global ANIOS "2014"      // todos: "2014 2015 2016 2017 2018 2019 2021 2022 2023 2024 2025"
local marcar "latitud|longitud|^lat|^lon"   // expresion regular, en minusculas
local opciones ""        // "estadisticas" = cuenta valores no vacios (mas lento)

* el diccionario de todos los anios se arma de nuevo en cada corrida
capture erase "$RAW/diccionario_todos.xlsx"
capture erase "$RAW/diccionario_todos.dta"

local resumen ""
foreach a of global ANIOS {
    di _n as text "{hline 70}" _n as result "Diccionario `a'" _n as text "{hline 70}"

    * Excel del anio
    capture noisily sriinei_dic, carpeta("$RAW/`a'")                ///
        excel("$RAW/`a'/diccionario_`a'.xlsx") replace marcar("`marcar'") `opciones'
    if _rc {
        local resumen `"`resumen' "`a': sin diccionario (r(`=_rc'))""'
        continue
    }
    local resumen `"`resumen' "`a': `r(N_bases)' bases, `r(N_variables)' variables, `r(N_coinciden)' coinciden: `r(variables_coinciden)'""'

    * todos los anios: se agrega al Excel y a la base comunes
    quietly sriinei_dic, carpeta("$RAW/`a'") excel("$RAW/diccionario_todos.xlsx") ///
        saving("$RAW/diccionario_todos.dta") append marcar("`marcar'") `opciones'
}

di _n as text "{hline 70}" _n "RESUMEN ETAPA 2" _n "{hline 70}"
foreach r of local resumen {
    di as text "  `r'"
}

capture confirm file "$RAW/diccionario_todos.dta"
if !_rc {
    use "$RAW/diccionario_todos.dta", clear
    di _n as text "Variables que coinciden con `marcar', por anio:"
    list grupo modulo base variable etiqueta if coincide == "si", ///
        sepby(grupo) noobs abbreviate(10)
    di as result _n "Guardado: $RAW/diccionario_todos.xlsx (y .dta)"
}
