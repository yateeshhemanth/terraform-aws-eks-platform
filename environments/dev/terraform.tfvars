name        = "platform-dev"
environment = "dev"
region      = "ap-south-1"
vpc_cidr    = "10.0.0.0/16"

# Open for convenience in dev. Restrict it to your own IP if you can.
public_access_cidrs = ["0.0.0.0/0"]
