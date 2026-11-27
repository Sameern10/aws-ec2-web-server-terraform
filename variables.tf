variable "region" {
  description = "AWS region to deploy into"
  type        = string
  default     = "ap-south-1"
}

variable "project_name" {
  description = "Project name, applied as a Project tag to every resource"
  type        = string
  default     = "aws-ec2-web-server"
}

variable "vpc_id" {
  description = "ID of the existing VPC (e.g. vpc-0123456789abcdef0)"
  type        = string

  validation {
    condition     = can(regex("^vpc-[0-9a-f]+$", var.vpc_id))
    error_message = "vpc_id must look like vpc-0123456789abcdef0."
  }
}

variable "subnet_id" {
  description = "ID of a public subnet inside the VPC (must route to an Internet Gateway)"
  type        = string

  validation {
    condition     = can(regex("^subnet-[0-9a-f]+$", var.subnet_id))
    error_message = "subnet_id must look like subnet-0123456789abcdef0."
  }
}

variable "security_group_id" {
  description = "ID of an existing security group in the VPC (must allow inbound TCP 80)"
  type        = string

  validation {
    condition     = can(regex("^sg-[0-9a-f]+$", var.security_group_id))
    error_message = "security_group_id must look like sg-0123456789abcdef0."
  }
}

variable "instance_type" {
  description = "EC2 instance type"
  type        = string
  default     = "t3.micro"
}

variable "instance_name" {
  description = "Value of the Name tag on the instance"
  type        = string
  default     = "web-server"
}

variable "key_name" {
  description = "Optional EC2 key pair name for SSH access (null to disable)"
  type        = string
  default     = null
}
