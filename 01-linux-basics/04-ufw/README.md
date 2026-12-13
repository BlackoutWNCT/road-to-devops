# Lesson 04: ufw

*Part of [Road to DevOps](../README.md) · reference distro: Ubuntu LTS*

**Time:** 1-2 hours · **Environment:** throwaway Ubuntu VM with hypervisor console access, plus a second machine for testing, snapshot first

> Work in a throwaway VM and snapshot first. See [Working through a lesson](../README.md#working-through-a-lesson) for the environment and rules.

## Lesson

ufw ("Uncomplicated Firewall") is a front end over iptables/nftables. Rules are evaluated top to bottom and the first match wins.

### Safe setup order

**Allow SSH before you enable the firewall**, or you'll lock yourself out:

```bash
sudo ufw default deny incoming
sudo ufw default allow outgoing
sudo ufw allow OpenSSH            # or: sudo ufw allow 22/tcp
sudo ufw enable
sudo ufw status verbose
```

### Writing rules

```bash
sudo ufw allow 443/tcp
sudo ufw allow from 192.168.1.0/24 to any port 22 proto tcp   # SSH from the LAN only
sudo ufw allow in on eth0 to any port 80 proto tcp            # per-interface
sudo ufw deny from 203.0.113.7
sudo ufw limit ssh                                            # rate-limits repeated connections
sudo ufw app list                                             # named profiles
```

### Managing rules

```bash
sudo ufw status numbered
sudo ufw delete 3                 # by number
sudo ufw insert 1 deny from 203.0.113.7   # position matters: first match wins
sudo ufw logging on               # logs to /var/log/ufw.log
sudo ufw disable
sudo ufw reset                    # wipes all rules
```

Rule files live in `/etc/ufw/`. For IPv6, check `IPV6=yes` in `/etc/default/ufw`.

### Gotchas

- **Docker bypasses ufw.** Docker adds its own iptables rules for published ports, so `-p 8080:80` can be reachable even when ufw denies it. Bind to localhost (`-p 127.0.0.1:8080:80`) or put rules in the `DOCKER-USER` chain. This matters as soon as you containerise anything.
- **Order matters.** A broad `allow` above a specific `deny` makes the deny useless.
- **Test from another host** with `nc -vz host port` or `nmap`. Testing from the machine itself tells you nothing about the firewall.
- **Inside a container, ufw depends on what the host allows.** Test that it actually enforces.

## Exercise: Lock it down

### Scenario

A host runs three things: SSH, an internal web app on port 8080, and an admin interface on port 9090. Nothing is firewalled. Lock it down so each service is reachable only by the people who should reach it, and prove it from the outside.

### Setup

On the VM:

```bash
bash setup/listeners.sh start    # starts simple web servers on 8080 and 9090
bash setup/listeners.sh stop     # stops them
```

### Target state

| Service | Who may reach it |
|---|---|
| SSH (22) | your lab LAN only, with repeated-connection rate limiting |
| Web app (8080) | your lab LAN |
| Admin (9090) | one specific admin workstation address (pick one), and nobody else |
| Anything else inbound | denied |
| Outbound | allowed |

Denied connections must be logged.

### Tasks

1. **Baseline.** From the second machine, scan the VM (`nmap` or `nc -vz`) before you change anything and save the output.
2. **Apply the target state.** Set it up in a safe order so you can't lock yourself out. Write it as a script that is safe to run twice.
3. **Prove it from outside.** Scan again, from the second machine **and** from an address that should be denied, if you can arrange one. Save the output.
4. **Rule order experiment.** Add a rule that denies one specific host *below* the rule that allows it, and show it has no effect. Then place it correctly and show it works. Delete it by number afterwards.
5. **IPv6.** Check whether ufw is applying rules to IPv6 on this host. Show how you know.
6. **Read the logs.** Trigger a denied connection and find it in the ufw log.

### Constraints

- SSH access is never interrupted during the change. Show how your ordering ensures that.
- No `allow` rule that opens a port to the whole internet unless the target state calls for it.
- The script must not duplicate rules when re-run.

### Deliverables

In `answers/`:

- `answer.md` (from [the template](../templates/answer.md))
- `ufw-setup.sh`
- `scan-before.txt` and `scan-after.txt`
- `ufw-status.txt`: `ufw status verbose` and `ufw status numbered`
- `order-experiment.md`: what you did and what happened
- `evidence.txt`: IPv6 check and the log line

### Assessment criteria

- **Safe ordering:** SSH allowed before the firewall is enabled, defaults set deliberately
- **Least privilege:** each rule is as narrow as the table says, with sources and ports specified
- **Verification from outside:** testing was done from another host, and the results match the target table
- **Rule order understanding:** the experiment shows first-match-wins correctly
- **Idempotent script:** second run leaves the same ruleset with no duplicates
- **Logging and IPv6:** both addressed with evidence
- **Explanation:** `answer.md` says why the rules look the way they do

### Stretch: the Docker trap

Install Docker on the VM, run a container with a published port (such as `docker run -d -p 8081:80 nginx`), and show from the second machine whether ufw stops it. Then fix it in two different ways and compare them. Write down what you learned about how Docker interacts with the firewall.
