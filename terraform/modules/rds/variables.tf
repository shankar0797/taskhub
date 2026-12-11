variable "project_name" {
  type = string
}

variable "private_subnet_ids" {
  type = list(string)
}

variable "database_security_group_id" {
  type = string
}

variable "engine_version" {
  type    = string
  default = "18.3"
}

variable "instance_class" {
  type    = string
  default = "db.t3.micro"
}

variable "allocated_storage" {
  type    = number
  default = 20
}

variable "max_allocated_storage" {
  type    = number
  default = 20
}

variable "database_name" {
  type    = string
  default = "taskhub"
}

variable "master_username" {
  type    = string
  default = "taskhubadmin"
}
