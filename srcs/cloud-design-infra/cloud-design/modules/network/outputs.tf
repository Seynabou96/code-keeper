output "public_subnet_id" {
  value = aws_subnet.public.id
}
output "public_subnet_id2" {
  value = aws_subnet.public2.id
}
output "vpc_id" {
  value = aws_vpc.av.id
}

output "private_subnet_id" {
  value = aws_subnet.private.id
}

output "private_subnet_id2" {
  value = aws_subnet.private2.id
}