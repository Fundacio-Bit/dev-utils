# dev-utils

## Estado actual

Este directorio es el entorno operativo y de automatización del proyecto
**eivissa**. Contiene utilidades Bash para preparar el entorno, configurar
ficheros derivados y ejecutar una utilidad Python mínima.

El estado actual del repositorio es:

- proyecto Python instalado con nombre `dev-utils`, versión `0.1.0`
- Python mínimo requerido: 3.11
- entorno virtual disponible en `.venv/`
- configuración activa en `settings.yaml`
- variables generadas activas en `.env`
- scripts operativos numerados en `bin/`
- una utilidad Python de ejemplo en `scripts/hello.py`
- una prueba básica en `tests/test_hello.py`
- JDK local 11.0.0.2 y Maven local 3.9.16 incluidos en los directorios locales

Los directorios `.venv/`, `.java/`, `.maven/`, `.m2/` y los archivos `.env`,
`settings.yaml`, `openssl.cnf` y sus backups son artefactos locales o
generados. Algunos están excluidos por `.gitignore`.

## Estructura real

```text
dev-utils/
├── bin/
│   ├── 000_preinstall
│   ├── 011_yq_install
│   ├── 012_ssh_install
│   ├── 013_uv_install
│   ├── 021_settings_yaml
│   ├── 022_openssl_conf_settings
│   ├── 023_pyproject_toml_settings
│   ├── 031_setenv
│   ├── 042_docker_install
│   ├── 043_docker_post_install
│   ├── 045_openssl_generate_certs
│   ├── 051_jdk_install
│   ├── 052_maven_install
│   ├── 099_clearenvbackup
│   ├── app_launcher
│   ├── mvn_compile
│   ├── projectebase
│   ├── python_setup
│   ├── lib/
│   └── test/
├── scripts/
│   ├── __init__.py
│   └── hello.py
├── tests/
│   └── test_hello.py
├── settings.yaml.template
├── settings.yaml
├── pyproject.toml.template
├── pyproject.toml
├── openssl.cnf.template
├── openssl.cnf
├── uv.lock
├── .env
└── .venv/
```

## Ubicación de Docker Compose y Dockerfiles

No existe una regla universal para el nombre de la carpeta. La convención más
simple es colocar `compose.yaml` en la raíz del proyecto: Docker Compose lo
detecta automáticamente al ejecutar `docker compose up`. También es habitual
agrupar los ficheros de despliegue en `infra/`, `deploy/` o `docker/`; en ese
caso se indica la ruta, por ejemplo `docker compose -f infra/compose.yaml up`.

Para este repositorio se propone `infra/`, porque agrupa varios servicios de
infraestructura y evita mezclar su configuración con las utilidades de `bin/`.
Los archivos de despliegue todavía no forman parte del estado actual. Si se
incorporan, la estructura podría ser:

```text
dev-utils/
├── infra/
│   ├── compose.yaml
│   └── services/
│       ├── nginx/
│       │   └── conf.d/
│       ├── portainer/
│       ├── pgadmin/
│       └── keycloak/
│           └── config/
├── bin/
└── ...
```

- `infra/compose.yaml` declararía los servicios que se ejecutan juntos
  (Nginx, Portainer, pgAdmin y, si se decide incluirlo, Keycloak). Al estar
  fuera de la raíz, se invocaría con
  `docker compose -f infra/compose.yaml up -d`.
- Los `Dockerfile` se suelen ubicar junto al código o contexto de construcción
  de la imagen. Solo hacen falta para imágenes propias; si basta con una imagen
  oficial, Compose puede usar directamente `image:` sin `Dockerfile`.
- Los ficheros de configuración de cada servicio se guardarían en su propia
  carpeta bajo `infra/services/` y se montarían desde Compose cuando
  corresponda.
- Keycloak puede ser opcional mediante un `profile` de Compose si no debe
  iniciarse siempre con los servicios de infraestructura.

Si se prefiere que `docker compose up` funcione sin opciones desde la raíz, se
puede colocar allí `compose.yaml` y mantener las configuraciones en `infra/`.
Lo importante es elegir una convención para el repositorio y aplicarla
coherentemente.

## Configuración

`settings.yaml.template` es la fuente base con marcadores de sustitución.
`settings.yaml` contiene la configuración activa generada para el proyecto
actual. En el estado actual, `app.long_name` es `eivissa` y
`app.short_name` es `eiv`.

Los scripts `021_settings_yaml`, `022_openssl_conf_settings` y
`023_pyproject_toml_settings` crean los archivos locales a partir de sus
plantillas y sustituyen los valores del proyecto.

`031_setenv` transforma `settings.yaml` en `.env`. El fichero generado incluye
variables para aplicación, Docker, certificados SSL, JDK, Maven,
ProjecteBase, Portainer y Nginx.

## Utilidades disponibles

Desde la raíz de `dev-utils`, los scripts principales son:

| Comando | Función |
| --- | --- |
| `./bin/000_preinstall` | prepara los requisitos básicos del entorno |
| `./bin/021_settings_yaml` | genera `settings.yaml` desde su plantilla |
| `./bin/022_openssl_conf_settings` | genera `openssl.cnf` desde su plantilla |
| `./bin/023_pyproject_toml_settings` | genera `pyproject.toml` desde su plantilla |
| `./bin/031_setenv` | genera `.env` desde `settings.yaml` |
| `./bin/app_launcher` | ejecuta `scripts/hello.py` con el entorno virtual |
| `./bin/python_setup` | prepara el entorno Python |
| `./bin/051_jdk_install` | prepara JDK local |
| `./bin/052_maven_install` | prepara Maven local |
| `./bin/099_clearenvbackup` | elimina backups locales del entorno |

Las utilidades también incluyen scripts separados para instalar y configurar
YQ, SSH, UV, Docker y certificados.

## Uso

Entrar en el directorio del proyecto:

```bash
cd /usr/local/desarrollo/Proyectos/eivissa/dev-utils
```

Regenerar la configuración local:

```bash
./bin/021_settings_yaml
./bin/022_openssl_conf_settings
./bin/023_pyproject_toml_settings
./bin/031_setenv
```

Ejecutar la utilidad Python:

```bash
./bin/app_launcher
```

La salida actual esperada es:

```text
Hello from pinbal-template!
```

## Python

Las dependencias declaradas en `pyproject.toml` son:

- PyYAML
- python-dotenv

Las dependencias de desarrollo son:

- pytest
- ruff
- mypy

Validación básica:

```bash
.venv/bin/python -m pytest
```

Ejecutar directamente el script:

```bash
.venv/bin/python -m scripts.hello
```

## Convenciones

- `settings.yaml.template`, `openssl.cnf.template` y
  `pyproject.toml.template` son las bases versionables.
- `settings.yaml`, `.env`, `openssl.cnf` y archivos `.backup` son generados o
  locales.
- Ejecutar los scripts desde la raíz de `dev-utils`, ya que varios calculan
  rutas relativas desde este directorio.
- No añadir secretos reales a las plantillas ni al `.env`.
- La salida del `hello.py` actual es un ejemplo y puede cambiar cuando se
  incorporen utilidades reales.

## Límites del estado documentado

En el estado actual no existe una aplicación monolítica ni una carpeta `src/`.
El proyecto contiene utilidades compartidas, configuración de entorno y una
prueba Python. La estructura `infra/` descrita arriba es una recomendación para
una futura incorporación de servicios, no una carpeta que exista actualmente.
Los archivos de despliegue y configuración de servicios no deben mezclarse
con las utilidades de `bin/`.
