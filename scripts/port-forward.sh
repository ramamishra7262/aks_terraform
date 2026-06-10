#!/bin/bash
# Port-forward platform services for local access
# Usage: ./scripts/port-forward.sh <dev|prod>
set -euo pipefail

ENV="${1:-dev}"
az aks get-credentials -g "rg-aksplt-${ENV}" -n "aks-aksplt-${ENV}" --overwrite-existing

echo "Starting port-forwards (Ctrl+C to stop all)..."
kubectl port-forward svc/kube-prometheus-stack-grafana     3000:80  -n monitoring &
kubectl port-forward svc/kube-prometheus-stack-prometheus  9090:9090 -n monitoring &
kubectl port-forward svc/kube-prometheus-stack-alertmanager 9093:9093 -n monitoring &

echo ""
echo "✅ Port-forwards active:"
echo "   Grafana      → http://localhost:3000  (admin / \$GRAFANA_ADMIN_PASSWORD)"
echo "   Prometheus   → http://localhost:9090"
echo "   Alertmanager → http://localhost:9093"
echo ""
wait
