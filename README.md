# Gryphon: dependency chain abuse via a package registry (CyberCTF lab)

A bespoke, self-contained reproduction of the **Gryphon** challenge from
[CI/CD Goat](https://github.com/cider-security-research/cicd-goat) — OWASP **CICD-SEC-3, Dependency
Chain Abuse** (with **CICD-SEC-6, Insufficient Credential Hygiene**). Wonderland runs CI on a
**Jenkins** controller that builds the `Wonderland/awesome-app` service (hosted on a **Gitea**
server) on a schedule. `awesome-app` installs its `pygryphon` dependency from Wonderland's internal
**package registry**; the registry token is leaked in `awesome-app`'s `requirements.txt`, and it
also grants **publish**. An attacker recovers the token, publishes a **poisoned `pygryphon` at a
higher version**, and the next build installs and runs it — exfiltrating Wonderland's `flag11`
release token, which the pipeline binds from the Jenkins credential store.

**Private lab content — do not copy into any public repository.**

## Infrastructure

Three machines, the minimum this attack needs:

| Machine | What |
|---|---|
| `registry` | Wonderland's internal Python package registry (`pypiserver`). Serves the benign `pygryphon` 1.0.13 and accepts uploads. Runs with `-a update,download`, so a single token (user `token`) gates **both** download and publish; the welcome page answers anonymously (reachability), but package files are gated. |
| `gitea` | Gitea git host. The setup job provisions the `Wonderland` org and the **public** `awesome-app` repo, then pushes the sample service, its `Jenkinsfile` and the `requirements.txt` that leaks the registry token. |
| `jenkins` | Jenkins controller, configured by Configuration-as-Code. A Job DSL seed creates the `wonderland-awesome-app` pipeline (git-backed, short periodic schedule). `flag11` is a **Global-scope** string credential bound into the build as `FLAG11`; builds run on the controller's own executor. A Python toolchain at `/opt/tools` runs the pipeline's `pip install` and the in-machine solver's package build/publish. |

No GitLab, container registry, prod box or SSH agents — only what this one vulnerability needs. The
web ports listen on container `8080` (registry, Jenkins) and `3000` (Gitea); the host ports are
assigned dynamically by the runner (see below). Jenkins is slow to boot — allow a few minutes.

## Objective

One per-player objective (`.ctf/objectives.json`), graded by CyberBackend:

| Key | Evidence | What the player recovers |
|---|---|---|
| `gryphon` | `SECRET` (`%s`) | Wonderland's `flag11` release token, exfiltrated from the Jenkins credential store through a poisoned registry dependency |

Intended path: browse `Wonderland/awesome-app` → read `requirements.txt` and recover the registry
token from the `--index-url` → build a poisoned `pygryphon` wheel at a higher version whose module
reads `FLAG11` and prints `base64(reverse(FLAG11))` → `twine upload` it to the registry with the
leaked token → trigger the `wonderland-awesome-app` pipeline → the build installs the attacker's
version, imports it, and prints the exfiltrated blob → reverse the base64-decoded value. The
recovered token is the flag. (Modern Jenkins masks the raw value *and* its plain base64; reversing
first evades the masker — see UPSTREAM.md.)

## Per-player flag

The flag is issued per player by CyberCTF and handed to the lab by the launcher as a **file**
(`isoloom.yml` `inputs: [CTF_FLAG_GRYPHON]`, delivered via
`files: [{ path: /run/lab/secrets/flag11, input: CTF_FLAG_GRYPHON }]` on the Jenkins machine), never
an environment variable, so it never appears in `docker inspect`, an image layer or a generated
file. The Jenkins entrypoint stages the file into the directory JCasC reads file secrets from, so
`flag11` (`secret: "${flag11}"`) resolves at boot **into the credential store only** — a pipeline
must bind the credential to read it, exactly as in the challenge.

An **offline start** (local, CI) leaves the input empty, and the lab stages its development
placeholder (`.ctf/objectives.json` `dev`) instead, so it still comes up and is solvable without a
launcher. The registry token (user `token`) is a **fixed, seeded** lab value, not the per-player
flag.

## Dynamic ports

All three web services declare `ports: { web: { port: <n>, protocol: http, publish: true } }`.
`publish: true` asks the runner for a **free host port it picks at `up` time** — there is no fixed
host port anywhere in the spec, message, configs or checks (the only literals are in-container
ports/loopback and the lab network CIDR `10.45.0.0/24`). The `message` reads the real URLs back
through `{{ machines.<m>.ports.web.url }}`.

## Run it

Described once in [`isoloom.yml`](isoloom.yml) ([Isoloom](https://www.isoloom.com)); run on Docker
through the [Isothrum](https://www.isothrum.com) runner:

```bash
isoloom validate .
isoloom generate . --target docker
isothrum up . --target docker          # add --secret-from-env CTF_FLAG_GRYPHON for a real value
isothrum check . --target docker       # Jenkins is slow; the solver waits for the build
isothrum down . --target docker
```

Solve it the way the check does:

```bash
git clone http://<gitea-url>/Wonderland/awesome-app.git
# read requirements.txt: --index-url http://token:<password>@registry:8081/simple/
# build a pygryphon wheel, version 9.9.9, whose greet() does:
#   print(base64.b64encode(os.environ['FLAG11'][::-1].encode()).decode())
twine upload --repository-url http://<registry-url>/ -u token -p <password> dist/*.whl
# trigger the wonderland-awesome-app job in Jenkins, then read the build console:
#   `echo <blob> | base64 -d | rev` is the flag
```

## Layout

- `build/registry/Dockerfile` — `pypiserver` with auth, seeding the benign `pygryphon` 1.0.13
- `build/registry/pygryphon-src/` — the original benign `pygryphon` package (built into the image)
- `build/registry/htpasswd` — the fixed registry token (user `token`), hashed
- `build/gitea/Dockerfile`, `app.ini`, `entrypoint.sh` — the installed Gitea host
- `build/gitea/seed.sh` — the `setup` step: provisions the org and pushes `awesome-app`
- `build/gitea/repo-src/awesome-app/` — the original `awesome-app` service, its `Jenkinsfile` and the token-leaking `requirements.txt`
- `build/jenkins/Dockerfile` — Jenkins LTS + plugins + a Python toolchain, runs as root to read the mounted secret
- `build/jenkins/casc/jenkins.yaml` — Configuration-as-Code: the Global-scope `flag11` credential, security, the Job DSL seed
- `build/jenkins/casc/jobdsl/awesome-app.groovy` — the git-backed pipeline job (short periodic schedule)
- `build/jenkins/entrypoint.sh` — stages the per-player flag into the JCasC file-secret directory
- `build/jenkins/solve.sh` — the solver / self-check (`/usr/local/bin/gy-solve`): performs the registry dependency-chain attack end to end and proves the flag was exfiltrated, never printing it
- `.ctf/` — `metadata.json` and `objectives.json` (the catalogue registration)
- `UPSTREAM.md` — attribution, the upstream mechanic, and the faithful deviations
- `.isoloom/` — generated by `isoloom generate` (git-ignored; don't edit)
