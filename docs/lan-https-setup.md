# HTTPS on the home network (LAN), without Tailscale

Status: **Phase 1 (server) to do by the owner.** Phase 2 (app) starts only after Phase 1 passes its checks.
Decision: Q9 revised on 2026-11-20 (see `docs/open-questions.md`).

## The idea in plain words

- Sure itself only speaks plain HTTP (port 3000). We put **Caddy** (a small web server) next to it in Docker.
  Caddy speaks HTTPS on port 443 and passes requests on to Sure inside Docker.
- Caddy uses a **certificate you make yourself** once, valid for 10 years, for the server's LAN IP address.
  No domain, no account, no renewals, no cost.
- Android does not know this certificate, so the app will **remember it** ("pinning"): on first connect it shows
  the certificate's fingerprint (a long code), you compare it with the one from step 2 below, and tap "Trust".
  After that, the app talks **only** to a server that has exactly this certificate. A stranger's device at the
  same address (for example on a café Wi-Fi) cannot fake it, so the API key is never sent to it.
- Sync then happens only when the phone is on the home Wi-Fi. The app is offline-first, so entries just wait.

## Phase 1: server setup (owner, manual)

Nothing that works today breaks in Phase 1: port 3000 and Tailscale stay as they are until Phase 3.
The examples use `192.168.1.20`. Replace it everywhere with your server's real LAN address.
**Do not paste your real address, fingerprint or files into GitHub or chat.** The fingerprint is not secret, but
this repo is public.

### Step 1: give the server a fixed LAN address
In your router, add a "DHCP reservation" (sometimes "static lease" or "always assign this IP") for the server.
Reason: the certificate is made for one address. If the address changes, the certificate no longer fits.

### Step 2: make the certificate (on the server, in the folder with Sure's `compose.yml`)
Needs OpenSSL 1.1.1 or newer (`openssl version`).

```bash
mkdir -p certs
openssl req -x509 -newkey ec -pkeyopt ec_paramgen_curve:prime256v1 -sha256 -days 3650 -nodes \
  -keyout certs/key.pem -out certs/cert.pem -subj "/CN=Sure LAN" \
  -addext "subjectAltName=IP:192.168.1.20" \
  -addext "basicConstraints=critical,CA:FALSE" \
  -addext "extendedKeyUsage=serverAuth"
chmod 600 certs/key.pem
openssl x509 -in certs/cert.pem -noout -fingerprint -sha256 -enddate -ext subjectAltName
```

The last command prints `sha256 Fingerprint=AB:CD:…` (write it down, you compare it in the app later),
the end date (in 10 years) and `IP Address:192.168.1.20`.
`certs/key.pem` is the secret half: keep it only on the server, include it in your backups, never share it.

### Step 3: the Caddy configuration
Create a file `Caddyfile` next to `compose.yml`:

```
{
	default_sni 192.168.1.20
	auto_https disable_redirects
}

https://192.168.1.20 {
	tls /certs/cert.pem /certs/key.pem
	reverse_proxy web:3000
}
```

- `default_sni`: phones connecting to an IP address do not say which name they want, so this tells Caddy which
  certificate to use anyway.
- `reverse_proxy web:3000`: passes requests to the Sure container over Docker's internal network.
  Caddy tells Sure the visitor used HTTPS, so no `RAILS_*` setting needs to change.

### Step 4: add Caddy to `compose.yml`
Add this service under `services:` (same indentation as `web:`):

```yaml
  caddy:
    image: caddy:2
    restart: unless-stopped
    ports:
      - "443:443"
    volumes:
      - ./Caddyfile:/etc/caddy/Caddyfile:ro
      - ./certs:/certs:ro
      - caddy-data:/data
      - caddy-config:/config
    depends_on:
      - web
    networks:
      - sure_net
```

And add the two volumes to the `volumes:` section at the bottom of the file:

```yaml
  caddy-data:
  caddy-config:
```

Then start it: `docker compose up -d` and look at `docker compose logs caddy` (no `error` lines expected).
If the server has a firewall (for example `ufw`), allow port 443 from the home network.

### Step 5: checks from another computer on the home Wi-Fi (not the server itself)
These are exactly the checks the app will do later.

```bash
# a) The certificate Caddy serves is yours (must print the same fingerprint as step 2):
openssl s_client -connect 192.168.1.20:443 </dev/null 2>/dev/null | openssl x509 -noout -fingerprint -sha256

# b) HTTPS works end to end when trusting only your certificate (copy certs/cert.pem over; it is not secret):
curl --cacert cert.pem https://192.168.1.20/up
```

Expected: a) the same fingerprint; b) a short HTML page (Sure's green "up" page), no certificate error.

### Step 6: check from the phone
On the phone, on the home Wi-Fi, open `https://192.168.1.20/up` in the browser.
Expected: a warning "connection is not private" (normal: the browser does not know your certificate). Tap
"Advanced" → "Proceed". You should see Sure's page. This proves the phone can reach port 443.

### Report back
Send "Phase 1: step 5a ok / 5b ok / 6 ok", or for a problem "Phase 1 step <n>: expected …, saw …",
plus the output of `docker compose logs caddy --tail 30` **with your IP address replaced by `192.168.1.20`**.

## Phase 2: app changes (Claude, after Phase 1 passes)

One issue and one pull request, with automated tests, then phone tests.

1. **Connection:** the single place that creates the HTTP client (`lib/api/app_api_client.dart`) gets, for a
   pinned address, a client that trusts **only** the remembered certificate (`SecurityContext(withTrustedRoots:
   false)` + that certificate). The certificate's address must also match. Checked in the sandbox with Dart on Linux
   (2026-11-20): the remembered certificate connects, any other certificate and a wrong address are refused, and the
   fingerprint Dart sees equals the `openssl` fingerprint.
2. **First connect ("Test" in server setup):** if the certificate is unknown, the app shows its SHA-256 fingerprint
   and end date and asks "Trust this certificate?". Nothing (no key) is sent before you tap "Trust".
3. **Certificate changed:** the app refuses to connect, sends nothing, and the home screen shows
   "Server certificate changed" with a way to check and trust the new one.
4. **HTTPS only:** `ServerAddress` no longer accepts `http://`. The "Allow unencrypted connection" switch goes
   away. Android's network config sets `cleartextTrafficPermitted="false"`. The "via Tailscale" label goes away.
   A saved `http://` address shows "needs a secure address" after the update. No local data is lost.
5. **Storage:** the remembered certificate (public, not secret) is stored with its address. If this needs a database
   change, it comes with a drift migration and a migration test.
6. **Tests:** address rules, pin storage, and a real local HTTPS server in `flutter test` (right certificate, wrong
   certificate, wrong address, changed certificate, no key sent before trust). The background check uses the same
   client, so it is covered too.
7. **Docs:** `docs/plan.md` section 9 and the M1 notes, Q9, and the M10 entry are updated in the same PR.

## Phase 3: clean-up on the server (owner, after the new app works on the phone)

1. In the app, switch to the `https://192.168.1.20` address and remove the old ones.
2. In `compose.yml`, change the `web` port from `- ${PORT:-3000}:3000` to `- "127.0.0.1:3000:3000"`, so plain
   HTTP is only reachable on the server itself, not over Wi-Fi. `docker compose up -d`.
   Check from another computer: `curl http://192.168.1.20:3000/up` now fails.
3. Remove Tailscale from the phones and stop `tailscale serve` on the server, if you no longer need it elsewhere.
4. Web UI in a laptop browser: use `https://192.168.1.20` (accept the warning once, or import `cert.pem` into
   the laptop's trusted certificates).

## Renewing or replacing the certificate (rare)

The certificate lasts 10 years. To replace it (new server address, lost key): repeat step 2, restart Caddy
(`docker compose restart caddy`), and confirm the new fingerprint in the app when it asks.
