# Scenario 1 — Docker Inspect & Go Templates

## The Problem

You have three containers running — a web app, a database, and a Redis cache. The web app cannot connect to the database. Your job is to figure out why by inspecting the network configuration using `docker inspect` and Go templates.

---

## Background

When Docker runs a container it stores detailed information about it — including networking details like IP addresses, subnets, gateways, and which networks the container belongs to. The `docker inspect` command exposes all of this as a large JSON object.

Reading raw JSON is tedious. Docker lets you use **Go templates** with the `-f` flag to extract exactly the field you need.

### Go template basics

| Syntax | What it does |
|--------|-------------|
| `{{.FieldName}}` | Access a field by name |
| `{{range .List}}...{{end}}` | Loop over a list or map |
| `{{index .Map "key"}}` | Look up a map entry by key — used when the key has special characters like hyphens |

---

## Setup

Start the three containers:

```bash
docker run -d --name db postgres:15 -e POSTGRES_PASSWORD=secret
docker run -d --name cache redis:7
docker run -d --name webapp nginx:latest
```

Confirm they are running:

```bash
docker ps
```

You should see all three listed with status `Up`.

---

## Tasks

### Task 1 — Get the IP address of `db`

Use `docker inspect` with a Go template to extract just the IP address of the `db` container.

```bash
docker inspect -f '{{range .NetworkSettings.Networks}}{{.IPAddress}}{{end}}' db
```

**What is happening here:**
- `.NetworkSettings.Networks` is a map of all networks the container is connected to
- `range` loops through each network entry in the map
- `.IPAddress` accesses the IP address field of each entry

Expected output:
```
172.17.0.2
```

---

### Task 2 — Get the IP of all three containers in one command

Instead of running inspect three times, pass all container names at once:

```bash
docker inspect -f '{{.Name}} → {{range .NetworkSettings.Networks}}{{.IPAddress}}{{end}}' db cache webapp
```

Expected output:
```
/db → 172.17.0.2
/cache → 172.17.0.3
/webapp → 172.17.0.4
```

> **Note:** Docker prepends a `/` to container names in inspect output. This is normal.

---

### Task 3 — Extract the subnet using `index`

The `db` container is on a network called `bridge`. Extract its IP address using `index` instead of `range`.

```bash
docker inspect -f '{{(index .NetworkSettings.Networks "bridge").IPAddress}}' db
```

**Why `index` and not dot notation?**

Dot notation works for simple key names:
```bash
# Works fine
{{.NetworkSettings.Networks.bridge.IPAddress}}
```

But it breaks when the network name contains **hyphens** — which is common with Docker Compose networks:
```bash
# Fails — hyphens confuse the template parser
{{.NetworkSettings.Networks.student-health-weather-log_default.IPAddress}}

# Works — index handles special characters safely
{{(index .NetworkSettings.Networks "student-health-weather-log_default").IPAddress}}
```

So `index` is the safer habit to build regardless of the network name.

---

### Task 4 — Find the gateway of the `db` container's network

The gateway is the IP of the bridge interface on the host — the container's way out to the rest of the network.

```bash
docker inspect -f '{{(index .NetworkSettings.Networks "bridge").Gateway}}' db
```

Expected output:
```
172.17.0.1
```

This `172.17.0.1` is the `docker0` bridge interface on your host. Confirm it exists:

```bash
ip a show docker0
```

You should see `172.17.0.1` assigned to `docker0`.

---

### Task 5 — Extract the subnet using `docker network inspect`

The subnet does not live on the container object — it lives on the **network** object. So you inspect the network directly:

```bash
docker network inspect bridge --format '{{range .IPAM.Config}}{{.Subnet}}{{end}}'
```

Expected output:
```
172.17.0.0/16
```

**Why `range` here?**

`IPAM.Config` is a list (it has `[` `]` brackets in the JSON), so you must loop through it even though it usually has only one entry:

```json
"IPAM": {
    "Config": [
        {
            "Subnet": "172.17.0.0/16",
            "Gateway": "172.17.0.1"
        }
    ]
}
```

Get both subnet and gateway at once:

```bash
docker network inspect bridge \
  --format '{{range .IPAM.Config}}Subnet: {{.Subnet}} | Gateway: {{.Gateway}}{{end}}'
```

---

### Task 6 — Compare container inspect vs network inspect

Now look at where the subnet appears in both objects and notice the difference:

```bash
# From the container's perspective
docker inspect db | grep -A 20 "Networks"

# From the network's perspective
docker network inspect bridge
```

**What you will notice:**

The container's inspect output shows the IP assigned **to that container** (`172.17.0.2`) but does not show the full subnet range. The network's inspect output shows the full subnet (`172.17.0.0/16`) because the subnet belongs to the network, not to any individual container.

---

## The Finding

After completing the tasks you will notice that all three containers are on the **default bridge network**. This is the root cause of the connection problem:

```
default bridge  ──  db      172.17.0.2
                ──  cache   172.17.0.3
                ──  webapp  172.17.0.4
```

The default bridge network **does not have DNS**. Containers can only reach each other by IP address — not by name. So when your webapp tries to connect to `db` using the hostname `db`, it fails.

```bash
# Confirm the problem
docker exec -it webapp ping db          # fails — name not resolved
docker exec -it webapp ping 172.17.0.2  # works — IP works fine
```

This is also fragile: if the `db` container restarts, it may get a different IP and your webapp's hardcoded IP will stop working.

The fix — moving to a custom bridge network with DNS — is covered in **Scenario 2**.

---

## Quick Reference

```bash
# Get IP of a container
docker inspect -f '{{range .NetworkSettings.Networks}}{{.IPAddress}}{{end}}' <container>

# Get IP of a specific network on a container
docker inspect -f '{{(index .NetworkSettings.Networks "<network_name>").IPAddress}}' <container>

# Get gateway of a container
docker inspect -f '{{(index .NetworkSettings.Networks "<network_name>").Gateway}}' <container>

# Get subnet of a network
docker network inspect <network_name> --format '{{range .IPAM.Config}}{{.Subnet}}{{end}}'

# Get subnet and gateway of a network
docker network inspect <network_name> \
  --format '{{range .IPAM.Config}}Subnet: {{.Subnet}} | Gateway: {{.Gateway}}{{end}}'

# Inspect multiple containers at once
docker inspect -f '{{.Name}} → {{range .NetworkSettings.Networks}}{{.IPAddress}}{{end}}' \
  container1 container2 container3
```

---

## Concepts Practised

- `docker inspect` and the `-f` flag
- Go template syntax — `{{.Field}}`, `{{range}}`, `{{index}}`
- The difference between `range` (loop over all) and `index` (target one by key)
- Why `index` is needed for network names with hyphens
- The difference between container-level and network-level information
- Why the default bridge lacks DNS and why that matters
