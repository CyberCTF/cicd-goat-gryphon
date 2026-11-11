# Wonderland's Jenkins controller. Configured entirely by Configuration-as-Code (casc/jenkins.yaml)
# with a Job DSL seed that creates the awesome-app pipeline. The flag is NOT here: the flag11
# credential resolves at boot from a file the entrypoint stages out of the per-player input Isoloom
# mounts at run time. Runs as root so the entrypoint can read that root-only mounted secret; builds
# execute on the controller's own executor (`agent any`), which is where the poisoned dependency's
# code runs.
# jenkins/jenkins:lts-jdk21, pinned to its multi-arch digest as resolved on 2026-11-11.
FROM jenkins/jenkins:lts-jdk21@sha256:74401de6a6f92e1afe1b02d1c8e3d0c33f263bfb5275dd8813f9150355f2367b

USER root

# git + curl for SCM and the in-controller solver; python3 for the awesome-app pipeline (pip install
# from the internal registry, run the app) and for the solver (build + publish the poisoned package).
RUN apt-get update \
 && apt-get install -y --no-install-recommends git curl ca-certificates \
      python3 python3-venv python3-pip \
 && rm -rf /var/lib/apt/lists/*

# A self-contained Python toolchain, outside JENKINS_HOME, used by BOTH the awesome-app pipeline
# (pip) and the solver (build + twine). Everything is installed here at image-build time (the only
# moment there is internet); at run time the lab is hermetic, so the solver builds the poisoned
# wheel with `python -m build --no-isolation` against the setuptools/wheel baked in here.
RUN python3 -m venv /opt/tools \
 && /opt/tools/bin/pip install --no-cache-dir --upgrade pip setuptools wheel \
 && /opt/tools/bin/pip install --no-cache-dir build twine \
 && /opt/tools/bin/python -c "import build, twine, setuptools, wheel; print('tools OK')"

# Plugins (resolved for this controller version).
COPY plugins.txt /usr/share/jenkins/ref/plugins.txt
RUN jenkins-plugin-cli --plugin-file /usr/share/jenkins/ref/plugins.txt

# Configuration-as-Code + the Job DSL seed, outside JENKINS_HOME so they are read as-is at boot.
COPY casc/ /usr/share/jenkins/casc/

COPY entrypoint.sh /usr/local/bin/gy-jenkins-entrypoint.sh
COPY solve.sh /usr/local/bin/gy-solve
RUN chmod 0755 /usr/local/bin/gy-jenkins-entrypoint.sh /usr/local/bin/gy-solve

ENV CASC_JENKINS_CONFIG=/usr/share/jenkins/casc/jenkins.yaml \
    SECRETS=/run/lab/casc_secrets \
    JAVA_OPTS="-Djenkins.install.runSetupWizard=false -Xmx1024m"

EXPOSE 8080
ENTRYPOINT ["/usr/local/bin/gy-jenkins-entrypoint.sh"]
