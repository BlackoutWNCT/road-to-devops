# Road to DevOps

A hands-on path through the practical skills behind DevOps and platform engineering. Each lesson is a short guide followed by an exercise, and my worked answers are committed alongside as evidence.

## Sections and lessons

### Section 1: Linux fundamentals

The groundwork that later sections depend on. The reference distribution is Ubuntu LTS. Do the lessons in order: lesson 05 uses all of 01 to 04.

| # | Lesson | Covers |
|---|---|---|
| 01 | [Permissions and user management](01-permissions-and-users/README.md) | modes, ownership, ACLs, system accounts, sudo, SSH key permissions |
| 02 | [systemd units](02-systemd-units/README.md) | services, drop-ins, timers, hardening |
| 03 | [netplan](03-netplan/README.md) | static addressing, VLANs, routes, changing config safely |
| 04 | [ufw](04-ufw/README.md) | default policy, rule order, rate limiting, logging |
| 05 | [Capstone](05-capstone/README.md) | a blank VM to a hardened, reproducible service |

### Planned sections

Not written yet. Listed so the shape of the path is visible.

| Section | What it will cover |
|---|---|
| 2. Delivery pipelines | A small service with its unit file in git, CI on every pull request, a container image, and automated deploys |
| 3. Infrastructure as code | A Terraform module for a VM or container, Ansible roles with `ansible-vault`, idempotency |
| 4. Kubernetes | Build a cluster with kubeadm, deploy a service onto it, basic monitoring |
| 5. Identity as code | Manage an Entra ID tenant with Terraform, with a pipeline that authenticates over OIDC and stores no secrets |
| 6. RHEL | Redo section 1 on RHEL: `dnf`, `firewalld`, NetworkManager and `nmcli`, SELinux |

## How the repo is laid out

```
road-to-devops/
├── README.md                      this file
├── templates/
│   └── answer.md                  template for every answer
├── 01-permissions-and-users/
│   ├── README.md                  the lesson, the exercise and its assessment criteria
│   ├── setup/                     scripts that create the exercise's starting state
│   └── answers/                   my answer: answer.md plus the files the exercise asks for
├── 02-systemd-units/              same layout
├── 03-netplan/                    same layout (no setup scripts)
├── 04-ufw/                        same layout
└── 05-capstone/                   same layout (no setup scripts)
```

Each lesson folder is self-contained: everything needed to do it, and to check it, is inside.

## Working through a lesson

To use this repo for yourself, clone it, clear each lesson's `answers/` folder (keep the `.gitkeep` files), and submit your own answers.

1. Read the lesson section of the lesson's README.
2. Snapshot your VM, then do the exercise.
3. Copy [`templates/answer.md`](templates/answer.md) into the lesson's `answers/` folder, fill it in, and add the files the exercise lists.
4. Check your own work against the assessment criteria before committing.
5. Get it assessed (below), and record what you got wrong and what you changed.

### Environment

- A throwaway **Ubuntu Server 24.04 LTS VM** on whichever hypervisor you use. Use a VM rather than a container: networking and firewall behaviour differ in containers, and that's a separate lesson.
- **Snapshot before each lesson** so you can roll back freely.
- A **second machine** on the same network for testing from outside. Needed for lessons 03 to 05.
- **Console access** to the VM through your hypervisor. Lessons 03 to 05 change networking and firewalling, and the console is your way back in if you lock yourself out of SSH.
- Never run an exercise or a setup script on a host that runs something you care about.

### Rules

1. **Your own words.** Explanations go in your own words. Say what you looked up and where (the template has a section for it). Using references is fine; hiding them defeats the purpose.
2. **Real evidence.** Paste actual command output, not retyped output.
3. **No secrets.** No real credentials or keys in the repo. The exercises use fake keys.
4. **If you're stuck for more than 30 minutes**, write down where you got stuck, then look it up, and record what unblocked you. That's more useful than a clean result with no trail.
5. **Read the assessment criteria after the exercise, not before.**

### Getting assessed

Start a chat with an AI assistant, attach the lesson's README and a zip of its `answers/` folder, and ask something like:

> Assess my answer to this exercise against its assessment criteria. Check what I got wrong, anything insecure or non-idiomatic, and what I could improve. Separate must-fix from nice-to-have. Don't rewrite my answer; point at the problem and say why it's a problem.

Treat the assessment as a second opinion, not a test result. Where it says something doesn't work, reproduce it on your VM before you change anything.

## Conventions

- **Reference distro:** Ubuntu LTS (24.04 primary, 22.04 also works). Where distributions differ in package manager, firewall or network configuration, the lessons use Ubuntu.
- **Platform-neutral wording:** say "your hypervisor", not a specific product. Anyone following along should know where they would create the resources.
- **Example names:** the lessons use a made-up service called `myapp`.
- **Lesson format:** `README.md` holds the lesson, then the exercise (scenario, target state, constraints, deliverables, evidence to capture, assessment criteria, stretch).

## For AI assistants

This section is context for an AI assistant helping with this repo.

**Purpose.** The repo is a lesson-by-lesson learning path with exercises. The learner works through the lessons on their own VMs, commits their answers, and asks an assistant to assess them. The learner is assumed to be proficient enough to understand the terms and technology within the lessons, so explanations can skip the basics of administration and focus on what the lesson teaches.

**At the start of a session**

1. Read this README.
2. Look in each lesson's `answers/` folder. The current lesson is the first one whose `answers/` folder holds no answer yet (only `.gitkeep`).
3. Open that lesson's README, say what you found and what the next step looks like, then wait for direction.

**Assessing an answer**

1. Read the lesson's exercise and its assessment criteria.
2. Read everything in `answers/`, including the evidence.
3. Check each requirement against the evidence, not against claims in the prose. Say so when evidence is missing.
4. Report in two groups: **must-fix** (wrong, insecure, or fails a requirement) and **nice-to-have**. For each item give where it is, what's wrong and why it matters.
5. Don't rewrite the answer. Point at the problem, give a hint if useful, and give the fix only if asked.
6. You can't run the learner's commands. Say what you couldn't verify and suggest a command they can run to check.
7. Credit what's good in a sentence or two. Keep the assessment proportionate.

**Keeping the repo current**

- After a lesson is assessed, add a line to the Log. Corrections go in the answer's "What I got wrong first" section, not as silent edits.
- A new lesson is a directory `NN-name/` containing `README.md` (lesson, exercise, assessment criteria), a `setup/` folder if the exercise needs one, and an `answers/` folder. Add it to the table above.
- Setup scripts are for throwaway machines only. Never suggest running them elsewhere.

**Don't**

- Commit secrets or real credentials.
- Add personal or identifying details to any file in the repo.
- Use platform-specific wording in lessons where a neutral phrase works.

## Open questions

- Section 2: pull-based deploys (a timer polls for new releases) or a self-hosted runner
- Section 2: where containers run (inside a container host, or on a separate VM)
- Section 6: which RHEL-family distribution to practise on

## Log

| Date | Entry |
|---|---|
| 2026-12-13 | Repo created. Lessons 01 to 05 written. |
