# GrillaPlacas

Grilla de placas enemigas para World of Warcraft 3.3.5a.

Sirve para pegarle a varios adds sin cambiar de objetivo. Te muestra una
grilla con todos los enemigos que tienen placa visible, con su vida y tus DoTs,
y podes castear sobre cualquiera pasando el mouse por encima.

Pensado para brujos, sacerdotes sombra, druidas y cualquier clase que tenga que
mantener DoTs en varios objetivos a la vez.

> **Usarlo corre por cuenta de cada uno.** Ni el addon ni el parche que necesita
> tienen garantia, y no me hago responsable por lo que pase con tu compu, tu
> juego o tu cuenta. Antes de instalar nada, lee la seccion
> [Responsabilidad](#9-responsabilidad).

---

## 1. Requisito: el parche del cliente

GrillaPlacas **no funciona con un cliente 3.3.5a de fabrica**. Necesita
AwesomeWotlk, un parche que le agrega al juego la capacidad de identificar cada
placa enemiga por separado.

Usa la **version 39** de noname08662, que es la unica probada con el addon. Que
pasa con las otras esta explicado en
[PARCHE.md](https://github.com/NawomeUI/GrillaPlacas/blob/main/PARCHE.md).

> **Ojo, hay otro repositorio con el mismo nombre.** El de FrostAtom es el
> proyecto original y quedo en 2022. **Con esa version GrillaPlacas no
> funciona:** las celdas aparecen, pero al clickearlas el hechizo no sale.

### Instalacion del parche

El parche **no esta en este repositorio y nunca lo va a estar**: se baja del
repositorio de su autor, que es noname08662.

**Descarga:** https://github.com/noname08662/awesome_wotlk/releases/tag/v39

El archivo es `AwesomeWotLK_v39.zip`. Los que dicen "Source code" no sirven.

> Se baja de ahi a proposito, y no de aca, por dos razones. Primero, asi tenes
> el archivo que publico el autor y no una copia hecha por otro. Segundo, es un
> programa que modifica el ejecutable del juego, y eso lo tenes que bajar de
> quien lo hizo, no de un tercero. En `PARCHE.md` esta explicado que hace cada
> archivo y por que los antivirus lo marcan.

1. **Cerra el juego.**
2. Guarda una copia de tu `AwesomeWotlkLib.dll` actual si ya tenias una.
3. Copia a la raiz de tu carpeta del juego, donde esta el `Wow.exe`:
   - `AwesomeWotlkLib.dll`
   - `skia.dll`
   - `AwesomeWotlkPatch.exe`
4. Copia la carpeta `Interface\AddOns\AwesomeCVar` a tu `Interface\AddOns`.
5. **Arrastra tu `Wow.exe` sobre `AwesomeWotlkPatch.exe`.** Esto hace dos cosas:
   engancha la DLL al ejecutable y le aplica el parche de memoria, que le permite
   usar hasta 4 GB en vez de 2.

### El paso 5 no es opcional: tambien es el parche de memoria

De fabrica el WoW solo puede usar 2 GB de memoria, aunque tu PC tenga mucha mas.
La version 39 del parche ocupa bastante, y con varios addons se llega a ese
limite. Cuando pasa, el juego se cierra solo con un mensaje como este:

```
No hay suficientes recursos de memoria disponibles para procesar este comando.
File: .\MapObjRead.cpp
```

La solucion es subirle ese limite a 4 GB al `Wow.exe`. Eso es el parche de
memoria, que tambien vas a ver nombrado como parche de 4 GB o LAA. **Ya lo aplica
el `AwesomeWotlkPatch.exe` en el paso 5, no hace falta bajar otra cosa.**

Si igual se te cierra con ese error, lo podes aplicar aparte con el 4GB Patch de
NTCore, que hace solamente eso:

https://ntcore.com/4gb-patch/

Se abre, se elige el `Wow.exe` y listo. Guarda solo una copia del original y sirve
en Windows de 64 bits. Tampoco es mio, usarlo corre por tu cuenta.

### Como verificar que quedo bien

Entra al juego y escribi:

```
/grilla test
```

Tiene que decir `UnitTokenFromGUID: si`. Si dice que no, la DLL no se cargo,
es vieja o es la de FrostAtom.

---

## 2. Instalacion del addon

Baja el ZIP de la ultima version:
https://github.com/NawomeUI/GrillaPlacas/releases/latest

Es el que se llama `GrillaPlacas` y el numero. Extrae la carpeta `GrillaPlacas`
dentro de tu `Interface\AddOns`.

Te tiene que quedar asi:

```
Interface\AddOns\GrillaPlacas\GrillaPlacas.toc
```

Activa las placas enemigas en el juego con la tecla **V**.

---

## 3. Arranque rapido

Tres pasos y ya esta andando.

1. Escribi `/grilla` para abrir el panel.
2. Pestana **Grilla**, elegi un preset: Lista, Dos columnas o Compacto.
3. Armate un macro de mouseover por cada DoT (abajo esta el modelo) y poneselo
   a las teclas que ya usas.

Listo. Pasa el mouse por una celda de la grilla, apreta tu tecla y el DoT va a
ese add sin que cambies de objetivo.

---

## 4. Como le pegas a las celdas

Hay dos formas, y con ninguna de las dos hace falta cambiar de objetivo.

### Con tus propios macros de mouseover

Es lo mas simple y lo que menos se rompe. Un macro por hechizo, con la forma
de siempre:

```
#showtooltip
/cast [@mouseover,harm,nodead][] Corruption
```

El `[@mouseover,harm,nodead]` manda el hechizo a lo que tengas debajo del
cursor si es un enemigo vivo. El `[]` del final es el que hace que, con el
mouse en el aire, la tecla siga funcionando sobre tu objetivo normal.

Las celdas de la grilla cuentan como mouseover, asi que pasas el mouse por una
celda, apretas tu tecla y el DoT va ahi.

Esto es tuyo, no del addon: la grilla solo es el destino.

### Con clicks sobre la celda

En la pestana **Clicks** le asignas un hechizo a cada boton del mouse (izq,
der, rueda, y las combinaciones con shift, ctrl y alt). De fabrica el click
izquierdo targetea y el derecho pone en foco.

El casteo por click va al enemigo de esa celda, no a lo que tengas debajo del
mouse. Si justo ese enemigo desaparece y entra otro en su lugar, la celda pasa a
ser del nuevo.

> **Que paso con el mouseover automatico por teclas.** Hasta la 1.14 el addon
> podia leer tus bindeos y reescribirte las teclas solo, para no tener que
> armar macros. Daba demasiados problemas (en la 1.13 cambiaba el objetivo solo
> y hacia parpadear las barras) y lo saque entero en la 1.15. El addon ya no
> toca tus bindeos, no escribe macros y no usa `/target` en ningun lado. Si
> venis de una version vieja, los datos que habia guardados se borran solos al
> entrar.

---

## 5. El panel

`/grilla` abre el panel. Tiene cuatro pestanas.

### Grilla

Tres presets y despues deslizadores para afinar: cuantas celdas mostrar,
columnas, ancho, alto, separacion y escala. Al costado te dice **cuantos pixeles
ocupa la grilla en pantalla**, asi la dejas del tamano que te entre.

| Preset | Celda | Columnas | Ocupa |
|---|---|---|---|
| Lista | 180x30 | 1 | 182 x 396 |
| Dos columnas | 150x46 | 2 | 304 x 288 |
| Compacto | 110x42 | 3 | 336 x 176 |

Tambien estan las opciones de mostrar solo en combate, solo enemigos, y el boton
para mover la grilla de lugar.

### Aspecto

- Tamano de letra
- Cuantos DoTs mostrar por celda
- Tamano de icono, con 0 = automatico. Al lado te dice de cuantos pixeles
  quedaron y en cuantas filas, y te avisa en rojo si quedan muy chicos
- Donde van los iconos: dentro de la celda, afuera a la derecha, o abajo
  pisando la esquina
- A que porcentaje restante el icono se pone en rojo avisando que el DoT se
  vence
- Barra de vida roja fija o con gradiente verde a rojo
- Mostrar el porcentaje de vida
- Mostrar la marca de banda
- Con que hechizo medir el fuera de rango

### Clicks

Que hace cada click del mouse sobre una celda, y el modo de casteo del click.
Podes poner un hechizo, `target`, `focus`, o una macro empezando con `/`. En la
macro, `@placa` se reemplaza por el enemigo de la celda.

### Extras

Tres agregados que se prenden y apagan por separado.

**Retrato.** La carita del add a la izquierda, del alto de la celda. Si la celda es
muy baja no entra y se saltea solo. Le quita lugar al nombre, y el panel te avisa
si quedaron pocas letras.

**Barra de casteo.** Una franja fina abajo de la vida, con el nombre del hechizo y
su icono. Amarilla cuando castea y azul cuando canaliza, y en ese caso se vacia en
vez de llenarse. El alto se calcula solo o lo fijas a mano.

**Franja de amenaza.** Una barra en el borde izquierdo. El alto dice cuanta amenaza
tenes y el color, como estas:

- verde: lo tenes firme
- amarillo: lo tenes, pero te lo estan por sacar
- naranja: lo perdiste, pero todavia tenes mas amenaza que el que lo tiene
- rojo: le pega a otro

Al lado aparece cuanta ventaja le sacas al que te sigue. Arriba de 100 tenes mas
amenaza que el resto del grupo. Fuera de pelea no aparece.

---

## 6. Comandos

```
/grilla                      abre el panel
/grilla estilo 1|2|3         presets de aspecto
/grilla iconos dentro|fuera|abajo
/grilla bind <clave> <hechizo|target|focus|/macro|borrar>
/grilla binds
/grilla modo spell|macro
/grilla rango <hechizo>
/grilla mover
/grilla tokens N
/grilla test                 diagnostico
/grilla reset
```

---

## 7. Si algo no anda

### El juego se cierra con error de memoria

A tu `Wow.exe` le falta el parche de memoria. Arrastralo sobre
`AwesomeWotlkPatch.exe`, que lo aplica. Si no alcanza, esta el 4GB Patch de
NTCore: https://ntcore.com/4gb-patch/

El detalle esta en la seccion 1.

### La grilla no muestra nada

- Activa las placas enemigas con **V**
- `/grilla test` tiene que decir `UnitTokenFromGUID: si`
- Fijate que `nameplateShowEnemies` este en 1 y que haya enemigos a la vista

### El casteo no sale al pasar el mouse

- La condicion del macro tiene que ser `[@mouseover,harm,nodead][]`
- El add de la celda tiene que estar vivo y ser hostil
- `/grilla test` te dice si la API del parche esta respondiendo
- Si ahi dice `UnitTokenFromGUID: no`, tenes otra version del parche, seguramente
  la de FrostAtom. Mira la seccion 1

### Se me cambia el objetivo solo

De fabrica, el click izquierdo sobre una celda selecciona a ese enemigo. Si no lo
queres, cambialo en la pestana **Clicks**.

Si te pasa sin clickear una celda, no deberia ser el addon, que no cambia el
objetivo por su cuenta. Fijate si tenes otro addon de placas o de barras con
auto-target, o el click-to-move del juego.

### Apreto Enter en el chat y no manda el mensaje

No es el teclado. Cuando un comando de chat de cualquier addon tira un error de
Lua, el juego aborta el envio del mensaje y parece que Enter no responde.
Instala BugSack y BugGrabber: el ultimo error te dice que addon fue.

GrillaPlacas no deberia causarte esto. Sus comandos estan envueltos de forma que
si algo falla te lo dice por pantalla y el chat sigue funcionando. Si te pasa,
lo mas probable es que sea otro addon.

### En combate no me deja cambiar cosas

Es una restriccion del juego, no del addon. Los bindeos y el rearmado de la
grilla no se pueden tocar en combate. El addon lo deja pendiente y lo aplica
solo cuando salis.

---

## 8. Detalles que conviene saber

Si el add tiene una marca de banda (calavera, cuadrado, luna, lo que sea),
la celda la muestra a la izquierda del nombre y el nombre se corre solo para
no quedar tapado. Se apaga desde la pestana Aspecto.

Una celda agarra su lugar y no se mueve hasta que el add muere o sale de
pantalla, asi no te cambia de lugar mientras clickeas.

Si entras en combate mientras movias la grilla, queda fija donde estaba.

Los ajustes de aspecto se guardan por cuenta. Los clicks, por personaje.

El addon no toca tus macros, no toca tus bindeos y no escribe nada fuera de su
propio archivo de configuracion.

---

## 9. Responsabilidad

Usar GrillaPlacas, el parche o los dos corre por cuenta de cada uno. Si los
instalas es decision tuya, y el riesgo tambien.

- El addon es gratis y se entrega tal como esta, sin garantia de ningun tipo. No
  prometo que funcione en tu cliente ni que no tenga errores.
- El parche no es mio. No lo hice, no lo distribuyo, no lo controlo y no respondo
  por lo que haga.
- Modificar el cliente puede ir contra las reglas del servidor donde jugas. Si te
  desconectan, te sancionan o perdes la cuenta, es asunto tuyo.
- No me hago responsable por fallas, perdida de archivos, problemas en tu compu
  ni ningun otro perjuicio que salga de usar el addon o el parche.

Este proyecto no tiene relacion con Blizzard, con ningun servidor ni con los
autores del parche. World of Warcraft es marca de Blizzard Entertainment.

Si no estas de acuerdo con algo de esto, no lo instales.
