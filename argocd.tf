# Plik nazwany "argocd.tf" — w opisie zadania jest "jenkins.tf", ale to ewidentny
# błąd w treści zadania (mówi o module argo_cd). Zostawiam właściwą nazwę.

resource "kubernetes_namespace" "argocd" {
  provider = kubernetes.argocd

  metadata {
    name = var.namespace
  }
}

resource "helm_release" "argocd" {
  provider = helm.argocd

  name       = "argocd"
  namespace  = kubernetes_namespace.argocd.metadata[0].name
  repository = "https://argoproj.github.io/argo-helm"
  chart      = "argo-cd"
  version    = var.chart_version
  timeout    = 600

  values = [file("${path.module}/values.yaml")]
}

# ---------------------------------------------------------------------------
# Argo CD "app-of-apps": po podniesieniu Argo CD wgrywamy chart `charts/`
# (z tego katalogu), który tworzy zasoby Application + Repository.
# ---------------------------------------------------------------------------
resource "helm_release" "argocd_apps" {
  provider = helm.argocd

  name      = "argocd-apps"
  namespace = kubernetes_namespace.argocd.metadata[0].name
  chart     = "${path.module}/charts"

  set {
    name  = "repoURL"
    value = var.git_repo_url
  }
  set {
    name  = "targetRevision"
    value = var.git_repo_branch
  }
  set {
    name  = "chartPath"
    value = var.chart_path
  }
  set {
    name  = "destinationNamespace"
    value = var.app_namespace
  }

  depends_on = [helm_release.argocd]
}
