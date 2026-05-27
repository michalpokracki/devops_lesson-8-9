terraform {
  required_version = ">= 1.6.0"

  required_providers {
    aws = {
      source  = "hashicorp/aws"
      version = "~> 5.50"
    }
    kubernetes = {
      source  = "hashicorp/kubernetes"
      version = "~> 2.30"
    }
    helm = {
      source  = "hashicorp/helm"
      version = "~> 2.13"
    }
  }
}

provider "aws" {
  region = var.aws_region
}

# ---------------------------------------------------------------------------
# 1) S3 + DynamoDB do trzymania state (uruchamiane w 1. fazie — patrz README)
# ---------------------------------------------------------------------------
module "s3_backend" {
  source = "./modules/s3-backend"

  bucket_name    = var.tf_state_bucket
  dynamodb_table = var.tf_state_lock_table
  tags           = local.tags
}

# ---------------------------------------------------------------------------
# 2) Sieć
# ---------------------------------------------------------------------------
module "vpc" {
  source = "./modules/vpc"

  name                 = "${var.project}-vpc"
  cidr_block           = var.vpc_cidr
  public_subnet_cidrs  = var.public_subnet_cidrs
  private_subnet_cidrs = var.private_subnet_cidrs
  availability_zones   = var.availability_zones
  cluster_name         = local.cluster_name
  tags                 = local.tags
}

# ---------------------------------------------------------------------------
# 3) ECR — repo na obrazy aplikacji Django
# ---------------------------------------------------------------------------
module "ecr" {
  source = "./modules/ecr"

  repository_name      = var.ecr_repository_name
  image_tag_mutability = "MUTABLE"
  scan_on_push         = true
  tags                 = local.tags
}

# ---------------------------------------------------------------------------
# 4) EKS
# ---------------------------------------------------------------------------
module "eks" {
  source = "./modules/eks"

  cluster_name       = local.cluster_name
  cluster_version    = var.cluster_version
  vpc_id             = module.vpc.vpc_id
  subnet_ids         = module.vpc.private_subnet_ids
  node_instance_type = var.node_instance_type
  node_desired_size  = var.node_desired_size
  node_min_size      = var.node_min_size
  node_max_size      = var.node_max_size
  tags               = local.tags
}

# ---------------------------------------------------------------------------
# 5) Jenkins (Helm)
# ---------------------------------------------------------------------------
module "jenkins" {
  source = "./modules/jenkins"

  cluster_name                       = module.eks.cluster_name
  cluster_endpoint                   = module.eks.cluster_endpoint
  cluster_certificate_authority_data = module.eks.cluster_certificate_authority_data
  namespace                          = "jenkins"
  chart_version                      = var.jenkins_chart_version
  ecr_repository_url                 = module.ecr.repository_url
  aws_region                         = var.aws_region
  jenkins_ecr_role_arn               = module.eks.jenkins_ecr_role_arn

  depends_on = [module.eks]
}

# ---------------------------------------------------------------------------
# 6) Argo CD (Helm)
# ---------------------------------------------------------------------------
module "argo_cd" {
  source = "./modules/argo_cd"

  cluster_name                       = module.eks.cluster_name
  cluster_endpoint                   = module.eks.cluster_endpoint
  cluster_certificate_authority_data = module.eks.cluster_certificate_authority_data
  namespace                          = "argocd"
  chart_version                      = var.argocd_chart_version
  git_repo_url                       = var.git_repo_url
  git_repo_branch                    = var.git_repo_branch
  chart_path                         = var.chart_path

  depends_on = [module.eks]
}

locals {
  cluster_name = "${var.project}-eks"
  tags = {
    Project   = var.project
    ManagedBy = "Terraform"
    Lesson    = "8-9"
  }
}
