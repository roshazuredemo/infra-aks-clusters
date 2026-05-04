terraform {
  backend "remote" {
    hostname     = "tfe.on-prem.internal"
    organization = "platform-engineering"

    workspaces {
      name = "aks-dev-single-stack"
    }
  }
}
