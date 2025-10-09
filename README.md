# 3-Tier Architecture with AWS

This project implements a secure, scalable three-tier architecture on AWS using Terraform. The architecture consists of web, application, and database tiers distributed across multiple availability zones for high availability.

## Architecture Overview

### Network Layer
- VPC with CIDR: 10.0.0.0/16
- 4 Subnets across 2 Availability Zones in eu-west-2:
  - Public Subnets (10.0.1.0/24, 10.0.2.0/24) for ALB and bastion
  - Private Subnets (10.0.3.0/24, 10.0.4.0/24) for app, web, and database tiers
- NAT Gateway in public subnet 2 (eu-west-2b) for private subnet internet access
- Internet Gateway for public subnet internet access

### Web Tier (Private)
- Internet-facing Application Load Balancer in public subnets:
  * Accepts HTTP/HTTPS from internet via Internet Gateway
  * Routes traffic to web instances
- Auto Scaling Group with EC2 instances in private subnets:
  * Only accepts traffic from the ALB
  * No direct internet access (all through ALB)
- Minimum 2, Maximum 4 instances

### Application Tier (Private)
- Internal Application Load Balancer
- Auto Scaling Group with EC2 instances
- Located in private subnets
- Python web server running on port 8080
- Accessible only through internal ALB

### Database Tier (Private)
- RDS MySQL 8.0 with master-slave replication
- Master instance in private subnet 1 (eu-west-2a)
- Read replica in private subnet 2 (eu-west-2b)
- Encrypted storage using AWS KMS
- Parameter group configured for UTF-8 encoding

### Security
- Bastion host in public subnet 1 for secure SSH access
- Security groups controlling traffic between tiers
- All application components (web, app, database) in private subnets
- Network ACLs for additional security
- Encrypted root volumes for all instances

## Testing the Infrastructure

### 1. Connecting to Bastion Host
```bash
ssh -i cba_keypair.pem ec2-user@<bastion-public-ip>
```

### 2. Testing Application Tier
From bastion host:
```bash
# Test internal ALB
curl internal-app-internal-lb-xxx.eu-west-2.elb.amazonaws.com:8080/app.html

# SSH to app instances (if needed)
ssh -i cba_keypair.pem ec2-user@<app-instance-private-ip>
```

### 3. Testing Database Tier
From app instances:
```bash
# Connect to master (read/write)
mysql -h database-master.xxx.eu-west-2.rds.amazonaws.com -u mydb -p

# Connect to slave (read-only)
mysql -h database-slave.xxx.eu-west-2.rds.amazonaws.com -u mydb -p
```

## Directory Structure
```
.
├── apptier.tf          # Application tier configuration
├── bastion.tf         # Bastion host configuration
├── datatier.tf        # Database tier configuration
├── networking.tf      # VPC and network configuration
├── outputs.tf         # Output values
├── providers.tf       # AWS provider configuration
├── security_groups.tf # Security group configurations
├── variables.tf       # Input variables
└── webtier.tf        # Web tier configuration
```

## Important Notes
1. Web tier instances only accept HTTP traffic from the internet-facing ALB
2. App tier is only accessible through internal ALB
3. Database slave is read-only
4. All instances use t3.micro instance type
5. RDS instances are encrypted at rest
6. Proper master-slave replication is configured for the database

## Infrastructure Management

### Initialize Terraform
```bash
terraform init
```

### Plan Changes
```bash
terraform plan
```

### Apply Changes
```bash
terraform apply
```

### Destroy Infrastructure
```bash
terraform destroy
```

This project implements a secure three-tier architecture on AWS using Terraform. The architecture follows AWS best practices for security, scalability, and high availability.

## Architecture Overview

### Network Layout
- VPC with CIDR: 10.0.0.0/16
- 2 Public Subnets (eu-west-2a, eu-west-2b) for web tier and bastion host
- 2 Private Subnets (eu-west-2a, eu-west-2b) for application and database tiers
- Internet Gateway for public internet access
- NAT Gateway in public subnet for private subnet internet access

### Components by Tier

#### Access Tier (Public Subnets)
- Bastion Host (in eu-west-2a)
- NAT Gateway (in eu-west-2b)
- Internet-facing Application Load Balancer

#### Frontend Tier (Private Subnets)
- Auto Scaling Group for web servers
- Minimum 2, Maximum 4 instances
- Distributed across both AZs
- Handles HTTP/HTTPS traffic
- Protected by security group allowing ports 80/443

#### Backend Tier (Private Subnets)
- Auto Scaling Group for application servers
- Minimum 2, Maximum 4 instances
- Distributed across both AZs
- Handles business logic on port 8080
- Internal Application Load Balancer
- Protected by security group allowing only frontend access

#### Database Tier (Private Subnets)
- Master Database (in private subnet eu-west-2a)
  * MySQL 8.0
  * Handles write operations
  * 20GB GP2 storage
- Read Replica (in private subnet eu-west-2b)
  * Synchronizes with master
  * Handles read operations
  * Provides failover capability
- Shares private subnets with application tier
- Protected by security group allowing only backend access

### Security Features
1. All application components in private subnets
2. Bastion host for secure administrative access
3. Security groups with least privilege access:
   - Web tier: Allows HTTP/HTTPS from internet
   - App tier: Allows traffic only from web tier
   - Database: Allows traffic only from app tier
   - Bastion: Allows SSH from approved IPs

### High Availability
- Components distributed across two Availability Zones
- Auto Scaling Groups for frontend and backend
- Database replication across AZs
- Load balancers for traffic distribution

## Prerequisites
- AWS Account
- Terraform installed
- AWS CLI configured
- SSH key pair for EC2 instances

## Variables
Important variables that need to be set:
- `aws_region`: AWS region (default: eu-west-2)
- `instance_type`: EC2 instance type (default: t3.micro)
- `key_pair_name`: SSH key pair name
- `db_name`: Database name
- `db_username`: Database username
- `db_password`: Database password

## Usage
1. Clone the repository
2. Initialize Terraform:
   ```bash
   terraform init
   ```
3. Review the plan:
   ```bash
   terraform plan
   ```
4. Apply the configuration:
   ```bash
   terraform apply
   ```

## Access and Management
- Administrative access via bastion host
- Database management through backend tier
- Monitoring through CloudWatch (optional)
- Load balancer health checks enabled
- Auto scaling based on demand

## Deployment Verification and Testing Guide

### Successfully Tested Components
1. Infrastructure Deployment
   - All resources successfully created with `terraform apply`
   - VPC, subnets, and networking components verified
   - All instances and services properly launched

2. Bastion Host Access
   - SSH access confirmed using: `ssh -i cba_keypair.pem ec2-user@<bastion-public-ip>`
   - Key file transfer verified using: `scp -i cba_keypair.pem cba_keypair.pem ec2-user@<bastion-host>:/home/ec2-user/`

3. Database Layer
   - MariaDB successfully installed on required instances
   - Database connectivity verified from application tier
   - Master-slave replication confirmed operational

4. Security Verification
   - Private instances not accessible from internet
   - Security group rules functioning as expected
   - Bastion host acting as secure gateway

### Practical Tips
1. File Permissions
   - Remember to chmod 400 your key file: `chmod 400 cba_keypair.pem`
   - For editing system files, use sudo (e.g., `sudo nano index.html`)

2. SSH Access Pattern
   - First SSH to bastion host
   - Then SSH to private instances from bastion
   - Keep key file secure and never share it

3. Database Management
   - Use MariaDB/MySQL client tools for database operations
   - Always connect to database from application tier instances
   - Follow principle of least privilege for database users

## Best Practices Implemented
1. Security in layers (defense in depth)
2. Separation of concerns between tiers
3. High availability across AZs
4. Scalable architecture
5. Least privilege access controls
6. Private subnet protection
7. Read/Write separation for database
8. Verified and tested deployment procedures