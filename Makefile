# Local Kubernetes on minikube. Every command names the "daw" cluster explicitly,
# so it can never act on whatever cluster kubectl happens to point at.
PROFILE := daw
KUBECTL := kubectl --context $(PROFILE)
HELM := helm --kube-context $(PROFILE)
TRAEFIK_VERSION := 43.2.0
KUBERNETES_VERSION := v1.37.0
ARGOCD_CHART_VERSION := 10.20.9

# Checks Kubernetes YAML against the API schemas: built-in kinds for our cluster version,
# Argo CD kinds from a community catalog. Image and catalog are pinned.
KUBECONFORM := docker run --rm -i -v "$(CURDIR)":/repo:ro -w /repo \
	ghcr.io/yannh/kubeconform:v0.8.0@sha256:faffaf43f95aa6425306e1ab8d6fcad72acb9049158f38e574c085ea1ec0f64e \
	-strict -summary -kubernetes-version $(KUBERNETES_VERSION:v%=%) -schema-location default \
	-schema-location 'https://raw.githubusercontent.com/datreeio/CRDs-catalog/d2e317b7e8745be8edec578f8fab731be1a4a345/{{.Group}}/{{.ResourceKind}}_{{.ResourceAPIVersion}}.json'

ENV ?= dev
NAMESPACE := daw-$(ENV)

.PHONY: cluster-up secrets argocd-up argocd-ui deploy open cluster-stop helm-lint validate

cluster-up:
	minikube start --profile $(PROFILE) --cpus 4 --memory 6g \
		--kubernetes-version $(KUBERNETES_VERSION)
	$(HELM) upgrade --install traefik traefik --repo https://traefik.github.io/charts \
		--version $(TRAEFIK_VERSION) --namespace traefik --create-namespace \
		--set service.spec.type=ClusterIP --wait

# Creates the namespace and random passwords once. An existing Secret is never replaced,
# because Postgres only reads the password when its volume is first created.
secrets:
	$(KUBECTL) create namespace $(NAMESPACE) --dry-run=client -o yaml | $(KUBECTL) apply -f -
	$(KUBECTL) label namespace $(NAMESPACE) pod-security.kubernetes.io/enforce=restricted --overwrite
	@$(KUBECTL) -n $(NAMESPACE) get secret daw-secrets >/dev/null 2>&1 || \
		$(KUBECTL) -n $(NAMESPACE) create secret generic daw-secrets \
			--from-literal=postgres-password=$$(openssl rand -hex 24) \
			--from-literal=jwt-secret=$$(openssl rand -hex 32)

# Installs Argo CD, which then deploys what main says. The root app needs
# deploy/argocd to be on main already.
argocd-up:
	$(HELM) upgrade --install argocd argo-cd --repo https://argoproj.github.io/argo-helm \
		--version $(ARGOCD_CHART_VERSION) --namespace argocd --create-namespace \
		--values deploy/argocd/values.yaml --wait
	$(MAKE) secrets ENV=dev
	$(MAKE) secrets ENV=prod
	$(KUBECTL) apply -f deploy/argocd/root.yaml

# Keeps running; stop it with Ctrl+C. The browser warns about the self-signed certificate.
argocd-ui:
	@echo "https://localhost:8443  user: admin"
	@echo "password: $$($(KUBECTL) -n argocd get secret argocd-initial-admin-secret -o jsonpath='{.data.password}' | base64 -d)"
	$(KUBECTL) -n argocd port-forward service/argocd-server 8443:443

# For a cluster without Argo CD, for example to try a chart change before merging it.
deploy: secrets
	@if $(KUBECTL) -n argocd get applications.argoproj.io daw-$(ENV) >/dev/null 2>&1; then \
		echo "Argo CD manages $(NAMESPACE) and would undo this. Change it through Git."; exit 1; fi
	$(HELM) upgrade --install postgres deploy/helm/postgres --namespace $(NAMESPACE) --wait
	$(HELM) upgrade --install daw deploy/helm/daw --namespace $(NAMESPACE) \
		--values deploy/envs/$(ENV)/values.yaml --wait

# Keeps running; stop it with Ctrl+C.
open:
	@echo "dev:  http://daw-dev.localhost:8080"
	@echo "prod: http://daw.localhost:8080"
	$(KUBECTL) -n traefik port-forward service/traefik 8080:80

cluster-stop:
	minikube stop --profile $(PROFILE)

helm-lint:
	helm lint --strict deploy/helm/postgres
	helm lint --strict deploy/helm/daw --values deploy/envs/dev/values.yaml
	helm lint --strict deploy/helm/daw --values deploy/envs/prod/values.yaml

# pipefail, so a chart that fails to render fails the target even though its output is piped.
validate: SHELL := bash
validate: .SHELLFLAGS := -o pipefail -ec
validate:
	helm template postgres deploy/helm/postgres | $(KUBECONFORM) -
	helm template daw deploy/helm/daw --values deploy/envs/dev/values.yaml | $(KUBECONFORM) -
	helm template daw deploy/helm/daw --values deploy/envs/prod/values.yaml | $(KUBECONFORM) -
	$(KUBECONFORM) deploy/argocd/root.yaml deploy/argocd/apps
