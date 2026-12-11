module "rds" {
  source = "../../modules/rds"

  project_name = "taskhub-dev"

  private_subnet_ids = module.network.private_subnet_ids

  database_security_group_id = module.security.database_security_group_id

  engine_version = "18.3"
  instance_class = "db.t3.micro"

  allocated_storage     = 20
  max_allocated_storage = 20

  database_name   = "taskhub"
  master_username = "taskhubadmin"
}
