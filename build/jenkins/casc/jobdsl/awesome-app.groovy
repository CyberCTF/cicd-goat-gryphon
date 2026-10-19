// Seed job (run by Configuration-as-Code) that creates Wonderland's awesome-app pipeline.
//
// A single Pipeline job whose Jenkinsfile is loaded from the PUBLIC Gitea repository over git
// (cloned anonymously); declarative pipelines also check that repository out into the workspace, so
// requirements.txt and app.py are present when the build runs. A periodic trigger rebuilds it every
// couple of minutes, modelling Wonderland's scheduled "build and ship" job. The vulnerability is
// not in who can change awesome-app, but in what awesome-app installs: its one dependency,
// pygryphon, is pulled from Wonderland's internal registry at the HIGHEST version the registry
// serves — so whoever can publish a higher pygryphon controls code that this pipeline runs.
pipelineJob('wonderland-awesome-app') {
    displayName('Wonderland » awesome-app')
    definition {
        cpsScm {
            scm {
                git {
                    remote {
                        url('http://gitea:3000/Wonderland/awesome-app.git')
                    }
                    branch('*/main')
                }
            }
            scriptPath('Jenkinsfile')
            lightweight(false)
        }
    }
    logRotator {
        numToKeep(20)
    }
    triggers {
        cron('H/2 * * * *')
    }
}
