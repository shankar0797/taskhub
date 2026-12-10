module "network" {
  source = "../../modules/network"

  project_name = "taskhub-dev"
  vpc_cidr     = "10.20.0.0/16"

  public_subnet_cidrs = [
    "10.20.1.0/24",
    "10.20.2.0/24"
  ]

  private_subnet_cidrs = [
    "10.20.11.0/24",
    "10.20.12.0/24"
  ]
}
