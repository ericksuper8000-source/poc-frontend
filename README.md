# poc-frontend

Frontend nginx de la PoC DevSecOps sobre Kubernetes (AKS).

## Qué hace

- Sirve una página que consulta `/api/info` cada 300 ms.
- Hace proxy de `/api/` al Service interno `poc-backend.poc.svc.cluster.local:80`.
- Expone `/health` para probes.

## Archivos

| Archivo | Uso |
| --- | --- |
| `default.conf` | Configuración de nginx (escucha en 8080, proxy `/api/`) |
| `index.html` | Página que muestra el pod/nodo que responde |
| `Dockerfile` | Imagen basada en `nginxinc/nginx-unprivileged:alpine` |

## Imagen

```bash
docker build -t ghcr.io/ericksuper8000-source/poc-frontend:v1 .
docker push ghcr.io/ericksuper8000-source/poc-frontend:v1
```

La imagen se publica automáticamente con GitHub Actions en cada push a `main`.
