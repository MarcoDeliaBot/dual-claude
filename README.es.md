# Dual Claude · Claude desktop: dos o más cuentas a la vez en Windows

[English](README.md) · [Italiano](README.it.md) · **Español** · [Deutsch](README.de.md) · [Français](README.fr.md) · [Português](README.pt-BR.md) · [中文](README.zh-CN.md) · [日本語](README.ja.md) · [한국어](README.ko.md)

[![Buy me a coffee](https://img.shields.io/badge/%E2%98%95-Buy%20me%20a%20coffee-orange)](https://github.com/sponsors/MarcoDeliaBot?frequency=one-time)

*Esta traducción se hizo con IA. Si ves algún error, las correcciones son bienvenidas mediante pull request.*

Usa una **segunda (o tercera, ...) app de Claude desktop con otra cuenta**, a la vez que la principal, en Windows. Cada app adicional tiene su propia carpeta de datos, su propio botón en la barra de tareas y un icono de su propio color. Sin máquina virtual y sin un segundo usuario de Windows.

> Solución no oficial de la comunidad. No está afiliada a Anthropic ni cuenta con su respaldo. Depende de un comportamiento no documentado de la app y puede dejar de funcionar tras una actualización de Claude.

![Un solo PC. Dos Claude.](docs/images/overview.es.webp)

## Novedades de la versión 2.5

- **Ventana de cuentas.** El acceso directo *Dual Claude* muestra todas las cuentas del PC: puedes abrirlas, iniciar sesión, cambiar sus opciones o quitarlas.
- **Ventana de la pizarra.** El acceso directo *Claude Board* muestra las notas en tres columnas. Puedes escribir una, buscar en todas o devolver un trabajo a los pendientes.
- **Claude Code te avisa de las notas nuevas** al empezar una sesión, si marcas la casilla. Un trabajo que se quedó a medias vuelve a estar libre a las dos horas, y una segunda IA puede revisar un trabajo terminado.
- **La pizarra puede estar en varios PC**, en una carpeta que todos vean.
- **Una segunda aplicación de ChatGPT** con su propia cuenta, con `-App ChatGPT`.
- **Reapertura tras una actualización** de Claude y **copia de los chats de Claude Code** de la cuenta principal a otra.
- **[background-pills](https://github.com/MarcoDeliaBot/claude-code-background-pills)** como opción: una fila en Claude Code muestra el trabajo en segundo plano. wrong-once se instala ahora como plugin si el PC tiene Git, así también puede detener a Claude.
- **macOS y Linux**, de forma experimental. Consulta [macOS y Linux](#mac-linux).

## Novedades de la versión 2.4

- **Ventana de instalación.** Haz doble clic en `Setup.cmd`, marca lo que quieras y pulsa Instalar. Vuelve a abrirla para activar o desactivar algo. Habla los nueve idiomas de esta guía.
- **Otras IA en la pizarra.** ChatGPT (Codex), Cursor y otras IA del PC también pueden leer y escribir notas, si lo permites. Consulta [Pizarra compartida](#board).
- **Dos skills opcionales**, compartidas entre tus cuentas: [wrong-once](https://github.com/MarcoDeliaBot/wrong-once), que lleva la cuenta de los errores ya cometidos en un proyecto, y [reply-as-page](https://github.com/MarcoDeliaBot/reply-as-page), que responde con una página. Están desactivadas de forma predeterminada.

## Novedades de la versión 2.3

- **Pizarra compartida opcional**, donde las cuentas de Claude del PC se dejan ideas y trabajos. Se activa con `-Board`. Consulta [Pizarra compartida](#board).
- **Los scripts están ahora en `%USERPROFILE%\ClaudeProfiles\app`**, fuera de AppData. Antes, una instalación iniciada desde dentro de Claude podía dejar los accesos directos con los scripts antiguos.

## Novedades de la versión 2.2

- **Marco de color opcional** alrededor de las ventanas de un perfil, con su nombre en una pequeña etiqueta: así ves en qué cuenta estás escribiendo. Se activa con `-Frame`.

## Novedades de la versión 2.1

- **Funciona con nombres de usuario con letras acentuadas o asiáticas.** Antes, en esos PC, los accesos directos no hacían nada.
- **El perfil 2 ya no se confunde con los perfiles 20 a 29.**
- **Inicio de sesión más seguro.** Solo escucha un reenvío a la vez y los enlaces antiguos se ignoran.
- **Ajustes, memoria e historial de Claude Code separados** para un perfil, de forma opcional, con `-SeparateCode`.
- **Aparece un mensaje de error** si Claude no puede iniciarse, en lugar de nada. Si Windows se niega a iniciar la app directamente, se usa su alias `claude-desktop.exe`.

Para actualizar, descarga la nueva versión y ejecuta otra vez `Install.ps1` con las mismas opciones. La sesión sigue iniciada.

## Novedades de la versión 2

- **Las extensiones funcionan en la app adicional.** Su carpeta de datos ahora es `%USERPROFILE%\ClaudeProfiles\claude-2`, fuera de AppData. Con la carpeta de la versión 1, dentro de AppData, extensiones como Windows-MCP o Filesystem no se instalaban.
- **Perfiles numerados.** `-Number 3` prepara una tercera cuenta, `-Number 4` una cuarta, y así sucesivamente.
- **Botón y color de icono propios** para cada perfil: 2 azul, 3 verde, 4 morado, del 5 en adelante gris. Tu app principal mantiene el icono naranja.
- **`Move-ClaudeProfile.ps1`** copia un perfil de la versión 1 a la nueva carpeta, así la cuenta sigue con la sesión iniciada. Consulta [Actualizar desde la versión 1](#upgrade).

## Los problemas

Abrir una segunda instancia es lo fácil, y está explicado en muchos sitios:

```powershell
Claude.exe --user-data-dir="%LOCALAPPDATA%\Claude-Second"
```

Cuando Claude desktop está instalado como paquete MSIX (desde Microsoft Store o con el instalador MSIX), después fallan tres cosas.

### 1. No puedes iniciar sesión

Con el inicio de sesión de Google, el navegador devuelve el resultado a la app mediante un enlace `claude://login/...`.

1. Windows abre ese enlace a través del **registro de protocolo del paquete**. Esa vía ignora `HKCU\Software\Classes\claude`, así que editar el registro no sirve de nada, y además Claude reescribe esa clave cada vez que arranca.
2. Por eso el enlace siempre inicia Claude **sin** tu `--user-data-dir`, llega a la instancia **principal** y esta lo descarta.
3. Encima, si tu navegador ya tiene la sesión iniciada en claude.ai, la página de inicio de sesión no devuelve nada a la app.

Resultado: la segunda ventana se queda para siempre en la pantalla de inicio de sesión.

### 2. Las extensiones no se instalan

Windows desvía los archivos que una app empaquetada escribe en AppData a una copia privada, en `%LOCALAPPDATA%\Packages\Claude_...\LocalCache`. Con la carpeta de datos en AppData, extensiones como Windows-MCP o Filesystem no se instalan en la segunda app. La causa probable: el instalador de extensiones de Claude comprueba dónde está realmente su carpeta de trabajo y la rechaza si está en otro sitio. Una carpeta de datos fuera de AppData no se desvía, y ahí las extensiones se instalan.

### 3. Un solo botón para las dos

Windows agrupa los botones de la barra de tareas por identificador de app, y las dos instancias tienen el mismo. Las dos ventanas quedan bajo el mismo icono naranja.

## La solución

- `Watch-ClaudeLogin.ps1` se queda escuchando unos minutos a que Windows lance Claude con el enlace `claude://login/...`, e inicia la instancia adicional con **el mismo enlace**. El bloqueo de instancia única de Electron se lo pasa a la ventana que ya está abierta, y esta completa el inicio de sesión. Solo se reenvían los enlaces `claude://login/`, y los códigos de un solo uso que contienen nunca se escriben en el log. Solo lo necesitas para el primer inicio de sesión (o después de cerrar sesión).
- La carpeta de datos del perfil N es `%USERPROFILE%\ClaudeProfiles\claude-N`, fuera de AppData.
- `Start-ClaudeSecondary.ps1` inicia la instancia y luego da a sus ventanas su propio identificador de app (`ClaudeProfiles.ClaudeN`) y su propio icono. Windows lo olvida cuando una ventana se cierra, así que el acceso directo lo vuelve a aplicar en cada inicio. El archivo del icono también está fuera de AppData: para las ventanas de una app empaquetada, la barra de tareas muestra un icono en blanco si el archivo está en AppData.

## Requisitos

- Windows 10/11
- Claude desktop instalado como **paquete MSIX**, desde Microsoft Store o con el instalador MSIX. La app está en `C:\Program Files\WindowsApps\Claude_...`. Para comprobarlo:

  ```powershell
  Get-AppxPackage -Name Claude | Select-Object Version, SignatureKind
  ```

  Si muestra una versión, todo bien. `SignatureKind` es `Store` para Microsoft Store y `Developer` para el instalador MSIX: los dos funcionan. Si no muestra nada, esta herramienta no te sirve.
- Windows PowerShell 5.1 (incluido)

## Instalación

1. Descarga o clona este repositorio. Si descargas el ZIP, los archivos quedan en una carpeta llamada `dual-claude-main`.
2. Ejecuta en PowerShell, desde la carpeta que contiene `scripts`:

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\Install.ps1
```

La forma fácil: haz doble clic en `Setup.cmd` en la carpeta principal, marca lo que quieras y pulsa Instalar. Con opciones, `Setup.cmd` omite la ventana.

Esto prepara el perfil 2 y crea dos accesos directos en el menú Inicio y en el escritorio:

| Acceso directo | Qué hace |
|---|---|
| **Claude 2** | Abre la segunda app de Claude. Es el que usarás a diario. |
| **Claude 2 - Login** | Abre la segunda app y el reenvío del inicio de sesión durante 10 minutos. Úsalo solo para iniciar sesión. |

Para una tercera cuenta, ejecútalo otra vez con `-Number 3`: obtienes **Claude 3** y **Claude 3 - Login**.

| Perfil | Carpeta de datos | Icono |
|---|---|---|
| 1 (tu app principal) | sin cambios | naranja |
| 2 | `%USERPROFILE%\ClaudeProfiles\claude-2` | azul |
| 3 | `%USERPROFILE%\ClaudeProfiles\claude-3` | verde |
| 4 | `%USERPROFILE%\ClaudeProfiles\claude-4` | morado |
| del 5 en adelante | `%USERPROFILE%\ClaudeProfiles\claude-N` | gris |

Opciones: `-Number 3` para otro perfil, `-Name "Claude Trabajo"` para cambiar el nombre de los accesos directos, `-DataDir "D:\Claude\trabajo"` para usar otra carpeta de datos (mantenla fuera de AppData), `-NoDesktop` para crearlos solo en el menú Inicio. La opción `-ProfileName` de la versión 1 sigue funcionando, pero vuelve a poner la carpeta de datos en AppData: no se recomienda. `-SeparateCode` da a las sesiones de Claude Code de este perfil su propia carpeta, `%USERPROFILE%\.claude-N` (empieza vacía; sin esta opción, todos los perfiles comparten `%USERPROFILE%\.claude`). `-Frame` dibuja alrededor de las ventanas un marco del color del perfil, con su nombre. Mantiene un proceso oculto de PowerShell mientras el perfil está abierto. `-Board`, `-OtherAIs`, `-WrongOnce` y `-ReplyAsPage` activan la pizarra, la pizarra para otras IA y las dos skills en todas tus cuentas. Si omites una, se queda como está; `-WrongOnce:$false` la desactiva. Una skill que instalaste tú nunca se sustituye ni se elimina. `-BoardNews` hace que Claude Code te diga qué notas esperan, `-BoardDir "Z:\pizarra"` pone la pizarra en otra carpeta, `-KeepOpen` vuelve a abrir el perfil tras una actualización de la aplicación, `-BackgroundPills` añade ese plugin y `-App ChatGPT` prepara una segunda aplicación de ChatGPT en lugar de Claude. wrong-once necesita Python 3.9 o posterior. Si el PC tiene Git se instala como plugin y también puede detener a Claude; sin Git solo se copian sus instrucciones.

<a id="board"></a>

## Pizarra compartida

![«Pasa este trabajo a Claude 2» «Lee la pizarra» Claude 1, Claude 2, ChatGPT](docs/images/board.es.webp)

- Instala con `-Board` para tener la carpeta `%USERPROFILE%\ClaudeProfiles\board`. Cada nota es un archivo y pasa de `todo` (pendiente) a `taken` (en curso) y a `done` (hecho), así dos Claude no hacen el mismo trabajo.
- **Claude Code** conoce la pizarra por sí solo, en la app principal y en los perfiles adicionales. En uno di *«pasa este trabajo a Claude 1»* y en el otro *«lee la pizarra»*.
- **Un chat** necesita la extensión Filesystem con acceso a esa carpeta. Después di: *«lee el README de la carpeta board y síguelo»*.
- **ChatGPT, Cursor y otras IA** también pueden usar la pizarra, con `-OtherAIs`. Añade las instrucciones a `%USERPROFILE%\.agents\skills`, la carpeta que leen esas apps. En la app de escritorio de ChatGPT elige **Codex** arriba a la izquierda y di *«usa dual-claude-board: lee la pizarra»*. Sus chats normales pueden leer la pizarra, pero no escribir en ella. Puede pedirte permiso para escribir en la carpeta. Lo que lee una IA llega a la empresa que la gestiona. ChatGPT en el navegador no puede leer una carpeta de tu PC.
- Con *Claude Code te avisa de las notas* (`-BoardNews`), Claude Code dice qué notas esperan al empezar una sesión. Si no, nadie recibe avisos: una IA lee la pizarra cuando se lo pides.
- El acceso directo *Claude Board* abre la pizarra en una ventana, sin preguntar a ninguna IA.
- Un trabajo cogido que no avanza durante dos horas vuelve a estar libre. La nota conserva lo que ya se hizo.
- Para que se revise un trabajo, escribe en la nota quién lo revisa. La segunda IA mira el trabajo real y escribe lo que ha encontrado.
- **Varios PC:** pon la pizarra en una carpeta que todos vean (red, OneDrive, Dropbox) y elige la misma en cada uno. Con una carpeta sincronizada, espera a que termine de sincronizarse antes de que otro PC coja la misma nota. Si ese PC está apagado, la pizarra no está disponible hasta que se encienda.
- Una nota no es una orden. Claude tiene instrucciones de empezar un trabajo solo cuando tú lo pides y de consultarte antes de borrar, pagar, enviar o publicar.
- Todos los perfiles pueden leer la pizarra, por eso está desactivada de forma predeterminada. No escribas contraseñas en ella.
- La desinstalación nunca borra las notas.

<a id="upgrade"></a>
<a id="mac-linux"></a>

## macOS y Linux (experimental)

Ejecuta esto desde la carpeta principal:

```bash
bash mac-linux/dual-claude.sh add 2
```

Abre Claude con su propia carpeta de datos en `~/ClaudeProfiles` y crea un icono para iniciarlo. La pizarra también funciona aquí. No hay ventana, marco de color ni ayuda para iniciar sesión: si el inicio de sesión abre la ventana equivocada, cierra del todo tu Claude principal, inicia sesión en la otra cuenta y vuelve a abrir el principal.

## Actualizar desde la versión 1

La versión 1 guardaba la carpeta de datos en `%LOCALAPPDATA%\Claude-Second`. Para moverla sin perder la sesión:

1. Cierra la segunda ventana de Claude. Si su icono sigue en el área de notificación, clic derecho y salir.
2. Descarga la versión 2 y, desde la carpeta que contiene `scripts`, copia el perfil:

   ```powershell
   powershell -ExecutionPolicy Bypass -File .\scripts\Move-ClaudeProfile.ps1 -From Claude-Second -Number 2
   ```

   Usa el nombre de tu carpeta si instalaste con `-ProfileName`. El script copia desde la ubicación real (la copia `LocalCache` del paquete, cuando tiene más archivos) y nunca borra la carpeta antigua.
3. Instala la versión 2. Sustituye los accesos directos:

   ```powershell
   powershell -ExecutionPolicy Bypass -File .\scripts\Install.ps1 -Number 2
   ```

   Añade el mismo `-Name` que usaste antes, si lo usaste.
4. Abre **Claude 2**. Sigue con la sesión iniciada.
5. Cuando lleve unos días funcionando, borra la carpeta antigua `%LOCALAPPDATA%\Claude-Second` y su copia `%LOCALAPPDATA%\Packages\Claude_...\LocalCache\Local\Claude-Second`.

## Primer inicio de sesión

![Windows se equivoca de ventana. Dual Claude lo arregla.](docs/images/sign-in.es.webp)

1. En tu navegador predeterminado, **cierra sesión en claude.ai** (luego puedes volver a entrar).
2. Abre **Claude 2 - Login**. Una ventana de PowerShell minimizada se pone a escuchar y se abre la segunda ventana de Claude.
3. En la **segunda ventana de Claude**, haz clic en **Continuar con Google** (Continue with Google) (o Apple). La reconocerás porque se queda en la pantalla de inicio de sesión y tiene su propio botón azul en la barra de tareas.
4. En el navegador, elige la cuenta que quieres para la segunda app.
5. Cuando el navegador pregunte **"¿Abrir Claude?"** ("Open Claude?"), confirma.
6. En pocos segundos la segunda ventana inicia sesión. La escucha se detiene sola a los 10 minutos.

A partir de ahí, basta con abrir **Claude 2**.

## Si el inicio de sesión no funciona

Revisa los dos logs:

- `%TEMP%\claude-secondary-login.log` debe contener `Forwarded to the secondary instance: claude://login/google-auth`.
- `%USERPROFILE%\ClaudeProfiles\claude-2\logs\main.log` debe contener `[oauth] obtained new token` justo después.

Causas habituales:

- **No hay ninguna línea "Forwarded":** el navegador sigue con la sesión iniciada en claude.ai (cierra sesión y vuelve a intentarlo), o ya pasaron los 10 minutos de escucha (abre de nuevo **Claude 2 - Login**).
- **Hay "Forwarded" pero no token:** el enlace era antiguo. El enlace de inicio de sesión vale unos 30 minutos y solo funciona el último: vuelve a hacer clic en **Continuar con Google** en la segunda ventana y repite el inicio de sesión.

Justo después de iniciar sesión pueden aparecer líneas `AbortError` en `main.log`. Son inofensivas.

## Consejos

- Abre siempre un perfil adicional con su acceso directo. El acceso directo da a su ventana su propio botón en la barra de tareas. Si la abres de otra forma, comparte el botón de la app principal hasta que la vuelvas a abrir con el acceso directo.
- Si cierras la segunda ventana con la X, Claude sigue funcionando en el área de notificación. Abre **Claude 2** otra vez para recuperarla.
- Para anclarla a la barra de tareas: Inicio → escribe `Claude 2` → clic derecho → *Anclar a la barra de tareas* (*Pin to taskbar*). Windows no permite que los scripts anclen elementos.
- El log del reenvío está en `%TEMP%\claude-secondary-login.log`.

## Desinstalación

```powershell
powershell -ExecutionPolicy Bypass -File .\scripts\Uninstall.ps1 -Number 2
```

Añade `-RemoveProfile` para borrar también los datos locales de esa cuenta (cierra antes su ventana). Usa los mismos `-Number`, `-Name` y `-DataDir` que en la instalación.

## Limitaciones

- La versión 1 se probó en dos equipos con Windows 11 (uno de ellos con una compilación Insider Preview) e inicio de sesión de Google, ambos con Claude desktop instalado con el instalador MSIX (`SignatureKind` `Developer`, versión 18.35363 en el primero). En el segundo equipo funcionó una instalación desde cero siguiendo solo este README.
- La versión 2 se probó en un equipo con Windows 11 y Claude desktop 19.9903.1 del instalador MSIX: perfiles del 2 al 11 con sus botones e iconos, Windows-MCP en el perfil 2, y un perfil con la sesión iniciada copiado a la nueva carpeta, que siguió con la sesión iniciada. El reenvío del inicio de sesión no se volvió a probar con la versión 2: solo cambió su carpeta de datos.
- La versión 2.1 se prueba automáticamente en las máquinas Windows de GitHub con un sustituto de la app Claude: accesos directos, ID de la barra de tareas, reenvío del inicio de sesión, copia y desinstalación. Aún no se ha probado con un inicio de sesión real.
- El marco de la versión 2.2 se prueba de la misma manera y se ha comprobado en la app real: Windows 11, Claude desktop 20.10192.1, perfil 2.
- La pizarra de la versión 2.3: su instalación se prueba de la misma manera. Dos cuentas reales se pasaron un trabajo y la respuesta, desde chats con la extensión Windows-MCP (Windows 11, Claude desktop 20.10192.1). Aún no se ha probado en sesiones de Claude Code.
- Versión 2.4: la ventana y sus opciones se prueban de la misma manera, y la ventana se revisó a la vista en Windows 11. La app de escritorio de ChatGPT (26.1215, en modo Codex) y Codex CLI 0.160.1 tomaron cada una una nota de Claude, hicieron el trabajo y dejaron una respuesta. Cursor y otras IA no se han probado.
- Versión 2.5: cada función nueva se prueba de la misma manera. En un PC real (Windows 11) se comprobaron: el aviso de notas con Claude Code 2.1.358, la revisión de una segunda IA (Codex CLI 0.180 encontró un error dejado a propósito), la instalación y eliminación de background-pills, las dos ventanas, una segunda aplicación de ChatGPT junto a la primera, hasta su apertura, las notas pasadas entre dos PC en ambos sentidos y 199 chats copiados que la otra cuenta cargó. Aún sin probar con datos reales: el inicio de sesión en ese segundo ChatGPT, la reapertura tras una actualización real y continuar un chat copiado en la otra cuenta. El script para macOS y Linux solo se probó con un sustituto de la aplicación.
- Cowork en un perfil adicional no se ha probado. Proyectos similares indican que necesita la carpeta de datos directamente en `%APPDATA%` y que funciona en un solo perfil a la vez.
- El paquete de Microsoft Store debería comportarse igual, pero no se ha probado. El inicio de sesión con Apple debería seguir el mismo camino, pero no se ha probado.
- Una instalación que no sea un paquete MSIX no está soportada.
- La instancia principal y las adicionales tienen sesión, ajustes de la app, extensiones y servidores MCP separados. Los ajustes, la memoria y el historial de Claude Code se comparten, salvo que instales con `-SeparateCode`.
- Si Anthropic añade el cambio de cuenta integrado, usa eso.

## Apoya el proyecto

Si esto te ahorró tiempo, puedes [invitarme a un café ☕](https://github.com/sponsors/MarcoDeliaBot?frequency=one-time).

## Licencia

[MIT](LICENSE)

El marco está adaptado de [claude-desktop-multi-account](https://github.com/skippzz/claude-desktop-multi-account), de skippzz (MIT).
