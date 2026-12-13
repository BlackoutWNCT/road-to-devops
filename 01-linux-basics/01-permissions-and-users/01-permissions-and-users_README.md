# Lesson 01: Permissions and user management

*Part of [Road to DevOps](../README.md) · reference distro: Ubuntu LTS*

**Time:** 1-2 hours · **Environment:** throwaway Ubuntu VM, snapshot first

> Work in a throwaway VM and snapshot first. See [Working through a lesson](../README.md#working-through-a-lesson) for the environment and rules.

## Lesson

### The model

```
-rwxr-x---  1  alice  devs  4096  Dec 13 10:00  deploy.sh
 │└┬┘└┬┘└┬┘     │      │
 │ │  │  │      │      └─ group
 │ │  │  │      └──────── owner
 │ │  │  └─────────────── other (everyone else)
 │ │  └────────────────── group permissions
 │ └───────────────────── owner permissions
 └─────────────────────── type (- file, d directory, l symlink)
```

Each class gets read (r=4), write (w=2) and execute (x=1). Add them up per class:

| Mode | Meaning | Typical use |
|---|---|---|
| `600` | owner rw | private keys, secrets |
| `644` | owner rw, everyone else r | normal files |
| `640` | owner rw, group r | config readable by a service group |
| `700` | owner rwx | `~/.ssh`, private directories |
| `755` | owner rwx, everyone else rx | executables, public directories |
| `750` | owner rwx, group rx | executables for a group only |

**On directories the bits mean something different:** `r` lists names, `x` lets you enter or traverse, `w` lets you create and delete entries (and only works together with `x`). To reach `/a/b/c.txt` you need `x` on `/a` and `/a/b` as well as `r` on the file.

### Changing things

```bash
chmod 640 file           # octal
chmod u+x,g-w file       # symbolic: user +x, group -w
chown alice:devs file    # owner and group
chown -R alice: dir/     # recursive; "alice:" means alice's primary group
umask                    # default mask; 022 gives files 644, dirs 755
```

### Special bits (know they exist)

- **setgid on a directory** (`chmod g+s dir`): new files inherit the directory's group. This is how shared team directories work.
- **sticky bit** (`/tmp`): users can only delete their own files in the directory.
- **setuid** (`passwd`): the program runs as its owner. Leave alone.
- **ACLs** (`getfacl`, `setfacl -m u:bob:rw file`): per-user rules for when owner/group/other isn't enough.

### Users and groups

Accounts live in `/etc/passwd`, password hashes in `/etc/shadow` (root only), groups in `/etc/group`.

```bash
sudo adduser alice                       # friendly Debian/Ubuntu wrapper
sudo useradd -m -s /bin/bash alice       # low-level equivalent
sudo usermod -aG sudo alice              # add to a group; -a is critical (below)
sudo passwd alice
sudo userdel -r alice                    # -r removes the home directory

# A service account: no login shell, no home directory
sudo useradd --system --no-create-home --shell /usr/sbin/nologin myapp
```

**Gotcha:** `usermod -G sudo alice` without `-a` replaces all of alice's supplementary groups. Always `-aG`.

### sudo

Edit with `visudo`, never a plain editor. Prefer drop-in files:

```bash
sudo visudo -f /etc/sudoers.d/deploy
# contents:  deploy ALL=(ALL) NOPASSWD: /bin/systemctl restart myapp
sudo chmod 440 /etc/sudoers.d/deploy
sudo visudo -cf /etc/sudoers.d/deploy    # syntax check
```

Scope `NOPASSWD` to specific commands, never `ALL`.

### SSH key permissions

```bash
chmod 700 ~/.ssh
chmod 600 ~/.ssh/authorized_keys
```

sshd refuses keys if these are writable by others. Harden in a drop-in, e.g. `/etc/ssh/sshd_config.d/10-hardening.conf`:

```
PasswordAuthentication no
PermitRootLogin no
```

Test with `sudo sshd -t`, then `sudo systemctl reload ssh`, and keep your existing session open until you've confirmed a new one works.

### Debugging toolkit

```bash
id alice                  # uid, gid, all groups
ls -ld /path              # permissions of the directory itself
namei -l /path/to/file    # permissions of every component in the path
sudo -u myapp -s          # become the service user to reproduce a failure
getent passwd myapp       # look up an account
```

When a service can't read a file, `namei -l` usually shows the one parent directory missing `x`.

### Common mistakes

- `chmod 777` to "fix" something. Find the real cause with `namei -l`.
- `chmod -R 755` over a tree: makes every file executable.
- Forgetting a parent directory needs `x`.
- Putting secrets in a world-readable file.

## Exercise: The inherited mess

### Scenario

You've taken over a host from a colleague who left. It holds a shared reports directory for two analysts, and a small reporting service called `reportd` that will run as its own account. The previous setup is a mess: permissions are too loose in some places and too tight in others, and there's a credential sitting where it shouldn't be. Audit it, fix it, and prove it.

### Setup

On the throwaway VM, as root:

```bash
sudo bash setup/setup-mess.sh
```

It creates users `alice`, `bob` and `carol`, a group `analysts` (empty), `/srv/reports`, `/etc/reportd`, and a deliberately poor starting state.

### Target state

1. `alice` and `bob` are members of `analysts`. `carol` is not.
2. In `/srv/reports`, members of `analysts` can create and edit files. A file created by one of them must be editable by the other **without anyone running `chmod` afterwards**. This applies to the existing files too.
3. Everyone else, including `carol`, has no access at all: they can't list the directory or read anything in it.
4. A system account `reportd` exists (no login shell, no home directory). It can **read** everything in `/srv/reports` and **cannot modify** anything there. Note that `reportd` must not be able to write, which constrains how you give it access.
5. The credential currently in `/srv/reports` doesn't belong there. It and `/etc/reportd/config.env` must be readable only by root and `reportd`. Decide what to do about the credential's exposure, and record it.
6. `bob` can restart the `reportd` service without a password, and can run nothing else as root.
7. `alice`'s SSH directory and `authorized_keys` have the permissions sshd expects.

### Constraints

- No `chmod 777` or `666`, and don't leave any in place.
- Don't use `chmod -R` or `chown -R` anywhere except inside `/srv/reports`, and explain why you used them there.
- One of the requirements cannot be met with owner, group and other bits alone. Finding out which, and what to use instead, is part of the exercise.
- Your fix script must be **idempotent**: running it twice must succeed and leave the same state.

### Deliverables

In `answers/`:

- `answer.md` (from [the template](../templates/answer.md))
- `audit.md`: a table of every problem you found: what was wrong, why it matters, how you fixed it
- `fix.sh`: the script that applies your fixes
- `verify.txt`: real output proving each target-state item (use `sudo -u <user>` to act as each account)

### Evidence to capture

- The state before you changed anything: `ls -la`, `namei -l` on key paths, `getfacl` where relevant
- Proof for each of the seven target-state items
- Output of a second run of `fix.sh` showing it's safe to repeat
- `sudo -l -U bob` and a `visudo -c` check

### Assessment criteria

- **Correctness:** each target-state item is proven by evidence, not asserted
- **Least privilege:** no more access than each account needs, including `reportd` read-only and bob's sudo scope
- **No blunt instruments:** no 777/666, no blanket recursive changes outside the allowed scope
- **Inheritance:** new files behave correctly without manual intervention
- **Secrets handling:** the credential's location, permissions and exposure are all dealt with
- **Idempotent script:** safe to run twice, doesn't hide errors, sensible quoting
- **Audit quality:** explains the risk of each finding, not just the fix
- **sudo hygiene:** drop-in file, correct mode, syntax-checked

### Stretch

Turn `verify.txt` into a `verify.sh` that runs the checks and exits non-zero on any failure.
