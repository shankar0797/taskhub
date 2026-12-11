module "alb" {
  source = "../../modules/alb"

  project_name          = "taskhub-dev"
  vpc_id                = module.network.vpc_id
  public_subnet_ids     = module.network.public_subnet_ids
  alb_security_group_id = module.security.alb_security_group_id
}
