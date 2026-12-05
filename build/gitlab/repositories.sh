#!/bin/sh
# Push the three vendored repositories into GitLab after Terraform has created the projects.
#
# Upstream ships each repo with its real history (a renamed `not.git` dir) and does `git push -u
# origin main`. This lab vendors the repositories' working trees only (no history — it is not part
# of the challenge) and commits them fresh here, which is the one change from upstream's
# repositories.sh. Credentials come from GIT_ASKPASS (root), exactly as upstream.
set -eu
export GIT_ASKPASS=/setup/askpass.py
export GIT_USERNAME=root
export GIT_PASSWORD=ciderland5#
export GIT_TERMINAL_PROMPT=0
export GIT_AUTHOR_NAME="root" GIT_AUTHOR_EMAIL="root@wonderland.com"
export GIT_COMMITTER_NAME="root" GIT_COMMITTER_EMAIL="root@wonderland.com"

cd /setup/repositories

push() {  # $1 = local dir, $2 = gitlab project path
  cd "$1"
  rm -rf .git
  git init -q -b main
  git add -A
  git commit -q -m "Initial import"
  git push -q "http://gitlab/$2.git" main
  cd ..
}

push pygryphon    pygryphon/pygryphon
push awesome-app  wonderland/awesome-app
push nest-of-gold wonderland/nest-of-gold

cd /setup
