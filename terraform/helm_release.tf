resource "helm_release" "olake" {

  name       = var.helm_config.release_name
  repository = var.helm_config.chart_repository
  chart      = var.helm_config.chart_name

  create_namespace = var.helm_config.create_namespace
  namespace        = var.helm_config.namespace
  timeout = var.helm_config.timeout
  depends_on = [null_resource.fetch_kubeconfig]
  values = [file("../values.yaml")]

}