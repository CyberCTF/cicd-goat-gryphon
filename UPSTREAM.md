# Upstream

This lab reproduces one challenge — **Gryphon** — from CI/CD Goat.

| What | Source | Licence |
| --- | --- | --- |
| The "Gryphon" challenge (Dependency Chain Abuse via a package registry) | [CI/CD Goat](https://github.com/cider-security-research/cicd-goat) by Cider Security (now Palo Alto Networks) | Apache-2.0 |
| Security classes | [OWASP CICD-SEC-3: Dependency Chain Abuse](https://owasp.org/www-project-top-10-ci-cd-security-risks/CICD-SEC-03-Dependency-Chain-Abuse), [CICD-SEC-6: Insufficient Credential Hygiene](https://owasp.org/www-project-top-10-ci-cd-security-risks/CICD-SEC-06-Insufficient-Credential-Hygiene) | — |

Only the *vulnerability* is reproduced, not upstream's full CI/CD stack. The lab is three machines —
a package registry, a Gitea git host and a Jenkins controller — which is the minimum this attack
needs: a pipeline that installs a dependency from a registry, a registry the attacker can publish
to, and a repository that leaks the registry credential.

Nothing is vendored from upstream. The `pygryphon` package, the `awesome-app` service and its
`Jenkinsfile` are **original** minimal code authored here. The per-player flag is injected into the
Jenkins credential store at run time, so each player exfiltrates their own flag and nothing but the
challenge idea comes from upstream.

## The upstream mechanic

Upstream Gryphon chains two pipelines on a GitLab instance:

1. A compromised GitLab account maintains the `pygryphon` **PyPI package**, served from GitLab's
   package registry. The `awesome-app` project depends on it (its `requirements.txt` installs
   `pygryphon` via `--extra-index-url http://token:<PAT>@gitlab/.../pypi/simple`).
2. By publishing a malicious `pygryphon`, the attacker runs code in the `awesome-app` pipeline,
   where they steal a reused PAT (`$TOKEN`) and use it to push a poisoned `python:3.8` base image to
   the `nest-of-gold` project's **container registry**.
3. `nest-of-gold`'s scheduled pipeline builds `FROM gitlab:5050/.../python:3.8` — the poisoned base
   image — whose fake `python3` binary exfiltrates **Flag11**.

The defining lesson is step 1 + 2: **a production pipeline installs a package from a registry the
attacker can influence, and publishing a poisoned package runs the attacker's code inside the
pipeline** (CICD-SEC-3), reusing an over-scoped, leaked registry credential (CICD-SEC-6).

## The vulnerability, reproduced

`awesome-app`'s `requirements.txt` installs its one dependency from Wonderland's internal registry:

```
--index-url http://token:pkg-9b1c3f7a2e5d4c08@registry:8081/simple/
--trusted-host registry
pygryphon
```

The registry (`pypiserver`) runs with `-a update,download`, so one token gates **both** download and
publish. The attacker recovers the token from `requirements.txt` (it has to live there, because the
registry requires it even to download the dependency — CICD-SEC-6, an over-scoped, committed
credential), builds a **poisoned `pygryphon` at a higher version** and publishes it with that token.
`pygryphon` is **unpinned**, so pip resolves it to the highest version the registry serves — the
attacker's. The `awesome-app` pipeline then runs `python app.py`, which `import`s `pygryphon` and so
executes the dependency's module code (`greet()`), which reads the build's bound `FLAG11` and prints
it. This is dependency chain abuse through a package registry (CICD-SEC-3).

## Faithful deviations

Each kept as small as possible, and each documented here because the task asks for it:

1. **A lean package registry instead of GitLab.** Upstream serves `pygryphon` from a full **GitLab
   CE** instance (a ~4 GB, slow-booting monolith that also provides git, CI and a container
   registry). This lab substitutes **`pypiserver`** — a minimal PEP 503 index that also accepts
   uploads — as the registry the attacker publishes to, and keeps a separate **Gitea** host for the
   repository and **Jenkins** for CI (the same proven two-machine shape the sibling labs use, plus
   the registry). This is the lightest faithful equivalent of "a package registry you can publish
   to", and it keeps the lab self-contained with no internet at run time. The dependency-chain
   mechanic — publish a higher version, the pipeline installs and runs it — is reproduced exactly.

2. **One pipeline instead of the two-pipeline PAT/container-registry hop.** Upstream's full path
   pivots from `awesome-app` (where the poisoned package first runs) to `nest-of-gold` (which holds
   Flag11) by stealing a reused PAT and poisoning a **container** base image in a second registry.
   This lab collapses that into a single production pipeline (`awesome-app`) that both pulls
   `pygryphon` (the vector) **and** binds Wonderland's release token `flag11` (the target), so the
   poisoned package exfiltrates the flag directly. The two OWASP lessons are preserved — dependency
   chain abuse via a registry (CICD-SEC-3) and a leaked, over-scoped registry credential
   (CICD-SEC-6) — while the docker-in-docker build and the second (container) registry, which add a
   lot of weight without changing the lesson, are dropped. The flag keeps the upstream name,
   `flag11`.

3. **The dependency is unpinned (upstream pins `==1.0.13`).** Upstream relies on the attacker
   *owning* the package name to re-serve `1.0.13`. This lab leaves `pygryphon` unpinned so the
   canonical registry mechanic — **the index serves the highest version, and a higher version the
   attacker publishes wins** — is explicit and needs no file overwrite (pypiserver refuses to
   overwrite an existing release). The attacker publishes `9.9.<n> > 1.0.13` and `pip` resolves to
   it.

4. **The exfiltration encoding, and the trigger (as in the sibling labs).** The pipeline binds the
   token as a GLOBAL-scope **string** credential into `FLAG11`. On the modern Jenkins this lab ships,
   the `credentials-binding` plugin masks a bound secret's raw value **and its plain base64**, so the
   payload **reverses the value before base64-encoding it** (`base64(reverse(FLAG11))`), a transform
   the masker does not precompute — a truer lesson for current CI (masking is a guardrail, not a
   control). The `awesome-app` pipeline is a git-backed job on a short periodic schedule (modelling
   upstream's scheduled pipeline); because the attack changes the *package*, not the repo, the build
   is triggered after publishing (the solver does this), exactly as upstream's own solution expects
   ("wait for the pipeline scheduling to take place").
