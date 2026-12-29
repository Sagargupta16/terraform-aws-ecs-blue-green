# CLAUDE.md

> Stacks on the workspace root `CLAUDE.md`, which loads by itself. Only what the code does not show.

Public portfolio repo: Terraform for a dev, test and prod blue/green pipeline on AWS (ECS on EC2, CodePipeline, CodeBuild, then CodeDeploy or ECS native blue/green), with a small Express + React app in `Test_App/` as the workload. No hosted URL.

## Run and check

No AWS account is needed; the providers are mocked.

```
cd terraform
terraform fmt -recursive -check
terraform init -backend=false
terraform validate
terraform test
terraform -chdir=bootstrap init -backend=false
terraform -chdir=bootstrap test
tflint --init
tflint
tflint --chdir=bootstrap --config="$PWD/.tflint.hcl"
bash ../scripts/tests/render-deploy-artifacts.test.sh
```

In `Test_App/`: `yarn install --frozen-lockfile`, then `yarn test --coverage` (fails below 80% line coverage; CodeBuild runs it before it pushes the image). CI also runs `yarn build` in `Test_App/client/` and a Checkov scan.

`terraform apply` creates billable resources (three ALBs, two NAT gateways and EC2 instances for three environments), so run it only when asked. The steps are in the README: "Installation" (state bucket and backend init, once), then "Usage".

## Not visible in the code

- `terraform/terraform.tfvars` is committed, an exception to the global rule. Put no real value and no secret in it.
- Its pipeline branches, `master` and `feature/modifications`, do not exist in this repo (checked 2026-12-29), so the pipelines have nothing to watch until they point at real branches. Ask before changing them.
- The stack has not been run against a live account since 1.4.0 (README "Known limitations"). A passing `terraform test` shows the wiring, not that AWS accepts every call.
- `docs/diagrams/*.svg` are rendered with orrery from the `.yaml` beside them (the command is in each file's header). The specs cite Terraform files and lines, so check them after moving code.

## Gotchas

- `deployment_engine` has two paths, `codedeploy` (default) and `ecs`. A new deploy feature needs both, with a run in `terraform/tests/` for each.
- In `terraform test`, module-level runs use `command = plan` with `override_during = plan`: a mocked apply regenerates the ECS service's computed `load_balancer` block and drops `advanced_configuration`.
- Windows checkouts are CRLF, so a heredoc in a `.tf` file carries the `\r`. Strip it, as the ASG user data does, in any new heredoc that reaches a shell.
- The ECS security group allows only TCP 443 out. A workload that needs another port gets its own egress rule; do not widen it to all protocols.
- The `vpc`, `iam` and `kms` modules each build the `<project>-vpc-flow-logs` log group name. Rename it in all three, or the flow log stops writing. Another CMK-encrypted log group needs its own key policy statement.
- ALB access logs and S3 access logs on the artifact bucket are off on purpose: both need an SSE-S3 log bucket that Checkov flags, and the decision is still open (README "Known limitations").
- Listeners ignore `default_action`, and the ECS-native listener rules ignore `action`, because CodeDeploy or ECS moves traffic there. Terraform must not move it back.
- The root `buildspec.yml` is the one CodeBuild runs. `Test_App/buildspec.yml` is a stale alternate that writes a fixed-ARN appspec and does not work with the pipeline.
- The buildspec starts `dockerd` by hand although `privileged_mode` is already on. If a build hangs there, that is why.
- `terraform destroy` stops on ALB deletion protection and on the state bucket's `prevent_destroy`. Both are intended.

## Rules here

- Tags are set only through the provider's `default_tags`. Modules take no `tags` variable and resources no `tags =` (the Auto Scaling group's `tag {}` blocks are the exception AWS requires).
- `Test_App` uses Yarn, not pnpm (an exception to the global default): CodeBuild and the Dockerfile assume it.
