# TaskHub – Real-World DevOps & DevSecOps Engineering Challenges

> 18 detailed troubleshooting scenarios, solutions, validation steps, and production relevance.

## Purpose

A practical casebook for TaskHub, an AWS-hosted microservices task-management application. It connects hands-on implementation with operational problems found in cloud and platform engineering teams.

> **Evidence note:** Cases 1–8 are based on the TaskHub implementation history. Cases 9–18 are realistic lab scenarios proposed for reproduction; do not present them as incidents personally fixed until reproduced and evidenced. Some documented findings remain unresolved or were not confirmed fixed.

## How to use this casebook

- Keep actual error messages, configuration diffs, logs, and successful validation evidence for completed incidents.
- For proposed lab scenarios, reproduce the failure safely, record the result, implement the fix, and rerun the test.
- Never claim a fix, scan result, security control, or production outcome that has not been verified.
- Explain each case in interviews as symptom → investigation → root cause → fix → validation → lesson.

TASKHUB

18 detailed troubleshooting scenarios, solutions, validation steps, and production relevance

Purpose: a practical casebook for TaskHub, an AWS-hosted microservices task-management application. It connects hands-on implementation with operational problems found in cloud and platform engineering teams.


## How to use this casebook

- Keep actual error messages, configuration diffs, logs, and successful validation evidence for completed incidents.
- For proposed lab scenarios, reproduce the failure safely, record the result, implement the fix, and rerun the test.
- Never claim a fix, scan result, security control, or production outcome that has not been verified.
- Explain each case in interviews as symptom → investigation → root cause → fix → validation → lesson.

## 1. Terraform attempted to revert an ECS task definition deployed by CI/CD

Documented in TaskHub implementation

Problem: The GitHub Actions deployment workflow updated an ECS service to a newer task-definition revision. A later Terraform plan could propose restoring the revision represented in Terraform configuration/state.

Potential impact: An apply could undo a successful application release, create deployment drift, and make it unclear which pipeline owns the running version.


### Investigation steps

1. Compare the ECS service's running task-definition revision with the revision in Terraform state/configuration.
1. Review the Terraform plan and identify whether the proposed change is only the task_definition attribute.
1. Confirm that the application pipeline is responsible for registering and deploying application revisions.
Root cause / diagnosis: Terraform and the application pipeline both appeared to manage the same ECS service attribute.

Solution / recommended remediation: Added a narrowly scoped lifecycle ignore rule so Terraform continues managing infrastructure while the CI/CD pipeline manages the task-definition revision.

lifecycle {\n  ignore_changes = [task_definition]\n}

Validation: Run terraform plan after a pipeline deployment and confirm Terraform no longer proposes reverting task_definition. Separately verify the ECS service is running the intended revision.

Real-world industry relevance: Production teams separate infrastructure ownership from application release ownership. This avoids one automation system undoing another system's changes.

Interview explanation: “Our pipeline updated the ECS task definition, but Terraform could revert it. I identified overlapping ownership, added a scoped lifecycle ignore rule, and validated that Terraform no longer reverted the deployed revision.”


## 2. AWS API call failed with UnauthorizedOperation

Documented in TaskHub implementation

Problem: An AWS operation needed by Terraform failed with UnauthorizedOperation for DescribeAvailabilityZones.

Potential impact: Terraform could not complete AWS discovery and infrastructure provisioning was blocked.


### Investigation steps

1. Capture the exact denied API action.
1. Run aws sts get-caller-identity to identify the active principal.
1. Review the EC2 development instance role and its attached policies.
1. Separate authorization failure from networking or Terraform syntax problems.
Root cause / diagnosis: The IAM role used by the development environment lacked permission for the required API action.

Solution / recommended remediation: Adjusted the role permissions for the required discovery action. The production approach is least privilege, not broad administrator access.

aws sts get-caller-identity\n# Review the role for: ec2:DescribeAvailabilityZones

Validation: Rerun the same discovery operation or Terraform plan. Confirm the authorization error is gone and review the policy for unnecessary wildcard permissions.

Real-world industry relevance: Cloud engineers routinely troubleshoot instance profiles, workload roles, and federated identities. The correct principal and denied action must be identified first.

Interview explanation: “Terraform failed on DescribeAvailabilityZones. I confirmed the active identity, checked the denied action, updated the role policy, and reran the operation.”


## 3. ECR operations failed because the role lacked registry permissions

Documented in TaskHub implementation

Problem: TaskHub required ECR repositories and lifecycle policies, but the assumed IAM role initially lacked some ECR permissions.

Potential impact: Repository setup or image publishing could fail before the image reached the registry.


### Investigation steps

1. Read the exact AccessDenied action.
1. Confirm the active role with STS.
1. Distinguish repository administration from image push and image pull permissions.
1. Identify whether Terraform, CI, or ECS is making the request.
Root cause / diagnosis: The IAM policy did not include all actions required by the particular ECR operation.

Solution / recommended remediation: Adjusted the relevant role permissions. A mature design separates repository provisioning, CI publishing, and ECS image-pull roles.

aws sts get-caller-identity\naws ecr describe-repositories --region ap-southeast-2

Validation: Repeat the failed operation. Confirm Terraform can manage the repository, CI can push to the intended repository, and ECS can pull using its task execution role.

Real-world industry relevance: Production registry access uses separation of duties and least privilege to limit the impact of compromised identities.

Interview explanation: “We encountered missing ECR permissions. I checked the active role and denied operation, then adjusted the required permissions and considered separate roles for provisioning, publishing, and pulling.”


## 4. CloudWatch alarm-tag retrieval returned 403 AccessDenied

Documented; follow-up issue not fully resolved

Problem: Terraform monitoring management encountered a 403 for cloudwatch:ListTagsForResource.

Potential impact: A monitoring resource may exist while refresh, read, or tag-management operations fail.


### Investigation steps

1. Record the denied action.
1. Identify the Terraform execution identity.
1. Determine whether failure occurs during create, refresh, or tag retrieval.
1. Do not assume successful resource creation proves all management permissions work.
Root cause / diagnosis: The execution identity lacked permission for the CloudWatch tagging API. Available history does not establish that a final fix was applied.

Solution / recommended remediation: Treat as a pending remediation. Review the Terraform role policy, add the narrowly scoped permission if approved, then rerun refresh/plan and validate tag retrieval.

cloudwatch:ListTagsForResource

Validation: After remediation, rerun the operation that failed and confirm the 403 is gone and alarm tags can be read. Until then, mark it pending.

Real-world industry relevance: Production IaC needs create, read, update, tag, and delete permissions. Missing read/tag permissions can break automation after resource creation.

Interview explanation: “We identified a 403 on ListTagsForResource. I traced it to the Terraform identity's permissions. It remained a follow-up item, so I would not claim it was fixed without a successful retest.”


## 5. Trivy identified a Dockerfile misconfiguration

Finding documented; remediation requires evidence

Problem: Trivy reported one Dockerfile misconfiguration during container security checks.

Potential impact: A container can build and run while still having insecure build or runtime settings.


### Investigation steps

1. Read the exact Trivy rule ID and affected Dockerfile line.
1. Determine whether it concerns build configuration or runtime hardening.
1. Check application requirements before changing the image.
Root cause / diagnosis: The scanner detected a configuration that did not meet its security recommendation. The available history does not establish the exact rule or a completed fix.

Solution / recommended remediation: Use the exact finding to make a targeted change. Depending on the rule, possible hardening includes non-root execution, fewer packages, pinned base images, or reduced privileges. Do not claim one was the actual fix without evidence.

trivy config .\ntrivy image <image:tag>

Validation: Rerun the same scan and compare the finding before/after. Record the rule ID and actual result; do not call the scan clean if findings remain.

Real-world industry relevance: DevSecOps teams scan Dockerfiles and images during CI so misconfigurations can be caught before deployment.

Interview explanation: “Trivy identified a Dockerfile misconfiguration. I reviewed the specific finding rather than applying generic hardening blindly, and would validate the remediation by rerunning the same scan.”


## 6. SonarCloud scanner and runner configuration required investigation

Investigation documented; exact final change not established

Problem: There were questions about SonarCloud scanner configuration and whether the workflow was using a self-hosted runner.

Potential impact: A misconfigured runner, checkout depth, project key, organization, token, or scanner setup can cause analysis to fail or be incomplete.


### Investigation steps

1. Inspect runs-on to identify hosted or self-hosted runner.
1. Check action version and required secrets/variables.
1. Review logs for authentication, project configuration, checkout, and network errors.
1. Check self-hosted runner prerequisites if applicable.
Root cause / diagnosis: History records investigation but not one confirmed root cause or final fix. Do not claim a runner change unless the workflow diff proves it.

Solution / recommended remediation: Verify runner type, project and organization identifiers, token secret, checkout depth, and scanner action. For self-hosted runners, verify outbound connectivity and dependencies.

runs-on: ubuntu-latest\nsteps:\n  - uses: actions/checkout@v4\n    with:\n      fetch-depth: 0\n  - uses: SonarSource/sonarqube-scan-action@v5.0.0

Validation: Confirm the analysis is published to the intended SonarCloud project and corresponds to the expected commit. A green workflow alone is not enough.

Real-world industry relevance: Static analysis is a common CI quality gate. Teams need reliable runners, credential handling, and traceability from commit to analysis.

Interview explanation: “I investigated runner selection, checkout depth, scanner action, and credentials. I would state a final fix only after the workflow and SonarCloud project confirm successful analysis.”


## 7. OWASP ZAP DAST workflow completed with a warning

Documented; workflow succeeded with one warning

Problem: The ZAP DAST workflow completed successfully but reported one warning.

Potential impact: A green workflow does not mean every security check was clean. A warning may need triage.


### Investigation steps

1. Inspect the warning in the exact workflow run.
1. Review the ZAP output and generated report/artifact.
1. Separate scan execution success from the security assessment outcome.
Root cause / diagnosis: History confirms one warning but does not identify its content. Do not invent a vulnerability, endpoint, or severity.

Solution / recommended remediation: Inspect the report for alert name, risk, confidence, affected URL, and evidence. Remediate valid findings or document justified false positives. Keep the warning visible until triaged.

Review the ZAP report generated by the workflow; do not infer the alert from the overall workflow status.

Validation: Confirm the intended URL was scanned, report generated, and every warning/alert triaged. Do not claim a warning-free scan unless the report supports it.

Real-world industry relevance: DAST tests a running application. Security teams distinguish scanner execution status from findings and require triage.

Interview explanation: “Our ZAP workflow completed but had one warning. I treated the green workflow as proof the job ran, not proof that the application had no findings.”


## 8. Separate ownership for infrastructure provisioning and application releases

Documented engineering decision

Problem: Terraform provisions AWS resources while GitHub Actions builds and deploys application versions. Without a clear boundary, both systems can compete to manage deployment state.

Potential impact: Changes can be overwritten, plans can show confusing drift, and releases become harder to audit.


### Investigation steps

1. Map infrastructure resources versus release artifacts.
1. Identify the ECS task-definition attribute as the point of interaction.
1. Review image build, ECR push, task-definition registration, and ECS update flow.
Root cause / diagnosis: The ownership boundary between IaC and release automation needed to be explicit.

Solution / recommended remediation: Terraform manages the AWS foundation and stable service configuration. The application pipeline manages image build, publication, task-definition revision, and release. Use scoped lifecycle handling where required.

Infrastructure pipeline: Terraform plan/apply\nApplication pipeline: build -> scan -> push image -> register task definition -> deploy ECS

Validation: Confirm infrastructure changes still appear in Terraform plans while application releases can update task definitions without Terraform reverting them.

Real-world industry relevance: This is a common platform model: infrastructure as code and application delivery are separate but coordinated workflows.

Interview explanation: “We separated infrastructure ownership from application release ownership. Terraform manages the AWS foundation, while GitHub Actions handles application releases.”


## 9. ECS task stops shortly after deployment

Proposed lab scenario — reproduce before claiming

Problem: A new ECS task starts but stops shortly afterward, and the service may repeatedly replace it.

Potential impact: The new release may never become healthy; users may experience downtime or the service may remain on an older revision.


### Investigation steps

1. Inspect ECS stopped-task reason and container exit code.
1. Review CloudWatch container logs.
1. Check task command, entry point, environment, ports, CPU/memory, and secret references.
1. Classify application crash, image-pull, permission, or resource issue.
Root cause / diagnosis: Possible causes include incorrect startup command, missing configuration, failed dependency, insufficient memory, or secret retrieval failure. The actual cause must come from task events/logs.

Solution / recommended remediation: Fix the cause shown by evidence, register a new task-definition revision, and deploy. Avoid changing unrelated settings simultaneously.

aws ecs describe-tasks --cluster <cluster> --tasks <task-arn>\naws logs tail <log-group> --since 15m

Validation: Confirm the task stays RUNNING, desired/running/pending counts are healthy, and the application endpoint responds. Save before/after evidence.

Real-world industry relevance: Container startup failures are common production incidents requiring correlation of ECS events, exit codes, task definitions, and application logs.

Interview explanation: “I would start with the stopped-task reason and logs, validate task configuration, fix the identified cause, redeploy, and verify stable tasks and application health.”


## 10. ALB reports unhealthy ECS targets

Proposed lab scenario — reproduce before claiming

Problem: The ALB target group marks ECS targets unhealthy even though the task may be running.

Potential impact: The load balancer may stop routing requests to the target; all unhealthy targets can make the application unavailable.


### Investigation steps

1. Inspect target health status and failure reason.
1. Compare health-check path, protocol, port, and success codes with the application.
1. Verify the application listens on the expected container port.
1. Check ALB-to-task security-group rules and target type.
Root cause / diagnosis: Possible causes include incorrect health path/port, slow startup, non-success response, or blocked security-group traffic.

Solution / recommended remediation: Align the health check with a lightweight endpoint such as /health, match container and target ports, and allow task ingress only from the ALB security group. Adjust grace period only when justified.

aws elbv2 describe-target-health --target-group-arn <target-group-arn>

Validation: Confirm targets become healthy and test the application URL. Capture target health before and after.

Real-world industry relevance: A running process is not necessarily a healthy application. Load-balancer health checks are a core availability control.

Interview explanation: “I would inspect the target failure reason, compare health-check configuration with the container port/path, verify security groups, and confirm target health after the change.”


## 11. Backend cannot connect to RDS PostgreSQL

Proposed lab scenario — reproduce before claiming

Problem: The backend task starts but database operations fail because it cannot connect to the RDS PostgreSQL endpoint.

Potential impact: The API may return errors or fail requests that require persistent data.


### Investigation steps

1. Confirm RDS is available and note endpoint/port.
1. Check RDS inbound rules and ECS task security group.
1. Verify subnet routing and private network placement.
1. Check host, port, database name, and secret reference without exposing credentials.
1. Classify timeout, refused connection, DNS, or authentication error.
Root cause / diagnosis: Timeout often points to network filtering/routing; refused connection may indicate listener/port; authentication errors point to credentials or database grants.

Solution / recommended remediation: Allow TCP 5432 from the ECS task security group to the RDS security group. Correct endpoint and database settings. Keep RDS private.

nc -vz <rds-endpoint> 5432

Validation: Verify network connectivity, successful authentication, and a simple application database operation. Ensure RDS has no broad public ingress.

Real-world industry relevance: Private database connectivity requires troubleshooting security groups, routes, DNS, credentials, and database availability.

Interview explanation: “I would classify the error first, then check ECS-to-RDS security-group access, endpoint, port, and secret configuration while keeping the database private.”


## 12. ECS task cannot retrieve a Secrets Manager value

Proposed lab scenario — reproduce before claiming

Problem: A task fails to start or the application cannot read a database credential stored in Secrets Manager.

Potential impact: The application may fail startup or database authentication.


### Investigation steps

1. Determine whether ECS injects the secret or application code retrieves it.
1. For ECS injection, inspect task execution role and task-definition secret reference.
1. For SDK retrieval, inspect task role and application code.
1. Check secret ARN, region, JSON key, and KMS key policy.
1. Review service events and logs for AccessDenied or not-found errors.
Root cause / diagnosis: A common cause is using the wrong role: execution role for ECS-managed startup operations; task role for application API calls.

Solution / recommended remediation: Grant secretsmanager:GetSecretValue to the correct role and specific secret ARN. Check KMS decrypt permissions if using a customer-managed key. Never log secret values.

secretsmanager:GetSecretValue\n# Scope Resource to the specific secret ARN where practical.

Validation: Deploy/restart as appropriate, confirm secret retrieval and database connection, and verify logs do not reveal the value.

Real-world industry relevance: Role separation and managed secrets reduce credential exposure in production workloads.

Interview explanation: “I would first determine how the secret is retrieved, then check the matching execution or task role, secret ARN, region, and KMS permissions.”


## 13. Docker image is larger than expected

Proposed lab scenario — reproduce before claiming

Problem: The application image grows because build tools, caches, development dependencies, or unnecessary files enter the runtime image.

Potential impact: Large images take longer to build, scan, push, pull, and deploy, increasing release time and storage/transfer costs.


### Investigation steps

1. Inspect docker images and docker history.
1. Review Dockerfile layers and package installation.
1. Check build context for local dependencies, Git history, tests, and artifacts.
1. Separate build-stage needs from runtime requirements.
Root cause / diagnosis: A single-stage build or broad COPY may include files not needed at runtime.

Solution / recommended remediation: Use multi-stage builds where suitable, install only production dependencies in the final stage, clean package caches, and add .dockerignore. Use a compatible trusted base image.

docker images\ndocker history <image:tag>

Validation: Rebuild and compare size, startup behavior, and scan results. Run application smoke tests to confirm required runtime files remain.

Real-world industry relevance: Image optimization improves build/deploy speed and reduces the software footprint that must be maintained and scanned.

Interview explanation: “I would inspect image layers and build context, use multi-stage builds and .dockerignore, then compare image size and rerun application tests.”


## 14. Mutable image tags make releases hard to trace

Proposed lab scenario — reproduce before claiming

Problem: The pipeline repeatedly publishes a mutable tag such as latest or dev, which can point to different image contents over time.

Potential impact: It becomes difficult to prove which artifact is running or reproduce a past release.


### Investigation steps

1. Inspect ECR tags and image digests.
1. Compare task-definition image reference with CI output.
1. Check whether environments rebuild or promote the same artifact.
1. Review tag-generation logic.
Root cause / diagnosis: A mutable tag is a moving reference, not a unique release identity. Rebuilding per environment can also produce different artifacts.

Solution / recommended remediation: Use commit-SHA tags and record the image digest. Build once and promote the same artifact through environments rather than rebuilding.

IMAGE_TAG=${GITHUB_SHA}\n# Prefer deploying the recorded image digest for stronger immutability.

Validation: Confirm environment deployments reference the same digest for a promoted release. Verify digest in ECR and task definition.

Real-world industry relevance: Artifact immutability and traceability support controlled releases, audits, and software supply-chain security.

Interview explanation: “I would avoid latest for release traceability, tag by commit SHA, record the digest, and promote the same tested artifact across environments.”


## 15. Terraform remote state access or concurrent operation conflict

Proposed lab scenario — reproduce safely before claiming

Problem: A team member cannot access remote Terraform state, or concurrent operations conflict.

Potential impact: Changes may be blocked, run against stale state, or become difficult to coordinate.


### Investigation steps

1. Check backend bucket, key, and region.
1. Verify active identity and S3 state permissions.
1. Check bucket versioning and encryption.
1. Check the locking mechanism supported by the Terraform version/backend.
1. Do not delete or edit state manually as a first response.
Root cause / diagnosis: Possible causes include missing permissions, wrong backend configuration, network access, or concurrent operations without effective locking.

Solution / recommended remediation: Use shared remote state with versioning and encryption. Configure locking supported by the chosen Terraform version/backend. Restrict state access because state can contain sensitive values.

terraform init\nterraform plan\n# Inspect backend and locking support for the Terraform version in use.

Validation: Run a plan with the intended identity. In a controlled test, verify concurrent operations are safely serialized or rejected and versioning is enabled.

Real-world industry relevance: Remote state is a shared critical asset. Access control, version history, locking, and recovery procedures matter in team IaC.

Interview explanation: “I would verify backend configuration, permissions, and lock status, preserve the state, and use versioning and supported locking rather than editing state manually.”


## 16. Sensitive values appear in source code or logs

Proposed lab scenario — use dummy credentials only

Problem: A developer commits a credential, prints a secret in a CI log, or logs sensitive configuration.

Potential impact: Exposed credentials can be copied, retained in logs, or used by unauthorized parties. Removing a visible line does not revoke a leaked credential.


### Investigation steps

1. Use dummy credentials to demonstrate detection safely.
1. Review repository history, workflow logs, application logs, and artifacts.
1. Identify credential owner and access scope.
1. Check whether values entered image layers or build output.
Root cause / diagnosis: Secrets were handled as ordinary text or printed during troubleshooting rather than injected securely at runtime.

Solution / recommended remediation: Immediately revoke/rotate any genuinely exposed credential. Move secrets to GitHub Actions secrets or Secrets Manager, use short-lived identity federation where possible, and redact logs. History cleanup does not replace rotation.

# Never echo secret values into CI logs.\n# Retrieve secrets securely at runtime.

Validation: Run secret scanning with dummy values and inspect logs. Confirm the application retrieves secrets securely and values are not printed.

Real-world industry relevance: Credential exposure is a major security incident category. Rotation, least privilege, audit, and secret scanning are standard controls.

Interview explanation: “If a secret is exposed, I would treat it as compromised, rotate it, identify its access scope, inspect logs/history, and prevent future exposure.”


## 17. Pipeline deploys despite a critical vulnerability

Proposed lab scenario — test in a branch

Problem: A scanner reports a critical/high finding, but the workflow still publishes or deploys the image.

Potential impact: A known vulnerable artifact may reach an environment because scanning is informational rather than an enforced gate.


### Investigation steps

1. Inspect workflow dependencies and whether deploy needs the security job.
1. Check scanner exit codes, severity thresholds, ignored findings, and continue-on-error.
1. Check whether reports are uploaded while jobs still succeed.
1. Review branch protection and required status checks.
Root cause / diagnosis: The pipeline may run a scanner without enforcing its result, or deployment may not depend on the scan job.

Solution / recommended remediation: Define risk-based thresholds. Make deployment depend on required security jobs. Manage exceptions with documented approval and expiry. Avoid blocking every informational finding without risk assessment.

deploy:\n  needs: [build, security_scan]\n  if: success()

Validation: In a test branch, use a controlled test finding or safe fixture. Confirm the gate blocks deployment, then remove the test condition and confirm a permitted build deploys.

Real-world industry relevance: Security gates turn scanning into an enforceable control. Thresholds and exception handling should be transparent.

Interview explanation: “I would verify that deployment depends on scan success and that scanner exit codes are enforced. I would test the gate in a non-production branch.”


## 18. Application release causes interruption and requires rollback

Proposed lab scenario — reproduce in controlled environment

Problem: A new revision introduces an error, fails health checks, or causes a regression after deployment.

Potential impact: Users may experience errors or downtime. Without a known-good revision and rollback procedure, recovery takes longer.


### Investigation steps

1. Inspect ECS deployment events, task revisions, target health, and logs.
1. Compare the new revision with the last known-good revision.
1. Determine whether code, configuration, database compatibility, or infrastructure caused the failure.
1. Review deployment settings and rollback behavior.
Root cause / diagnosis: Possible causes include defective release, incompatible configuration, slow startup, failed dependency, or database schema incompatibility.

Solution / recommended remediation: Use controlled rolling deployments and suitable health checks. Retain the previous known-good task-definition revision and test rollback. Use backward-compatible database migrations where possible.

aws ecs describe-services --cluster <cluster> --services <service>

Validation: In a non-production environment, deploy a controlled failing revision and test rollback/manual recovery. Confirm healthy targets and expected application version afterward.

Real-world industry relevance: Safe release and rollback practices reduce mean time to recovery. Production teams plan for failed deployments.

Interview explanation: “I would inspect deployment events and target health, identify the last known-good revision, restore it through the approved rollback process, then validate service health.”


## Evidence to capture for your GitHub portfolio


## Suggested README summary

Keep a concise table in README and link to this casebook. Suggested columns: # | Challenge | AWS/DevOps area | Status | Evidence. Use honest statuses such as Implemented and validated, Finding identified, Follow-up pending, or Lab scenario reproduced.


## Accuracy checklist

- Do not label the CloudWatch tagging permission issue fixed unless a successful retest exists.
- Do not say the Trivy Dockerfile finding was resolved unless an after-scan proves it.
- Do not describe the ZAP run as clean; the recorded run had one warning.
- Do not invent the SonarCloud root cause or claim a final fix that is not evidenced.
- Do not present scenarios 9–18 as personal incidents until you reproduce them.
- Redact account IDs, IPs where sensitive, tokens, secret values, and customer information from evidence.

## Closing perspective

A strong DevOps portfolio is more than a list of services. It shows how an engineer investigates failures, understands system boundaries, applies a targeted fix, validates the result, and records what remains unresolved. Update each case's status as TaskHub evolves.


| Evidence note: Cases 1–8 are based on the TaskHub implementation history. Cases 9–18 are realistic lab scenarios proposed for reproduction; do not present them as incidents personally fixed until reproduced and evidenced. Some documented findings remain unresolved or were not confirmed fixed. |
| --- |


| Area | Evidence |
| --- | --- |
| Terraform/ECS | Plan before and after lifecycle change; deployed task-definition revision. |
| IAM | Redacted authorization error, active identity, least-privilege policy diff, successful retry. |
| ECR | Failed action, role identity, policy change, successful repository/image operation. |
| CloudWatch | 403 error and successful tag retrieval only after remediation. |
| Trivy | Exact finding ID, Dockerfile diff, before/after scan output. |
| SonarCloud | Workflow YAML, successful scanner log, corresponding analysis record. |
| OWASP ZAP | Workflow run, generated report, warning triage, and remediation evidence. |
| Lab scenarios | Reproduction steps, exact error/event, root-cause evidence, fix diff, and successful retest. |


---

*TaskHub engineering portfolio — update each case's status as the project evolves.*