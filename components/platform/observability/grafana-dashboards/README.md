# Coffee Journal Grafana dashboards

Provisioned automatically via GitOps: `kustomization.yaml` packages each JSON file into a `ConfigMap` in `monitoring` with label `grafana_dashboard: "1"` and annotation `grafana_folder: "Coffee Journal"`, which the `kube-prometheus-stack` Grafana dashboard sidecar loads automatically.

- `coffee-platform-overview.json` covers HTTP golden signals, correlated logs, and recent traces for `coffee-journal-api`, `authgateway-bff`, and `payments-gateway`.
- `coffee-payments.json` covers Stripe, durable inbox, and transactional outbox business telemetry.

Datasources are bound directly by provisioned UID (`prometheus`, `loki`, `jaeger` — configured in `../kube-prometheus-stack.yaml`). The PromQL uses the OpenTelemetry Collector Prometheus remote-write normalization currently configured by this cluster: dots become underscores, units are appended, and resource attribute `service.name` becomes label `service_name`.
