# example_pipeline_azdo_tf

Terraform (azurerm) desplegado con Azure DevOps. Primer despliegue: una Storage Account por entorno (`dev`, `pre`, `prd`).

## Estructura
- `modules/storage_account/` – módulo reutilizable.
- Raíz del repo – código Terraform único (`main.tf`, `variables.tf`, `locals.tf`, `outputs.tf`, `providers.tf`, `versions.tf`, `backend.tf`).
- `envs/{dev,pre,prd}/` – por entorno: `terraform.tfvars` (valores) y `backend.hcl` (storage del tfstate). Sin secretos.
- `azure-pipelines.yml` + `pipelines/templates/` – pipeline.

## Flujo del pipeline
`quality` → `plan dev` → **aprobación** → `apply dev` → `plan pre` → **aprobación** → `apply pre` → `plan prd` → **aprobación** → `apply prd`

- `quality` ejecuta en paralelo: fmt/validate/tflint, gitleaks (secretos en el historial), Checkov, Semgrep, Trivy (vulnerabilidades + misconfig) e Infracost (coste por entorno, informativo). Todos bloquean salvo Infracost.
- Configs: `.tflint.hcl`, `.checkov.yaml` (skips justificados), `.gitleaks.toml`.
- En PR solo corren `quality` y `plan dev` (nunca apply).
- Apply solo desde `main`, usando el plan guardado (`tfplan`) que se revisó.

## Requisitos previos en Azure DevOps (manual)
1. **Service connections** (workload identity federation) con permisos Contributor en su suscripción: `sc-terraform-dev`, `sc-terraform-pre`, `sc-terraform-prd`. Además, `Storage Blob Data Contributor` sobre el contenedor del state.
2. **Environments** `tf-dev`, `tf-pre`, `tf-prd` con check **Approvals** (aprobadores humanos).
3. **Storage del state** de cada entorno creada previamente y reflejada en `envs/<env>/backend.hcl` (`[TO CONFIRM]` nombres).
4. **Variable group** `infracost` con el secreto `INFRACOST_API_KEY`.
5. Branch policy en `main` (PR obligatoria).

## Local
```
terraform fmt -recursive
terraform init -backend=false && terraform validate
# plan contra un entorno (solo con credenciales de ese entorno):
# terraform init -backend-config=envs/dev/backend.hcl && terraform plan -var-file=envs/dev/terraform.tfvars
```
Nunca `apply`/`destroy` en local.

## Versiones de herramientas (supply chain)
- Terraform, tflint, gitleaks, Trivy e Infracost: versión y SHA-256 fijados en `azure-pipelines.yml`; `pipelines/scripts/install-verified.sh` aborta si el checksum no coincide. Para actualizar: subir versión, obtener el checksum del fichero oficial de la release y abrir PR (preferir releases con ≥14 días).
- Checkov y Semgrep: `tools/requirements-*.txt` con hashes (`pip install --require-hashes`, Python 3.12). Regenerar con `pip-compile --generate-hashes --allow-unsafe --strip-extras` a partir de `checkov==<v>` / `semgrep==<v>`.
- El plan que ve el aprobador está en el **resumen del run** (pestaña Extensions/Summary). Se publica solo `tfplan` como artefacto; limita acceso y retención de artefactos a nivel de proyecto.
