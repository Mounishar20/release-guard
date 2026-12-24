resource "aws_vpc" "release_guard_vpc" {
  cidr_block           = "10.0.0.0/16"
  enable_dns_support   = true
  enable_dns_hostnames = true

  tags = {
    Name        = "Release-Guard-VPC"
    Environment = "Development"
    Project     = "Release-Guard"
  }
}
data "aws_availability_zones" "available" {
  state = "available"
}
resource "aws_subnet" "public_1" {
  vpc_id                  = aws_vpc.release_guard_vpc.id
  cidr_block              = "10.0.1.0/24"
  availability_zone       = data.aws_availability_zones.available.names[0]
  map_public_ip_on_launch = true

  tags = {
    Name = "Release-Guard-Public-1"
    Tier = "Public"
  }
}
resource "aws_subnet" "public_2" {
  vpc_id                  = aws_vpc.release_guard_vpc.id
  cidr_block              = "10.0.2.0/24"
  availability_zone       = data.aws_availability_zones.available.names[1]
  map_public_ip_on_launch = true

  tags = {
    Name = "Release-Guard-Public-2"
    Tier = "Public"
  }
}
resource "aws_subnet" "private_app_1" {
  vpc_id            = aws_vpc.release_guard_vpc.id
  cidr_block        = "10.0.11.0/24"
  availability_zone = data.aws_availability_zones.available.names[0]

  tags = {
    Name = "Release-Guard-Private-App-1"
    Tier = "Application"
  }
}
resource "aws_subnet" "private_app_2" {
  vpc_id            = aws_vpc.release_guard_vpc.id
  cidr_block        = "10.0.12.0/24"
  availability_zone = data.aws_availability_zones.available.names[1]

  tags = {
    Name = "Release-Guard-Private-App-2"
    Tier = "Application"
  }
}
resource "aws_subnet" "private_db_1" {
  vpc_id            = aws_vpc.release_guard_vpc.id
  cidr_block        = "10.0.21.0/24"
  availability_zone = data.aws_availability_zones.available.names[0]

  tags = {
    Name = "Release-Guard-Private-DB-1"
    Tier = "Database"
  }
}
resource "aws_subnet" "private_db_2" {
  vpc_id            = aws_vpc.release_guard_vpc.id
  cidr_block        = "10.0.22.0/24"
  availability_zone = data.aws_availability_zones.available.names[1]

  tags = {
    Name = "Release-Guard-Private-DB-2"
    Tier = "Database"
  }
}
resource "aws_internet_gateway" "release_guard_igw" {
  vpc_id = aws_vpc.release_guard_vpc.id

  tags = {
    Name = "Release-Guard-IGW"
  }
}
resource "aws_route_table" "public_rt" {
  vpc_id = aws_vpc.release_guard_vpc.id

  route {
    cidr_block = "0.0.0.0/0"
    gateway_id = aws_internet_gateway.release_guard_igw.id
  }

  tags = {
    Name = "Release-Guard-Public-RT"
  }
}
resource "aws_route_table_association" "public_1_association" {
  subnet_id      = aws_subnet.public_1.id
  route_table_id = aws_route_table.public_rt.id
}
resource "aws_route_table_association" "public_2_association" {
  subnet_id      = aws_subnet.public_2.id
  route_table_id = aws_route_table.public_rt.id
}
resource "aws_route_table" "private_rt" {
  vpc_id = aws_vpc.release_guard_vpc.id

  tags = {
    Name = "Release-Guard-Private-RT"
  }
}
resource "aws_route_table_association" "private_app_1_association" {
  subnet_id      = aws_subnet.private_app_1.id
  route_table_id = aws_route_table.private_rt.id
}

resource "aws_route_table_association" "private_app_2_association" {
  subnet_id      = aws_subnet.private_app_2.id
  route_table_id = aws_route_table.private_rt.id
}

resource "aws_route_table_association" "private_db_1_association" {
  subnet_id      = aws_subnet.private_db_1.id
  route_table_id = aws_route_table.private_rt.id
}

resource "aws_route_table_association" "private_db_2_association" {
  subnet_id      = aws_subnet.private_db_2.id
  route_table_id = aws_route_table.private_rt.id
}
resource "aws_security_group" "alb_sg" {
  name        = "release-guard-alb-sg"
  description = "Allow HTTP traffic to the load balancer"
  vpc_id      = aws_vpc.release_guard_vpc.id

  ingress {
    description = "Allow HTTP from the internet"
    from_port   = 80
    to_port     = 80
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
    Name = "Release-Guard-ALB-SG"
  }
}
resource "aws_security_group" "app_sg" {
  name        = "release-guard-app-sg"
  description = "Allow traffic only from ALB"
  vpc_id      = aws_vpc.release_guard_vpc.id

  ingress {
    description     = "Allow HTTP from ALB"
    from_port       = 80
    to_port         = 80
    protocol        = "tcp"
    security_groups = [aws_security_group.alb_sg.id]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "Release-Guard-App-SG"
  }
}
resource "aws_security_group" "db_sg" {
  name        = "release-guard-db-sg"
  description = "Allow MySQL traffic only from application tier"
  vpc_id      = aws_vpc.release_guard_vpc.id

  ingress {
    description     = "Allow MySQL from application tier"
    from_port       = 3306
    to_port         = 3306
    protocol        = "tcp"
    security_groups = [aws_security_group.app_sg.id]
  }

  egress {
    from_port   = 0
    to_port     = 0
    protocol    = "-1"
    cidr_blocks = ["0.0.0.0/0"]
  }

  tags = {
    Name = "Release-Guard-DB-SG"
  }
}
resource "aws_db_subnet_group" "release_guard_db_subnets" {
  name        = "release-guard-db-subnets"
  description = "Private subnets for Release Guard database"

  subnet_ids = [
    aws_subnet.private_db_1.id,
    aws_subnet.private_db_2.id
  ]

  tags = {
    Name    = "Release-Guard-DB-Subnets"
    Project = "Release-Guard"
  }
}
resource "aws_db_instance" "release_guard_db" {
  identifier        = "release-guard-db"
  engine            = "mysql"
  engine_version    = "8.0"
  instance_class    = "db.t3.micro"
  allocated_storage = 20
  storage_type      = "gp3"

  db_name  = "releaseguard"
  username = "admin"
  password = var.db_password

  db_subnet_group_name   = aws_db_subnet_group.release_guard_db_subnets.name
  vpc_security_group_ids = [aws_security_group.db_sg.id]

  publicly_accessible = false
  multi_az            = false
  skip_final_snapshot = true
  deletion_protection = false

  tags = {
    Name    = "Release-Guard-Database"
    Project = "Release-Guard"
  }
}
resource "aws_lb_target_group" "app_tg" {
  name        = "release-guard-app-tg"
  port        = 80
  protocol    = "HTTP"
  vpc_id      = aws_vpc.release_guard_vpc.id
  target_type = "instance"

  health_check {
    enabled             = true
    path                = "/"
    protocol            = "HTTP"
    matcher             = "200"
    interval            = 30
    healthy_threshold   = 2
    unhealthy_threshold = 3
  }

  tags = {
    Name    = "Release-Guard-App-TG"
    Project = "Release-Guard"
  }
}
resource "aws_lb" "release_guard_alb" {
  name               = "release-guard-alb"
  internal           = false
  load_balancer_type = "application"
  security_groups    = [aws_security_group.alb_sg.id]

  subnets = [
    aws_subnet.public_1.id,
    aws_subnet.public_2.id
  ]

  enable_deletion_protection = false

  tags = {
    Name    = "Release-Guard-ALB"
    Project = "Release-Guard"
  }
}
resource "aws_lb_listener" "http_listener" {
  load_balancer_arn = aws_lb.release_guard_alb.arn
  port              = 80
  protocol          = "HTTP"

  default_action {
    type             = "forward"
    target_group_arn = aws_lb_target_group.app_tg.arn
  }

  tags = {
    Name = "Release-Guard-HTTP-Listener"
  }
}
resource "aws_iam_role" "ec2_role" {
  name = "Release-Guard-EC2-Role"

  assume_role_policy = jsonencode({
    Version = "2012-10-17"
    Statement = [
      {
        Effect = "Allow"
        Principal = {
          Service = "ec2.amazonaws.com"
        }
        Action = "sts:AssumeRole"
      }
    ]
  })

  tags = {
    Project = "Release-Guard"
  }
}
resource "aws_iam_role_policy_attachment" "ssm_policy" {
  role       = aws_iam_role.ec2_role.name
  policy_arn = "arn:aws:iam::aws:policy/AmazonSSMManagedInstanceCore"
}
resource "aws_iam_instance_profile" "ec2_profile" {
  name = "Release-Guard-EC2-Profile"
  role = aws_iam_role.ec2_role.name

  tags = {
    Project = "Release-Guard"
  }
}
data "aws_ami" "amazon_linux" {
  most_recent = true
  owners      = ["amazon"]

  filter {
    name   = "name"
    values = ["al2023-ami-2023.*-x86_64"]
  }

  filter {
    name   = "architecture"
    values = ["x86_64"]
  }

  filter {
    name   = "virtualization-type"
    values = ["hvm"]
  }
}
resource "aws_instance" "app_server" {
  ami                    = data.aws_ami.amazon_linux.id
  instance_type          = var.instance_type
  subnet_id              = aws_subnet.private_app_1.id
  vpc_security_group_ids = [aws_security_group.app_sg.id]
  iam_instance_profile   = aws_iam_instance_profile.ec2_profile.name

  associate_public_ip_address = false

  root_block_device {
    volume_size = 8
    volume_type = "gp3"
    encrypted   = true
  }

  tags = {
    Name        = "Release-Guard-App-Server"
    Project     = "Release-Guard"
    Environment = "Development"
  }
}
resource "aws_lb_target_group_attachment" "app_attachment" {
  target_group_arn = aws_lb_target_group.app_tg.arn
  target_id        = aws_instance.app_server.id
  port             = 80
}