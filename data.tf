# Latest Amazon Linux 2023 AMI, kernel 6.1
data "aws_ssm_parameter" "al2023_k61" {
  name = "/aws/service/ami-amazon-linux-latest/al2023-ami-kernel-6.1-x86_64"
}

# Sanity check: subnet must belong to the given VPC
data "aws_subnet" "selected" {
  id     = var.subnet_id
  vpc_id = var.vpc_id
}
