FROM gitlab/gitlab-ee:15.11.13-ee.0 AS base
ARG VERSION
ARG COMMIT_SHA

LABEL org.opencontainers.image.vendor="Cider Security" \
    org.opencontainers.image.title="CI/CD Goat - GitLab" \
    org.opencontainers.image.description="Deliberately vulnerable CI/CD environment." \
    org.opencontainers.image.url="https://hub.docker.com/r/cidersecurity/goat-gitlab" \
    org.opencontainers.image.source="https://github.com/cider-security-research/cicd-goat" \
    org.opencontainers.image.licenses="Apache-2.0" \
    org.opencontainers.image.version=$VERSION \
    org.opencontainers.image.revision=$COMMIT_SHA

# Install Terraform and the Docker CLI.
#
# Deviation from upstream: upstream added the HashiCorp and Docker apt repositories and installed
# with apt. That setup has since broken (the HashiCorp apt repo's signing key no longer verifies on
# this base image — `apt update` fails with NO_PUBKEY). We install the same two tools from pinned
# static release binaries instead — functionally identical, and reproducible without a third-party
# apt repo. Versions are pinned so the build is deterministic.
RUN apt-get update && apt-get install -y ca-certificates curl unzip && \
    TF_VER=1.5.7 && ARCH="$(dpkg --print-architecture)" && \
    curl -fsSL "https://releases.hashicorp.com/terraform/${TF_VER}/terraform_${TF_VER}_linux_${ARCH}.zip" -o /tmp/tf.zip && \
    unzip -o /tmp/tf.zip -d /usr/bin && rm /tmp/tf.zip && terraform version

RUN DOCKER_VER=24.0.7 && \
    case "$(dpkg --print-architecture)" in amd64) DARCH=x86_64 ;; arm64) DARCH=aarch64 ;; *) DARCH="$(uname -m)" ;; esac && \
    curl -fsSL "https://download.docker.com/linux/static/stable/${DARCH}/docker-${DOCKER_VER}.tgz" -o /tmp/docker.tgz && \
    tar -xzf /tmp/docker.tgz -C /tmp && cp /tmp/docker/docker /usr/bin/docker && \
    rm -rf /tmp/docker.tgz /tmp/docker && docker --version

RUN pip3 install --user --no-cache-dir twine

FROM gitlab/gitlab-ee:15.11.13-ee.0
COPY --from=base /root/.local /root/.local
COPY --from=base /usr/bin/terraform /usr/bin/terraform
COPY --from=base /usr/bin/docker /usr/bin/docker
# openssl req -x509 -newkey rsa:4096 -sha256 -days 3560 -nodes -keyout server.key -out server.crt -subj "/CN=gitlab" -extensions san -config <(echo '[req]';echo 'distinguished_name=req';echo '[san]'; echo 'subjectAltName=DNS:gitlab')
COPY cert/server.crt etc/gitlab/ssl/gitlab.crt
COPY cert/server.key /etc/gitlab/ssl/gitlab.key
COPY . /setup/
RUN /setup/check_git.py

CMD ["/setup/run.sh"]
