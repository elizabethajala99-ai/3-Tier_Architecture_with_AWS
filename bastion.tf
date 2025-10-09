# Bastion Host Configuration

# Security group for Bastion Host
resource "aws_security_group" "bastion_sg" {
  name        = "bastion-security-group"
  description = "Security group for bastion host"
  vpc_id      = aws_vpc.main_vpc.id

  ingress {
    from_port   = 22
    to_port     = 22
    protocol    = "tcp"
    cidr_blocks = ["0.0.0.0/0"]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "bastion-sg"
  }
}

# Bastion Host Instance
resource "aws_instance" "bastion_host" {
  ami                    = data.aws_ssm_parameter.instance_ami.value
  instance_type          = var.instance_type
  key_name              = var.key_pair_name
  subnet_id             = aws_subnet.public_subnet_1.id
  vpc_security_group_ids = [aws_security_group.bastion_sg.id]

  root_block_device {
    volume_size = 8
    volume_type = "gp2"
    encrypted   = true
  }

  tags = {
    Name = "bastion-host"
  }

  # Add user data to configure the bastion host
  user_data_base64 = base64encode(<<-EOF
              #!/bin/bash
              yum update -y
              yum install -y aws-cli
              # Configure SSH client settings for better security
              echo "ClientAliveInterval 60" >> /etc/ssh/sshd_config
              echo "ClientAliveCountMax 3" >> /etc/ssh/sshd_config
              systemctl restart sshd
              EOF
  )
}