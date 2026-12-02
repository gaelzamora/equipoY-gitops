# AcaSneakers · equipoY-gitops

Lo único que Argo CD lee. Ningún cambio llega al clúster sin pasar por este repo.

```
apps/        # Applications de Argo CD (app-of-apps): raiz.yaml, tienda.yaml
tienda/      # Kustomize: Deployments, Services, StatefulSet, Ingress, ConfigMaps
monitoring/  # ServiceMonitors, PrometheusRules, AlertmanagerConfig, dashboards -> Fase 4
```

## tienda/

| Archivo | Contenido |
|---|---|
| `kustomization.yaml` | Namespace, ConfigMaps (generados con hash) y tags de imagen |
| `postgres/statefulset.yaml` | PostgreSQL 17 con `volumeClaimTemplates` (2 Gi en `nfs-client`) |
| `postgres/init.sql` | Esquema y 22 productos con stock por talla; corre solo con el volumen vacío |
| `redis.yaml` | Caché del inventario, sin persistencia |
| `svc-*.yaml`, `frontend.yaml` | Deployment + Service de cada microservicio |
| `ingress.yaml` | `equipoy.<IP>.nip.io` → frontend |

- **Tags de imagen**: `images[].newTag` = SHA del commit de `equipoY-app`. Lo actualiza
  el pipeline de Tekton.
- **Configuración**: cambiar un valor en `configMapGenerator` genera un ConfigMap nuevo y
  reinicia los pods que lo usan.
- **Secretos**: `postgres-credenciales` no está en Git. Se crea en el clúster con
  `equipoY-app/infra/fase2/crear-secretos.sh`.

Renderizar localmente: `kubectl kustomize tienda`.

## apps/ (app-of-apps)

`raiz` lee `apps/` y crea una Application por archivo. Hoy: `tienda` (carpeta `tienda/`).
En la Fase 4 se agrega `monitoring`. Todas con `automated: {prune: true, selfHeal: true}`.
`raiz` se crea una sola vez con `equipoY-app/infra/fase3/01-argocd.sh`; después se administra desde Git.
