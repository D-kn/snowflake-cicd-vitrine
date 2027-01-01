# Où ranger le state. La clé (nom du fichier) est donnée au moment du
# "terraform init", car elle change selon l'environnement et le domaine.
terraform {
  backend "azurerm" {
    storage_account_name = "monstockageterraform"
    container_name       = "tfstate"
    use_azuread_auth     = true # droits du compte, sans clé de stockage
    use_cli              = true # connexion par "az login"
  }
}
