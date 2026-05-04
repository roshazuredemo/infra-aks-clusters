terraform {
  backend "remote" {
    hostname     = "tfe.on-prem.internal"
    organization = "platform-engineering"

    workspaces {
      name = "aks-test-full-stack"
    }
  }
}
