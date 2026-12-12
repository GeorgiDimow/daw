# DAW

A browser DAW, built as a DevOps portfolio project. So far it has user accounts.

## Run locally

Needs Docker.

```sh
docker compose up --build
```

Open http://localhost:5173 and create an account. API docs are at http://localhost:8000/docs.

Changes in `backend/app` and `frontend/src` reload as you save. After changing dependencies,
config files or migrations, run the command again. `docker compose down` stops everything;
add `-v` to delete the database too.

## Run on minikube

Needs minikube, kubectl and helm.

```sh
make cluster-up   # creates the "daw" cluster and installs Traefik
make argocd-up    # installs Argo CD, which deploys dev from main
make open         # then browse to http://daw-dev.localhost:8080
make cluster-stop
```

## GitOps with Argo CD

The cluster follows the `main` branch. `deploy/argocd/root.yaml` creates the apps in
`deploy/argocd/apps/`:

| App | Namespace | Sync |
| --- | --- | --- |
| `postgres-dev`, `daw-dev` | `daw-dev` | automatic, within about a minute of a merge |
| `postgres-prod`, `daw-prod` | `daw-prod` | manual |

To change what runs, change `deploy/` through a pull request. Manual edits to dev are undone.

`make argocd-ui` prints the admin password and opens the UI at https://localhost:8443.
To deploy prod, sync `postgres-prod` and then `daw-prod` there.

Without Argo CD, `make deploy` (add `ENV=prod` for prod) installs the charts from your
working copy instead.

`deploy/helm/` has two charts: `postgres`, and `daw` (backend, frontend, migration job and
ingress). Settings for each environment, including the image tag, are in `deploy/envs/`.

Passwords are generated into the `daw-secrets` Secret when an environment is first set up and
are not in Git. Postgres only reads its password when the database volume is created, so if
you delete the Secret, delete that volume too.

## Releases

Each merge to `main` reruns CI and then publishes both images, tagged with the commit hash:
`ghcr.io/georgidimow/daw-backend` and `ghcr.io/georgidimow/daw-frontend`.

The release then commits that hash to `deploy/envs/dev/values.yaml`, and Argo CD rolls it out
to dev. Pull `main` before starting a new branch, to get that commit. Merges that only change
`deploy/` make no release, because Argo CD applies them directly. Prod is still promoted by
changing its tag in a pull request.

## Deployment checks

CI lints both charts and validates everything they render, plus the Argo CD files, against the
Kubernetes and Argo CD schemas. To run the same checks (needs helm and Docker):

```sh
make helm-lint validate
```

## Frontend checks

No local Node needed:

```sh
docker compose run --rm --build --no-deps frontend sh -c "npm run lint && npm run format:check && npm test && npm run build"
```

See [backend/README.md](backend/README.md) for the API and its tests.
