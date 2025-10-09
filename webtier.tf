# Frontend/Web Tier Configuration

# Internet-facing Load Balancer
resource "aws_lb" "internet_facing_lb" {
  name               = "internet-facing-lb"
  internal           = false
  load_balancer_type = "application"
  security_groups    = [aws_security_group.alb_web_sg.id]
  subnets            = [aws_subnet.public_subnet_1.id, aws_subnet.public_subnet_2.id]

  tags = {
    Name = "internet-facing-lb"
  }
}

# Web Tier Target Group
resource "aws_lb_target_group" "internet_facing_tg" {
  name     = "internet-facing-tg"
  port     = 80
  protocol = "HTTP"
  vpc_id   = aws_vpc.main_vpc.id

  health_check {
    enabled             = true
    healthy_threshold   = 2
    interval            = 30
    matcher             = "200"
    path                = "/"
    port                = "traffic-port"
    protocol            = "HTTP"
    timeout             = 5
    unhealthy_threshold = 2
  }

  tags = {
    Name = "internet-facing-tg"
  }
}

# Web Tier Listener
resource "aws_lb_listener" "internet_facing_listener" {
  load_balancer_arn = aws_lb.internet_facing_lb.arn
  port              = "80"
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.internet_facing_tg.arn
  }
}

# Web Tier Launch Template
resource "aws_launch_template" "web_launch_template" {
  name_prefix   = "web-launch-template"
  description   = "Launch template for web tier instances - handles HTTP/HTTPS traffic"
  image_id      = data.aws_ssm_parameter.instance_ami.value
  instance_type = var.instance_type
  key_name      = var.key_pair_name

  network_interfaces {
    associate_public_ip_address = false
    security_groups            = [aws_security_group.web_instance_sg.id]
  }

  user_data = base64encode(file("user_data_web.sh"))

  tags = {
    Name = "web-launch-template"
  }
}

# Web Tier Auto Scaling Group
resource "aws_autoscaling_group" "web_asg" {
  name                = "frontend-web-asg"
  vpc_zone_identifier = [aws_subnet.private_subnet_1.id, aws_subnet.private_subnet_2.id]
  target_group_arns   = [aws_lb_target_group.internet_facing_tg.arn]
  health_check_type   = "ELB"
  health_check_grace_period = 300
  min_size           = 2
  max_size           = 4
  desired_capacity   = 2

  launch_template {
    id      = aws_launch_template.web_launch_template.id
    version = "$Latest"
  }

  tag {
    key                 = "Name"
    value              = "web-asg-instance"
    propagate_at_launch = true
  }
}