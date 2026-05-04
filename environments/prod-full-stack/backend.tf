terraform {
  backend "remote" {
    hostname     = "tfe.on-prem.internal"
    organization = "platform-engineering"

    workspaces {
      name = "aks-prod-full-stack"
    }
  }
}
