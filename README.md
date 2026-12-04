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
sriinei, codigo(701) modulo(1529) tipo(stata) destino("D:/BD_INEI/MICRODATOS/2019")
```

| Opción | Qué es |
|---|---|
| `codigo(#)` | "Código Encuesta" en la página *Consulta por Encuesta* del portal |
| `modulo(#)` | "Código Módulo" en esa misma página |
| `tipo()` | `stata`, `spss`, `csv` o `dbf` (el que ofrezca el portal para ese año) |
| `destino()` | Carpeta donde se guarda y descomprime el módulo |
| `replace` | Vuelve a descargar aunque ya se haya descargado |
| `nounzip` | Deja el `.zip` sin descomprimir |

Si el `unzipfile` de Stata no puede descomprimir el archivo (nombres con
tildes o eñes, archivos zip64), `sriinei` usa la herramienta del sistema:
`tar` o PowerShell en Windows 10/11, `unzip` en Mac/Linux.

## Ejemplos de flujo completo

En [`ejemplos/`](ejemplos/) hay dos do-files que se usan uno después del otro:

1. **`01_descargar.do`**: crea una carpeta por año, descarga cada módulo en
   su propia carpeta (`<año>/<COD>-Modulo<N>/`), convierte SPSS/DBF a `.dta`
   y corrige las tildes de las bases antiguas. Trae la lista de módulos de la
   Encuesta Nacional Agropecuaria (ENA) 2014-2025.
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
