# UWAGA: Przy PIERWSZYM `terraform apply` ten blok pozostaw zakomentowany —
# wtedy Terraform stworzy S3 + DynamoDB lokalnie (state w pliku terraform.tfstate).
# Następnie odkomentuj blok poniżej, ustaw nazwę bucketu (taką samą jak w var.tf_state_bucket)
# i wykonaj `terraform init -migrate-state`, żeby przenieść state do S3.
#
# Pełna instrukcja jest w README.md (sekcja "Bootstrap backendu").

# terraform {
#   backend "s3" {
#     bucket         = "<TUTAJ-NAZWA-TWOJEGO-BUCKETU>"
#     key            = "lesson-8-9/terraform.tfstate"
#     region         = "eu-central-1"
#     dynamodb_table = "lesson89-tf-locks"
#     encrypt        = true
#   }
# }
