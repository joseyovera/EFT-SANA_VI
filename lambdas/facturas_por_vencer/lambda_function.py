"""
Función 4 - Facturas por vencer (punto 2.4 de la propuesta)

Se activa todos los días (Amazon EventBridge) y avisa las facturas
próximas a vencer por SNS.

Nota de laboratorio: las facturas viven en la base RDS de Facturación,
que está en una subred privada. En esta versión de prueba (permitida
por la pauta EFT) la función trabaja con facturas de ejemplo; en
producción las pediría al microservicio de Facturación.
"""
import os
from datetime import datetime, timedelta, timezone

import boto3

sns = boto3.client("sns")
TOPICO_PACIENTES = os.environ["TOPICO_PACIENTES"]
DIAS_AVISO = int(os.environ.get("DIAS_AVISO", "3"))

ZONA_CHILE = timezone(timedelta(hours=-3))


def facturas_de_ejemplo(hoy):
    """Facturas de prueba con distintos vencimientos."""
    return [
        {"id": "F-1001", "paciente": "Paciente de prueba 1", "monto": 45000,
         "vence": (hoy + timedelta(days=1)).strftime("%Y-%m-%d")},
        {"id": "F-1002", "paciente": "Paciente de prueba 2", "monto": 32000,
         "vence": (hoy + timedelta(days=2)).strftime("%Y-%m-%d")},
        {"id": "F-1003", "paciente": "Paciente de prueba 3", "monto": 80000,
         "vence": (hoy + timedelta(days=15)).strftime("%Y-%m-%d")},
    ]


def lambda_handler(event, context):
    hoy = datetime.now(ZONA_CHILE)
    limite = (hoy + timedelta(days=DIAS_AVISO)).strftime("%Y-%m-%d")

    por_vencer = [f for f in facturas_de_ejemplo(hoy) if f["vence"] <= limite]

    for factura in por_vencer:
        sns.publish(
            TopicArn=TOPICO_PACIENTES,
            Subject="SanaVI - Factura próxima a vencer",
            Message=(
                f"Hola {factura['paciente']}, tu factura {factura['id']} "
                f"por ${factura['monto']:,} vence el {factura['vence']}."
            ),
        )

    print(f"Facturas que vencen en {DIAS_AVISO} días o menos: {len(por_vencer)}")
    return {"facturas_avisadas": len(por_vencer)}
