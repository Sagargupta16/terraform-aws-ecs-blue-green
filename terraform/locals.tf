# Locals

locals {
  common_tags = merge(
    var.common_tags,
    {
      ProjectName   = var.project_name
      CreatedBy     = "Terraform"
      Repository    = "zero-downtime-deploys"
      Branch        = "feature/modifications"
      ResourceGroup = var.project_name
    }
  )
}
