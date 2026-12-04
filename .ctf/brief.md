## Your accounts

| Service | Username | Password |
| --- | --- | --- |
| GitLab | `alice` | `ali12345` |

`alice` is the compromised maintainer of the `pygryphon` package. GitLab redirects to its own
hostname, so map the published GitLab address to the name `gitlab` in your hosts file (the container
registry is then `gitlab:5050`). The machine addresses are on the lab page once it's running.
