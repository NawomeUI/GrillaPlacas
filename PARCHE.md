# El parche del cliente (AwesomeWotLK)

GrillaPlacas no funciona sin el. La version probada es la **39**.

El parche **no es mio y no esta en este repositorio**. Es de noname08662 y se
baja de su repositorio:

**https://github.com/noname08662/awesome_wotlk/releases/tag/v39**

El archivo es `AwesomeWotLK_v39.zip`. Los que dicen "Source code" no sirven.

> **Instalarlo corre por cuenta de cada uno.** No lo hice yo, no tiene garantia y
> no me hago responsable por lo que pase con tu compu, tu juego o tu cuenta. El
> detalle esta en la seccion
> [Responsabilidad](README.md#9-responsabilidad) de la guia.

## Funciona solo con ese?

Sin parche el addon no funciona. El unico probado es el **39 de noname08662**, que
es el del link de arriba. Con los demas pasa esto:

- **FrostAtom: no sirve.** Se llama igual y es el proyecto original, pero su ultima
  version es de noviembre de 2022. En la prueba que hicimos con una version de esa
  fecha las celdas aparecian, pero al clickearlas el hechizo no salia. Se nota
  porque `/grilla test` dice `UnitTokenFromGUID: no`.
- **Otras versiones de noname08662, de la 33 a la 40:** traen lo mismo que usa el
  addon, asi que deberian andar, pero no estan probadas.
- **someweirdhuman:** es la etapa anterior del mismo proyecto. Esta archivado y su
  propia pagina manda al de noname08662.

## Fijate en que servidor lo usas

Es un cliente modificado y hay servidores que lo detectan o no lo permiten. Fijate
las reglas del tuyo, porque la cuenta que arriesgas es la tuya. En la pagina de
FrostAtom hay gente de Warmane que cuenta que el juego la desconectaba por eso:
https://github.com/FrostAtom/awesome_wotlk/issues/7

## Por que no lo distribuyo yo

Es un programa que modifica el `Wow.exe` y mete una biblioteca dentro del juego
mientras corre. Algo asi se baja de quien lo escribio, no de un tercero que lo
copio. Ademas, cada vez que el autor saca una version nueva, una copia mia
quedaria vieja sin que nadie se entere.

## Que trae y para que sirve cada cosa

| Archivo | Para que |
|---|---|
| `AwesomeWotlkLib.dll` | El parche. Agrega los tokens de placa que usa GrillaPlacas |
| `skia.dll` | Lo necesita la DLL de arriba. Sin esto se rompen las fuentes |
| `AwesomeWotlkPatch.exe` | Engancha la DLL al Wow.exe y le aplica el parche de memoria (4 GB) |
| `Interface\AddOns\AwesomeCVar` | Panel para configurar las opciones del parche |

## Instalacion

1. Cerra el juego.
2. Guarda una copia de tu `Wow.exe`, y de tu `AwesomeWotlkLib.dll` si ya tenias una.
3. Copia a la raiz de tu carpeta del juego, donde esta el `Wow.exe`:
   `AwesomeWotlkLib.dll`, `skia.dll` y `AwesomeWotlkPatch.exe`.
4. Copia la carpeta `Interface\AddOns\AwesomeCVar` a tu `Interface\AddOns`.
5. **Arrastra tu `Wow.exe` encima de `AwesomeWotlkPatch.exe`.** Este paso no es
   opcional: engancha el parche y ademas le aplica el parche de memoria al
   `Wow.exe`. Sin eso el juego se cierra solo con un error de memoria.
6. Entra al juego y escribi `/grilla test`. Tiene que decir
   `UnitTokenFromGUID: si`.

El `AwesomeWotlkPatch.exe` se usa una sola vez. Cuando el paso 6 te dio bien, lo
podes borrar y el juego sigue andando.

Para sacarlo: borra el `Wow.exe` parcheado y volve a poner tu copia.

## El parche de memoria

De fabrica el WoW solo puede usar 2 GB de memoria, y con este parche y varios
addons se llega a ese limite. El parche de memoria lo sube a 4 GB. Tambien se lo
nombra como parche de 4 GB o LAA.

**Ya lo aplica el `AwesomeWotlkPatch.exe` en el paso 5.** Si igual se te cierra con
un error de memoria, lo podes aplicar aparte con el 4GB Patch de NTCore, que hace
solamente eso: https://ntcore.com/4gb-patch/

Ese tampoco es mio, usarlo corre por tu cuenta.

## Si el navegador o el antivirus lo marcan

Muchos lo marcan. Esto daba VirusTotal en diciembre de 2026 para los tres
archivos de la version 39, tal como los publica el autor:

- `AwesomeWotlkPatch.exe`: lo marcaban 37 de 66 antivirus, entre ellos
  Malwarebytes. Kaspersky, ESET y DrWeb no.
- `AwesomeWotlkLib.dll`: 4 de 58.
- `skia.dll`: 1 de 68.

El antivirus de Windows marcaba el `.exe` el 2/12/2026, pero el 22/12/2026 ya no,
ni en VirusTotal ni analizando los archivos en una PC. Puede volver a cambiar.

Con la version 40 pasa algo parecido: el 7/12/2026 el ZIP del autor lo marcaban
30 de 67, incluido el de Windows.

Lo que salta es sobre todo el `.exe`, que es el que modifica tu `Wow.exe`. Un
programa que le cambia cosas a otro programa se parece a un virus, y eso puede
disparar falsas alarmas. Si este es el caso o no, **no te lo puedo asegurar**,
porque no lo escribi yo. Fijate los resultados y decidilo vos.

Para mirarlo por tu cuenta, subi el ZIP del autor a https://www.virustotal.com
antes de instalarlo.

Es software de terceros que modifica tu juego. Si no te sentis comodo con eso,
no lo instales: GrillaPlacas no va a andar, pero no vas a romper nada.
