# poc-frontend

Frontend nginx de la PoC DevSecOps sobre Kubernetes (AKS). Sirve la página que muestra el nombre, el pod, el nodo y la versión que responde desde el backend.

## Qué hace

- Sirve una página estática que consulta `/api/info` cada 300 ms.
- Hace proxy de `/api/` al Service interno `poc-backend.poc.svc.cluster.local:80`.
- Expone `/health` para probes.
- Muestra la versión del backend y la tabla de pods que atendieron requests.
- En la release 3 muestra el texto `Release 3 · CI por tag` y color `#00d1ff`.

## Archivos

| Archivo | Uso |
| --- | --- |
| `default.conf` | nginx escucha en 8080, sirve `/`, proxy `/api/` y `/health` |
| `index.html` | página que muestra participante, pod, nodo, versión y contadores |
| `Dockerfile` | `nginxinc/nginx-unprivileged:alpine` + parche de `brotli-libs` |

## Cómo se comunica con los demás repos

```text
poc-frontend (código)
   |
   | git tag cr-uat1-*
   v
GitHub Actions (ci.yml)
   |-- docker build / nginx -t
   |-- Trivy (falla con CRITICAL)
   |-- push ghcr.io/poc-frontend:<tag>
   `-- yq actualiza image + appVersion en poc-frontend-ops
                              |
                              v
ArgoCD (chart poc-central + values de poc-frontend-ops)
   |
   v
Deployment/Service/Ingress poc-frontend en namespace poc
   |
   |-- Ingress poc.local -> frontend nginx
   `-- nginx /api/ -> poc-backend.poc.svc.cluster.local:80 -> backend:8080 -> postgres:5432
```

- El chart central `poc-central/charts/micro` crea Deployment, Service, Ingress y PDB según los values de `poc-frontend-ops`.
- `poc-frontend-ops` tiene `ingress.enabled: true`, host `poc.local` y los values de seguridad de nginx (UID 101).
- El frontend no habla directo con PostgreSQL: solo llama al backend por el Service interno.
- El usuario entra por `http://poc.local`; el Ingress enruta al frontend y este hace el proxy al backend.

## CI/CD

- Workflow `ci.yml`, disparado por tags `cr-uat1*`.
- Construye la imagen, valida `nginx -t` con `--add-host` para el upstream, escanea con Trivy y publica en ghcr.io.
- Actualiza `poc-frontend-ops/cr/uat/1/values.yaml` con la imagen por digest y `appVersion`.
- Usa la deploy key `OPS_DEPLOY_KEY` (solo escribe en `poc-frontend-ops`).
- Workflow `security.yml`: gitleaks en push/PR.

Al cierre de la PoC, la release 3 quedó con `appVersion: uat1-3-5f6411ae` e imagen `ghcr.io/ericksuper8000-source/poc-frontend@sha256:c89a47d...`.

## Imagen

El Dockerfile usa `nginxinc/nginx-unprivileged:alpine`, actualiza `brotli-libs` para corregir un CVE `CRITICAL` y corre como UID/GID 101. La imagen se publica desde GitHub Actions, no desde un `docker push` local.

Construcción local opcional:

```bash
docker build -t poc-frontend:local .
docker run --rm --add-host poc-backend.poc.svc.cluster.local:127.0.0.1 \
  -p 8080:8080 poc-frontend:local
```

## Seguridad

- `nginx-unprivileged` con UID/GID 101 y Pod Security `restricted`.
- `allowPrivilegeEscalation: false`, `drop ALL` y `seccompProfile: RuntimeDefault`.
- `readOnlyRootFilesystem: false` es intencional: nginx necesita `/tmp` y `/var/cache/nginx`.
- gitleaks y Trivy en CI; no hay secretos en el repo.

## Repos relacionados

- [`poc-central`](https://github.com/ericksuper8000-source/poc-central): chart, ApplicationSet y herramientas.
- [`poc-backend`](https://github.com/ericksuper8000-source/poc-backend): API Node.js.
- [`poc-backend-ops`](https://github.com/ericksuper8000-source/poc-backend-ops): values del backend.
- [`poc-frontend-ops`](https://github.com/ericksuper8000-source/poc-frontend-ops): values del frontend.
