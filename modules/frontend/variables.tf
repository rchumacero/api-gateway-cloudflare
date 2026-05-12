variable "cloudflare_account_id" { type = string }
variable "cloudflare_zone_id" { type = string }
variable "workspace" { type = string }
variable "project_name" { type = string }
variable "repository_name" { type = string }
variable "branch" { type = string }
variable "domain" { type = string }

variable "environment_variables" {
  type    = map(string)
  default = {}
}
