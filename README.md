# tienda-db

Servicio MySQL para la aplicación Tienda Perritos. Encapsula la base de
datos en un contenedor con persistencia mediante named volume.

## Stack

- MySQL 8.4 LTS (imagen oficial)
- Init script automático (`init.sql`)
- Persistencia: named volume `dbdata` → `/var/lib/mysql`

## Estructura

```
.
├── Dockerfile               # multi-stage (validación + runtime)
├── init.sql                 # schema + datos seed + grants
├── docker-compose.yml       # levantamiento local
├── .dockerignore
└── .github/workflows/cicd.yml
```

## Variables de entorno requeridas

Estas variables se inyectan en runtime, **nunca se hardcodean en la imagen**:

| Variable               | Descripción                              |
|------------------------|------------------------------------------|
| `MYSQL_ROOT_PASSWORD`  | Password de root MySQL                   |
| `MYSQL_DATABASE`       | Nombre BD inicial (`tienda_perritos`)    |
| `MYSQL_USER`           | Usuario de aplicación (`alumno`)         |
| `MYSQL_PASSWORD`       | Password del usuario de aplicación       |

## Uso local (desarrollo)

```bash
# Crear .env con las variables (no commitear)
cat > .env <<EOF
MYSQL_ROOT_PASSWORD=cambiar-esto
MYSQL_DATABASE=tienda_perritos
MYSQL_USER=alumno
MYSQL_PASSWORD=cambiar-esto-tambien
EOF

docker compose up -d
docker compose logs -f db

# Validar conexión
docker exec -it tienda-db mysql -ualumno -p tienda_perritos -e "SELECT * FROM productos;"
```

## Persistencia (IE3)

Se utiliza **named volume** (`dbdata`) en lugar de bind mount.

Justificación:
- Gestionado por Docker: permisos correctos para el UID/GID del usuario
  `mysql` del contenedor sin intervención manual.
- Portable entre hosts: no depende de paths absolutos del host.
- Sobrevive a `docker rm` del contenedor; solo se borra con
  `docker volume rm dbdata` explícito.

Comprobación de persistencia:
```bash
docker compose down                 # detiene y elimina el contenedor
docker compose up -d                # vuelve a levantar
docker exec -it tienda-db mysql -ualumno -p tienda_perritos \
  -e "SELECT COUNT(*) FROM productos;"   # debe seguir mostrando filas
```

## Pipeline CI/CD

- Trigger: `push` en rama `deploy`.
- Pasos: checkout → AWS creds → ECR login → build + push → SSM deploy.
- Tags publicados: `latest` y `${GITHUB_SHA::7}` (rollback posible).

### GitHub Secrets requeridos

| Secret                  | Valor                                            |
|-------------------------|--------------------------------------------------|
| `AWS_ACCESS_KEY_ID`     | Credencial temporal Learner Lab                  |
| `AWS_SECRET_ACCESS_KEY` | Credencial temporal Learner Lab                  |
| `AWS_SESSION_TOKEN`     | Token temporal Learner Lab (vence cada 4h)       |
| `EC2_DB_INSTANCE_ID`    | ID de la instancia EC2 que ejecuta la BD         |
| `MYSQL_ROOT_PASSWORD`   | Password root MySQL                              |
| `MYSQL_DATABASE`        | `tienda_perritos`                                |
| `MYSQL_USER`            | `alumno`                                         |
| `MYSQL_PASSWORD`        | Password del usuario aplicación                  |

### Limitación operativa Learner Lab

Las credenciales AWS Academy expiran cada **4 horas**. Antes de cada
sesión de evaluación se deben actualizar manualmente los 3 secrets
`AWS_*` desde AWS Details → AWS CLI.

## Despliegue manual (sin pipeline)

```bash
docker pull <ECR_REGISTRY>/tienda-db:latest
docker volume create dbdata
docker run -d \
  --name tienda-db \
  --restart unless-stopped \
  -p 3306:3306 \
  -v dbdata:/var/lib/mysql \
  -e MYSQL_ROOT_PASSWORD=... \
  -e MYSQL_DATABASE=tienda_perritos \
  -e MYSQL_USER=alumno \
  -e MYSQL_PASSWORD=... \
  <ECR_REGISTRY>/tienda-db:latest
```

## Seguridad

- Instancia EC2 en subred privada.
- Security Group: ingress 3306/tcp aceptado **solo** desde
  `sg-tienda-backend`.
- Sin IP pública.
- Backend conecta como `alumno` (no root); root reservado para
  administración via `docker exec`.
