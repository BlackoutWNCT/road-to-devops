# Lesson 03: netplan

*Part of [Road to DevOps](../README.md) · reference distro: Ubuntu LTS*

**Time:** 1-2 hours · **Environment:** throwaway Ubuntu VM with hypervisor console access, snapshot first

> Work in a throwaway VM and snapshot first. See [Working through a lesson](../README.md#working-through-a-lesson) for the environment and rules.

## Lesson

netplan is the YAML front end that Ubuntu uses to configure networking. It generates config for a backend: `systemd-networkd` (servers) or `NetworkManager` (desktops).

### Where config lives

- `/etc/netplan/*.yaml`, processed in alphabetical order, later files override earlier ones.
- Indent with spaces only. Tabs are a syntax error.
- Files should be mode `600`; newer netplan warns if they're too open: `sudo chmod 600 /etc/netplan/*.yaml`.

### Static address

```yaml
# /etc/netplan/01-static.yaml
network:
  version: 2
  renderer: networkd
  ethernets:
    eth0:
      dhcp4: false
      addresses:
        - 192.168.1.50/24
      routes:
        - to: default
          via: 192.168.1.1
      nameservers:
        addresses: [192.168.1.1, 1.1.1.1]
        search: [home.arpa]
```

DHCP is just `dhcp4: true`. `gateway4:` still appears in old guides but is deprecated; use `routes:` with `to: default`.

### VLAN example

```yaml
network:
  version: 2
  ethernets:
    eth0: {}
  vlans:
    eth0.20:
      id: 20
      link: eth0
      addresses: [10.20.0.5/24]
```

Bridges (`bridges:`) and bonds (`bonds:`) follow the same pattern, listing member `interfaces:`.

### Applying safely

```bash
sudo netplan try        # applies, then rolls back after 120s unless you confirm
sudo netplan apply      # applies permanently
sudo netplan generate   # validates and writes backend config without applying
```

Use `netplan try` whenever you're connected over SSH. A mistake with `apply` can lock you out.

### Checking the result

```bash
ip -br addr             # addresses
ip route                # routing table
resolvectl status       # DNS per interface
networkctl status       # networkd's view
```

### Gotchas

- **cloud-init overwrites your config.** On cloud images, `/etc/netplan/50-cloud-init.yaml` is regenerated. To stop it: create `/etc/cloud/cloud.cfg.d/99-disable-network-config.cfg` containing `network: {config: disabled}`.
- **Prefix length is required.** `192.168.1.50` alone is invalid; it must be `192.168.1.50/24`.
- **DNS is per interface**, not global.
- **In a container, check what actually manages the network before editing netplan.** A container's network is normally defined by its host or runtime, and your changes may be overwritten. Look at how the container was configured on the host first.

## Exercise: Static addressing and safe changes

### Scenario

You need to move a server from DHCP to a documented static configuration, add a VLAN interface, and show you can change network config over a remote session without locking yourself out. You also need to be able to read netplan's error messages.

Do the work that changes the address you're connected on from the **hypervisor console**, not over SSH.

### Tasks

1. **Inspect.** Find which files exist in `/etc/netplan/`, what generated them, and whether cloud-init manages networking on this VM. Record the current addresses, routes and DNS.
2. **Static address.** Convert the primary interface to a static address in your lab network, with a default route, two DNS servers and a search domain. Apply it with `netplan try`.
3. **Make it stick.** If cloud-init owns your netplan file, make your config survive a reboot, and prove it with a reboot.
4. **Second address.** Add a second address to the same interface. Confirm both work from another machine.
5. **VLAN.** Add a VLAN interface with ID 20 on the primary interface, with its own address. You won't be able to test traffic without a trunk, so prove it exists and has the right parameters.
6. **Static route.** Add a route to a made-up subnet via a gateway of your choice. Prove the kernel would use it with `ip route get`.
7. **Rollback drill.** From the console, deliberately apply a change that would break connectivity (such as a wrong subnet) with `netplan try`, **do not confirm it**, and record what happens when the timer runs out.
8. **Read the errors.** Break your YAML three different ways (for example a tab, a missing prefix length, a misspelled key). For each, record the exact message from `netplan generate` and what the real cause was.

### Constraints

- Config goes in files you name and number deliberately, with correct permissions.
- Don't use `netplan apply` for risky changes; use `netplan try`.
- No deprecated syntax. If you see a deprecation warning, fix it.

### Deliverables

In `answers/`:

- `answer.md` (from [the template](../templates/answer.md))
- Your final netplan YAML file(s)
- `errors.md`: the three breakages, the messages, the real causes
- `evidence.txt`: output for the items below

### Evidence to capture

- Task 1 findings (file list, cloud-init status, original addresses)
- `ip -br addr`, `ip route`, `resolvectl status` before and after
- Proof from the second machine that both addresses answer
- `ip -d link show` for the VLAN interface
- `ip route get` for an address in the made-up subnet
- Post-reboot confirmation
- The rollback drill: what you saw on the console

### Assessment criteria

- **Correct YAML:** valid, no deprecated keys, consistent indentation, correct prefix lengths
- **Persistence:** survives reboot, with cloud-init handled properly if it's involved
- **Safe change practice:** `netplan try` used, console as the recovery path, rollback drill genuinely demonstrated
- **Routing and DNS:** default route, static route and resolver settings all verified, not assumed
- **Permissions:** config files have appropriate modes
- **Error literacy:** the three breakages are distinct, the messages are real, and the diagnoses are right
- **Evidence quality:** each task has proof, not just a claim

### Stretch

Create a bridge `br0` containing the primary interface, move the address onto the bridge, and explain why a hypervisor host is configured this way.
