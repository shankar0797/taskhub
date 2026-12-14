![TaskHub AWS DevSecOps Banner](taskhub-banner.png)

![AWS](https://img.shields.io/badge/AWS-Cloud-orange?logo=amazonaws)
![Terraform](https://img.shields.io/badge/Terraform-IaC-7B42BC?logo=terraform)
![Docker](https://img.shields.io/badge/Docker-Containers-2496ED?logo=docker)
![Kubernetes](https://img.shields.io/badge/Kubernetes-EKS-326CE5?logo=kubernetes)
![GitHub Actions](https://img.shields.io/badge/GitHub-Actions-2088FF?logo=githubactions)
![DevSecOps](https://img.shields.io/badge/DevSecOps-Security-green)

# 🚀 TaskHub – AWS DevSecOps Project

### End-to-End Cloud Infrastructure, CI/CD Automation & DevSecOps Implementation

TaskHub is a hands-on AWS DevSecOps project demonstrating infrastructure automation, containerization, continuous integration, continuous deployment, security scanning, and application monitoring.

The project uses **Terraform** to provision AWS infrastructure and **GitHub Actions** to automate application builds, security checks, and deployments to **Amazon ECS Fargate**.

---

## Live Demo

- **Frontend Application:** [Open TaskHub](http://taskhub-dev-alb-242762208.ap-southeast-2.elb.amazonaws.com)
- **Backend API Documentation:** [Swagger UI](http://taskhub-dev-alb-242762208.ap-southeast-2.elb.amazonaws.com/docs)
- **Health Check:** [API Health](http://taskhub-dev-alb-242762208.ap-southeast-2.elb.amazonaws.com/health)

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

---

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

---

## 🔄 CI/CD Pipeline

GitHub Actions automates the application delivery process.

1. Code is pushed to the GitHub repository.
2. GitHub Actions triggers the CI/CD workflow.
3. SonarCloud performs code quality and SAST analysis.
4. Trivy performs security scanning.
5. Docker images are built.
6. Syft generates Software Bills of Materials (SBOM).
7. Docker images are pushed to Amazon ECR.
8. Cosign signs and verifies container images.
9. ECS task definitions are updated.
10. Applications are deployed to Amazon ECS Fargate.
11. Deployment health is verified.

---

## 🛡️ DevSecOps Implementation

Security is integrated into the CI/CD pipeline:

- **SonarCloud:** Static Application Security Testing (SAST) and code quality analysis.
- **Trivy:** Filesystem and container image vulnerability scanning.
- **Syft:** Software Bill of Materials (SBOM) generation.
- **Cosign:** Container image signing and verification.
- **OWASP ZAP:** Dynamic Application Security Testing (DAST).

---

## 📊 Monitoring and Alerting

- Amazon CloudWatch for application and infrastructure monitoring.
- CloudWatch log groups for frontend and backend services.
- CloudWatch alarms for monitoring.
- Amazon SNS for alert notifications.

---

## 🧰 Technology Stack

| Category | Tools and Services |
|---|---|
| Cloud | AWS |
| Infrastructure as Code | Terraform |
| Containers | Docker |
| Container Orchestration | Amazon ECS Fargate |
| CI/CD | GitHub Actions |
| Container Registry | Amazon ECR |
| Code Quality and SAST | SonarCloud |
| Vulnerability Scanning | Trivy |
| SBOM | Syft |
| Image Signing | Cosign |
| DAST | OWASP ZAP |
| Monitoring | CloudWatch, SNS |
| Database | Amazon RDS PostgreSQL |
| Secrets Management | AWS Secrets Manager |

---

## 🌐 Application Deployment

**Frontend:** TaskHub web application  
**Backend:** TaskHub API  
**API Documentation:** Available through the backend `/docs` endpoint.  
**Health Check:** Available through the backend `/health` endpoint.

**Deployment Platform:** Amazon ECS Fargate  
**Traffic Management:** Application Load Balancer

---

## 👨‍💻 Author

**Shiva Shankar L**

Cloud Infrastructure | AWS | Azure | DevOps | DevSecOps

GitHub: [shankar0797](https://github.com/shankar0797)

---

*Built through hands-on implementation and continuous learning in AWS Cloud, DevOps, and DevSecOps.*

## Project Screenshots

### TaskHub Frontend
![TaskHub Frontend](taskhub/docs/screenshots/frontend-home.png)

### Backend API Documentation
![Backend API Docs](taskhub/docs/screenshots/backend-api-docs.png)

### Frontend CI/CD Pipeline
![Frontend CI/CD](taskhub/docs/screenshots/frontend-cicd.png)

### Backend CI/CD Pipeline
![Backend CI/CD](taskhub/docs/screenshots/backend-cicd.png)

### OWASP ZAP DAST Scan
![OWASP ZAP DAST](taskhub/docs/screenshots/owasp-zap-dast.png)
