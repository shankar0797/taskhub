module "ecs" {
  source = "../../modules/ecs"

  project_name       = "taskhub-dev"
  log_retention_days = 7

  backend_image_tag  = "d3e53afc084b8f32b7cdd4a7701dc5259c327a41"
  frontend_image_tag = "dev"

  backend_secret_arn = "arn:aws:secretsmanager:ap-southeast-2:718468743206:secret:taskhub-dev/backend-config-s9sZzE"

  public_subnet_ids = module.network.public_subnet_ids

  backend_security_group_id  = module.security.backend_security_group_id
  frontend_security_group_id = module.security.frontend_security_group_id

  backend_target_group_arn  = module.alb.target_group_arn
  frontend_target_group_arn = module.alb.frontend_target_group_arn
}
