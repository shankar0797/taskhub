variable "project_name" {
  description = "Project and environment name"
  type        = string
}

variable "log_retention_days" {
  description = "CloudWatch log retention period"
  type        = number
  default     = 7
}

variable "backend_image_tag" {
  description = "Immutable backend ECR image tag"
  type        = string
}

variable "frontend_image_tag" {
  description = "Frontend ECR image tag"
  type        = string
}

variable "backend_secret_arn" {
  description = "Secrets Manager ARN containing backend environment variables"
  type        = string
}

variable "public_subnet_ids" {
  description = "Public subnet IDs for development Fargate tasks"
  type        = list(string)
}

variable "backend_security_group_id" {
  description = "Backend ECS task security group"
  type        = string
}

variable "frontend_security_group_id" {
  description = "Frontend ECS task security group"
  type        = string
}

variable "backend_target_group_arn" {
  description = "ALB backend target group ARN"
  type        = string
}

variable "frontend_target_group_arn" {
  description = "ALB frontend target group ARN"
  type        = string
}
