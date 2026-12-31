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

## CI/CD with Harness

`deploy_hello` builds and deploys the app:

1. **build** (Harness Cloud): checks `app/index.html`, builds `app/Dockerfile` and
   pushes `vsindhu/hello:<run number>-<commit>` to Docker Hub.
2. **deploy** (`docker-delegate` on the Mac): rolls that image out using the
   templates in `deploy/`, and rolls back if it fails. The SSH tunnel must be open.

The deploy stage reads the tag saved by the build stage, not its own run number, so
a failed deploy can be re-run on its own and still use the image already built.

To change the page, edit `app/index.html`.

`k8s/` is the earlier version without an image build. Only `ci_pipeline` uses it.
`cd_pipeline` is an unfinished v1 experiment.
