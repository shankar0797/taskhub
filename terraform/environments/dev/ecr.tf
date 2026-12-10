module "ecr" {
  source = "../../modules/ecr"

  repository_names = [
    "taskhub-frontend",
    "taskhub-backend",
    "taskhub-worker"
  ]
}
