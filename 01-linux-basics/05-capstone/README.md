# Lesson 05: Capstone: blank VM to hardened service

*Part of [Road to DevOps](../README.md) · reference distro: Ubuntu LTS*

**Time:** 3-4 hours · **Environment:** a fresh throwaway Ubuntu Server 24.04 VM, a second machine, hypervisor console

> Work in a throwaway VM and snapshot first. See [Working through a lesson](../README.md#working-through-a-lesson) for the environment and rules.

## Lesson

No new material. This lesson applies lessons 01 to 04 together, and it's where the pieces meet: an account and file permissions (01), a service unit (02), addressing (03) and a firewall (04), all rebuilt from a script.

## Exercise: Capstone, blank VM to hardened service

### Scenario

You're handed a blank Ubuntu server and asked to put a small internal web service on it, so that it's safe to leave running and survives a reboot. You are expected to be able to rebuild it from your repo, not from memory.

### The service

Write a small Python web service (standard library only, or one pinned dependency) with:

- `GET /health` returning JSON `{"status": "ok"}` with a 200
- `GET /` returning a short text response
- one log line per request to stdout
- listens on a port set by an environment variable, defaulting to 8000

### Requirements

1. **Account and files.** A dedicated system account owns the service. Application files are readable but not writable by that account. Any data or log directory it needs is the only place it can write.
2. **Configuration.** The port comes from an environment file with correct ownership and permissions, not from the unit file.
3. **Unit.** A systemd service that starts at boot, restarts on failure, and logs to the journal. Harden it until `systemd-analyze security` reports **MEDIUM or better**, or explain precisely what prevents it.
4. **Network.** A static address through netplan, applied safely.
5. **Firewall.** ufw allows SSH and the service port from your lab LAN only, and logs denied traffic.
6. **Persistence.** Reboot the VM. The service must come back with no manual steps.
7. **Reproducibility.** Everything is in files in your answer folder, and a single script `build.sh` rebuilds the host from a blank install (run as root).

### Tasks

1. Build it by hand first and keep notes.
2. Turn the notes into `build.sh`.
3. Roll the VM back to the blank snapshot and run `build.sh`. Fix what breaks. Repeat until it works first time.
4. Run `build.sh` a second time on the finished host and observe what happens. Note anything that isn't safe to re-run.
5. Test from the second machine: reachable on the service port, not reachable elsewhere.

### Deliverables

In `answers/`:

- `answer.md` (from [the template](../templates/answer.md))
- `app.py`, the unit file, the env file template, the netplan YAML, `build.sh`
- `evidence.txt`

### Evidence to capture

- `ss -tlnp` showing what is listening and on which addresses
- `systemctl status`, a few journal lines, and `systemd-analyze security` output
- `ufw status verbose` and an outside scan from the second machine
- A `curl` of `/health` from the second machine
- Post-reboot `systemctl status` and `curl`
- The output of running `build.sh` twice

### Assessment criteria

- **Works from blank:** `build.sh` produces the working service with no manual steps
- **Least privilege:** accounts, file modes, sudo (if any), firewall scope
- **Hardening:** directives justified and verified, security score reported honestly
- **Configuration handling:** nothing secret or environment-specific in the unit file
- **Network and firewall:** safe-change practice, outside-in verification
- **Persistence:** proven across reboot
- **Idempotence:** a second run is understood, even if not perfect; notes explain any gaps
- **Documentation:** a stranger could rebuild the host from the folder alone

### Stretch

Rewrite `build.sh` as an Ansible playbook. Success is that the second run reports `changed=0`. This is a head start on infrastructure as code.
