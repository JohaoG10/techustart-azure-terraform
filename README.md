# TechUStart · VM Linux en Azure con Terraform

**Johao Gavilanes · Universidad de las Américas · Procesos de Software**

Terraform crea un grupo de recursos, una red virtual, una subred, una IP pública estática, un grupo de seguridad, una interfaz de red y una VM de Ubuntu Server 24.04 LTS. Al primer arranque, cloud-init instala Apache y lo habilita como servicio.

| Variable | Tipo | Valor por defecto |
| --- | --- | --- |
| `azure_region` | `string` | `eastus` |
| `tamano_vm` | `string` | `Standard_B1s` |

La interfaz queda protegida antes de iniciar la VM. El grupo de seguridad permite únicamente TCP/80 como tráfico entrante nuevo y conserva la salida necesaria para descargar Apache. La VM tiene un usuario `azureuser` con clave pública SSH y autenticación por contraseña deshabilitada. El puerto 22 permanece cerrado.

## Preparar el entorno

Se necesita Terraform 1.6 o posterior de la serie 1.x, Azure CLI, OpenSSH y una suscripción con permisos para crear los recursos. Los comandos están escritos para PowerShell y se ejecutan en la raíz del repositorio.

```powershell
az login
az account show --query "{nombre:name,id:id}" -o table
$env:ARM_SUBSCRIPTION_ID = (az account show --query id -o tsv)

$keyPath = Join-Path $HOME '.ssh/techustart_azure'
New-Item -ItemType Directory -Force (Split-Path -Parent $keyPath) | Out-Null
if (-not (Test-Path -LiteralPath "$keyPath.pub")) {
    ssh-keygen -t rsa -b 3072 -f $keyPath -C "techustart-azure"
}
```

Si tienes varias suscripciones, selecciona la que usarás con `az account set --subscription "<id>"` antes de asignar `ARM_SUBSCRIPTION_ID`. Conserva la clave privada en tu equipo y protege su acceso.

## Validar y desplegar

```powershell
terraform init
terraform fmt -check
terraform validate
terraform plan -out techustart.tfplan
terraform apply techustart.tfplan
```

La restricción `~> 4.0` admite versiones 4.x del proveedor AzureRM y excluye 5.x. Terraform registra la versión exacta y sus sumas de verificación en `.terraform.lock.hcl` al inicializar. Ese archivo se versiona junto con el código para instalar la misma versión en futuras ejecuciones. Para actualizar el proveedor de forma deliberada, ejecuta `terraform init -upgrade` y revisa el cambio del lock y el resultado del plan.

## Despliegue de la demostración

La prueba en Azure for Students se completó en **Spain Central** con **Standard_B2ats_v2**. La suscripción restringía East US y Azure devolvió `SkuNotAvailable` para `Standard_B1s` en las regiones probadas. Para reproducir la configuración que funcionó, genera el plan con estos valores:

```powershell
terraform plan -var 'azure_region=spaincentral' -var 'tamano_vm=Standard_B2ats_v2' -out techustart.tfplan
terraform apply techustart.tfplan
```

Se verificó que la VM estaba en ejecución, que Apache devolvía `HTTP 200 OK` por la IP pública y que las reglas efectivas de Azure permitían únicamente TCP/80 de entrada. Para eliminar este despliegue, usa los mismos valores de región y tamaño con `terraform destroy -var 'azure_region=spaincentral' -var 'tamano_vm=Standard_B2ats_v2'` y conserva el estado original.

## Comprobar Apache

```powershell
terraform output
$ip = (terraform output -raw ip_publica).Trim()
curl.exe --fail --show-error --retry 24 --retry-connrefused --retry-delay 5 --connect-timeout 3 --max-time 10 -I "http://$ip/"
```

La salida identifica la IP asignada y la comprobación busca una respuesta HTTP 200. Abre `http://<ip_publica>/` en el navegador para ver la página predeterminada de Apache. La instalación puede tardar después de que Terraform haya creado la VM.

Si necesitas revisar el arranque, puedes consultar cloud-init y el estado de Apache desde Azure sin abrir otra regla de entrada.

```powershell
az vm run-command invoke --resource-group rg-techustart-dev --name vm-techustart-web --command-id RunShellScript --scripts 'cloud-init status --wait --long; systemctl is-active apache2; tail -n 30 /var/log/cloud-init-output.log'
```

## Limpiar los recursos

Cuando termine la demostración, ejecuta `terraform destroy` desde la misma carpeta y revisa el plan antes de confirmarlo. La VM, el disco y la IP pública pueden generar cargos según la suscripción. Conserva el estado local hasta finalizar la limpieza.
