# awesome-app

Wonderland's production service. Built and shipped by CI on Jenkins.

It depends on Wonderland's internal `pygryphon` helper, installed from Wonderland's internal
package registry (see `requirements.txt`). The CI pipeline (`Jenkinsfile`) installs the
dependencies and runs the app on a schedule.
