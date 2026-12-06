# Grafana dashboards

Provisioned via GitOps: `kustomization.yaml` packages each JSON file into a `ConfigMap` in `monitoring` (`grafana_dashboard: "1"` + `grafana_folder` annotation) for the `kube-prometheus-stack` Grafana sidecar.

- `coffee-platform-overview.json` — HTTP golden signals, correlated logs, and traces for `coffee-journal-api`, `authgateway-bff`, and `payments-gateway` (`Coffee Journal` folder).
- `coffee-payments.json` — Stripe, inbox, and outbox telemetry (`Coffee Journal` folder).
- `portfolio-page-views.json` — Page views, blog traffic, and HTTP health for `portfolio-site` (`Portfolio` folder).

Datasources bind by provisioned UID (`prometheus`, `loki`, `jaeger`).
