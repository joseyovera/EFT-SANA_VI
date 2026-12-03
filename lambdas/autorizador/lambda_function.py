"""
Autorizador de API Gateway (punto 4.2 de la propuesta)

No es una de las 5 tareas del punto 2.4: es el "guardia de la puerta"
de API Gateway. Antes de dejar pasar cada pedido, le pregunta a Keycloak
si el token JWT (la "pulsera") es válido.

  - Token válido   → API Gateway deja pasar el pedido
  - Token inválido → API Gateway responde 401 (no autorizado)
"""
import json
import os
import urllib.error
import urllib.request

URL_USERINFO = os.environ["URL_USERINFO"]


def politica(usuario, efecto, recurso):
    """Respuesta que API Gateway entiende: permitir o denegar."""
    return {
        "principalId": usuario,
        "policyDocument": {
            "Version": "2012-10-17",
            "Statement": [
                {
                    "Action": "execute-api:Invoke",
                    "Effect": efecto,
                    "Resource": recurso,
                }
            ],
        },
    }


def lambda_handler(event, context):
    token = event.get("authorizationToken", "")

    # arn:aws:execute-api:region:cuenta:api/etapa/METODO/ruta → se permite toda la API
    partes = event["methodArn"].split("/")
    toda_la_api = "/".join(partes[:2]) + "/*"

    # Se le pregunta a Keycloak: "¿de quién es esta pulsera?"
    pedido = urllib.request.Request(URL_USERINFO, headers={"Authorization": token})
    try:
        with urllib.request.urlopen(pedido, timeout=5) as respuesta:
            usuario = json.loads(respuesta.read()).get("preferred_username", "usuario")
    except (urllib.error.URLError, ValueError):
        print("Token rechazado por Keycloak")
        raise Exception("Unauthorized")  # API Gateway responde 401

    print(f"Token válido para: {usuario}")
    return politica(usuario, "Allow", toda_la_api)
