# Backend/Application Tier Configuration

# Internal Load Balancer
resource "aws_lb" "internal_lb" {
  name               = "app-internal-lb"
  internal           = true
  load_balancer_type = "application"
  security_groups    = [aws_security_group.alb_app_sg.id]
  subnets            = [aws_subnet.private_subnet_1.id, aws_subnet.private_subnet_2.id]

  tags = {
    Name = "app-internal-lb"
  }
}

# App Tier Target Group
resource "aws_lb_target_group" "internal_tg" {
  name     = "app-internal-tg"
  port     = 8080
  protocol = "HTTP"
  vpc_id   = aws_vpc.main_vpc.id

  health_check {
    enabled             = true
    healthy_threshold   = 2
    interval            = 30
    matcher             = "200"
    path                = "/app.html"
    port                = "traffic-port"
    protocol            = "HTTP"
    timeout             = 5
    unhealthy_threshold = 2
  }

  tags = {
    Name = "app-internal-tg"
  }
}

# App Tier Listener
resource "aws_lb_listener" "internal_listener" {
  load_balancer_arn = aws_lb.internal_lb.arn
  port              = "8080"
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.internal_tg.arn
  }
}

# App Tier Launch Template
resource "aws_launch_template" "app_launch_template" {
  name_prefix   = "app-launch-template"
  description   = "Launch template for application tier instances - handles business logic on port 8080"
  image_id      = data.aws_ssm_parameter.instance_ami.value
  instance_type = var.instance_type
  key_name      = var.key_pair_name

  vpc_security_group_ids = [aws_security_group.app_instance_sg.id]

  user_data = base64encode(file("user_data_app.sh"))

  tags = {
    Name = "app-launch-template"
  }
}

# App Tier Auto Scaling Group
resource "aws_autoscaling_group" "app_asg" {
  name                = "backend-app-asg"
  vpc_zone_identifier = [aws_subnet.private_subnet_1.id, aws_subnet.private_subnet_2.id]
  target_group_arns   = [aws_lb_target_group.internal_tg.arn]
  health_check_type   = "ELB"
  health_check_grace_period = 300
  min_size           = 2
  max_size           = 4
  desired_capacity   = 2

  launch_template {
    id      = aws_launch_template.app_launch_template.id
    version = "$Latest"
  }

  tag {
    key                 = "Name"
    value              = "app-asg-instance"
    propagate_at_launch = true
  }
}