# Scenario 2 — Bridge Networks & DNS

## The Problem

In Scenario 1 you discovered that all three containers — `db`, `cache`, and `webapp` — are on the default bridge network. The webapp cannot connect to the database by name, only by IP address. This is fragile — every time the `db` container restarts it may get a different IP, breaking the connection silently.

Your job is to fix this by moving the containers onto a custom bridge network that has DNS built in.

---

## Background

Docker ships with two kinds of bridge networks:

### The default bridge (`docker0`)

Docker puts every container here unless you tell it otherwise. It is convenient but limited:

- Containers can only reach each other by **IP address**
- No DNS — `ping db` fails, `ping 172.17.0.2` works
- All containers on the host share this one network — no isolation between unrelated apps
- Not recommended for anything beyond quick experiments

### Custom bridge networks

When you create your own network, Docker gives you much more:

- **Built-in DNS** — containers reach each other by name (`ping db` just works)
- **Isolation** — only containers explicitly attached to the network can communicate
- **Control** — you decide which containers are on which network

The DNS works because Docker runs an internal DNS server at `127.0.0.11` inside every custom network. When a container does a name lookup for `db`, Docker intercepts it and returns the IP of the container named `db` on that network.

```
webapp container
    │
    │  ping db
    ▼
Docker internal DNS (127.0.0.11)
    │
    │  "db" → 10.0.42.129
    ▼
db container (10.0.42.129)
```

---

## Setup

If you still have the containers from Scenario 1 running, stop and remove them first:

```bash
docker rm -f db cache webapp
```

---

## Tasks

### Task 1 — Confirm the DNS problem on the default bridge

Start the containers without specifying a network — they will land on the default bridge:

```bash
docker run -d --name db -e POSTGRES_PASSWORD=secret postgres:15
docker run -d --name cache redis:7
docker run -d --name webapp nginx:latest
```

Now try to reach `db` by name from `webapp`. Since `nginx` is a minimal image without `ping`, install it first:

```bash
docker exec -it webapp bash -c "apt-get update -qq && apt-get install -y -qq iputils-ping"
```

Now ping by name and by IP:

```bash
docker exec -it webapp ping db -c 2        # fails — name not resolved
docker inspect -f '{{range .NetworkSettings.Networks}}{{.IPAddress}}{{end}}' db
docker exec -it webapp ping <db_ip> -c 2   # works — IP works fine
```

**Expected result:**
```
ping: db: Name or service not known   ← name fails
64 bytes from 172.17.0.2 ...          ← IP works
```

This confirms the problem. Your webapp would have to hardcode the IP — and that IP changes every time `db` restarts.

---

### Task 2 — Create a custom bridge network

```bash
docker network create healthlog_net
```

Inspect it to see what Docker assigned:

```bash
docker network inspect healthlog_net \
  --format '{{range .IPAM.Config}}Subnet: {{.Subnet}} | Gateway: {{.Gateway}}{{end}}'
```

Also confirm it appears as a Linux bridge on the host:

```bash
ip link show type bridge
```

You will see a new `br-*` interface. Notice it is **DOWN** — no containers are connected yet so Linux has no reason to bring it up.

---

### Task 3 — Move containers to the custom network

Stop and remove the old containers, then re-run them on `healthlog_net`:

```bash
docker rm -f db cache webapp

docker run -d --name db \
  --network healthlog_net \
  -e POSTGRES_PASSWORD=secret \
  postgres:15

docker run -d --name cache \
  --network healthlog_net \
  redis:7

docker run -d --name webapp \
  --network healthlog_net \
  nginx:latest
```

Check the bridge interface again:

```bash
ip link show type bridge
```

The `br-*` for `healthlog_net` should now show **UP** — containers are connected.

Also check the veth pairs that appeared:

```bash
ip link show type veth
bridge link show
```

You should see three veth pairs, each with `master br-xxxxxxxx` showing they are plugged into the `healthlog_net` bridge.

---

### Task 4 — Confirm DNS now works

Install ping in the new webapp container:

```bash
docker exec -it webapp bash -c "apt-get update -qq && apt-get install -y -qq iputils-ping"
```

Now test name resolution:

```bash
docker exec -it webapp ping db -c 2       # should work now
docker exec -it webapp ping cache -c 2    # should work now
```

**Expected result:**
```
PING db (10.0.x.x): 56 data bytes
64 bytes from 10.0.x.x ...               ← name resolved and reachable
```

Also confirm with curl — postgres is not an HTTP server so error `(52)` means you connected successfully:

```bash
docker exec -it webapp curl http://db:5432
# curl: (52) Empty reply from server  ← connected! wrong protocol, not wrong address
```

Understand the curl error codes:

| Code | Meaning | What it tells you |
|------|---------|------------------|
| `(6)` | Could not resolve host | DNS failed — name not found |
| `(7)` | Failed to connect | DNS worked but port is closed |
| `(52)` | Empty reply | Connected successfully — wrong protocol |

Error `(52)` on port `5432` is the best possible result from curl against a postgres container — it proves full connectivity.

---

### Task 5 — Confirm isolation with a fourth container

Run a container on the **default bridge** and confirm it cannot reach anything on `healthlog_net`:

```bash
docker run -d --name outsider nginx:latest
```

Install ping and try to reach `db`:

```bash
docker exec -it outsider bash -c "apt-get update -qq && apt-get install -y -qq iputils-ping"
docker exec -it outsider ping db -c 2
```

**Expected result:**
```
ping: db: Name or service not known    ← completely isolated
```

Even if you try by IP it will not work — the outsider container is on a different network segment entirely.

---

### Task 6 — Inspect the DNS server inside a container

Docker's internal DNS server runs at `127.0.0.11` inside every custom network. You can confirm this:

```bash
docker exec -it webapp cat /etc/resolv.conf
```

**Expected output:**
```
nameserver 127.0.0.11
options ndots:0
```

Every container on a custom network has this injected automatically by Docker. When `webapp` looks up `db`, the request goes to `127.0.0.11` which Docker intercepts and resolves to the correct container IP.

---

### Task 7 — Simulate a restart and confirm DNS survives

This is the whole point — DNS means you never need to care about IPs changing.

Get the current IP of `db`:

```bash
docker inspect -f '{{(index .NetworkSettings.Networks "healthlog_net").IPAddress}}' db
```

Note it down. Now restart `db`:

```bash
docker restart db
```

Check the IP again — it may have changed:

```bash
docker inspect -f '{{(index .NetworkSettings.Networks "healthlog_net").IPAddress}}' db
```

Now ping from `webapp` — it should still work regardless of the IP change:

```bash
docker exec -it webapp ping db -c 2   ← still works, DNS updated automatically
```

This is why DNS matters. With the default bridge you would have had to update every hardcoded IP every time a container restarted.

---

## What You Built

```
healthlog_net (custom bridge)
│
├── webapp   10.0.x.2   ← can reach db and cache by name
├── db       10.0.x.3   ← can reach webapp and cache by name
└── cache    10.0.x.4   ← can reach webapp and db by name

default bridge
│
└── outsider            ← completely isolated, cannot reach anything above
```

---

## Key Differences — Default vs Custom Bridge

| Feature | Default bridge | Custom bridge |
|---------|---------------|---------------|
| DNS by container name | No | Yes |
| Containers isolated from other apps | No — shared by all | Yes — scoped to network |
| Containers can ping each other | By IP only | By name and IP |
| Recommended for production | No | Yes |
| Created automatically | Yes | `docker network create` |

---

## Quick Reference

```bash
# Create a custom network
docker network create <network_name>

# Create with a specific subnet
docker network create --subnet 10.0.42.0/24 --gateway 10.0.42.1 <network_name>

# Run a container on a specific network
docker run -d --name <name> --network <network_name> <image>

# Inspect the network — subnet and gateway
docker network inspect <network_name> \
  --format '{{range .IPAM.Config}}Subnet: {{.Subnet}} | Gateway: {{.Gateway}}{{end}}'

# List all networks
docker network ls

# See which containers are on a network
docker network inspect <network_name> --format '{{range .Containers}}{{.Name}} {{end}}'

# Remove a network (all containers must be disconnected first)
docker network rm <network_name>
```

---

## Concepts Practised

- Default bridge vs custom bridge
- Why DNS does not work on the default bridge
- How Docker's internal DNS server (`127.0.0.11`) works
- Network isolation — containers on different networks cannot communicate
- How the bridge interface goes from DOWN to UP when containers connect
- Why DNS makes container restarts transparent to other services
- Reading curl error codes `(6)`, `(7)`, `(52)` to diagnose connectivity

---

## Next

In **Scenario 3** you will go deeper into the Linux layer — proving that Docker networks are just Linux bridges and veth pairs under the hood, and matching what Docker shows you to what Linux shows you.
