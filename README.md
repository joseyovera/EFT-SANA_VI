# EFT-SANA_VI
# SanaVI: plataforma de gestión hospitalaria en AWS

![Validar infraestructura](https://github.com/joseyovera/EFT-SANA_VI/actions/workflows/validar.yml/badge.svg)

Evaluación Final Transversal de INY1106 Infraestructura de Aplicaciones II, Duoc UC.
Autor: Jose Yovera.

## Descripción

Este repositorio contiene el despliegue de la propuesta de solución para el grupo de hospitales SanaVI. La plataforma usa una arquitectura híbrida: los servicios principales del hospital funcionan como microservicios en un clúster de Kubernetes (Amazon EKS), y las tareas que ocurren por eventos o a una hora fija se resuelven con funciones serverless (AWS Lambda).

Toda la infraestructura está escrita como código con Terraform, y los componentes del clúster se instalan con manifiestos de Kubernetes. El despliegue se probó en el AWS Academy Learner Lab, en la región us-east-1.

## Componentes principales

- Red: VPC etnetjy con subredes públicas, de nodos y de datos en dos zonas de disponibilidad.
- Clúster: EKS etclusterjy con 3 nodos t2.small (mínimo 2, máximo 6).
- Microservicios: pacientes, citas, inventario, facturación e integración con sistemas legados, detrás de una puerta de entrada Nginx con balanceador público e interno.
- Seguridad de red: Calico con políticas de red (todo cerrado, se abre solo lo necesario) y RBAC.
- Escalabilidad y resiliencia: HPA para el microservicio de citas y Circuit Breaker en la integración con el sistema legado.
- Datos: 2 bases RDS PostgreSQL Multi-AZ, 3 tablas DynamoDB y un bucket S3 de reportes, todo cifrado con KMS.
- Serverless: 5 funciones Lambda con prefijo etfxnjy, activadas por DynamoDB Streams y EventBridge, con avisos por SNS y reintentos en SQS.
- Entrada: API Gateway con autorizador Lambda que valida el token JWT de Keycloak, protegido con AWS WAF y TLS.
- Seguridad y monitoreo: CloudTrail, GuardDuty, Security Hub, ECR, y un panel con alarmas en CloudWatch.

## Estructura del repositorio

- `terraform/01-red`: VPC, subredes, NAT Gateway y tablas de rutas.
- `terraform/02-eks`: clúster EKS, grupo de nodos y cifrado de secretos.
- `terraform/03-datos`: RDS, DynamoDB, S3 y llave KMS.
- `terraform/04-serverless`: funciones Lambda, SNS, SQS y EventBridge.
- `terraform/05-api`: API Gateway, autorizador, WAF, panel y alarmas de CloudWatch.
- `terraform/06-seguridad`: CloudTrail, GuardDuty, Security Hub y ECR.
- `k8s`: manifiestos de Kubernetes (Calico, microservicios, Nginx, políticas de red, HPA, Keycloak y RBAC).
- `lambdas`: código Python de las funciones.
- `.github/workflows`: integración continua con GitHub Actions.
- `Evidencias`: capturas que respaldan cada etapa del despliegue.

## Requisitos

AWS CLI, Terraform 1.15 o superior, kubectl 1.34 y acceso a una cuenta de AWS (en este caso, el Learner Lab con el rol LabRole).

## Despliegue

Las capas de Terraform se crean en orden y se destruyen en orden inverso:

1. `01-red`
2. `02-eks` y `06-seguridad` (pueden crearse al mismo tiempo)
3. `03-datos`
4. `04-serverless`
5. Componentes de Kubernetes de la carpeta `k8s`
6. `05-api`, con la dirección del balanceador público en su archivo `terraform.tfvars`

En cada carpeta se ejecuta `terraform init` y luego `terraform apply`. Los archivos `terraform.tfvars` y los estados de Terraform no se suben al repositorio.

## Adaptaciones al laboratorio

El Learner Lab tiene restricciones propias de un ambiente académico. Por eso, algunos componentes de la propuesta se adaptaron: los balanceadores son NLB en lugar de ALB, la VPN se simula con kubectl port-forward, el sistema legado es un contenedor de prueba, los avisos SMS se envían por correo y Keycloak corre en modo desarrollo. Cada adaptación está explicada en el informe técnico, junto con cómo se haría en producción.

## Integración continua

Cada vez que se sube un cambio, GitHub Actions revisa el formato y la validez de las seis capas de Terraform, los manifiestos de Kubernetes contra el esquema oficial de la versión 1.34 y la sintaxis del código de las funciones Lambda.


## Evidencias del despliegue paso a paso

Haz clic en cada paso para ver sus capturas.

<details>
<summary><b>Paso 1: Preparar las herramientas</b></summary>

Instalación de AWS CLI, Terraform, kubectl, eksctl, Helm y Git en el equipo local.

**Evidencia 1 - Herramientas instaladas**

![Evidencia 1 - Herramientas instaladas](Evidencias/Evidencia%201%20-%20Herramientas%20instaladas.png)

</details>

<details>
<summary><b>Paso 2: Crear la red (capa 01-red)</b></summary>

Terraform crea la VPC etnetjy con subredes públicas, de nodos y de datos en dos zonas de disponibilidad.

**Evidencia 2 - VPC etnetjy creada con Terraform**

![Evidencia 2 - VPC etnetjy creada con Terraform](Evidencias/Evidencia%202%20-%20VPC%20etnetjy%20creada%20con%20Terraform.png)

**Evidencia 3 - Subredes publicas nodos y datos en dos zonas**

![Evidencia 3 - Subredes publicas nodos y datos en dos zonas](Evidencias/Evidencia%203%20-%20Subredes%20publicas%20nodos%20y%20datos%20en%20dos%20zonas.png)

</details>

<details>
<summary><b>Paso 3: Crear el clúster (capa 02-eks)</b></summary>

Terraform crea el clúster EKS etclusterjy con 3 nodos t2.small repartidos en las dos zonas.

**Evidencia 4 - Nodos del cluster etclusterjy en estado Ready**

![Evidencia 4 - Nodos del cluster etclusterjy en estado Ready](Evidencias/Evidencia%204%20-%20Nodos%20del%20cluster%20etclusterjy%20en%20estado%20Ready.png)

**Evidencia 5 - Cluster etclusterjy activo en la consola EKS**

![Evidencia 5 - Cluster etclusterjy activo en la consola EKS](Evidencias/Evidencia%205%20-%20Cluster%20etclusterjy%20activo%20en%20la%20consola%20EKS.png)

</details>

<details>
<summary><b>Paso 4: Crear los datos (capa 03-datos)</b></summary>

Bases RDS Multi-AZ, tablas DynamoDB y bucket de reportes, todo cifrado y sin acceso público. Las contraseñas las guarda Secrets Manager.

**Evidencia 6 - Bases RDS Multi AZ y cifradas**

![Evidencia 6 - Bases RDS Multi AZ y cifradas](Evidencias/Evidencia%206%20-%20Bases%20RDS%20Multi%20AZ%20y%20cifradas.png)

**Evidencia 7 - Tablas DynamoDB citas inventario y copia del legado**

![Evidencia 7 - Tablas DynamoDB citas inventario y copia del legado](Evidencias/Evidencia%207%20-%20Tablas%20DynamoDB%20citas%20inventario%20y%20copia%20del%20legado.png)

**Evidencia 8 - Bucket de reportes cifrado con KMS**

![Evidencia 8 - Bucket de reportes cifrado con KMS](Evidencias/Evidencia%208%20-%20Bucket%20de%20reportes%20cifrado%20con%20KMS.png)

**Evidencia 9 - Bucket de reportes con control de versiones**

![Evidencia 9 - Bucket de reportes con control de versiones](Evidencias/Evidencia%209%20-%20Bucket%20de%20reportes%20con%20control%20de%20versiones.png)

**Evidencia 10 - Bucket de reportes sin acceso publico**

![Evidencia 10 - Bucket de reportes sin acceso publico](Evidencias/Evidencia%2010%20-%20Bucket%20de%20reportes%20sin%20acceso%20publico.png)

**Evidencia 11 - Contraseñas de RDS en Secrets Manager**

![Evidencia 11 - Contraseñas de RDS en Secrets Manager](Evidencias/Evidencia%2011%20-%20Contrase%C3%B1as%20de%20RDS%20en%20Secrets%20Manager.png)

</details>

<details>
<summary><b>Paso 5: Crear las funciones serverless (capa 04-serverless) y probarlas</b></summary>

Las Lambdas se activan solas por eventos: una cita nueva avisa al paciente y un stock bajo avisa a farmacia.

**Evidencia 12 - Suscripciones SNS confirmadas por correo**

![Evidencia 12 - Suscripciones SNS confirmadas por correo](Evidencias/Evidencia%2012%20-%20Suscripciones%20SNS%20confirmadas%20por%20correo.png)

**Evidencia 13 - Cita C-0001 creada en la tabla sanavi-citas-jy**

![Evidencia 13 - Cita C-0001 creada en la tabla sanavi-citas-jy](Evidencias/Evidencia%2013%20-%20Cita%20C-0001%20creada%20en%20la%20tabla%20sanavi-citas-jy.png)

**Evidencia 14 - Correo de aviso de cita agendada**

![Evidencia 14 - Correo de aviso de cita agendada](Evidencias/Evidencia%2014%20-%20Correo%20de%20aviso%20de%20cita%20agendada.png)

**Evidencia 15 - Registro de la Lambda notificar-cita en CloudWatch**

![Evidencia 15 - Registro de la Lambda notificar-cita en CloudWatch](Evidencias/Evidencia%2015%20-%20Registro%20de%20la%20Lambda%20notificar-cita%20en%20CloudWatch.png)

**Evidencia 16 - Medicamento MED-001 con stock bajo en sanavi-inventario-jy**

![Evidencia 16 - Medicamento MED-001 con stock bajo en sanavi-inventario-jy](Evidencias/Evidencia%2016%20-%20Medicamento%20MED-001%20con%20stock%20bajo%20en%20sanavi-inventario-jy.png)

**Evidencia 17 - Correo de alerta de stock bajo a farmacia**

![Evidencia 17 - Correo de alerta de stock bajo a farmacia](Evidencias/Evidencia%2017%20-%20Correo%20de%20alerta%20de%20stock%20bajo%20a%20farmacia.png)

</details>

<details>
<summary><b>Paso 6: Activar la seguridad (capa 06-seguridad)</b></summary>

Auditoría con CloudTrail, detección de amenazas con GuardDuty, revisión de buenas prácticas con Security Hub y repositorios ECR.

**Evidencia 18 - Registro de auditoria CloudTrail activo**

![Evidencia 18 - Registro de auditoria CloudTrail activo](Evidencias/Evidencia%2018%20-%20Registro%20de%20auditoria%20CloudTrail%20activo.png)

**Evidencia 19 - GuardDuty detectando amenazas**

![Evidencia 19 - GuardDuty detectando amenazas](Evidencias/Evidencia%2019%20-%20GuardDuty%20detectando%20amenazas.png)

**Evidencia 20 - Security Hub con estandares de seguridad**

![Evidencia 20 - Security Hub con estandares de seguridad](Evidencias/Evidencia%2020%20-%20Security%20Hub%20con%20estandares%20de%20seguridad.png)

**Evidencia 21 - Repositorios ECR privados y cifrados**

![Evidencia 21 - Repositorios ECR privados y cifrados](Evidencias/Evidencia%2021%20-%20Repositorios%20ECR%20privados%20y%20cifrados.png)

</details>

<details>
<summary><b>Paso 7: Instalar Calico</b></summary>

Plugin de políticas de red, instalado en modo clásico sobre la red de AWS.

**Evidencia 22 - Calico instalado en el cluster etclusterjy**

![Evidencia 22 - Calico instalado en el cluster etclusterjy](Evidencias/Evidencia%2022%20-%20Calico%20instalado%20en%20el%20cluster%20etclusterjy.png)

</details>

<details>
<summary><b>Paso 8: Desplegar microservicios y Nginx</b></summary>

Cinco microservicios detrás de una puerta de entrada Nginx con balanceador público para pacientes e interno para el personal.

**Evidencia 23 - Microservicios de SanaVI corriendo en pods**

![Evidencia 23 - Microservicios de SanaVI corriendo en pods](Evidencias/Evidencia%2023%20-%20Microservicios%20de%20SanaVI%20corriendo%20en%20pods.png)

**Evidencia 24 - Puerta publica de pacientes probada con curl**

![Evidencia 24 - Puerta publica de pacientes probada con curl](Evidencias/Evidencia%2024%20-%20Puerta%20publica%20de%20pacientes%20probada%20con%20curl.png)

**Evidencia 25 - Intranet del personal por port-forward como simulacion de VPN**

![Evidencia 25 - Intranet del personal por port-forward como simulacion de VPN](Evidencias/Evidencia%2025%20-%20Intranet%20del%20personal%20por%20port-forward%20como%20simulacion%20de%20VPN.png)

</details>

<details>
<summary><b>Paso 9: Probar el Circuit Breaker</b></summary>

Con el sistema legado apagado, la plataforma responde con la copia de respaldo en vez de fallar.

**Evidencia 26 - Circuit Breaker responde con respaldo cuando el legado cae**

![Evidencia 26 - Circuit Breaker responde con respaldo cuando el legado cae](Evidencias/Evidencia%2026%20-%20Circuit%20Breaker%20responde%20con%20respaldo%20cuando%20el%20legado%20cae.png)

</details>

<details>
<summary><b>Paso 10: Aplicar las políticas de red</b></summary>

Prueba de antes y después: Calico bloquea los accesos directos entre pods y deja pasar solo el tráfico permitido.

**Evidencia 27 - Antes de Calico un pod accede directo a otro microservicio**

![Evidencia 27 - Antes de Calico un pod accede directo a otro microservicio](Evidencias/Evidencia%2027%20-%20Antes%20de%20Calico%20un%20pod%20accede%20directo%20a%20otro%20microservicio.png)

**Evidencia 28 - Despues de Calico el acceso directo entre pods queda bloqueado**

![Evidencia 28 - Despues de Calico el acceso directo entre pods queda bloqueado](Evidencias/Evidencia%2028%20-%20Despues%20de%20Calico%20el%20acceso%20directo%20entre%20pods%20queda%20bloqueado.png)

**Evidencia 29 - El trafico por la puerta de entrada sigue permitido**

![Evidencia 29 - El trafico por la puerta de entrada sigue permitido](Evidencias/Evidencia%2029%20-%20El%20trafico%20por%20la%20puerta%20de%20entrada%20sigue%20permitido.png)

**Evidencia 30 - Integracion sigue accediendo al sistema legado con Calico activo**

![Evidencia 30 - Integracion sigue accediendo al sistema legado con Calico activo](Evidencias/Evidencia%2030%20-%20Integracion%20sigue%20accediendo%20al%20sistema%20legado%20con%20Calico%20activo.png)

</details>

<details>
<summary><b>Paso 11: Escalado automático con HPA</b></summary>

Bajo carga, el microservicio de citas pasa de 1 a 3 copias de forma automática.

**Evidencia 31 - Consumo de CPU y memoria de los nodos con metrics-server**

![Evidencia 31 - Consumo de CPU y memoria de los nodos con metrics-server](Evidencias/Evidencia%2031%20-%20Consumo%20de%20CPU%20y%20memoria%20de%20los%20nodos%20con%20metrics-server.png)

**Evidencia 32 - HPA escala citas de 1 a 3 pods bajo carga**

![Evidencia 32 - HPA escala citas de 1 a 3 pods bajo carga](Evidencias/Evidencia%2032%20-%20HPA%20escala%20citas%20de%201%20a%203%20pods%20bajo%20carga.png)

**Evidencia 33 - Tres pods de citas creados por el HPA**

![Evidencia 33 - Tres pods de citas creados por el HPA](Evidencias/Evidencia%2033%20-%20Tres%20pods%20de%20citas%20creados%20por%20el%20HPA.png)

</details>

<details>
<summary><b>Paso 12: Proteger la base de datos clínica</b></summary>

Solo el microservicio de pacientes puede conectarse a la base de datos clínica.

**Evidencia 34 - Antes de la regla citas llega a la base de datos clinica**

![Evidencia 34 - Antes de la regla citas llega a la base de datos clinica](Evidencias/Evidencia%2034%20-%20Antes%20de%20la%20regla%20citas%20llega%20a%20la%20base%20de%20datos%20clinica.png)

**Evidencia 35 - Despues de la regla citas no llega a la base de datos clinica**

![Evidencia 35 - Despues de la regla citas no llega a la base de datos clinica](Evidencias/Evidencia%2035%20-%20Despues%20de%20la%20regla%20citas%20no%20llega%20a%20la%20base%20de%20datos%20clinica.png)

**Evidencia 36 - Solo pacientes llega a la base de datos clinica**

![Evidencia 36 - Solo pacientes llega a la base de datos clinica](Evidencias/Evidencia%2036%20-%20Solo%20pacientes%20llega%20a%20la%20base%20de%20datos%20clinica.png)

</details>

<details>
<summary><b>Paso 13: API Gateway y autenticación (capa 05-api)</b></summary>

Sin token la API responde 401; con el token JWT de Keycloak deja pasar. Todo viaja cifrado con TLS.

**Evidencia 37 - Keycloak responde con el realm sanavi por la puerta publica**

![Evidencia 37 - Keycloak responde con el realm sanavi por la puerta publica](Evidencias/Evidencia%2037%20-%20Keycloak%20responde%20con%20el%20realm%20sanavi%20por%20la%20puerta%20publica.png)

**Evidencia 38 - API Gateway rechaza la peticion sin token con 401**

![Evidencia 38 - API Gateway rechaza la peticion sin token con 401](Evidencias/Evidencia%2038%20-%20API%20Gateway%20rechaza%20la%20peticion%20sin%20token%20con%20401.png)

**Evidencia 39 - Token JWT entregado por Keycloak con duracion de 5 minutos**

![Evidencia 39 - Token JWT entregado por Keycloak con duracion de 5 minutos](Evidencias/Evidencia%2039%20-%20Token%20JWT%20entregado%20por%20Keycloak%20con%20duracion%20de%205%20minutos.png)

**Evidencia 40 - Con token valido API Gateway deja pasar a pacientes**

![Evidencia 40 - Con token valido API Gateway deja pasar a pacientes](Evidencias/Evidencia%2040%20-%20Con%20token%20valido%20API%20Gateway%20deja%20pasar%20a%20pacientes.png)

**Evidencia 41 - API Gateway con certificado TLS valido emitido por Amazon**

![Evidencia 41 - API Gateway con certificado TLS valido emitido por Amazon](Evidencias/Evidencia%2041%20-%20API%20Gateway%20con%20certificado%20TLS%20valido%20emitido%20por%20Amazon.png)

**Evidencia 42 - API Gateway ejecuta la Lambda de reportes con token**

![Evidencia 42 - API Gateway ejecuta la Lambda de reportes con token](Evidencias/Evidencia%2042%20-%20API%20Gateway%20ejecuta%20la%20Lambda%20de%20reportes%20con%20token.png)

**Evidencia 43 - Reporte mensual guardado en el bucket S3 de reportes**

![Evidencia 43 - Reporte mensual guardado en el bucket S3 de reportes](Evidencias/Evidencia%2043%20-%20Reporte%20mensual%20guardado%20en%20el%20bucket%20S3%20de%20reportes.png)

</details>

<details>
<summary><b>Paso 14: Integración continua</b></summary>

GitHub Actions revisa el código de Terraform, Kubernetes y las Lambdas en cada cambio.

**Evidencia 44 - Integracion continua con GitHub Actions validando el codigo**

![Evidencia 44 - Integracion continua con GitHub Actions validando el codigo](Evidencias/Evidencia%2044%20-%20Integracion%20continua%20con%20GitHub%20Actions%20validando%20el%20codigo.png)

</details>