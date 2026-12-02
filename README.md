# AcaSneakers · equipoY-gitops

Lo único que Argo CD lee. Ningún cambio llega al clúster sin pasar por este repo.

```
apps/        # Applications de Argo CD (app-of-apps): raiz.yaml, tienda.yaml
tienda/      # Kustomize: Deployments, Services, StatefulSet, Ingress, ConfigMaps
monitoring/  # ServiceMonitors, PrometheusRule, AlertmanagerConfig (Telegram), dashboards JSON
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
Además: `kube-prometheus-stack`, `loki`, `tempo`, `fluent-bit` (charts de Helm con versión fijada) y `monitoring` (carpeta `monitoring/`). Todas con `automated: {prune: true, selfHeal: true}`.
`raiz` se crea una sola vez con `equipoY-app/infra/fase3/01-argocd.sh`; después se administra desde Git.

## monitoring/

| Archivo | Contenido |
|---|---|
| `servicemonitors.yaml` | Un ServiceMonitor por microservicio (`/metrics` cada 15 s) |
| `prometheusrule.yaml` | 6 alertas: servicio caído, reinicios, nodo NotReady, disco > 80 %, 5xx > 5 % (5 min), abandono > 50 % |
| `alertmanagerconfig-telegram.yaml` | Ruta `equipo=acasneakers` → Telegram, `sendResolved: true`; token en el Secret `telegram-bot` |
| `dashboards/*.json` | Infraestructura, Aplicación y Negocio; los carga el sidecar de Grafana (carpeta AcaSneakers) |

| Componente | Chart | App |
|---|---|---|
| kube-prometheus-stack | 94.3.0 | operator v0.95.2, Prometheus v3.16, Alertmanager v0.35.1, Grafana 13.3 |
| loki (SingleBinary, filesystem en PVC) | 7.7.0 | Loki 3.6.20 |
| tempo (monolítico, local en PVC) | 3.2.1 (grafana-community) | Tempo 3.1.1 |
| fluent-bit (DaemonSet) | 0.59.0 | Fluent Bit 5.2.1 |

Correlación en Grafana: en Loki, el campo derivado `trace_id` (regex `"trace_id":"(\w+)"`) abre la
traza en Tempo; en Tempo, "Logs for this span" busca `{namespace="tienda"} |= "<traceId>"` en Loki.
