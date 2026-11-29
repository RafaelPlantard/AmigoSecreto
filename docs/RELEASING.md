# Releasing

This repository is public. Signing material and App Store Connect keys never live in it:
locally they come from `fastlane/.env` (gitignored, see `fastlane/.env.example`), on GitHub from
environment secrets.

## Lanes

| Command | What it does |
|---|---|
| `bundle exec fastlane test` | Unit tests |
| `bundle exec fastlane status` | Live App Store build and latest TestFlight build |
| `bundle exec fastlane beta` | Build, sign with match, upload to TestFlight |
| `bundle exec fastlane promote` | Submit the latest TestFlight build of the current version for App Store review |
| `bundle exec fastlane certs` | Create or renew the App Store profile in the certificates repo (local only) |

The build number is set automatically to one above both the live and the latest TestFlight build.
Bump `MARKETING_VERSION` in `project.yml` (then `xcodegen generate`) for a new version.

## GitHub Actions

| Workflow | Trigger | What happens |
|---|---|---|
| `ci.yml` | every pull request and non-main push | Tests only, no secrets |
| `release.yml` | tag `vX.Y.Z`, or **Run workflow** (main) | 1) build and upload to TestFlight (`testflight` environment) 2) waits for your approval 3) submits **that same build** for App Store review (`appstore` environment) |

### Shipping a version

1. Bump `MARKETING_VERSION` in `project.yml`, run `xcodegen generate`, merge to `main` (rebase and merge).
2. Tag it: `git tag v2.0.1 && git push origin v2.0.1` (or Actions, Release, Run workflow, with optional release notes).
3. Install the build from TestFlight and check it.
4. To go to production: open the run, **Review deployments**, approve `appstore`. The build is submitted for review with manual release; once Apple approves, press Release in App Store Connect.

Locally the same steps are `bundle exec fastlane beta` and `bundle exec fastlane promote`.

All third-party actions are pinned to commit SHAs. `pull_request_target` is never used, so fork PRs never see secrets.

## One-time setup

1. Read-only deploy key for the private certificates repo:

   ```bash
   ssh-keygen -t ed25519 -N "" -C "AmigoSecreto CI" -f /tmp/amigo_match_key
   gh repo deploy-key add /tmp/amigo_match_key.pub --repo RafaelPlantard/SwiftYahCertificates --title "AmigoSecreto CI (read-only)"
   ```

2. Environments, restricted to `main` and `v*` tags; `appstore` needs your approval:

   ```bash
   gh api -X PUT repos/RafaelPlantard/AmigoSecreto/environments/testflight -f "deployment_branch_policy[protected_branches]=false" -F "deployment_branch_policy[custom_branch_policies]=true"
   gh api -X PUT repos/RafaelPlantard/AmigoSecreto/environments/appstore -F "reviewers[][type]=User" -F "reviewers[][id]=$(gh api users/RafaelPlantard --jq .id)" -f "deployment_branch_policy[protected_branches]=false" -F "deployment_branch_policy[custom_branch_policies]=true"
   for env in testflight appstore; do
     gh api -X POST repos/RafaelPlantard/AmigoSecreto/environments/$env/deployment-branch-policies -f name=main -f type=branch
     gh api -X POST repos/RafaelPlantard/AmigoSecreto/environments/$env/deployment-branch-policies -f name='v*' -f type=tag
   done
   ```

3. Secrets, copied from your local `fastlane/.env` plus the deploy key (values never printed):

   ```bash
   for env in testflight appstore; do
     gh secret set --env $env --repo RafaelPlantard/AmigoSecreto -f fastlane/.env
     gh secret set MATCH_DEPLOY_KEY --env $env --repo RafaelPlantard/AmigoSecreto < /tmp/amigo_match_key
   done
   rm /tmp/amigo_match_key /tmp/amigo_match_key.pub
   ```

4. Repository hygiene: protect `main`, add a tag ruleset so only you can push `v*` tags, and keep
   secret scanning with push protection on (Settings, Code security).
