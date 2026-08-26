# Laboratorio: 4 Motores de Base de Datos con Docker Compose

**Carpeta del laboratorio:** `~/motores-bd-lab/`
**Estudiante:** Ever David Perez Cerpa
**Fecha de inicio:** 08/25/2026

> Este laboratorio se hizo desde cero, en una carpeta separada de una instalación previa (`~/ia-lab`) que ya existía en el equipo. Por eso algunos puertos y nombres de red/contenedores fueron ajustados para evitar conflictos.

---

## ⚠️ Nota sobre convivencia con instalación previa

Antes de empezar se detectó que el contenedor `mysql-server` de la instalación anterior (`~/ia-lab`) ya estaba corriendo y ocupando el puerto **3306**. Para no generar conflictos:

- Se usó una **red Docker independiente**: `motores-bd-lab-network` (en vez de `ia-lab-network`)
- El puerto de MySQL de este laboratorio se cambió a **3307** (host) → 3306 (contenedor)
- Los demás motores (PostgreSQL, SQL Server, Oracle) estaban libres, así que mantienen los puertos originales de la guía (5433, 1433, 1521)

| Motor | Puerto host (este lab) | Puerto contenedor |
|---|---|---|
| MySQL | 3307 | 3306 |
| PostgreSQL | 5433 | 5432 |
| SQL Server | 1433 | 1433 |
| Oracle XE | 1521 | 1521 |

---

## Paso 1: Crear estructura de carpetas

```bash
mkdir -p ~/motores-bd-lab/services/{mysql,postgres,mssql,oracle}
mkdir -p ~/motores-bd-lab/data/{mysql,postgres,mssql,oracle}
```

**Resultado verificado con `tree ~/motores-bd-lab/`:**
```
/home/perez/motores-bd-lab/
├── data
│   ├── mssql
│   ├── mysql
│   ├── oracle
│   └── postgres
└── services
    ├── mssql
    ├── mysql
    ├── oracle
    └── postgres
11 directories, 0 files
```

✅ Paso completado.

---

## Paso 2: Crear la red Docker compartida

```bash
docker network inspect motores-bd-lab-network >/dev/null 2>&1 || docker network create motores-bd-lab-network
docker network ls | grep motores-bd-lab
```

**Resultado:**
```
cf395b41d4945e150c2c481f5e25798d91e4d361c61215b4bd3d0821a350be71
cf395b41d494   motores-bd-lab-network   bridge    local
```

✅ Paso completado.

---

## Paso 3: MySQL

Contenedor `mysql-lab`, puerto host **3307** → 3306 contenedor, red `motores-bd-lab-network`.

**docker-compose.yml:**
```yaml
services:
  mysql:
    image: mysql:8.0
    container_name: mysql-lab
    restart: unless-stopped
    env_file:
      - .env
    ports:
      - "3307:3306"
    volumes:
      - ../../data/mysql:/var/lib/mysql
    command: >
      --character-set-server=utf8mb4
      --collation-server=utf8mb4_unicode_ci
      --bind-address=0.0.0.0
    networks:
      - motores-bd-lab-network
    healthcheck:
      test: ["CMD", "mysqladmin", "ping", "-h", "localhost"]
      interval: 10s
      timeout: 5s
      retries: 5
      start_period: 30s

networks:
  motores-bd-lab-network:
    external: true
```

**.env:**
```
TZ=America/Bogota
MYSQL_ROOT_PASSWORD=MiLabPassword57**
MYSQL_DATABASE=practica_lab
```

**Levantado con:**
```
cd ~/motores-bd-lab/services/mysql
docker compose up -d
```

**Verificación (`docker ps` + `docker logs`):**
```
4123de100739   mysql:8.0   "docker-entrypoint.s…"   Up 6 seconds (health: starting)   0.0.0.0:3307->3306/tcp   mysql-lab

2026-08-25 14:04:20 [Entrypoint]: MySQL Server 8.0.46 started, inicializando base de datos por primera vez.
InnoDB initialization ok. root@localhost creado (con password definido en .env vía MYSQL_ROOT_PASSWORD).
```

✅ Contenedor arriba y confirmado en estado **healthy**:
```
4123de100739   mysql:8.0   Up About a minute (healthy)   0.0.0.0:3307->3306/tcp   mysql-lab
```

---

## Verificación de puertos antes de continuar

Se dudó si 5433/1433/1521 podían estar ocupados por la instalación anterior. Se verificó con:

```bash
docker ps -a --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}"
ss -tulpn | grep -E '5433|1433|1521'
```

**Resultado:** solo existe el contenedor `mysql-lab` en todo el sistema; ningún proceso escucha en 5433, 1433 ni 1521. Se confirma que estos 3 puertos están libres, así que PostgreSQL, SQL Server y Oracle mantendrán los puertos originales de la guía.

---

## Paso 4: PostgreSQL

Contenedor `postgres-lab`, puerto **5433** → 5432 contenedor, red `motores-bd-lab-network`.

**docker-compose.yml:**
```yaml
services:
  postgres:
    image: postgres:17
    container_name: postgres-lab
    restart: unless-stopped
    env_file:
      - .env
    ports:
      - "5433:5432"
    volumes:
      - ../../data/postgres:/var/lib/postgresql/data
    networks:
      - motores-bd-lab-network
    healthcheck:
      test: ["CMD-SHELL", "pg_isready -U $$POSTGRES_USER -d $$POSTGRES_DB"]
      interval: 10s
      timeout: 5s
      retries: 5
      start_period: 20s

networks:
  motores-bd-lab-network:
    external: true
```

**.env:**
```
TZ=America/Bogota
POSTGRES_DB=practica_lab
POSTGRES_USER=labuser
POSTGRES_PASSWORD=MiLabPassword57**
PGDATA=/var/lib/postgresql/data
```

**Levantado con:**
```bash
cd ~/motores-bd-lab/services/postgres
docker compose up -d
```

**Verificación:**
```
082bd4a93f5c   postgres:17   Up 31 seconds (healthy)   0.0.0.0:5433->5432/tcp   postgres-lab

Logs: ciclo normal de init (arranca, checkpoint de inicialización, reinicio único)
y termina con "database system is ready to accept connections".
```

✅ Contenedor arriba, `healthy`, en puerto 5433.

---

## Paso 5: SQL Server

Contenedor `mssql-lab`, puerto **1433**, red `motores-bd-lab-network`.

**docker-compose.yml:**
```yaml
services:
  mssql:
    image: mcr.microsoft.com/mssql/server:2022-latest
    container_name: mssql-lab
    restart: unless-stopped
    user: root
    env_file:
      - .env
    ports:
      - "1433:1433"
    volumes:
      - ../../data/mssql:/var/opt/mssql
    networks:
      - motores-bd-lab-network

networks:
  motores-bd-lab-network:
    external: true
```

**.env:**
```
ACCEPT_EULA=Y
MSSQL_SA_PASSWORD=MiLabPassword57**Fuerte
MSSQL_PID=Developer
```

### ⚠️ Problema encontrado y solución

En el primer intento el `.env` quedó guardado con `MSSQL_SA_PASSWORD=123456` (posiblemente por un pegado incorrecto o un archivo previo). SQL Server rechazó esa contraseña por no cumplir su política de seguridad (mínimo 8 caracteres, mayúsculas, minúsculas, números y símbolos), y el contenedor terminó en error tras iniciar:

```
ERROR: Unable to set system administrator password: Password validation failed.
The password does not meet SQL Server password policy requirements because it is too short.
```

**Solución aplicada:**
1. Bajar el contenedor y borrar los datos parciales generados por el intento fallido (si no se hace, SQL Server no vuelve a inicializar el password):
   ```bash
   cd ~/motores-bd-lab/services/mssql
   docker compose down
   sudo rm -rf ~/motores-bd-lab/data/mssql/*
   ```
2. Reescribir el `.env` con la contraseña correcta (`MiLabPassword57**Fuerte`) y confirmar con `cat`.
3. Volver a levantar: `docker compose up -d`.

### Verificación de conexión

Nota: en la imagen `mcr.microsoft.com/mssql/server:2022-latest` la herramienta `sqlcmd` ya no está en `/opt/mssql-tools/bin/` (ruta usada en versiones anteriores de la guía), sino en `/opt/mssql-tools18/bin/`, y requiere el flag `-C` para aceptar el certificado self-signed:

```bash
docker exec -it mssql-lab /opt/mssql-tools18/bin/sqlcmd -S localhost -U SA -P 'MiLabPassword57**Fuerte' -C -Q "SELECT @@VERSION"
```

**Resultado:**
```
Microsoft SQL Server 2022 (RTM-CU26) (KB5093420) - 16.0.4265.3 (X64)
Developer Edition (64-bit) on Linux (Ubuntu 22.04.5 LTS) <X64>
(1 rows affected)
```

✅ Contenedor arriba y conexión SA confirmada en puerto 1433.

---

## Paso 6: Oracle XE

Contenedor `oracle-lab`, puertos **1521** (listener) y **8080** (Enterprise Manager Express), red `motores-bd-lab-network`.

**docker-compose.yml:**
```yaml
services:
  oracle:
    image: gvenzl/oracle-xe
    container_name: oracle-lab
    restart: unless-stopped
    user: root
    env_file:
      - .env
    ports:
      - "1521:1521"
      - "8080:8080"
    volumes:
      - ../../data/oracle:/opt/oracle/oradata
    networks:
      - motores-bd-lab-network

networks:
  motores-bd-lab-network:
    external: true
```

**.env:**
```
ORACLE_PASSWORD=MiLabPassword57**Fuerte
ORACLE_DATABASE=XE
```

Antes de levantar el contenedor se verificó el `.env` con `cat` (lección aprendida del paso de SQL Server), confirmando que estaba correcto.

**Levantado con:**
```bash
cd ~/motores-bd-lab/services/oracle
docker compose up -d
```

_(Nota: Oracle es el motor más lento en inicializar; puede tardar 2-5 minutos la primera vez mientras crea la base de datos)_

**Verificación final:**
```
docker ps --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}"
```

**Resultado — los 4 motores corriendo simultáneamente:**
```
NAMES          STATUS                       PORTS
oracle-lab     Up 29 minutes                0.0.0.0:1521->1521/tcp, 0.0.0.0:8080->8080/tcp
mssql-lab      Up About an hour             0.0.0.0:1433->1433/tcp
postgres-lab   Up About an hour (healthy)   0.0.0.0:5433->5432/tcp
mysql-lab      Up About an hour (healthy)   0.0.0.0:3307->3306/tcp
```

✅ **Instalación de los 4 motores completada.**

### Prueba de conexión a Oracle

```bash
docker exec -it oracle-lab sqlplus system/MiLabPassword57**Fuerte@XEPDB1
```

Se usó `XEPDB1` (no solo `XE`) como service name, ya que es la pluggable database que la imagen crea por defecto.

**Resultado:**
```
Connected to:
Oracle Database 21c Express Edition Release 21.0.0.0.0 - Production
Version 21.3.0.0.0
```

✅ Conexión SYSTEM a Oracle confirmada en puerto 1521.

---

## Paso 7: Scripts de control (start-all.sh / stop-all.sh)

Scripts creados en `~/motores-bd-lab/services/` para levantar y detener los 4 motores con un solo comando.

**start-all.sh** — hace `docker compose up -d` en cada subcarpeta (mysql, postgres, mssql, oracle).
**stop-all.sh** — hace `docker compose down` en cada subcarpeta.

**Verificación de permisos:**
```
-rwxr-xr-x 1 perez perez 503 Aug 25 15:30 /home/perez/motores-bd-lab/services/start-all.sh
-rwxr-xr-x 1 perez perez 503 Aug 25 15:30 /home/perez/motores-bd-lab/services/stop-all.sh
```

✅ Ambos scripts creados y ejecutables.

### Prueba de los scripts (stop-all.sh → start-all.sh)

```bash
~/motores-bd-lab/services/stop-all.sh
```
**Resultado:** los 4 contenedores se detuvieron y removieron sin error (`mysql`, `postgres`, `mssql`, `oracle` → OK).

```bash
~/motores-bd-lab/services/start-all.sh
sleep 30
docker ps --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}"
```
**Resultado:**
```
NAMES          STATUS                    PORTS
oracle-lab     Up 35 seconds             0.0.0.0:1521->1521/tcp, 0.0.0.0:8080->8080/tcp
mssql-lab      Up 36 seconds             0.0.0.0:1433->1433/tcp
postgres-lab   Up 36 seconds (healthy)   0.0.0.0:5433->5432/tcp
mysql-lab      Up 37 seconds (healthy)   0.0.0.0:3307->3306/tcp
```

📝 **Nota:** en este segundo arranque, Oracle subió en solo 35 segundos (vs. varios minutos la primera vez), porque los datos de la base ya existían en el volumen (`~/motores-bd-lab/data/oracle`) y no tuvo que reinicializarse desde cero.

✅ Scripts `start-all.sh` / `stop-all.sh` verificados y funcionando correctamente.

---

## Paso 9: Crear usuarios propios con acceso remoto

### 9.1 MySQL

```bash
docker exec -it mysql-lab mysql -u root -p
```

```sql
CREATE DATABASE practica_lab_estudiante CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
CREATE USER 'Admin'@'%' IDENTIFIED BY '12345678';
GRANT ALL PRIVILEGES ON practica_lab_estudiante.* TO 'Admin'@'%';
FLUSH PRIVILEGES;
SELECT user, host FROM mysql.user WHERE host = '%';
```

**Resultado:**
```
+-------+------+
| user  | host |
+-------+------+
| Admin | %    |
| root  | %    |
+-------+------+
```

### ⚠️ Error encontrado y explicación

Al intentar `GRANT ALL PRIVILEGES ON practica_lab_estudiante.* TO 'estudiante'@'%';` se obtuvo:
```
ERROR 1410 (42000): You are not allowed to create a user with GRANT
```
Causa: el usuario `estudiante` nunca se creó (se creó `Admin` en su lugar por error de tipeo). En MySQL 8, `GRANT` ya no puede crear usuarios implícitamente como en versiones antiguas — el usuario destino debe existir previamente con `CREATE USER`. Al corregir el nombre al usuario correcto (`Admin`), el `GRANT` funcionó.

✅ Usuario `Admin` con acceso remoto (`%`) creado y con permisos sobre `practica_lab_estudiante`.

### 9.2 PostgreSQL

```bash
docker exec -it postgres-lab psql -U labuser -d practica_lab
```

```sql
CREATE DATABASE practica_lab_estudiante;
CREATE USER Admin WITH PASSWORD '12345678';
GRANT ALL PRIVILEGES ON DATABASE practica_lab_estudiante TO Admin;
ALTER DATABASE practica_lab_estudiante OWNER TO Admin;
\du
```

**Resultado:**
```
                             List of roles
 Role name |                         Attributes
-----------+------------------------------------------------------------
 admin     |
 labuser   | Superuser, Create role, Create DB, Replication, Bypass RLS
```

### ⚠️ Error encontrado y explicación

Igual que en MySQL, se intentó primero dar permisos a un rol `estudiante` que nunca se creó:
```
ERROR:  role "estudiante" does not exist
```
Se corrigió usando el nombre real del rol creado (`Admin`).

**Nota:** en el listado `\du` el rol aparece como `admin` en minúscula, aunque se escribió `Admin` — PostgreSQL convierte automáticamente los identificadores sin comillas dobles a minúsculas (a diferencia de MySQL, que sí distingue mayúsculas/minúsculas).

✅ Usuario `admin` creado como dueño de `practica_lab_estudiante`, con acceso desde cualquier host por defecto.

### 9.3 SQL Server

```bash
docker exec -it mssql-lab /opt/mssql-tools18/bin/sqlcmd -S localhost -U SA -P 'MiLabPassword57**Fuerte' -C
```

```sql
CREATE DATABASE practica_lab_estudiante;
GO
CREATE LOGIN Admin WITH PASSWORD = '12345678Fuerte!';
GO
USE practica_lab_estudiante;
GO
CREATE USER Admin FOR LOGIN Admin;
GO
ALTER ROLE db_owner ADD MEMBER Admin;
GO
SELECT name, type_desc, is_disabled FROM sys.sql_logins;
GO
```

**Resultado final:**
```
name                                type_desc     is_disabled
----------------------------------- ------------- -----------
sa                                  SQL_LOGIN      0
##MS_PolicyEventProcessingLogin##   SQL_LOGIN      1
##MS_PolicyTsqlExecutionLogin##     SQL_LOGIN      1
Admin                               SQL_LOGIN      0
(4 rows affected)
```

### ⚠️ Incidencias menores durante la ejecución

1. `CREATE DATABASE` se envió dos veces por accidente (una vez sin `GO` inmediato y luego otra vez con `GO`); la segunda falló con `Database 'practica_lab_estudiante' already exists` — sin impacto, la base ya había quedado creada en el primer intento.
2. Al pegar el bloque `USE practica_lab_estudiante; GO`, `sqlcmd` partió mal la línea y quedó una `n` suelta, generando `Incorrect syntax near 'n'`. Es una particularidad de `sqlcmd` al pegar bloques multilínea; se solucionó reescribiendo el comando limpio.

Nota: se usó una contraseña más robusta (`12345678Fuerte!`) para el login `Admin`, ya que SQL Server exige mínimo 8 caracteres con mayúsculas, minúsculas, números y símbolos (la misma política que causó el problema en la instalación inicial del motor).

✅ Login + usuario `Admin` creados, habilitado, con rol `db_owner` sobre `practica_lab_estudiante`.

### 9.4 Oracle

```bash
docker exec -it oracle-lab sqlplus system/MiLabPassword57**Fuerte@XEPDB1
```

```sql
CREATE TABLESPACE practica_ts DATAFILE '/opt/oracle/oradata/XE/XEPDB1/practica_ts.dbf' SIZE 100M AUTOEXTEND ON;
CREATE USER admin_lab IDENTIFIED BY "AdminLab2026!" DEFAULT TABLESPACE practica_ts QUOTA UNLIMITED ON practica_ts;
GRANT CREATE SESSION, CREATE TABLE, CREATE VIEW, CREATE SEQUENCE, CREATE TRIGGER TO admin_lab;
GRANT DBA TO admin_lab;
SELECT username, account_status FROM dba_users WHERE username = 'ADMIN_LAB';
```

**Resultado:**
```
Tablespace created.
User created.
Grant succeeded.
Grant succeeded.

USERNAME       ACCOUNT_STATUS
-------------- --------------
ADMIN_LAB      OPEN
```

**Notas técnicas:**
- La ruta del datafile se ajustó a `/opt/oracle/oradata/XE/XEPDB1/` (dentro de la pluggable database `XEPDB1`, no en la CDB raíz `XE`), consistente con la corrección aplicada durante la instalación del motor.
- El password se puso entre comillas dobles (`"AdminLab2026!"`) para que Oracle respete mayúsculas y símbolos tal cual.
- Oracle almacena los identificadores en mayúsculas por defecto, por eso la consulta final usa `'ADMIN_LAB'`.

✅ Usuario `ADMIN_LAB` creado, con rol DBA, cuenta `OPEN` (activa) en la pluggable database `XEPDB1`.

---

## 🎉 Laboratorio completado

Los 4 motores de base de datos quedaron instalados, corriendo, probados y con usuarios propios funcionando:

| Motor | Contenedor | Puerto | Usuario propio creado | Estado |
|---|---|---|---|---|
| MySQL 8.0 | `mysql-lab` | 3307 | `Admin` (acceso `%`) | ✅ |
| PostgreSQL 17 | `postgres-lab` | 5433 | `admin` (dueño de BD) | ✅ |
| SQL Server 2022 | `mssql-lab` | 1433 | `Admin` (rol `db_owner`) | ✅ |
| Oracle XE 21c | `oracle-lab` | 1521 | `ADMIN_LAB` (rol DBA) | ✅ |

### Comandos útiles de control

```bash
# Levantar todo
~/motores-bd-lab/services/start-all.sh

# Detener todo
~/motores-bd-lab/services/stop-all.sh

# Ver estado
docker ps --format "table {{.Names}}\t{{.Status}}\t{{.Ports}}"
```

### Aprendizajes clave del laboratorio

1. **Puertos en conflicto:** al tener una instalación previa (`~/ia-lab`), fue necesario verificar puertos ocupados con `ss -tulpn` y `docker ps -a` antes de levantar cada motor, y remapear MySQL a 3307.
2. **Passwords débiles rechazadas:** SQL Server exige una política de contraseña fuerte (mínimo 8 caracteres, mayúsculas, minúsculas, números y símbolos); un `.env` mal escrito con `123456` bloqueó la inicialización.
3. **Permisos de usuario dentro del contenedor (Oracle):** la imagen `gvenzl/oracle-xe` no debe forzarse con `user: root`; en cambio, la carpeta de datos en el host debe pertenecer al UID interno `54321` (`chown -R 54321:54321`).
4. **Variables de entorno redundantes:** `ORACLE_DATABASE=XE` generaba conflicto porque la imagen ya crea `XE`/`XEPDB1` por defecto.
5. **GRANT no crea usuarios implícitamente** en MySQL 8 ni en PostgreSQL moderno — el usuario/rol debe existir antes con `CREATE USER`.
6. **Cuando algo falla a mitad de inicialización, limpiar el volumen de datos** (`sudo rm -rf .../data/<motor>/*`) antes de reintentar, para no arrastrar archivos parciales corruptos.

### ⚠️ Problemas encontrados y solución (Oracle)

**Intento 1 — con `user: root` en el compose:**
```
NL-00280: error creating log stream .../listener.log
Linux Error: 13: Permission denied
DATABASE STARTUP FAILED!
```
La imagen `gvenzl/oracle-xe` gestiona sus propios permisos internos como usuario `oracle`; forzar `user: root` genera conflicto. **Solución:** se quitó la línea `user: root` del `docker-compose.yml`.

**Intento 2 — sin `user: root`, pero con la carpeta de datos limpiada con `sudo rm -rf` (quedó como dueño `root`/`perez`):**
```
ERROR: Cannot create folder : errno=13 : Permission denied : /opt/oracle/oradata/XE
ERROR: Cannot open output file : errno=2 : No such file or directory : ...
```
El proceso interno de Oracle corre como UID **54321** (usuario `oracle` dentro del contenedor), y no tenía permisos de escritura sobre `~/motores-bd-lab/data/oracle`. **Solución:**
```bash
docker compose down
sudo chown -R 54321:54321 ~/motores-bd-lab/data/oracle
docker compose up -d
```
Verificado con `ls -ld` que la carpeta quedó con dueño `54321:54321` antes de reintentar.

**Intento 3 — permisos correctos, pero con `ORACLE_DATABASE=XE` en el `.env`:**
```
CREATE PLUGGABLE DATABASE XE ...
ERROR at line 1:
ORA-65149: PDB name conflicts with existing service name in the CDB or the PDB
```
La imagen `gvenzl/oracle-xe` ya crea automáticamente su propia CDB `XE` con la pluggable database `XEPDB1` por defecto; declarar `ORACLE_DATABASE=XE` le pedía crear una PDB adicional con el mismo nombre, generando el conflicto. **Solución:** se quitó la variable `ORACLE_DATABASE` del `.env`.

**.env final (correcto):**
```
ORACLE_PASSWORD=MiLabPassword57**Fuerte
```

**Intento 4 (definitivo) — tras limpiar de nuevo `~/motores-bd-lab/data/oracle/` y relevantar el contenedor:**
```
#########################
DATABASE IS READY TO USE!
#########################
```

✅ Oracle XE inicializado correctamente (CDB `XE`, PDB `XEPDB1`), puerto 1521. Nota informativa de la imagen: sugiere migrar en el futuro a `gvenzl/oracle-free` (no aplica para este laboratorio).
