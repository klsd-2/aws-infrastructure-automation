output "alb_dns_name" {
  description = "DNS name of the public Application Load Balancer."
  value       = aws_lb.app.dns_name
}

output "alb_url" {
  description = "URL of the demo application."
  value       = "http://${aws_lb.app.dns_name}"
}

output "ec2_public_ip" {
  description = "Public IP used by Ansible in this lab."
  value       = aws_instance.app.public_ip
}

output "ec2_instance_id" {
  description = "Application EC2 instance ID."
  value       = aws_instance.app.id
}

output "rds_endpoint" {
  description = "Private PostgreSQL endpoint (hostname:port)."
  value       = aws_db_instance.postgres.endpoint
}

output "vpc_id" {
  description = "VPC ID."
  value       = aws_vpc.main.id
}
