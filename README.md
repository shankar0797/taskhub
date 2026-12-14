# 🚀 TaskHub – AWS DevSecOps Project

### End-to-End Cloud Infrastructure, CI/CD Automation & DevSecOps Implementation

TaskHub is a hands-on AWS DevSecOps project demonstrating infrastructure automation, containerization, continuous integration, continuous deployment, security scanning and application monitoring.

The project uses Terraform to provision AWS infrastructure and GitHub Actions to automate application builds, security checks and deployments to Amazon ECS Fargate.

---

## 🏗️ Project Architecture

```mermaid

## 🏗️ Project Architecture

```mermaid
flowchart TD
    A[Developer] --> B[GitHub Repository]
    B --> C[GitHub Actions CI/CD]

    C --> D[SonarCloud - SAST]
    D --> E[Trivy Security Scan]
    E --> F[Docker Build]
    F --> G[Syft - SBOM]
    G --> H[Amazon ECR]
    H --> I[Cosign Image Signing]
    I --> J[Amazon ECS Fargate]

    K[Terraform] --> L[AWS Infrastructure]
    L --> M[VPC and Subnets]
    L --> N[Application Load Balancer]
    L --> O[ECS Cluster]
    L --> P[RDS PostgreSQL]

    J --> O
    O --> Q[Frontend Service]
    O --> R[Backend Service]
    Q --> N
    R --> N
    R --> P

    N --> S[TaskHub Application]
    S --> T[OWASP ZAP DAST]
    O --> U[CloudWatch]
    U --> V[SNS Alerts]
```



## ☁️ AWS Infrastructure

Infrastructure provisioned using Terraform:

- Amazon VPC
- Public and private subnets
- Internet Gateway
- Route tables
- Security Groups
- Application Load Balancer
- Amazon ECS Cluster
- ECS Fargate Services
- Amazon ECR Repositories
- Amazon RDS PostgreSQL
- AWS Secrets Manager
- Amazon CloudWatch

**Infrastructure as Code:** Terraform  
**Remote State:** Amazon S3

## 🔄 CI/CD Pipeline

GitHub Actions automates the application delivery process.

1. Code pushed to GitHub.
2. GitHub Actions workflow triggered.
3. Application validation and unit tests.
4. SonarCloud source-code analysis.
5. Trivy vulnerability scanning.
6. Docker image build.
7. Syft SBOM generation.
8. Cosign image signing and verification.
9. Docker image pushed to Amazon ECR.
10. ECS task definition updated.
11. Application deployed to ECS Fargate.
12. ALB health checks verify deployment.

OWASP ZAP runs through a separate DAST workflow against the deployed application.

## 🔐 DevSecOps Toolchain

| Technology | Purpose |
|---|---|
| Terraform | Infrastructure as Code |
| GitHub Actions | CI/CD automation |
| Docker | Containerization |
| Amazon ECR | Container image registry |
| Amazon ECS Fargate | Container orchestration |
| SonarCloud | Static code analysis |
| Trivy | Vulnerability scanning |
| Syft | SBOM generation |
| Cosign | Container image signing |
| OWASP ZAP | Dynamic security testing |
| CloudWatch | Monitoring and logging |
| SNS | Alert notifications |

## 📊 Monitoring and Observability

- CloudWatch application logs.
- ECS CPU and memory metrics.
- Application Load Balancer metrics.
- RDS monitoring.
- CloudWatch dashboard and alarms.
- SNS email notifications.

## 🌐 Live Application

**Application URL:**

http://taskhub-dev-alb-242762208.ap-southeast-2.elb.amazonaws.com

**Backend API documentation:**

`/docs`

**Backend health endpoint:**

`/health`

AWS Region: `ap-southeast-2`

Note: The current demonstration endpoint uses HTTP rather than HTTPS.

## 🛠️ Technical Challenges and Solutions

### 1. SonarCloud Memory Issue

Python code analysis initially encountered a Java heap memory error.

**Resolution:** Increased the Sonar scanner heap allocation and upgraded the self-hosted runner memory.

### 2. Terraform ECS Task Definition Drift

GitHub Actions created newer ECS task-definition revisions while Terraform configuration referenced the original revision.

**Resolution:** Configured Terraform lifecycle `ignore_changes` for the ECS service task-definition attribute, allowing CI/CD to manage application deployment revisions.

### 3. Self-Hosted Runner

Configured an EC2-hosted GitHub Actions runner to execute CI/CD workflows.

## ✅ Implementation Results

- Frontend and backend CI/CD workflows succeeded.
- SonarCloud quality gate passed.
- Trivy scanning completed successfully.
- SBOM generation and artifact upload succeeded.
- Cosign image signing and verification succeeded.
- ECS services and ALB targets verified healthy.
- OWASP ZAP DAST workflow completed successfully with one warning.
- Terraform validation succeeded.
- Final Terraform plan reported no infrastructure changes.

## 📁 Repository Structure

```text
taskhub/
│
├── .github/
│   └── workflows/
│
├── application/
│   ├── frontend/
│   └── backend/
│
├── docker/
│
├── terraform/
│   ├── environments/
│   │   └── dev/
│   │
│   └── modules/
│
├── .gitignore
├── sonar-project.properties
└── README.md
```

## 🎯 Skills Demonstrated

**Cloud:** AWS, Azure

**AWS Services:** EC2, VPC, IAM, ECR, ECS, ALB, RDS, S3, CloudWatch, Secrets Manager

**DevOps:** Terraform, Docker, Git, GitHub Actions, Linux

**DevSecOps:** SonarCloud, Trivy, Syft, Cosign, OWASP ZAP

**Monitoring:** CloudWatch, SNS

## 👨‍💻 Author

**Shiva Shankar L**

Cloud Infrastructure | AWS | DevOps | DevSecOps

GitHub: [shankar0797](https://github.com/shankar0797)

---

*Built through hands-on implementation and continuous learning in AWS Cloud and DevSecOps.*
