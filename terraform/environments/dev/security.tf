module "security" {
  source = "../../modules/security"

  project_name = "taskhub-dev"
  vpc_id       = module.network.vpc_id
}
