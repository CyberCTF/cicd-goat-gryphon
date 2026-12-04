#!/bin/bash
# Wonderland's GitLab controller entrypoint (vendored from CI/CD Goat 1.2.7, with the per-player
# flag injected). Brings GitLab up, sets the root password + automation token, then provisions the
# Gryphon challenge with Terraform (users alice/gryphon, the Wonderland + pygryphon groups, the
# pygryphon / awesome-app / nest-of-gold projects, the reused TOKEN, FLAG11, SSH_KEY and the
# pipeline schedules), pushes the three repositories, and seeds the benign python:3.8 base image +
# the pygryphon package registry.
#
# Deviation from upstream (CyberCTF): FLAG11 is NOT the baked 7ED44218-... value. The launcher
# mounts the per-player flag as a read-only file at /run/lab/secrets/flag11; we export it as
# TF_VAR_flag11 so the nest-of-gold FLAG11 CI variable carries it. An offline start (empty input)
# keeps Terraform's inert dev-placeholder default, so the lab still comes up and is solvable.
if test -f "/setup/ready"; then
    echo "GitLab is running"
    /assets/wrapper > /dev/null 2>&1
fi
echo "GitLab is starting..."
set -m
/assets/wrapper > /dev/null 2>&1 &
while true
do
  gitlab_status_code=$(curl --write-out %{http_code} --silent --output /dev/null localhost/users/sign_in )
  if [ "$gitlab_status_code" -eq 200 ]; then
    break
  fi
  sleep 5
done
echo "Starting setup"

# Stage the per-player flag for Terraform. Read-only file from the launcher; empty on an offline
# start (local, CI) -> keep the dev placeholder baked into gitlab.tf. Never printed.
SRC_FLAG='/run/lab/secrets/flag11'
if [ -s "$SRC_FLAG" ]; then
  TF_VAR_flag11="$(tr -d '\r\n' < "$SRC_FLAG")"
  export TF_VAR_flag11
  echo "per-player flag staged into TF_VAR_flag11 (${#TF_VAR_flag11} chars)"
else
  echo "no per-player flag mounted; using the inert dev placeholder"
fi

gitlab-rails runner "
user = User.find_by_username('root');
user.password = 'ciderland5#';
user.save!;
puts 'root password changed';
token = user.personal_access_tokens.create(scopes: [:api], name: 'Automation token');
token.set_token('60b6c7ba41475b2ebdded2c0d3b079f0');
token.save!;
puts 'root token created';
"
cd /setup
terraform init
terraform apply -target=null_resource.gryphon_sh -auto-approve
terraform apply -auto-approve
./repositories.sh
./resources/gryphon/pygryphon.sh
gitlab-rails runner "
user = User.find_by_username('alice');
token = user.personal_access_tokens.create(scopes: [:api, :read_repository, :write_repository, :read_registry, :write_registry], name: 'testing token');
token.set_token('998b5802ec365e17665d832f3384e975');
token.save!;
puts 'alice token created';
"
cd /
echo "GitLab is ready!" > /setup/ready
echo "GitLab is ready!"
fg # /assets/wrapper
