# Remote Screen PC → Tablet (KDE Plasma Wayland + Sunshine + Moonlight)

Automatización para usar una tablet (Android o iPadOS) como **segunda pantalla inalámbrica extendida** de una PC con Linux (KDE Plasma en Wayland), creando un monitor virtual bajo demanda (`Virtual-Tablet`) y transmitiéndolo a baja latencia mediante **Sunshine** y **Moonlight**.

---

## ¿Cómo funciona?

```text
[PC Linux - KDE Plasma Wayland]
  1. krfb-virtualmonitor crea la pantalla virtual extendida "Virtual-Tablet"
  2. Sunshine captura exclusivamente "Virtual-Tablet" vía xdg-desktop-portal
         │
         ▼  (Red local Wi-Fi / LAN, baja latencia)
[Tablet con Moonlight]
  3. Recibe el escritorio extendido en pantalla completa
```

Cuando cierras la ventana de terminal o presionas `Ctrl+C`, el script detiene automáticamente tanto **Sunshine** como el **monitor virtual**, devolviendo el escritorio a su configuración normal. Además, antes de arrancar:
* Detiene servicios o procesos previos/colgados de Sunshine (evitando conflictos en los puertos UDP `47998-48000`).
* Valida dependencias y verifica que `output_name` en `~/.config/sunshine/sunshine.conf` coincida con `Virtual-Tablet`.

---

## Requisitos previos

### En la PC (Host)
* **Linux con KDE Plasma en Wayland** (probado en Fedora KDE Plasma; `krfb-virtualmonitor` utiliza los protocolos de monitor virtual de KWin/KDE).
* **`krfb`** (provee el binario `krfb-virtualmonitor`).
* **[Sunshine](https://github.com/LizardByte/Sunshine)** (servidor de streaming compatible con Moonlight).

### En la Tablet (Cliente)
* **[Moonlight](https://moonlight-stream.org/)** instalado (disponible en Google Play, F-Droid y App Store).
* Estar conectada a la **misma red local** que la PC (se recomienda Wi-Fi 5 GHz / Wi-Fi 6 para menor latencia).

---

## 1. Instalar dependencias en la PC

### Fedora (KDE Plasma)
```bash
# 1. Monitor virtual de KDE
sudo dnf install krfb

# 2. Sunshine (desde COPR oficial de LizardByte o paquete RPM en GitHub Releases)
sudo dnf copr enable lizardbyte/stable
sudo dnf install Sunshine
```

### Arch Linux (KDE Plasma)
```bash
sudo pacman -S krfb
# Sunshine (desde AUR, ej. con yay)
yay -S sunshine
```

### Ubuntu / Kubuntu / Debian (KDE Plasma Wayland)
```bash
sudo apt install krfb
```
Para **Sunshine**, descarga el paquete `.deb` oficial desde [LizardByte/Sunshine Releases](https://github.com/LizardByte/Sunshine/releases) e instálalo con `sudo apt install ./sunshine-*.deb`.

> **Nota sobre permisos en Wayland:** Si Sunshine se instaló manualmente o solicita permisos de captura/entrada, revisa la [guía de Linux de Sunshine](https://docs.lizardbyte.dev/projects/sunshine/latest/md_docs_2getting__started.html#linux) (por ejemplo, permisos de `uinput` si quieres usar el táctil/teclado desde la tablet).

---

## 2. Instalar este repositorio

Clona el proyecto y ejecuta el instalador:

```bash
git clone https://github.com/jhoandavidpll/remote_screen_pc_tablet.git
cd remote_screen_pc_tablet

# Instalación básica (script en ~/.local/bin + lanzador en el menú de aplicaciones)
./install.sh
```

Opciones útiles del instalador:

```bash
# Crear también un acceso directo en el Escritorio y copiar la config base de Sunshine (si no existe)
./install.sh --desktop --sunshine-config
```

Para desinstalar:

```bash
./uninstall.sh
```

---

## 3. Configurar Sunshine

Para que Sunshine transmita **únicamente la pantalla virtual** (`Virtual-Tablet`) y funcione correctamente en Wayland, configura `~/.config/sunshine/sunshine.conf` (puedes usar como base [`config/sunshine.conf.example`](config/sunshine.conf.example)):

```ini
capture = portal
encoder = vaapi
output_name = Virtual-Tablet
qp = 20
stream_audio = disabled
```

### Ajustes importantes según tu PC
* **`encoder`**:
  * `vaapi`: GPUs **AMD** e **Intel** (recomendado en Linux).
  * `nvenc`: GPUs **NVIDIA** (requiere drivers propietarios).
  * `software`: codificación por CPU (útil como respaldo si falla el hardware).
* **`output_name`**: debe coincidir con `Virtual-<MONITOR_NAME>`. Con el valor por defecto del script es `Virtual-Tablet`.
* **`stream_audio`**: déjalo en `disabled` si prefieres que el sonido salga por los parlantes/audífonos de la PC, o cámbialo a `enabled` para enviarlo a la tablet.

También puedes editar estos valores y crear tu usuario/contraseña de administrador abriendo la interfaz web de Sunshine mientras esté activo:
**`https://localhost:47990`**

> **Recomendación (servicio systemd):** Si solo vas a iniciar Sunshine con `pantalla-tablet`, desactiva su servicio de inicio automático para evitar instancias duplicadas en segundo plano:
> ```bash
> systemctl --user disable --now app-dev.lizardbyte.app.Sunshine.service sunshine.service 2>/dev/null || true
> ```

---

## 4. Abrir puertos en el Firewall

Si tu PC tiene firewall activo, Moonlight necesitará acceso a los puertos de Sunshine:

### Fedora (`firewalld`)
```bash
sudo firewall-cmd --permanent --add-port=47984/tcp
sudo firewall-cmd --permanent --add-port=47989/tcp
sudo firewall-cmd --permanent --add-port=47990/tcp
sudo firewall-cmd --permanent --add-port=48010/tcp
sudo firewall-cmd --permanent --add-port=47998-48000/udp
sudo firewall-cmd --permanent --add-port=48002/udp
sudo firewall-cmd --permanent --add-port=48010/udp
sudo firewall-cmd --reload
```

### Ubuntu / Debian (`ufw`)
```bash
sudo ufw allow 47984,47989,47990,48010/tcp
sudo ufw allow 47998:48000/udp
sudo ufw allow 48002,48010/udp
```

---

## 5. Emparejar y configurar Moonlight en la tablet

1. Inicia **Pantalla Tablet** en la PC (desde el menú de aplicaciones, el acceso directo o ejecutando `pantalla-tablet`).
2. Anota la **IP local** que aparece en la consola.
3. Abre **Moonlight** en la tablet:
   * Si no detecta la PC automáticamente, toca **`+`** y agrega la IP local.
   * Toca la PC para iniciar el emparejamiento; Moonlight te mostrará un **PIN de 4 dígitos**.
4. En la PC, abre **`https://localhost:47990`** → pestaña **PIN**, ingresa el PIN y confirma.
5. En Moonlight selecciona la aplicación **Desktop**.

### Recomendaciones dentro de Moonlight
* **Resolución:** igual a la configurada en el script (ej. `1080p` para `1920x1080` o resolución nativa de tu tablet).
* **FPS:** `60 FPS` (o `120 FPS` si tu tablet y Wi-Fi lo soportan).
* **Bitrate:** `15 - 30 Mbps` en Wi-Fi 5 GHz suele dar texto muy nítido para productividad.

---

## 6. Uso diario y personalización

### Desde el entorno gráfico
Busca **"Pantalla Tablet"** en el menú de aplicaciones de KDE (o haz doble clic en el acceso directo del Escritorio si usaste `--desktop`). Se abrirá una terminal mostrando la IP; ciérrala o presiona `Ctrl+C` cuando termines de usar la tablet.

### Desde la terminal
```bash
# Uso por defecto: 1920x1080 a escala 1 (recomendado y estable con VA-API + Wayland Portal)
pantalla-tablet

# Cambiar resolución (debe coincidir con la configurada en Moonlight)
pantalla-tablet 1280x720
pantalla-tablet 1920x1200
```

| Variable de entorno | Valor por defecto | Descripción |
| :--- | :--- | :--- |
| `MONITOR_NAME` | `Tablet` | Nombre base del monitor virtual (genera `Virtual-<MONITOR_NAME>`). |
| `MONITOR_RES` | `1920x1080` | Resolución por defecto si no se pasa como primer argumento (conviene que coincida con la resolución elegida en Moonlight). |
| `MONITOR_SCALE` | `1` | Factor de escala pasado a `krfb-virtualmonitor`. **Mantén `1` (100%)**: el escalado fraccional en `krfb-virtualmonitor` provoca un bug de KWin + Portal que encoge la resolución en bucle y puede hacer fallar a Sunshine. |
| `VNC_PORT` | `5900` | Puerto interno usado por `krfb-virtualmonitor`. |
| `VNC_PASS` | *(aleatoria)* | Contraseña interna VNC; por seguridad se genera una efímera si se omite. |
| `STARTUP_DELAY` | `1.5` | Segundos de espera tras crear el monitor antes de lanzar Sunshine. |

### Posición de la pantalla extendida en KDE
La primera vez que actives `Virtual-Tablet`, abre **Preferencias del sistema → Pantalla y monitor** en KDE Plasma y arrastra `Virtual-Tablet` al lado donde colocas físicamente tu tablet (izquierda, derecha, abajo, etc.). KDE recordará esa disposición para futuras sesiones.

---

## Solución de problemas

* **Error `TCP 48010, UDP 48000, UDP 48010` en Moonlight o `Violación de segmento (sunshine)`:**
  1. **Procesos colgados de Sunshine reteniendo los puertos UDP `47998-48000`:** si una instancia previa ignoró `SIGTERM` y sigue ocupando UDP `47999`, la nueva instancia crashea al iniciar ENet (`stream::start_broadcast`). El script ya aplica `SIGKILL` automáticamente si Sunshine no cierra en 2 s, pero puedes verificarlo y limpiarlo manualmente con:
     ```bash
     ss -tulnp | grep -E '47998|47999|48000'; pkill -9 -x sunshine
     ```
  2. **Mantén la escala de `Virtual-Tablet` en 100% (`scale = 1`)** y usa una resolución estándar que coincida con la de Moonlight (ej. `1920x1080` en ambos). El escalado fraccional (ej. `125%`) sobre `krfb-virtualmonitor` dispara un bug en KWin + Portal que encoge la resolución en bucle.
  3. Si el problema apareció tras cambiar el nombre o resolución del monitor virtual, limpia el token guardado del portal y vuelve a iniciar:
     ```bash
     rm -f ~/.config/sunshine/portal_token
     ```
  4. Si Sunshine no crashea pero Moonlight sigue indicando puertos bloqueados, verifica las reglas de firewall de la sección 4 (`48010/tcp`, `47998-48000/udp`, `48010/udp`).
* **Se muestra la pantalla principal (parece duplicada) en vez de la extendida:**
  1. Verifica que `~/.config/sunshine/sunshine.conf` tenga exactamente `output_name = Virtual-Tablet` (el propio script te mostrará un aviso en consola si detecta un nombre distinto, como `Virtual-XiaomiPad`).
  2. Si ya actualizaste `output_name` y en KDE Wayland sigue capturando el monitor principal por un permiso guardado del portal, elimina el token en caché (`rm -f ~/.config/sunshine/portal_token`) y reinicia el script; al reconectar Moonlight elige **`Virtual-Tablet`**.
* **Los iconos y el texto se ven muy pequeños en la tablet:**
  Evita el escalado fraccional en `Virtual-Tablet`. Si necesitas elementos más grandes, usa una resolución estándar más baja que coincida tanto en el script como en Moonlight (por ejemplo `1280x720`), o ajusta el zoom dentro de las aplicaciones que arrastres a la tablet.
* **Pantalla negra o diálogo de permiso al conectar en Wayland:**
  Al usar `capture = portal`, KDE Plasma puede mostrar una ventana del portal pidiendo confirmar qué pantalla compartir. Selecciona **`Virtual-Tablet`** y marca la opción de recordar el permiso si aparece.
* **Moonlight no encuentra la PC:**
  Revisa que ambos dispositivos estén en la misma subred Wi-Fi (sin aislamiento de clientes/AP isolation) y que los puertos de Sunshine estén abiertos en el firewall.
* **`krfb-virtualmonitor` falla al iniciar:**
  Confirma que estás en una sesión **KDE Plasma Wayland** (`echo "$XDG_SESSION_TYPE $XDG_CURRENT_DESKTOP"` debería mostrar `wayland KDE`).

---

## Estructura del repositorio

```text
.
├── config/
│   └── sunshine.conf.example      # Plantilla de configuración para Sunshine
├── desktop/
│   └── Pantalla-Tablet.desktop.in # Plantilla del lanzador (sin rutas hardcodeadas)
├── scripts/
│   └── pantalla-tablet            # Script principal (monitor virtual + Sunshine)
├── install.sh                     # Instalador para ~/.local/bin y lanzador .desktop
├── uninstall.sh                   # Desinstalador
└── README.md
```
