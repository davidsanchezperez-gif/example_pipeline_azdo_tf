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

## Versionado automático (Conventional Commits + git-cliff)
Repo en **Azure Repos**. Merge a `main` solo por **squash**: el commit resultante es `Merged PR <id>: <título de la PR>`, así que **el título de la PR** debe seguir `<tipo>(<scope opcional>)[!]: <descripción>` (`feat`, `fix`, `docs`, `refactor`, `perf`, `build`, `ci`, `chore`, `test`, `style`, `revert`). El job `commit_lint` lo valida en cada PR.

| Título de PR | Release | Versión (0.x) |
|---|---|---|
| `fix:` / `perf:` / `revert:` | sí | patch |
| `feat:` | sí | minor |
| `feat!:` / `BREAKING CHANGE:` | sí | minor (no salta a 1.0 solo; se promueve a 1.0.0 a propósito) |
| `docs:` `refactor:` `build:` `ci:` | no por sí solos; salen en el changelog de la siguiente release | – |
| `chore:` `test:` `style:` | no, y no aparecen en el changelog | – |

Flujo (`azure-pipelines-release.yml` → `pipelines/scripts/release.sh`, en cada push a `main`):
1. Si se mergeó una *release PR* (`chore(release): vX.Y.Z`), crea el **tag anotado** `vX.Y.Z` sobre ese commit y publica las **notas de release** (artefacto `release-notes` y resumen del run; el run se renombra a la versión).
2. Si hay cambios que lo justifiquen, reconstruye la rama `release/next` con `CHANGELOG.md` + `version.txt` y abre/actualiza la **release PR** hacia `main`. Se revisa y se mergea a mano.

Azure DevOps no tiene objeto "Release" (como GitHub): la release es el tag + `CHANGELOG.md` + notas publicadas. `[TO CONFIRM]` si se quiere además publicarlas en una Wiki.

Configuración en Azure DevOps (manual):
1. Crear un pipeline sobre `azure-pipelines-release.yml`.
2. En Repos → Security, para `<Proyecto> Build Service (<org>)`: *Contribute*, *Create branch*, *Create tag*, *Contribute to pull requests* y *Force push* (este último puede limitarse a `refs/heads/release/*`).
3. Branch policy en `main`: *Limit merge types → Squash*, y **Build validation** con `azure-pipelines.yml` (en Azure Repos el bloque `pr:` del YAML se ignora; las PR se validan por política).
4. Opcional: *Delete source branch* al mergear.

Config: `cliff.toml` (secciones, preprocesado de `Merged PR N:` y reglas de bump). git-cliff está fijado con SHA-256 como el resto de herramientas.
