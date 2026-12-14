# TaskHub – Technology Stack, Architecture Decisions & Problem-Solving Guide

> **Purpose:** Explain what each technology in TaskHub does, why it was selected, which engineering problem it addresses, and where it fits in the application architecture.
>
> **Project context:** TaskHub is an AWS-hosted task-management application with a frontend, backend services, containerized workloads, automated CI/CD, infrastructure as code, security checks, and operational monitoring.

---

## 1. How to read this document

For every technology, this guide answers five questions:

1. **What is it?** – A plain-language definition.
2. **Why is it used in TaskHub?** – Its role and the design reason for including it.
3. **What problem does it solve?** – The operational or engineering problem it addresses.
4. **Where does it fit?** – Its place in the architecture and how it interacts with other components.
5. **What should an engineer understand?** – Practical responsibilities, checks, and trade-offs.

The explanations describe the TaskHub design and intended role of each component. They do not imply that every possible production feature or high-availability control has been implemented.

---

## 2. TaskHub architecture at a glance

### 2.1 Request and deployment flow

```mermaid
flowchart TD
    U[User / Browser] --> ALB[Application Load Balancer]
    ALB --> FE[Frontend container on ECS Fargate]
    ALB --> BE[Backend container or services on ECS Fargate]
    BE --> DB[(Amazon RDS PostgreSQL)]
    BE --> SM[AWS Secrets Manager]
    FE --> CW[CloudWatch Logs]
    BE --> CW

    DEV[Developer] --> GH[GitHub Repository]
    GH --> GHA[GitHub Actions]
    GHA --> TEST[Lint and Tests]
    TEST --> SAST[SonarCloud]
    SAST --> SCAN[Trivy Security Scan]
    SCAN --> SBOM[Syft SBOM Generation]
    SBOM --> SIGN[Cosign Image Signing]
    SIGN --> ECR[Amazon ECR]
    ECR --> ECS[ECS Fargate Deployment]
    ECS --> ALB

    TF[Terraform] --> VPC[VPC and Networking]
    TF --> ALB
    TF --> ECS
    TF --> ECR
    TF --> DB
    TF --> SM
    TF --> CW
```

### 2.2 Main architecture layers

| Layer | Main components | Responsibility |
|---|---|---|
| Entry and routing | Browser, Application Load Balancer | Accept requests and route traffic to application targets |
| Application | Frontend and backend containers, ECS Fargate | Run the application without managing EC2 container hosts |
| Data | RDS PostgreSQL | Persist application data |
| Network | VPC, subnets, route tables, security groups | Isolate and control communication between resources |
| Image registry | Amazon ECR | Store versioned container images |
| Secrets | AWS Secrets Manager | Store sensitive application configuration |
| Infrastructure automation | Terraform | Provision and manage AWS resources consistently |
| Delivery automation | GitHub Actions | Build, test, scan, publish, and deploy application changes |
| Security and quality | SonarCloud, Trivy, Syft, Cosign, OWASP ZAP | Check code, images, dependencies, software inventory, image authenticity, and running application behavior |
| Operations | CloudWatch, SNS | Collect logs/metrics, alert on selected conditions, and notify responders |

---

# 3. AWS infrastructure and architecture technologies

## 3.1 Amazon Web Services (AWS)

**What is it?**

AWS is a cloud platform that provides on-demand compute, networking, storage, databases, security, and monitoring services.

**Why is it used in TaskHub?**

TaskHub needs an environment to host the application, expose it to users, store data, manage container images, and observe runtime behavior. AWS provides the services used to assemble that environment.

**What problem does it solve?**

Without a cloud platform, the team would need to procure and maintain physical servers, networking, storage, and supporting infrastructure. AWS provides managed building blocks and allows resources to be provisioned through automation.

**Where does it fit in the architecture?**

AWS is the hosting platform for the VPC, load balancer, ECS, ECR, RDS, Secrets Manager, CloudWatch, and SNS.

**Engineer responsibilities**
- Understand which AWS identity is making each API call.
- Review resource configuration, network paths, and IAM permissions.
- Monitor resource health and cost.
- Avoid exposing private services or credentials unnecessarily.

## 3.2 Amazon VPC

**What is it?**

A Virtual Private Cloud is a logically isolated network in AWS where cloud resources are placed.

**Why is it used in TaskHub?**

The application, database, and supporting resources need defined network boundaries and controlled communication paths.

**What problem does it solve?**

Without network segmentation, resources may have overly broad connectivity. A VPC provides a foundation for separating public-facing entry points from private application and data resources.

**Where does it fit?**

The VPC contains the subnets, route tables, security groups, load balancer, ECS tasks, and database network placement.

**Engineer responsibilities**
- Understand CIDR ranges and subnet boundaries.
- Trace route tables and network paths.
- Check security groups when a service cannot communicate with another service.
- Keep databases and internal workloads private where the design allows.

## 3.3 Public and private subnets

**What are they?**

Subnets divide a VPC address range into smaller network segments. A public subnet has a route to an internet gateway; a private subnet does not provide direct internet routing through an internet gateway.

**Why are they used in TaskHub?**

The architecture can place the internet-facing load balancer in public subnets while keeping application tasks and the database in private subnets, according to the deployed network design.

**What problem do they solve?**

They reduce direct exposure of internal workloads. Users reach the application through the approved entry point rather than connecting directly to internal resources.

**Where do they fit?**

They are part of the VPC network layout and determine where the ALB, ECS tasks, and RDS resources can be placed.

**Engineer responsibilities**
- Confirm subnet associations and route tables.
- Verify that private resources have only the egress path they need.
- Check subnet capacity and availability-zone placement.
- Remember that a subnet is not automatically secure just because it is called private; routing and security controls must be checked.

## 3.4 Internet Gateway and routing

**What are they?**

An Internet Gateway enables communication between a VPC and the internet when routing and security controls permit it. Route tables determine where network traffic is sent.

**Why are they used?**

The public-facing application entry point needs an internet path. Other resources may need controlled outbound access for updates, external APIs, or image retrieval, depending on their placement and configuration.

**What problem do they solve?**

They provide explicit traffic paths instead of leaving connectivity implicit.

**Where do they fit?**

They are attached to the VPC routing design and associated with subnets through route tables.

**Engineer responsibilities**
- Check the subnet's associated route table.
- Verify the default route and its target.
- Distinguish routing problems from security-group or application problems.
- Do not assume that adding a route alone grants access; security controls still apply.

## 3.5 Security Groups

**What are they?**

Security groups are stateful virtual firewalls attached to supported AWS resources and network interfaces.

**Why are they used?**

TaskHub components should communicate only on the required ports and from the intended sources. For example, application tasks should accept traffic from the load balancer, and PostgreSQL should accept database traffic from the application tier rather than from arbitrary internet sources.

**What problem do they solve?**

They reduce unnecessary network access and help enforce tier-to-tier boundaries.

**Where do they fit?**

They protect the ALB, ECS tasks, and RDS network interfaces.

**Engineer responsibilities**
- Check source, destination, protocol, and port.
- Prefer security-group references for tier-to-tier rules where appropriate.
- Diagnose timeouts by checking both the source and destination rules.
- Avoid broad inbound rules such as unrestricted database access.

## 3.6 Application Load Balancer (ALB)

**What is it?**

An Application Load Balancer is a Layer 7 load balancer that routes HTTP/HTTPS requests to configured targets using listener rules and target groups.

**Why is it used in TaskHub?**

It provides a stable application entry point and routes requests to the application targets. It also performs target health checks.

**What problem does it solve?**

Users should not need to know the changing IP addresses of individual containers. The ALB provides a consistent endpoint and directs traffic to targets considered healthy.

**Where does it fit?**

It sits between users and the application workloads. Listener rules forward requests to the relevant target groups.

**Engineer responsibilities**
- Check listener rules and target-group associations.
- Review target health and health-check failure reasons.
- Confirm target type and application port.
- Verify ALB-to-task security-group access.
- Understand that an HTTP endpoint is not HTTPS; TLS requires a certificate and listener configuration.

## 3.7 Amazon ECS

**What is it?**

Amazon Elastic Container Service is AWS's container orchestration service. It schedules and manages container workloads.

**Why is it used in TaskHub?**

TaskHub uses ECS to run the frontend and backend containers and maintain the desired number of application tasks.

**What problem does it solve?**

Running containers manually on individual servers requires engineers to handle scheduling, replacement, service configuration, and deployment coordination. ECS provides orchestration primitives for those tasks.

**Where does it fit?**

ECS clusters contain services. Services manage tasks based on task definitions and desired counts.

**Engineer responsibilities**
- Inspect service events and deployment status.
- Compare desired, running, and pending task counts.
- Inspect stopped-task reasons and container exit codes.
- Understand task definitions, revisions, networking mode, and roles.
- Validate that the deployed revision is the intended release.

## 3.8 AWS Fargate

**What is it?**

Fargate is a serverless compute engine for containers used with ECS and EKS. AWS manages the underlying compute infrastructure.

**Why is it used in TaskHub?**

It allows the project to run containers without provisioning and patching EC2 container hosts.

**What problem does it solve?**

The team does not need to manage the lifecycle of a dedicated container-host fleet for this application.

**Where does it fit?**

ECS schedules TaskHub tasks on Fargate using the CPU, memory, network, and task-definition configuration.

**Engineer responsibilities**
- Size task CPU and memory based on observed needs.
- Understand Fargate networking and task ENIs.
- Check task execution and task IAM roles.
- Review cost implications of task size and running count.
- Remember that Fargate removes host management, not application or container troubleshooting.

## 3.9 Amazon ECR

**What is it?**

Amazon Elastic Container Registry is a managed container image registry.

**Why is it used in TaskHub?**

The CI pipeline needs a place to publish container images so ECS can retrieve the approved application artifact.

**What problem does it solve?**

It provides a managed, access-controlled registry integrated with AWS identity and deployment services.

**Where does it fit?**

GitHub Actions builds and pushes images to ECR. ECS task definitions reference images stored there.

**Engineer responsibilities**
- Check repository names, tags, and image digests.
- Verify CI push permissions and ECS pull permissions separately.
- Apply lifecycle policies to control old image retention.
- Prefer traceable immutable release identifiers over relying only on mutable tags.

## 3.10 Amazon RDS for PostgreSQL

**What is it?**

Amazon RDS is a managed relational database service. TaskHub uses PostgreSQL as its relational database engine.

**Why is it used?**

The application needs persistent structured data and database capabilities without the team managing database installation and host-level maintenance.

**What problem does it solve?**

It reduces the operational work involved in provisioning, backing up, patching, and maintaining a database server compared with self-managing PostgreSQL on a virtual machine.

**Where does it fit?**

The backend application connects to the RDS PostgreSQL endpoint over the configured VPC network path.

**Engineer responsibilities**
- Check database availability and connectivity.
- Validate security-group rules and port 5432.
- Monitor storage, connections, CPU, and database performance.
- Manage schema changes and backups appropriately.
- Keep credentials out of source code and logs.

## 3.11 AWS Secrets Manager

**What is it?**

Secrets Manager stores, retrieves, and can rotate sensitive values such as database credentials and API secrets.

**Why is it used?**

The application needs sensitive configuration without embedding credentials in source code, container images, or ordinary configuration files.

**What problem does it solve?**

It reduces hard-coded credentials and provides controlled access to secret values through IAM.

**Where does it fit?**

The ECS task definition or application can retrieve the required secret, depending on the implementation method.

**Engineer responsibilities**
- Identify whether ECS injects the secret or application code retrieves it.
- Use the correct role: task execution role for ECS-managed startup secret retrieval, task role for application API calls.
- Scope access to the required secret.
- Avoid printing secret values in logs.
- Check KMS permissions when a customer-managed key is used.

## 3.12 Amazon CloudWatch

**What is it?**

CloudWatch collects and presents metrics, logs, and alarms for AWS resources and applications.

**Why is it used?**

Engineers need visibility into application behavior and infrastructure health after deployment.

**What problem does it solve?**

Without centralized logs and metrics, diagnosing a failing task or service requires connecting to multiple systems and may be difficult or impossible for managed services.

**Where does it fit?**

ECS and other configured AWS resources publish logs and metrics to CloudWatch. Dashboards and alarms can summarize selected signals.

**Engineer responsibilities**
- Locate the correct log group and stream.
- Correlate timestamps with ECS events and deployment revisions.
- Review alarm thresholds and missing-data behavior.
- Distinguish an alarm being created from an alert being operationally useful.
- Validate IAM permissions for reading and managing monitoring resources.

## 3.13 Amazon SNS

**What is it?**

Simple Notification Service is a managed publish/subscribe messaging service that can deliver notifications to subscribed endpoints.

**Why is it used?**

It provides a notification path for selected monitoring or operational events.

**What problem does it solve?**

An alarm that changes state is less useful if nobody receives or acts on the notification.

**Where does it fit?**

CloudWatch alarms can publish notifications to an SNS topic, which then delivers to configured subscribers.

**Engineer responsibilities**
- Check topic subscriptions and confirmation status.
- Verify topic and publish permissions.
- Test notification delivery.
- Avoid assuming that creating a topic means notifications are reaching responders.

---

# 4. Infrastructure as Code and automation

## 4.1 Terraform

**What is it?**

Terraform is an infrastructure-as-code tool that describes infrastructure declaratively and creates or updates resources through providers.

**Why is it used in TaskHub?**

The VPC, networking, security groups, ALB, ECS, ECR, database, secrets, and monitoring resources need repeatable configuration.

**What problem does it solve?**

Manual console provisioning is difficult to reproduce, review, version, and apply consistently across environments. Terraform makes infrastructure changes reviewable and repeatable.

**Where does it fit?**

Terraform is the infrastructure provisioning layer. It creates and manages the AWS resources that the application and deployment pipelines use.

**Engineer responsibilities**
- Understand providers, resources, variables, outputs, modules, and dependencies.
- Review `terraform plan` before applying changes.
- Protect state and restrict access to it.
- Use remote state and versioning for team workflows.
- Understand resource lifecycle and drift.
- Define clear ownership when another system, such as CI/CD, updates an attribute.

## 4.2 Amazon S3 remote Terraform state

**What is it?**

S3 is object storage. Terraform can use an S3 bucket as a remote backend for storing state.

**Why is it used?**

A shared state location allows authorized operators and automation to work from a common infrastructure state record.

**What problem does it solve?**

Keeping state only on one engineer's laptop makes collaboration and recovery difficult.

**Where does it fit?**

Terraform reads and writes state in the configured S3 bucket and key.

**Engineer responsibilities**
- Enable versioning and encryption.
- Restrict state access because state can contain sensitive information.
- Configure locking using a mechanism supported by the Terraform version and backend.
- Protect against accidental state deletion or modification.
- Test recovery procedures.

## 4.3 Git

**What is it?**

Git is a distributed version-control system that records changes to source code and configuration.

**Why is it used?**

TaskHub's application code, infrastructure code, workflows, and documentation need history and collaboration.

**What problem does it solve?**

Without version control, it is difficult to understand who changed a file, compare revisions, review changes, or restore a previous version.

**Where does it fit?**

Git tracks the repository contents and provides the change history used by GitHub Actions.

**Engineer responsibilities**
- Use meaningful commits.
- Review diffs before committing.
- Use branches and pull requests where appropriate.
- Never commit secrets or generated files unintentionally.

## 4.4 GitHub

**What is it?**

GitHub hosts Git repositories and provides collaboration features such as pull requests, issues, reviews, and Actions.

**Why is it used?**

It provides a central location for TaskHub source code, infrastructure code, CI/CD workflows, and project documentation.

**What problem does it solve?**

It centralizes collaboration and connects code changes to automated validation and deployment.

**Where does it fit?**

GitHub is the source-control and workflow coordination platform. Repository events trigger GitHub Actions.

**Engineer responsibilities**
- Protect important branches.
- Review workflow permissions and secrets.
- Use pull-request checks.
- Keep documentation aligned with the actual implementation.

## 4.5 GitHub Actions

**What is it?**

GitHub Actions is a workflow automation platform that runs jobs in response to repository events or manual triggers.

**Why is it used?**

TaskHub needs repeatable automation for linting, tests, security checks, image building, publishing, and deployment.

**What problem does it solve?**

Manual release steps are slow, inconsistent, and easy to miss. Automated workflows standardize the release process.

**Where does it fit?**

GitHub Actions connects the source repository to testing, security tools, ECR, and ECS deployment.

**Engineer responsibilities**
- Understand triggers, jobs, steps, dependencies, runners, and artifacts.
- Use least-privilege workflow permissions.
- Store secrets safely and prefer OIDC federation for AWS access where configured.
- Review logs and failed job steps.
- Ensure required security jobs actually gate deployment.

## 4.6 AWS IAM and GitHub OIDC

**What are they?**

IAM controls authentication and authorization in AWS. GitHub Actions can use OpenID Connect (OIDC) federation to obtain short-lived AWS credentials without storing long-lived AWS access keys in repository secrets.

**Why are they used?**

CI/CD needs permission to publish images and deploy workloads. Those permissions should be granted to a trusted workflow identity rather than using a permanent broad-access key.

**What problem do they solve?**

Long-lived access keys create credential storage, rotation, and leakage risks. Least-privilege roles reduce the scope of what a workflow can do.

**Where do they fit?**

The GitHub Actions workflow requests an OIDC token. AWS validates the configured trust relationship and issues temporary role credentials.

**Engineer responsibilities**
- Restrict the trust policy to the intended repository and branch/environment claims.
- Scope permissions to the required actions and resources.
- Separate infrastructure, image publishing, and deployment permissions where appropriate.
- Audit role assumptions and access-denied events.

---

# 5. Application containerization

## 5.1 Docker

**What is it?**

Docker is a platform and toolset for building and running container images.

**Why is it used in TaskHub?**

The frontend and backend are packaged into container images so the same built artifact can be run consistently across environments.

**What problem does it solve?**

Applications installed directly on servers can depend on different runtime versions, packages, and host configuration. Containers package application code and required runtime dependencies into a consistent image.

**Where does it fit?**

Dockerfiles define the application images. GitHub Actions builds them, ECR stores them, and ECS runs them.

**Engineer responsibilities**
- Understand Dockerfiles, image layers, build context, ports, and environment configuration.
- Use `.dockerignore` to exclude unnecessary files.
- Avoid placing secrets in images.
- Run containers as non-root where practical.
- Scan and test the final image.

## 5.2 Docker Compose

**What is it?**

Docker Compose defines and runs multi-container applications using a YAML configuration.

**Why might it be used?**

It can provide a convenient local development or test environment when multiple application components or dependencies need to run together.

**What problem does it solve?**

It avoids requiring developers to start and configure each local container manually.

**Where does it fit?**

It is useful in local development and testing. It is not the production orchestrator in the TaskHub AWS design; ECS performs that role.

**Engineer responsibilities**
- Understand service dependencies, networks, ports, and volumes.
- Avoid treating local Compose behavior as proof that the ECS deployment is correct.
- Keep local-only settings separate from production configuration.

---

# 6. DevSecOps and software supply-chain technologies

## 6.1 SonarCloud

**What is it?**

SonarCloud is a hosted code analysis service that detects code-quality issues and certain security-related patterns.

**Why is it used in TaskHub?**

It adds automated code analysis to the CI process so developers can review code-quality findings before release.

**What problem does it solve?**

Code can compile and pass basic tests while still containing maintainability issues, bugs, or risky coding patterns.

**Where does it fit?**

It runs as a code-analysis stage in GitHub Actions before the application is promoted.

**Engineer responsibilities**
- Confirm the correct project and organization configuration.
- Ensure analysis is associated with the correct commit.
- Review findings rather than treating a successful workflow as proof of perfect code.
- Manage quality-gate policy and exceptions.

## 6.2 Trivy

**What is it?**

Trivy is a security scanner that can inspect container images, filesystems, repositories, and configuration for vulnerabilities and misconfigurations.

**Why is it used in TaskHub?**

It adds automated security checks to the build process and helps identify issues before deployment.

**What problem does it solve?**

A container may contain vulnerable packages or insecure configuration even when the application appears to work.

**Where does it fit?**

Trivy runs in the CI security stages against the relevant source, configuration, or built image.

**Engineer responsibilities**
- Identify which target was scanned.
- Review finding IDs, severity, and affected packages/configuration.
- Prioritize remediation based on risk.
- Rerun the scan after changes.
- Avoid calling a scan clean when findings or warnings remain.

## 6.3 Syft and SBOM

**What is it?**

Syft is a tool that generates a Software Bill of Materials (SBOM), an inventory of software packages and components contained in an artifact.

**Why is it used in TaskHub?**

The project includes SBOM generation to improve visibility into the components included in container images.

**What problem does it solve?**

Without a component inventory, it is harder to determine whether an application includes a package affected by a newly disclosed vulnerability.

**Where does it fit?**

Syft generates an SBOM during the CI process for the built application artifact.

**Engineer responsibilities**
- Generate the SBOM for the correct image or filesystem.
- Store it with the corresponding release artifact.
- Preserve the image tag or digest association.
- Understand that an SBOM is an inventory, not proof that the artifact is vulnerability-free.

## 6.4 Cosign

**What is it?**

Cosign is a tool for signing and verifying software artifacts, including container images.

**Why is it used in TaskHub?**

The pipeline signs container images and verifies signatures to provide an integrity and identity check for the artifact.

**What problem does it solve?**

An image being present in a registry does not by itself establish who produced it or whether it is the expected artifact.

**Where does it fit?**

Cosign is integrated into the CI image publication and verification flow before deployment.

**Engineer responsibilities**
- Understand the signing identity and trust policy.
- Verify the exact image reference or digest.
- Protect signing credentials or use an appropriate keyless identity flow.
- Ensure verification checks the expected signer/issuer.
- Do not confuse a signature with a vulnerability scan.

## 6.5 OWASP ZAP

**What is it?**

OWASP ZAP is a dynamic application security testing tool that examines a running web application for potential security weaknesses.

**Why is it used in TaskHub?**

It adds a runtime security-testing stage against the deployed application endpoint.

**What problem does it solve?**

Static code and image scans do not exercise the running application through HTTP requests. DAST can identify issues visible only when the application is running.

**Where does it fit?**

The ZAP workflow targets the running TaskHub application after deployment or in the configured test stage.

**Engineer responsibilities**
- Confirm the correct target URL and environment.
- Review the generated report and alerts.
- Triage risk, confidence, and evidence.
- Avoid scanning systems without authorization.
- Distinguish successful scan execution from a clean security result.

---

# 7. Monitoring, alerting, and operational readiness

## 7.1 Logs, metrics, dashboards, and alarms

**What are they?**

- **Logs** record events and application messages.
- **Metrics** represent measurements over time, such as CPU utilization or request counts.
- **Dashboards** present selected operational signals together.
- **Alarms** evaluate metrics against configured conditions and change state when thresholds are met.

**Why are they used in TaskHub?**

A deployed application needs operational visibility. Engineers need to understand whether tasks are healthy, whether resource usage is changing, and whether selected conditions require attention.

**What problem do they solve?**

Without observability signals, troubleshooting becomes reactive guesswork. A user reporting an error may provide little information about which component failed.

**Where do they fit?**

CloudWatch collects configured logs and metrics. Dashboards summarize signals, alarms evaluate conditions, and SNS can distribute selected notifications.

**Engineer responsibilities**
- Define actionable signals rather than collecting data without a purpose.
- Use meaningful log retention and access controls.
- Set thresholds based on expected workload and service objectives.
- Test alarm notifications.
- Correlate application logs with deployment events and infrastructure metrics.

## 7.2 Health checks

**What are they?**

Health checks are automated requests or probes used to determine whether an application or target is ready to receive traffic.

**Why are they used?**

The ALB and ECS need a way to distinguish a running process from an application that can successfully handle requests.

**What problem do they solve?**

A container can be running while the application is still starting, unable to reach a dependency, or returning errors.

**Where do they fit?**

Application endpoints such as `/health` can be used by load-balancer target-group health checks, depending on the configured design.

**Engineer responsibilities**
- Keep health endpoints lightweight and reliable.
- Avoid exposing sensitive internal details in health responses.
- Set realistic health-check intervals and grace periods.
- Understand the difference between liveness and readiness checks.

---

# 8. Why the technologies work together

A technology stack is valuable because its components form a coherent delivery and operations process.

| Stage | Technology | Main purpose | Problem addressed |
|---|---|---|---|
| Source control | Git and GitHub | Version and review changes | Untracked or unreviewable changes |
| Infrastructure | Terraform and AWS | Provision repeatable cloud resources | Manual, inconsistent infrastructure |
| Network boundary | VPC, subnets, routes, security groups | Control connectivity | Unnecessary exposure and broken traffic paths |
| Application packaging | Docker | Build consistent application images | Runtime differences between environments |
| Code analysis | SonarCloud | Analyze source code | Quality issues detected late |
| Configuration/image scan | Trivy | Detect vulnerabilities and misconfiguration | Risky artifacts reaching deployment |
| Software inventory | Syft | Generate SBOM | Unknown software components |
| Artifact integrity | Cosign | Sign and verify images | Unverified container artifacts |
| Registry | ECR | Store images | No controlled central image location |
| Orchestration | ECS | Schedule and maintain tasks | Manual container lifecycle management |
| Compute | Fargate | Run containers without managing hosts | Container-host administration |
| Traffic entry | ALB | Route requests and check targets | Unstable endpoints and unhealthy targets receiving traffic |
| Data | RDS PostgreSQL | Persist relational application data | Self-managed database operations |
| Secrets | Secrets Manager | Store sensitive values | Hard-coded credentials |
| Runtime testing | OWASP ZAP | Test the running application | Runtime weaknesses not visible in static checks |
| Observability | CloudWatch and SNS | Monitor and notify | Limited operational visibility and delayed response |

---

# 9. Important architecture decisions and trade-offs

## 9.1 ECS Fargate instead of managing an EC2 container fleet

**Reason:** Fargate reduces host provisioning, patching, and container-host maintenance.

**Trade-off:** Engineers have less control over the underlying host and must understand Fargate task networking, sizing, and pricing.

## 9.2 RDS instead of installing PostgreSQL on an EC2 instance

**Reason:** RDS provides a managed database service and reduces routine host-level database administration.

**Trade-off:** The team must understand RDS configuration, instance/storage costs, connection limits, network access, and database-specific operations.

## 9.3 Terraform instead of console-only provisioning

**Reason:** Infrastructure changes become version-controlled, reviewable, and repeatable.

**Trade-off:** The team must protect state, review plans, understand provider behavior, and manage drift and resource lifecycle carefully.

## 9.4 ECR instead of an unmanaged image location

**Reason:** ECR integrates with AWS identities and ECS image retrieval.

**Trade-off:** IAM permissions, image lifecycle policies, repository access, and artifact retention need management.

## 9.5 GitHub Actions for CI/CD

**Reason:** Source changes can trigger repeatable validation and release workflows.

**Trade-off:** Workflow permissions, secrets, runner reliability, concurrency, deployment ownership, and rollback behavior need careful design.

## 9.6 Multiple security checks instead of relying on one scanner

**Reason:** Different tools examine different parts of the software lifecycle: source code, configuration, image packages, software inventory, artifact identity, and running application behavior.

**Trade-off:** More checks add pipeline time and findings that must be triaged. Teams need clear severity thresholds and exception processes.

---

# 10. Practical engineer troubleshooting map

| Symptom | First places to investigate |
|---|---|
| Website is unreachable | ALB listener, DNS/endpoint, target health, security groups |
| ALB target is unhealthy | Health-check path/port, application logs, task port, ALB-to-task rules |
| ECS task keeps stopping | Stopped-task reason, exit code, CloudWatch logs, task definition |
| ECS cannot pull image | ECR image URI, execution role, repository permissions, network path |
| Backend cannot reach database | RDS status, endpoint, port 5432, security groups, routes, credentials |
| Secret retrieval fails | Secret ARN/region, task execution role or task role, KMS policy |
| Terraform reports unexpected changes | State, provider/configuration, drift, lifecycle rules, resource ownership |
| Terraform receives AccessDenied | Active identity, exact denied action, resource scope, IAM policy |
| CI workflow fails | Failing job/step, runner, permissions, secrets, action configuration |
| Image scan reports findings | Scanner target, rule/CVE, severity, affected package, remediation |
| DAST reports alerts | Target URL, report, alert evidence, risk/confidence, triage |
| No alert notification arrives | Alarm state, SNS topic, subscription confirmation, publish permissions |

---

# 11. Interview explanation: end-to-end architecture

A concise way to explain TaskHub:

> “TaskHub is an AWS-hosted application where the frontend and backend are containerized using Docker and deployed on ECS Fargate. The Application Load Balancer provides the application entry point and routes traffic to the ECS targets. The backend uses Amazon RDS PostgreSQL for persistent data, while sensitive configuration is stored in AWS Secrets Manager.
>
> I used Terraform to provision the AWS infrastructure, including the VPC, networking, security groups, ALB, ECS, ECR, database, and monitoring resources. GitHub Actions automates the CI/CD process, including code validation, security checks, image build and publication, and ECS deployment.
>
> For DevSecOps, I integrated SonarCloud, Trivy, Syft, Cosign, and OWASP ZAP to cover code analysis, vulnerability and configuration scanning, software inventory, image signing, and dynamic application testing. CloudWatch provides configured logs, metrics, dashboards, and alarms, with SNS available for notifications.”

---

# 12. Accuracy and portfolio guidance

Before publishing this guide, check that the repository and deployed environment match the descriptions.

- Do not claim HTTPS unless a TLS listener and certificate are configured.
- Do not claim multi-AZ high availability, autoscaling, blue/green deployment, or automatic rollback unless implemented and tested.
- Do not describe every backend component as an independent microservice unless the actual deployment architecture supports that statement.
- An SBOM inventories components; it does not prove an image is secure.
- A successful scanner workflow does not automatically mean there are no findings.
- A successful Terraform apply does not prove the application is healthy.
- Keep unresolved issues and follow-up work visible rather than presenting them as completed fixes.

---

## 13. Final takeaway

TaskHub uses the technology stack to address several connected engineering needs:

1. **Repeatability:** Terraform and Git make infrastructure and application changes reviewable.
2. **Consistent packaging:** Docker creates deployable application images.
3. **Automated delivery:** GitHub Actions standardizes build, validation, and deployment.
4. **Controlled runtime:** ECS Fargate runs the containers and ALB routes user traffic.
5. **Data and secrets:** RDS stores application data and Secrets Manager protects sensitive values.
6. **Security:** SonarCloud, Trivy, Syft, Cosign, and OWASP ZAP provide complementary checks.
7. **Operations:** CloudWatch and SNS support visibility and notification.

The key interview point is not simply knowing what each tool stands for. It is being able to explain **why it was selected, which problem it addresses, how it interacts with the other components, what can fail, and how you would validate that it works.**
