# sriinei

Comando de Stata para descargar módulos de microdatos del portal
[SRIENAHO del INEI (Perú)](https://proyectos.inei.gob.pe/microdatos/):
ENAHO, ENA, ENAPRES y cualquier otra encuesta publicada en el portal.

> No es un producto oficial del INEI.

## Instalación

```stata
net install sriinei, from("https://raw.githubusercontent.com/atalaveracuya/sriinei/main") replace
help sriinei_es
```

Requiere Stata 14 o posterior.

## Uso

```stata
* un módulo
sriinei, codencuesta(701) modulo(1529) tipo(stata) destino("D:/BD_INEI/MICRODATOS/2019")

* todos los módulos de la ENA 2014, uno por carpeta, convertidos a .dta
sriinei, codencuesta(505) modulo(772/787 947) tipo(spss) ///
    destino("D:/BD_INEI/MICRODATOS/2014") subcarpeta convertir unicode
```

| Opción | Qué es |
|---|---|
| `codencuesta(#)` | "Código Encuesta" en la página *Consulta por Encuesta* del portal. Abreviable `codenc()`; `codigo()` sigue funcionando |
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

## Cambios

- **1.1.0**: `codencuesta()` reemplaza a `codigo()` (que se sigue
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
2. **`02_diccionario.do`**: arma un diccionario de variables en Excel por año
   y otro con todos los años (bases, variables, etiquetas de valores), y marca
   las variables que coinciden con una búsqueda (por ejemplo latitud y
   longitud).

## Pruebas

Desde la carpeta raíz del repositorio:

```stata
do tests/test_sriinei.do
```

Estas pruebas no necesitan conexión a internet.

## Autor y licencia

Andrés Talavera Cuya. Distribuido bajo la licencia GNU GPL v3 (ver
[`LICENSE`](LICENSE)).
