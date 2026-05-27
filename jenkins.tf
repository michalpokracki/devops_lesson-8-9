resource "kubernetes_namespace" "jenkins" {
  provider = kubernetes.jenkins

  metadata {
    name = var.namespace
  }
}

# ServiceAccount, który agentowie Jenkinsa (Kaniko) będą używać do pushowania do ECR.
# Powiązany z rolą IAM przez IRSA (annotacja eks.amazonaws.com/role-arn).
resource "kubernetes_service_account" "jenkins_agent" {
  provider = kubernetes.jenkins

  metadata {
    name      = "jenkins-agent"
    namespace = kubernetes_namespace.jenkins.metadata[0].name
    annotations = {
      "eks.amazonaws.com/role-arn" = var.jenkins_ecr_role_arn
    }
  }
}

# RBAC – pozwala Jenkinsowi tworzyć/skasować pody-agentów w swoim namespace.
resource "kubernetes_role" "jenkins_agents" {
  provider = kubernetes.jenkins

  metadata {
    name      = "jenkins-agents"
    namespace = kubernetes_namespace.jenkins.metadata[0].name
  }

  rule {
    api_groups = [""]
    resources  = ["pods", "pods/exec", "pods/log", "secrets"]
    verbs      = ["*"]
  }
}

resource "kubernetes_role_binding" "jenkins_agents" {
  provider = kubernetes.jenkins

  metadata {
    name      = "jenkins-agents"
    namespace = kubernetes_namespace.jenkins.metadata[0].name
  }

  role_ref {
    api_group = "rbac.authorization.k8s.io"
    kind      = "Role"
    name      = kubernetes_role.jenkins_agents.metadata[0].name
  }

  subject {
    kind      = "ServiceAccount"
    name      = "jenkins"
    namespace = kubernetes_namespace.jenkins.metadata[0].name
  }
}

resource "helm_release" "jenkins" {
  provider = helm.jenkins

  name       = "jenkins"
  namespace  = kubernetes_namespace.jenkins.metadata[0].name
  repository = "https://charts.jenkins.io"
  chart      = "jenkins"
  version    = var.chart_version

  # Trochę więcej czasu — Jenkins przy pierwszym starcie instaluje pluginy.
  timeout = 900

  values = [
    templatefile("${path.module}/values.yaml", {
      ecr_repository_url = var.ecr_repository_url
      aws_region         = var.aws_region
      agent_sa_name      = kubernetes_service_account.jenkins_agent.metadata[0].name
    })
  ]

  depends_on = [
    kubernetes_service_account.jenkins_agent,
    kubernetes_role_binding.jenkins_agents,
  ]
}
