# OpenZiti lab overlay

Stand up a local OpenZiti controller and edge router, enroll a host identity and a client identity, and publish a simple TCP service with Dial and Bind policies. This is an open-source lab overlay. It is not a commercial Network-as-a-Service product, and it is not a production deployment.

Download the `ziti` CLI from the project's GitHub releases and place it on your `PATH`. Do not commit enrollment JWTs, enrolled identity files, controller certificates or admin passwords.

## Overlay compared with a VPN

A typical VPN attaches a client to a remote network, then relies on that network path (and any firewall in front of it) to reach many addresses. Once connected, the client often has a broad route to the far side.

An OpenZiti overlay is authorized per identity and per service. A client receives a strongly identified credential, and policies decide which services that identity may dial or bind. The application does not have to be opened on a public IP. Traffic is admitted because a policy allows that identity to use that service, not because the client joined a subnet. Think of it as application-level access on an overlay, rather than a network tunnel that extends a LAN.

## 1. Start a local controller and edge router

The fastest lab path is the official CLI quickstart, which starts a local controller, an edge router and a default admin identity:

```bash
ziti edge quickstart
```

Leave that process running. In a second terminal, log in with the admin username and password from your quickstart environment. Do not hard-code those values in this repository.

```bash
ziti edge login 127.0.0.1:1280 -u "$ZITI_USER" -p "$ZITI_PWD" -y
```

The `-y` flag skips the TLS trust prompt, which is common on a lab controller that uses a locally generated certificate.

Alternatively, run the official all-in-one Docker Compose stack:

```bash
wget https://get.openziti.io/dock/all-in-one/compose.yml
docker compose up
```

Then log in to the advertised controller address (the default in that stack is `127.0.0.1:1280`) and run CLI commands inside or against that environment.

### Manual controller and router (optional)

If you prefer to create the config files yourself, the project's local-deploy guide uses this sequence. Paths and certificate locations depend on your install. Use placeholders, not copied secrets.

```bash
ziti create config controller --output ./db/ctrl-config.yml
ziti controller edge init ./db/ctrl-config.yml -u "$ZITI_USER" -p "$ZITI_PWD"
ziti controller run ./db/ctrl-config.yml
```

In another terminal:

```bash
ziti edge login 127.0.0.1:1280 -u "$ZITI_USER" -p "$ZITI_PWD" -y

ziti edge create edge-router router01 \
  --jwt-output-file ./router01.jwt \
  --tunneler-enabled

ZITI_HOME=./db ziti create config router edge \
  --routerName router01 \
  --output ./db/router01-config.yml

ziti router enroll --jwt ./router01.jwt ./db/router01-config.yml
ziti router run ./db/router01-config.yml
```

## 2. Create and enroll identities

Identity types other than router are no longer passed as a positional type on `ziti edge create identity`. Create a host identity and a client identity, then enroll each JWT once. The enrolled JSON file contains a private key. Keep it on the machine that will use it.

```bash
ziti edge create identity lab-http-host \
  --jwt-output-file lab-http-host.jwt \
  --role-attributes lab-hosts

ziti edge create identity lab-http-client \
  --jwt-output-file lab-http-client.jwt \
  --role-attributes lab-clients

ziti edge enroll --jwt lab-http-host.jwt --out lab-http-host.json
ziti edge enroll --jwt lab-http-client.jwt --out lab-http-client.json
```

## 3. Create a simple service and policies

This example publishes a TCP service that a host identity can bind on `127.0.0.1:8080` and a client identity can dial as `lab-http.ziti` on port 8080. Start any local listener you already have on port 8080; this repository does not ship a dummy service or sample traffic.

```bash
ziti edge create config lab-http.hostv1 host.v1 \
  '{"protocol":"tcp","address":"127.0.0.1","port":8080}'

ziti edge create config lab-http.interceptv1 intercept.v1 \
  '{"protocols":["tcp"],"addresses":["lab-http.ziti"],"portRanges":[{"low":8080,"high":8080}]}'

ziti edge create service lab-http \
  --configs "lab-http.hostv1,lab-http.interceptv1"

ziti edge create service-policy lab-http-bind Bind \
  --service-roles "@lab-http" \
  --identity-roles "#lab-hosts"

ziti edge create service-policy lab-http-dial Dial \
  --service-roles "@lab-http" \
  --identity-roles "#lab-clients"

ziti edge policy-advisor services
```

`#lab-hosts` and `#lab-clients` match the role attributes on the identities. `@lab-http` refers to the service by name. The policy advisor reports whether each identity can bind or dial the service. Use it to catch a missing policy before you test a connection.

If the edge router itself should host or intercept the service, give that router identity the matching role attribute with `ziti edge update identity` rather than inventing a second path.

## 4. Use the identities

Point a tunneler or an OpenZiti-enabled process at `lab-http-host.json` on the host side and `lab-http-client.json` on the client side. How you start the tunneler depends on the package you installed (desktop edge, `ziti-edge-tunnel`, or a router with tunneler mode). This guide stops at controller, router, enrollment, service and policies, and does not invent a successful connection log.

When you are finished, delete or keep the lab network under your control, and never commit `*.jwt` or enrolled identity JSON.
