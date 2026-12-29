# Solar System on Kubernetes

A lightweight microservices Solar System. Each celestial body runs as its own service, and the frontend combines them into one visualization.

- Earth, Mars, and Jupiter orbit the Sun.
- The Moon orbits Earth.
- Each service has its own namespace, Deployment, and Service.

Application source and CI live in this repository. Kubernetes manifests and Argo CD applications live in [argocd-solar-system-deployments](https://github.com/aaqibShaikh199/argocd-solar-system-deployments).

## Prerequisites

- Docker
- Minikube
- kubectl
- A clone of the deployments repository next to this repo, or `DEPLOYMENTS_DIR` pointing at it

```bash
git clone https://github.com/aaqibShaikh199/argocd-solar-system-deployments.git ../argocd-solar-system-deployments
```

## Local Minikube deploy

From the project root, run:

```bash
chmod +x deploy.sh delete.sh
./deploy.sh
```

`deploy.sh` will:

1. Check that Docker, kubectl, and Minikube are installed
2. Start Minikube if it is not already running
3. Build all microservice images inside Minikube
4. Apply the Minikube Kustomize overlays for `sun`, `earth`, `moon`, `mars`, `jupiter`, and `frontend`
5. Wait until every Deployment is ready

## Open the application

```bash
minikube service frontend -n frontend
```

The frontend Service is a NodePort on `30080` in Minikube. You can also use:

```bash
kubectl port-forward -n frontend svc/frontend 8080:80
```

Then open [http://127.0.0.1:8080](http://127.0.0.1:8080).

On the EKS cluster, Argo CD syncs the `eks` overlay and the frontend NodePort is `30033`.

## GitOps on EKS

1. Push application changes to `main` in this repository.
2. GitHub Actions builds the changed images, pushes them to ECR, and updates the image tags in the deployments repository.
3. Argo CD syncs the deployments repository and rolls out the new images.

Bootstrap Argo CD once:

```bash
kubectl apply -f ../argocd-solar-system-deployments/bootstrap/project.yaml
kubectl apply -f ../argocd-solar-system-deployments/bootstrap/root-app.yaml
```

## Screenshots

Solar System running on Kubernetes:

![Solar System application](docs/screenshots/solar-system.png)

Planets continue to orbit after deploy:

![Solar System orbits](docs/screenshots/solar-system-orbits.png)

Namespaces, Deployments, Pods, and the frontend Service:

![Kubernetes resources](docs/screenshots/kubernetes-status.png)

## Verify the cluster

```bash
kubectl get ns
kubectl get deploy -A
kubectl get pods -A
kubectl get svc -n frontend
kubectl get applications -n argocd
```

## Update one microservice

To change a planet, edit only that service. For local Minikube:

```bash
eval "$(minikube docker-env)"
docker build -t solar-system-earth:latest ./earth
kubectl rollout restart deployment/earth -n earth
kubectl rollout status deployment/earth -n earth
```

On EKS, commit the source change. CI updates the GitOps repo and Argo CD deploys it.

## Clean up

From the project root, run:

```bash
./delete.sh
```

`delete.sh` will:

1. Delete the `sun`, `earth`, `moon`, `mars`, `jupiter`, and `frontend` namespaces
2. Remove the local Minikube images for those services
