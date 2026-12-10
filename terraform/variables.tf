variable "key_name" {
  description = "Name for the AWS EC2 key pair"
  type        = string
  default     = "novapay-key"
}

resource "aws_key_pair" "novapay" {
  key_name   = var.key_name
  public_key = file("~/.ssh/id_ed25519.pub")
}