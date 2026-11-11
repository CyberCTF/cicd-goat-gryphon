# Wonderland's internal Python package registry: pypiserver, a minimal PEP 503 index that also
# accepts uploads. This stands in for GitLab's PyPI package registry in the upstream Gryphon
# challenge (see UPSTREAM.md) — it is the "registry the attacker can publish to".
#
# Auth model (the whole point): the server runs with `-a update,download`, so a single credential
# (user `token`) is required BOTH to download a package AND to upload one. The welcome page and the
# /simple/ index answer anonymously (so reachability needs no secret), but the package files
# themselves are gated — which is exactly why awesome-app's requirements.txt has to embed the token
# in its index URL. That same token therefore also grants publish: an over-scoped, leaked
# credential (CICD-SEC-6) the attacker reuses to poison the dependency chain (CICD-SEC-3).
#
# No challenge secret lives here. The registry token is a FIXED, seeded lab value, not the
# per-player flag; the flag is a Jenkins credential injected at run time on the jenkins machine.

# --- builder: build the benign pygryphon 1.0.13 wheel that seeds the registry --------------------
# python:3.12-slim, pinned to its multi-arch digest as resolved on 2026-11-11.
FROM python:3.12-slim@sha256:5e2bdb1b0d542d5039cffb8181c65930093949194a65c365dfb1b0fe13a4fa5b AS builder
WORKDIR /src
COPY pygryphon-src/ /src/
RUN pip install --no-cache-dir build setuptools wheel \
 && python -m build --wheel --no-isolation \
 && ls -l dist/

# --- registry ------------------------------------------------------------------------------------
# pypiserver/pypiserver:v2.3.2, pinned to its multi-arch digest as resolved on 2026-11-11.
FROM pypiserver/pypiserver:v2.3.2@sha256:286ce50e4a53b3fbc880d944d6a5e010ca6ccb1fe2ecad669b9f00a349107b20

# Seed the benign package and the htpasswd. The server runs as the `pypiserver` user (uid 9898);
# the baked package directory and auth file are owned/readable accordingly.
COPY --chown=9898:9898 --from=builder /src/dist/pygryphon-1.0.13-py3-none-any.whl /data/packages/
COPY --chown=9898:9898 htpasswd /data/htpasswd.txt

EXPOSE 8081
# `run` is the pypi-server subcommand; the image entrypoint prepends `pypi-server`.
#   -a update,download  authenticate BOTH publish and package download against...
#   -P /data/htpasswd.txt  ...this htpasswd (user `token`).
CMD ["run", "-p", "8081", "-a", "update,download", "-P", "/data/htpasswd.txt", "--hash-algo", "sha256", "/data/packages"]
