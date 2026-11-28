# HTTPS on the home network (LAN)

Sure Companion talks to your server **only over HTTPS**. If your Sure server has a public certificate (a hosted
server, a domain with Let's Encrypt, or Tailscale's `tailscale serve` address `https://<name>.<tailnet>.ts.net`),
you need nothing from this page: add the address in the app and it works.

This page is for a server that you reach **only on your home network**, by its IP address, without a domain and
without Tailscale.

## The idea in plain words

- Sure itself speaks plain HTTP (port 3000). You put **Caddy** (a small web server) next to it in Docker.
  Caddy speaks HTTPS on port 443 and passes requests on to Sure inside Docker.
- Caddy uses a **certificate you make yourself** once, valid for 10 years, for the server's LAN IP address.
  No domain, no account, no renewals, no cost.
- Android does not know this certificate, so the app **remembers it** ("pinning"): on first connect it shows
  the certificate's fingerprint (a long code), you compare it with the one from step 2 below, and tap "Trust".
  After that, the app talks **only** to a server that has exactly this certificate. A stranger's device at the
  same address (for example on a café Wi-Fi) cannot fake it, so your API key is never sent to it.
- Sync then happens only when the phone is on the home Wi-Fi. The app is offline-first, so entries just wait
  until you are home.

## Server setup

Nothing that works today breaks: Sure's port 3000 keeps working until you close it at the end (optional).

> **Replace `YOUR_PC_IP` everywhere below** (certificate, Caddyfile, test commands, phone) with the fixed LAN IP
> of the computer that runs Docker (`ip addr` on Linux, `ipconfig` on Windows, "IPv4 Address"). If you paste a
> command without replacing it, it fails, which is on purpose.

Run all commands on the computer that runs Docker, in the folder with Sure's `compose.yml` (`docker compose ls`
shows it). If you ask for help in an issue, write `YOUR_PC_IP` instead of your real address.

### Step 1: give the server a fixed LAN address
In your router, add a "DHCP reservation" (sometimes "static lease" or "always assign this IP") for the server.
Reason: the certificate is made for one address. If the address changes, the certificate no longer fits.
Docker containers have no address of their own on the home network: you fix the address of **the PC that runs
Docker**.

Where this is depends on the router (look for "DHCP", "LAN" or "connected devices"). Cable and Wi-Fi have
different MAC addresses (and so different IPs): pick one of them for the server at home. On Wi-Fi, turn off
"random hardware addresses" (Windows) / "private Wi-Fi address" (macOS) for the home network.

### Step 2: make the certificate (on the server, in the folder with Sure's `compose.yml`)
Needs OpenSSL 1.1.1 or newer (`openssl version`).

```bash
mkdir -p certs
openssl req -x509 -newkey ec -pkeyopt ec_paramgen_curve:prime256v1 -sha256 -days 3650 -nodes \
  -keyout certs/key.pem -out certs/cert.pem -subj "/CN=Sure LAN" \
  -addext "subjectAltName=IP:YOUR_PC_IP" \
  -addext "basicConstraints=critical,CA:FALSE" \
  -addext "extendedKeyUsage=serverAuth"
chmod 600 certs/key.pem
openssl x509 -in certs/cert.pem -noout -fingerprint -sha256 -enddate -ext subjectAltName
```

The last command prints `sha256 Fingerprint=AB:CD:…` (write it down, you compare it in the app later),
the end date (in 10 years) and `IP Address:YOUR_PC_IP`.
`certs/key.pem` is the secret half: keep it only on the server, include it in your backups, never share it.

**Windows, or no `openssl`:** let Docker make it instead (PowerShell, one line):

```
docker run --rm -v "${PWD}/certs:/certs" alpine sh -c "apk add -q openssl && openssl req -x509 -newkey ec -pkeyopt ec_paramgen_curve:prime256v1 -sha256 -days 3650 -nodes -keyout /certs/key.pem -out /certs/cert.pem -subj '/CN=Sure LAN' -addext 'subjectAltName=IP:YOUR_PC_IP' -addext 'basicConstraints=critical,CA:FALSE' -addext 'extendedKeyUsage=serverAuth' && openssl x509 -in /certs/cert.pem -noout -fingerprint -sha256 -enddate -ext subjectAltName"
```

Made it with the wrong IP? Run it again (it overwrites the files), note the new fingerprint, and restart Caddy
(`docker compose up -d --force-recreate caddy`).

### Step 3: the Caddy configuration
Create a file `Caddyfile` next to `compose.yml`:

```
{
	default_sni YOUR_PC_IP
	auto_https disable_redirects
}

https://YOUR_PC_IP {
	tls /certs/cert.pem /certs/key.pem
	reverse_proxy web:3000
}
```

**Windows:** Notepad saves `Caddyfile.txt` and hides the `.txt`. `dir` must show `Caddyfile` with no extension. If
Docker cannot find the file, it creates an empty folder named `Caddyfile` instead: delete it and create the file
again.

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
**Windows:** the home network must be a "Private network" (Settings → Network & Internet → your network), and
the Windows Firewall must allow port 443. In PowerShell **as administrator**:

```
New-NetFirewallRule -DisplayName "Sure HTTPS (Caddy)" -Direction Inbound -Protocol TCP -LocalPort 443 -Action Allow -Profile Private
```

Without it, step 5 still passes (it runs inside Docker and never goes through the Windows Firewall) but the phone
cannot reach `https://YOUR_PC_IP`.

### Step 5: check that Caddy serves your certificate
These are the same checks the app makes. **On the Docker PC itself** (PowerShell, no `openssl` needed):

```
docker run --rm -v "${PWD}/certs:/certs:ro" alpine sh -c "apk add -q openssl curl && echo | openssl s_client -connect YOUR_PC_IP:443 2>/dev/null | openssl x509 -noout -fingerprint -sha256 && curl -sS --cacert /certs/cert.pem https://YOUR_PC_IP/up"
```

Or from another computer with `openssl` and `curl`:

```bash
# a) The certificate Caddy serves is yours (must print the same fingerprint as step 2):
openssl s_client -connect YOUR_PC_IP:443 </dev/null 2>/dev/null | openssl x509 -noout -fingerprint -sha256

# b) HTTPS works end to end when trusting only your certificate (copy certs/cert.pem over; it is not secret):
curl --cacert cert.pem https://YOUR_PC_IP/up
```

Expected: a) the same fingerprint as step 2; b) a short HTML page (Sure's green "up" page), no certificate error.

### Step 6: check from the phone
On the phone, on the home Wi-Fi, open `https://YOUR_PC_IP/up` in the browser.
Expected: a warning "connection is not private" (normal: the browser does not know your certificate). Tap
"Advanced" → "Proceed". You should see Sure's page. This proves the phone can reach port 443.

If it fails, check on the PC: `docker compose ps` (caddy running, `0.0.0.0:443->443/tcp`),
`docker compose logs caddy --tail 30`, `Test-NetConnection YOUR_PC_IP -Port 443` (`TcpTestSucceeded : True`),
`curl.exe -k https://YOUR_PC_IP/up` (HTML expected). And on the phone `http://YOUR_PC_IP:3000/up`: if that fails
too, the problem is the network or firewall, not Caddy.

## In the app

1. Settings → Server and key → add `https://YOUR_PC_IP` (typing just `YOUR_PC_IP` adds `https://` for you).
2. Tap **Test**. The app finds a certificate it does not know and shows its SHA-256 fingerprint and end date.
   Nothing (no key, no password) has been sent yet.
3. Compare the fingerprint with the one from step 2. Only if it is the same, tap **Trust**.
4. From now on this address trusts only this certificate, no certificate authority at all. If the certificate
   ever changes (a new one on the server, or another device pretending to be your server), the app refuses to
   connect, sends nothing, and the home screen says the certificate is not trusted. Trust the new fingerprint only
   if you made a new certificate yourself.

You can keep up to three addresses (for example this one and a Tailscale address). The app tries the one that
worked last first, then the others.

## Optional: close plain HTTP on the network

Once the app works over `https://YOUR_PC_IP`:

1. In the app, remove any old address that is no longer needed.
2. In `compose.yml`, change the `web` port from `- ${PORT:-3000}:3000` to `- "127.0.0.1:3000:3000"`, so plain
   HTTP is only reachable on the server itself, not over Wi-Fi. Then `docker compose up -d`.
   Check from another computer: `curl http://YOUR_PC_IP:3000/up` now fails.
   On Windows, also remove an old firewall rule for port 3000, if you made one. To find it:
   `Get-NetFirewallPortFilter | Where-Object LocalPort -eq 3000 | Get-NetFirewallRule`.
3. Web app in a laptop browser: use `https://YOUR_PC_IP` (accept the warning once, or import `cert.pem` into
   the laptop's trusted certificates).

## Renewing or replacing the certificate (rare)

The certificate lasts 10 years. To replace it (new server address, lost key): repeat step 2, restart Caddy
(`docker compose restart caddy`), and confirm the new fingerprint in the app when it asks.
