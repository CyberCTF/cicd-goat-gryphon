## Your accounts


| Service | Username | Password |
| --- | --- | --- |
| Gitea | — | — |
| Package registry | — | — |
| Jenkins | `alice` | `alice` |

The public `Wonderland/awesome-app` on Gitea clones without an account; the package registry
requires credentials you don't start with. The machines' addresses (`gitea`,
`registry`, `jenkins`) are on the lab page once it's running.

```
git clone http://<gitea address>/Wonderland/awesome-app.git
```
