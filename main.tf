resource "aws_instance" "web" {
  ami                         = data.aws_ssm_parameter.al2023_k61.value
  instance_type               = var.instance_type
  subnet_id                   = data.aws_subnet.selected.id
  vpc_security_group_ids      = [var.security_group_id]
  associate_public_ip_address = true
  key_name                    = var.key_name

  # Website is built by this script on first boot
  user_data = templatefile("${path.module}/user_data.sh.tpl", {
    index_html = file("${path.module}/website/index.html")
    style_css  = file("${path.module}/website/css/style.css")
    app_js     = file("${path.module}/website/js/app.js")
  })

  user_data_replace_on_change = true

  # IMDSv2 only
  metadata_options {
    http_endpoint = "enabled"
    http_tokens   = "required"
  }

  root_block_device {
    volume_size = 8
    volume_type = "gp3"
    encrypted   = true
  }

  tags = {
    Name = var.instance_name
  }
}
