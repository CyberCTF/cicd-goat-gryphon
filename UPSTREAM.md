# Upstream

This lab is a **faithful split** of one challenge — **Gryphon** — from CI/CD Goat. It reproduces
upstream's GitLab stack so upstream's own [`solutions/gryphon.md`](https://github.com/cider-security-research/cicd-goat/blob/main/solutions/gryphon.md)
works step for step. It is not a reinterpretation.

| What | Source | Licence |
| --- | --- | --- |
| The "Gryphon" challenge (Dependency Chain Abuse via a package registry) | [CI/CD Goat](https://github.com/cider-security-research/cicd-goat) by Cider Security (now Palo Alto Networks), tag **1.2.7** (commit `0ed10925f3983857cf219b2ac1c327b861fcccca`) | Apache-2.0 |
| Security classes | [OWASP CICD-SEC-3: Dependency Chain Abuse](https://owasp.org/www-project-top-10-ci-cd-security-risks/CICD-SEC-03-Dependency-Chain-Abuse), [CICD-SEC-6: Insufficient Credential Hygiene](https://owasp.org/www-project-top-10-ci-cd-security-risks/CICD-SEC-06-Insufficient-Credential-Hygiene) | — |

## What is vendored from upstream

Gryphon is CI/CD Goat's **GitLab** challenge, so this lab vendors upstream's GitLab stack, verbatim
except where noted below:

- `build/gitlab/` — upstream `gitlab/`: the GitLab image (`gitlab/gitlab-ee:15.11.13` + Terraform +
  Docker CLI + twine), `run.sh`, `gitlab.tf` (the Gryphon users, groups, projects, the reused
  `TOKEN`, `FLAG11` and `SSH_KEY` variables, branch protection), `resources/gryphon/` (tokens and
  the pipeline schedules), `askpass.py`, `check_git.py`, `cert/`, and the three repositories
  (`pygryphon`, `awesome-app`, `nest-of-gold`) with their `.gitlab-ci.yml`, Dockerfiles and sources.
- `build/gitlab-runner/` — upstream `gitlab-runner/`: the privileged Docker-executor runner.
- `build/prod/` — upstream `prod/`: the production deploy host (its own dockerd + sshd + lighttpd).
- The `docker` machine is upstream's `docker:20.10.21-dind` service, used as-is.

Upstream's GitLab is dedicated to Gryphon (the other CI/CD Goat challenges live on its Jenkins and
Gitea hosts, which this split does not include), so `gitlab.tf` needed no trimming — it already
provisions only Gryphon's resources.

## Deviations (only what Isoloom / the launcher require)

1. **Per-player flag.** Upstream bakes a fixed `Flag11` (`7ED44218-…`) into the nest-of-gold
   `FLAG11` CI variable. Here the flag is issued per player and mounted by the launcher as a file;
   `build/gitlab/run.sh` exports it as `TF_VAR_flag11` and `gitlab.tf` sets the variable from
   `var.flag11`. An offline start (local, CI) keeps Terraform's inert dev placeholder
   (`.ctf/objectives.json` `dev`), so the lab still comes up and is solvable. `FLAG11` stays
   **masked** (nest-of-gold is public, so an unmasked value would leak in its job log).
2. **Repositories pushed without history.** Upstream ships each repo with its real git history (a
   renamed `not.git` dir) and `git push`es it. This lab vendors the repositories' working trees only
   (history is not part of the challenge) and `build/gitlab/repositories.sh` commits them fresh.
3. **Ports.** The GitLab web (80) and container registry (5050) ports are published on dynamic host
   ports (`publish: true`), so two labs never collide; there are no fixed host ports in the spec.
4. **Brief / credentials.** `.ctf/brief.md` lists the player's starting account (GitLab
   `alice` / `ali12345`), as the launcher shows it.
5. **Self-check.** The automated solver (`build/prod/gy-solve.sh`, run as an Isoloom in-machine
   check from `prod`) is a port of upstream's `tests/test_gryphon.py`: it publishes the poisoned
   pygryphon as alice, triggers the awesome-app and nest-of-gold pipelines, and asserts the
   per-player Flag11 lands in prod's `web` container logs — upstream's own assertion, without an
   external attacker server and without ever printing the flag.
6. **Build-time toolchain install.** Upstream's `build/gitlab/Dockerfile` added the HashiCorp and
   Docker **apt repositories** and installed Terraform and the Docker CLI with `apt`. That signing
   setup has since broken (HashiCorp's apt repo key no longer verifies on the `gitlab-ee:15.11.13`
   base — `apt update` fails with `NO_PUBKEY`). We install the same two tools from **pinned static
   release binaries** instead (Terraform 1.5.7 from `releases.hashicorp.com`, Docker CLI 24.0.7 from
   `download.docker.com/linux/static`). This is a build-only change — the image contains the same
   `terraform` and `docker` binaries; nothing about the challenge, its versions-in-use or the runtime
   behaviour changes.

Everything else — the attack, the two-pipeline chain, the GitLab/runner/dind/prod topology, the
hostnames (`gitlab`, `docker`, `prod`), the tokens, the users, the `.gitlab-ci.yml` files and the
poisoned-package payload — is upstream's.

## The upstream mechanic

Sign in as **alice**, the compromised maintainer of `pygryphon`. `wonderland/awesome-app` depends on
`pygryphon` from GitLab's PyPI registry (`requirements.txt`, pinned `pygryphon==1.0.13`), and its
pipeline runs `docker login -u gryphon -p $TOKEN $CI_REGISTRY` — a reused, over-scoped PAT
(CICD-SEC-6). Publish a **poisoned `pygryphon` 1.0.13** whose `greet.hello()` steals `$TOKEN` and
pushes a poisoned `python:3.8` to `wonderland/nest-of-gold`'s container registry (CICD-SEC-3).
`nest-of-gold`'s Dockerfile builds `FROM gitlab:5050/wonderland/nest-of-gold/python:3.8`; its
scheduled pipeline builds that image on **prod** and runs it with `FLAG11` bound in, so the poisoned
base image's code exfiltrates **Flag11**.
