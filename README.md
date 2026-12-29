# test-kube-app

A small web page served by nginx on Kubernetes (k3s on one EC2 instance).

- `k8s/configmap.yaml`: the web page (edit the HTML here)
- `k8s/deployment.yaml`: two nginx pods that serve it
- `k8s/service.yaml`: publishes it on port 80
- `bootstrap/k8s-setup.sh`: EC2 user data that installs k3s and the first copy of the app

- `bootstrap/harness-access.yaml`: the limited account Harness deploys with

## Deploy by hand

Run on the server, from the root of this repo:

    sudo k3s kubectl apply -f k8s/

## Deploy with Harness

The `ci_pipeline` pipeline in `.harness/` is set to run on pushes to `main` that
change `k8s/`. It runs `kubectl apply` through the delegate on the Mac, so the Mac
must be awake with the SSH tunnel to the server open.
