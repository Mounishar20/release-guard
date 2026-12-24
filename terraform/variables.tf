variable "db_password" {
  description = "Password for the Release Guard database"
  type        = string
  sensitive   = true
}
variable "instance_type" {
  description = "EC2 instance type for Release Guard"
  type        = string
  default     = "t3.micro"
}