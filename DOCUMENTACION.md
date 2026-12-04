# Documentación del proyecto

**Autor/a:** Marcelino Penide Durán
**Opción:** AWS

## 1. Arquitectura

Describe en pocas líneas qué despliega cada entorno y en qué se diferencian. Puedes incluir un diagrama (imagen o texto).

- Dev despliega un servidor web en una vpc
- Pro despliega dos servidores web, una vpc, y un bucket para logs 

| | dev | pro |
| --- | --- | --- |
| Zonas | eu-west-1a | eu-west-1a, eu-west-1b |
| Servidores | 1 Servidor (A) de Desarrollo | 2 Servidores (A y B) de Producción|
| Bucket de logs | NA | marcelino-penide-pro-logs |
| Estado | Bucket S3: dev/terraform.tfstate | S3: pro/terraform.tfstate |

## 2. Cómo se ha organizado el código

Explica los módulos, los directorios de entorno y los bucles que usas.

Hay 3 módulos:
 - logs. Bucket S3 para logs
 - red: vpc y recursos asociados para las instancias de cada entorno
 - servidor_web: despliega una instancia ec2 con nginx

 2 entornos en el directorio /env, subdirectorios /dev y /pro, cada uno con su estado en S3. Ambos usan los módulos red y servicios. El módulo logs sólo se usa en el de producción. 

 Bucles: 
  - `count` en el módulo red, define una subred pública por cada zona. 
  - `for-each` en el módulo servidor_web, para iterar por cada puerto de la variable var.puertos y darle entrada (ingress_rule) o acceso al servidor.


## 3. Decisiones de seguridad

| Medida | Dónde | Por qué |
| --- | --- | --- |
| IMDSv2 | `modules/servidor_web` | Protege los metadatos de la instancia con acceso por token|
| `root_block_device` encriptado | `modules/servidor_web` | Cifra los datos almacenados en la instancia |
| Bloqueo de acceso público | `modules/logs`, `bootstrap` | Evita que los logs o el estado queden expuestos a Internet por error. |
| Cifrado AES256 | `modules/logs`, `bootstrap` | Los objetos se guardan cifrados. No es necesario KMS en un curso |
| Versionado | `modules/logs`, `bootstrap` | Permite recuperar objetos sobrescritos o eliminados. |
| Bloqueo del estado | `backend-aws.hcl` | Evita que dos `apply` escriban el estado a la vez. |

### Hallazgos de Trivy aceptados

Cada excepción (`#trivy:ignore:...`) debe estar justificada aquí y en un comentario junto al recurso.

| Regla | Severidad | Justificación |
| AWS-0104 | CRITICAL | Salida a Internet en `modules/servidor_web`: los servidores la necesitan para actualizar e instalar nginx. |
| AWS-0132 | HIGH | Buckets de estado (`bootstrap`) y de logs (`modules/logs`) cifrados con AES256 y no con clave KMS propia: es un proyecto de curso y se evita su coste. En producción, el estado usaría una clave propia. |
| AWS-0164 | HIGH | Subredes con IP pública en `modules/red`: los servidores web son públicos y no hay balanceador. |
| ___ | ___ | ___ |

## 4. CI/CD

He usado GitHub Actions, con los workflows de `.github/workflows/`:

- `ci.yml`: se ejecuta en cada push y pull request. Lanza `scripts/ci.sh`: formato (`terraform fmt`), `terraform validate`, TFLint y Trivy. No necesita credenciales de AWS.
- `despliegue-prueba.yml`: se ejecuta en cada push a `main` o a mano. Arranca Floci y lanza `scripts/despliegue-prueba.sh`, que crea el bucket del estado, despliega `dev`, muestra los recursos creados y lo destruye todo. No usa AWS.

## 5. Cómo desplegar

Siguiendo las diapositivas del módulo:

1. Crear el bucket del estado (usa estado local):

   ```bash
   cd bootstrap
   cp ../envs/dev/terraform.tfvars.example terraform.tfvars   # y rellenarlo
   terraform init
   terraform apply
   ```

2. Poner en `backend-aws.hcl` el nombre del bucket (output `bucket_estado`).

3. Desplegar `dev`:

   ```bash
   cd ../envs/dev
   cp terraform.tfvars.example terraform.tfvars   # y rellenarlo
   terraform init -backend-config=../../backend-aws.hcl
   terraform apply
   ```

4. Desplegar `pro`:

   ```bash
   cd ../pro
   cp terraform.tfvars.example terraform.tfvars   # y rellenarlo
   terraform init -backend-config=../../backend-aws.hcl
   terraform apply
   ```

Para destruir, en orden inverso (desde la raíz del proyecto):

```bash
terraform -chdir=envs/pro destroy
terraform -chdir=envs/dev destroy
terraform -chdir=bootstrap destroy
```

## 6. Mejoras posibles

- Servir la web por HTTPS?
- Cifrar los bucket S3 con KMS.

