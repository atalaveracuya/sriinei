# sriinei

Comando de Stata para descargar módulos de microdatos del portal
[SRIENAHO del INEI (Perú)](https://proyectos.inei.gob.pe/microdatos/):
ENAHO, ENA, ENAPRES y cualquier otra encuesta publicada en el portal.
Incluye `sriinei_dic`, que arma un diccionario de variables en Excel de
las bases descargadas.

> No es un producto oficial del INEI.

## Instalación

Desde SSC (Statistical Software Components, Boston College):

```stata
ssc install sriinei, replace
help sriinei_es
help sriinei_dic_es
```

O la versión en desarrollo, desde este repositorio:

```stata
net install sriinei, from("https://raw.githubusercontent.com/atalaveracuya/sriinei/main") replace
```

Requiere Stata 14 o posterior.

## Uso

```stata
* un módulo
sriinei, codenc(701) modulo(1529) tipo(stata) destino("D:/BD_INEI/MICRODATOS/2019")

* todos los módulos de la ENA 2014, uno por carpeta, convertidos a .dta
sriinei, codenc(505) modulo(772/787 947) tipo(spss) ///
    destino("D:/BD_INEI/MICRODATOS/2014") subcarpeta convertir unicode
```

| Opción | Qué es |
|---|---|
| `codenc(#)` | "Código Encuesta" en la página *Consulta por Encuesta* del portal; `codigo()` sigue funcionando |
| `modulo(numlist)` | Uno o varios "Código Módulo", p. ej. `772/787 947` |
| `tipo()` | `stata`, `spss`, `csv` o `dbf`. Con varios (`tipo(stata spss)`) usa el primero que exista |
| `destino()` | Carpeta donde se guarda; se crea con todos los niveles que falten |
| `subcarpeta` | Cada módulo en su propia carpeta `destino/COD-ModuloN` |
| `replace` | Vuelve a descargar aunque ya se haya descargado |
| `nounzip` | Deja el `.zip` sin descomprimir |
| `convertir` | Convierte los `.sav` y `.dbf` extraídos a `.dta` (Stata 16+ para SPSS) |
| `unicode` | Corrige tildes y eñes de las bases `.dta` antiguas (`unicode translate`, con respaldo) |
| `codificacion()` | Codificación de esas bases; por defecto `windows-1252` |

Los módulos que ya se descargaron se omiten, así que se puede volver a
correr el mismo comando sin repetir descargas. Con varios módulos, si
alguno falla continúa con los demás y lo informa al final.

Resultados guardados en `r()`: `r(modulos_descargados)`,
`r(modulos_omitidos)`, `r(modulos_fallidos)`, `r(carpetas)`, `r(destino)`
y los conteos `r(N_descargados)`, `r(N_omitidos)`, `r(N_fallidos)`.
Ver `help sriinei_es`.

Si el `unzipfile` de Stata no puede descomprimir el archivo (nombres con
tildes o eñes, archivos zip64), `sriinei` usa la herramienta del sistema:
`tar` o PowerShell en Windows 10/11, `unzip` en Mac/Linux.

## Diccionario de variables: `sriinei_dic`

Recorre una carpeta y sus subcarpetas, abre cada base `.dta` y arma un
diccionario con las hojas `bases`, `variables`, `valores` y `errores`.

```stata
sriinei_dic, carpeta("D:/BD_INEI/MICRODATOS/2014") ///
    excel("D:/BD_INEI/MICRODATOS/2014/diccionario_2014.xlsx") replace ///
    buscar("ubigeo|factor")
```

| Opción | Qué es |
|---|---|
| `carpeta()` | Carpeta a recorrer (con sus subcarpetas) |
| `excel()` | Libro de Excel de salida |
| `saving()` | Guarda el diccionario de variables como `.dta` |
| `replace` / `append` | Sobrescribe, o agrega filas (para juntar varios años) |
| `buscar()` | Expresión regular sobre nombre y etiqueta (sin distinguir mayúsculas ni tildes); marca con `encontrada = "si"` las que la cumplen |
| `grupo()` | Valor de la columna `grupo`; por defecto el nombre de la carpeta (p. ej. `2014`) |
| `estadisticas` | Cuenta los valores no vacíos de cada variable (carga cada base completa) |
| `codificacion()` | Corrige en el diccionario las etiquetas en `windows-1252` (bases antiguas) |
| `clear` | Deja el diccionario en memoria |

Ejemplos de `buscar()`:

| `buscar()` | Encuentra |
|---|---|
| `"ubigeo\|factor"` | nombre o etiqueta que contiene "ubigeo" o "factor" (`\|` = o) |
| `"ubigeo"` | contiene "ubigeo" (ubicación geográfica) |
| `"^p109"` | empieza con p109 (`^` = empieza con); también p1091, p1092… |
| `"^p109(?![0-9])"` | p109, p109_1, p109a, pero no p1091 |
| `"codigo"` | también "Código", "CODIGO" |

No cambia los datos en memoria (salvo con `clear`) y de cada base lee solo
la primera observación. Resultados: `r(N_bases)`, `r(N_variables)`,
`r(N_errores)`, `r(N_encontradas)`, `r(variables_encontradas)`. Ver
`help sriinei_dic_es`.

## Cambios

- **sriinei_dic 1.0.0**: nuevo comando para el diccionario de variables.
- **1.1.0**: `codenc()` reemplaza a `codigo()` (que se sigue
  aceptando); varios módulos por llamada; opciones `subcarpeta`,
  `convertir`, `unicode` y `codificacion()`; varios formatos en `tipo()`;
  crea carpetas con varios niveles; resultados en `r()`; no deja archivos
  ni carpetas vacías cuando una descarga falla.
- **1.0.2**: verifica que lo descargado sea un `.zip`; si `unzipfile`
  falla, usa `tar`/PowerShell o `unzip`.

## Ejemplos de flujo completo

En [`ejemplos/`](ejemplos/) hay dos do-files que se usan uno después del otro:

1. **`01_descargar.do`**: con una llamada a `sriinei` por año, descarga
   cada módulo en su propia carpeta (`<año>/<COD>-Modulo<N>/`), convierte
   SPSS/DBF a `.dta` y corrige las tildes de las bases antiguas. Trae la
   lista de módulos de la Encuesta Nacional Agropecuaria (ENA) 2014-2025.
2. **`02_diccionario.do`**: con `sriinei_dic`, arma un diccionario de
   variables en Excel por año y otro con todos los años (bases, variables, etiquetas de valores), y marca
   las variables que coinciden con una búsqueda (por ejemplo, el ubigeo y
   el factor de expansión).

## Pruebas

Desde la carpeta raíz del repositorio:

```stata
do tests/test_sriinei.do
do tests/test_sriinei_dic.do
```

Estas pruebas no necesitan conexión a internet.

## Cómo citar

> Talavera Cuya, A. (2026). *SRIINEI: Stata module to download microdata
> modules from Peru's INEI official statistics portal*. Statistical
> Software Components S459821, Boston College Department of Economics.
> https://ideas.repec.org/c/boc/bocode/s459821.html

## Autor y licencia

Andrés Talavera Cuya. Distribuido bajo la licencia GNU GPL v3 (ver
[`LICENSE`](LICENSE)).
