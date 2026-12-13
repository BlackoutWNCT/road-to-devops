# Lesson 02: systemd units

*Part of [Road to DevOps](../README.md) · reference distro: Ubuntu LTS*

**Time:** ~2 hours · **Environment:** throwaway Ubuntu VM, snapshot first

> Work in a throwaway VM and snapshot first. See [Working through a lesson](../README.md#working-through-a-lesson) for the environment and rules.

## Lesson

### The shape

Unit files you write go in `/etc/systemd/system/`. Packages install theirs under `/usr/lib/systemd/system/`; don't edit those, override them with drop-ins (below).

A minimal service:

```ini
# /etc/systemd/system/myapp.service
[Unit]
Description=My app
After=network-online.target
Wants=network-online.target

[Service]
Type=simple
User=myapp
Group=myapp
WorkingDirectory=/opt/myapp
EnvironmentFile=/etc/myapp/env
Environment=PYTHONUNBUFFERED=1
ExecStart=/opt/myapp/venv/bin/python main.py
Restart=on-failure
RestartSec=5

[Install]
WantedBy=multi-user.target
```

Three sections:

- **`[Unit]`**: description and relationships to other units.
- **`[Service]`**: how to run it.
- **`[Install]`**: what `enable` does. `WantedBy=multi-user.target` means "start at normal boot".

### Directives worth knowing

| Directive | Notes |
|---|---|
| `Type=` | `simple` (default, the process in `ExecStart` is the service), `oneshot` (runs and exits, for scripts), `forking` (old-style daemons), `notify` (app signals readiness) |
| `ExecStart=` | Must be an **absolute path**. No shell features (pipes, `&&`, `$VAR` expansion works differently); wrap in `/bin/sh -c '...'` if needed |
| `User=`, `Group=` | Run unprivileged. Always set these |
| `WorkingDirectory=` | The service does not inherit your shell's current directory |
| `EnvironmentFile=` | Reads `KEY=value` lines. systemd reads it as root before dropping privileges, so a `root:root` `0600` file works even though the service runs as `myapp` |
| `Restart=` | `on-failure` restarts on crashes; `always` also restarts clean exits |
| `After=` / `Wants=` / `Requires=` | `After=` is ordering only. It doesn't start the other unit. Pair it with `Wants=` (soft dependency) or `Requires=` (hard) |

`network.target` means the network stack is up. `network-online.target` means an address has been obtained. Use the latter if you need connectivity at start.

### The workflow

```bash
sudo systemctl daemon-reload              # after ANY unit file change
sudo systemctl enable --now myapp         # start now and at boot
systemctl status myapp                    # state, recent log lines, PID
journalctl -u myapp -f                    # follow logs
journalctl -u myapp --since "10 min ago"
systemctl cat myapp                       # the unit as systemd sees it, including drop-ins
systemd-analyze verify /etc/systemd/system/myapp.service
systemctl list-units --failed
```

### Overriding without editing

```bash
sudo systemctl edit myapp                 # creates /etc/systemd/system/myapp.service.d/override.conf
```

Only the lines you add are overridden. This is the right way to tweak a package's unit, and it survives upgrades.

### Hardening (once it works)

Add to `[Service]` one at a time, restarting and checking each:

```ini
NoNewPrivileges=true
PrivateTmp=true
ProtectHome=true
ProtectSystem=strict
ReadWritePaths=/var/log/myapp /opt/myapp/data
```

`ProtectSystem=strict` makes the whole filesystem read-only for the service except `ReadWritePaths=`, so logs and data directories have to be listed. Check the result with `systemd-analyze security myapp`.

### Timers (cron replacement, and the basis of a pull-based deploy)

A timer triggers a service. Two files:

```ini
# /etc/systemd/system/myapp-update.service
[Unit]
Description=Update myapp if a new release exists

[Service]
Type=oneshot
ExecStart=/usr/local/bin/myapp-update.sh
```

```ini
# /etc/systemd/system/myapp-update.timer
[Unit]
Description=Check for myapp updates every 5 minutes

[Timer]
OnBootSec=2min
OnUnitActiveSec=5min

[Install]
WantedBy=timers.target
```

Enable the **timer**, not the service: `sudo systemctl enable --now myapp-update.timer`. See schedules with `systemctl list-timers`.

### Gotchas

- Forgetting `daemon-reload` after an edit, then wondering why nothing changed.
- Relative path in `ExecStart=`.
- Expecting environment variables from your shell. The service gets none unless you set them.
- The service user can't read `WorkingDirectory` or the venv. Check with `namei -l`.
- `Restart=always` on a service that crashes at startup hides the problem in a restart loop. systemd rate-limits restarts and will mark the unit failed; look at `journalctl`.

## Exercise: A broken unit, then your own

### Part A: Fix a broken service

#### Setup

As root on the VM:

```bash
sudo bash setup/setup-broken-unit.sh
```

This installs a small logging script under `/opt/hello` and a service called `hello.service`. The service is supposed to run the script continuously as a dedicated account called `helloer`, restart it if it dies, and start at boot. It doesn't work. There are **at least five** separate faults, and some only show up once you've fixed others.

#### Task

1. Try to start it. Record what happens.
2. Work out each fault from the evidence (`systemctl status`, `journalctl`, `systemd-analyze verify`, `namei -l`), not by guessing. Fix them one at a time, and record the symptom for each fault before you fix it.
3. When it runs, prove it survives: kill the script process and show systemd restarting it; reboot and show it came back.

#### Constraints

- Fix the unit with a proper file edit followed by the right reload, not by running the script by hand.
- Fixes to the filesystem and user account must follow least privilege (see [Lesson 01](../01-permissions-and-users/README.md)).

### Part B: Write your own, with a timer

Write a **service and timer** called `diskwatch` from scratch.

- A script `diskwatch.sh` appends a timestamped line containing the usage of `/` to `/var/log/diskwatch/usage.log`, and also prints it to stdout so it appears in the journal.
- The service runs as a dedicated system account `diskwatch`, as a one-shot job.
- The timer runs it every 2 minutes, starting 1 minute after boot.
- Use `systemctl edit` to add a drop-in that changes the timer to every 1 minute, without touching the original timer file.
- Harden the service with at least **four** directives. The log directory must still be writable. Capture `systemd-analyze security diskwatch.service` **before and after** hardening.

### Deliverables

In `answers/`:

- `answer.md` (from [the template](../templates/answer.md))
- `faults.md`: each fault in Part A: symptom (the real message), cause, fix
- `hello.service`: the fixed unit
- `diskwatch.sh`, `diskwatch.service`, `diskwatch.timer`, and the drop-in file
- `evidence.txt`: command output for everything below

### Evidence to capture

- Part A: the failing `systemctl status` and journal output, `systemd-analyze verify` output, the working status, the kill-and-restart demonstration, post-reboot status
- Part B: `systemctl list-timers`, journal lines from at least three runs, `systemctl cat diskwatch.timer` showing the drop-in applied, and the before and after `systemd-analyze security` output

### Assessment criteria

- **Diagnosis:** each fault traced from evidence to cause, with the real error message recorded
- **Completeness:** all Part A faults found, including the ones masked by earlier faults
- **Unit correctness:** right `Type`, absolute paths, valid install target, sensible restart policy
- **Least privilege:** dedicated accounts, minimal filesystem access, no `root` where it isn't needed
- **Hardening that works:** the directives chosen are justified, the service still functions, and the log path is correctly writable
- **Drop-in usage:** override done through `systemctl edit` and not by editing the base file
- **Timer correctness:** schedule matches the spec, and the enabled unit is the timer
- **Persistence:** proven across a reboot

### Stretch

Make `hello.service` fail on purpose in a new way (for example, a dependency that's down) and use `systemctl list-dependencies` and the journal to demonstrate how `After=` differs from `Requires=`.
