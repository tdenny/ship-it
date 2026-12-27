=============
ranchhand-api
=============

The ranchhand API in the ranchhand AWS account: Lambda, API Gateway,
DynamoDB and the Grafana log shipping. 

Telemetry
=========

The API exports traces over OTLP when the endpoint and instance ID are set;
leave them empty to disable it.

1. Set the repository variables ``GRAFANA_OTLP_ENDPOINT`` (for example
   ``https://otlp-gateway-prod-us-east-2.grafana.net/otlp``) and
   ``GRAFANA_INSTANCE_ID``.

2. Let the workflow apply once, so OpenTofu creates the
   ``/ranchhand/grafana-otlp-token`` SSM parameter with a placeholder value.
   Then set the real access token outside OpenTofu, so it never enters the
   state:

   .. code-block:: bash

      aws ssm put-parameter --name /ranchhand/grafana-otlp-token \
        --type SecureString --overwrite --value '<token>'

API access logs
===============

API Gateway access logs (``/aws/apigateway/ranchhand-api``) are shipped to
Grafana Cloud Loki by `lambda-promtail
<https://github.com/grafana/lambda-promtail>`_, triggered by a CloudWatch Logs
subscription filter. Leave the variables below empty to disable it.

1. In Grafana Cloud, open the stack's Loki details and note the push URL
   (ending ``/loki/api/v1/push``) and the numeric user ID. The user ID is the
   Loki one, not the stack instance ID used for OTLP. Create an access policy
   token with the ``logs:write`` scope.

2. Set the repository variables ``GRAFANA_LOKI_ENDPOINT`` and
   ``GRAFANA_LOKI_USER``.

3. Let the workflow apply once, so OpenTofu creates the
   ``/ranchhand/grafana-loki-token`` SSM parameter with a placeholder value,
   then set the real token outside OpenTofu:

   .. code-block:: bash

      aws ssm put-parameter --name /ranchhand/grafana-loki-token \
        --type SecureString --overwrite --value '<token>'

   The function reads the token at cold start, so force a fresh one after
   changing it (for example, update the function's description or wait for
   the idle container to recycle).

4. In Grafana, logs carry the labels ``service``, ``source`` (``apigw``) and
   ``log_group``. Everything else is parsed at query time:

   .. code-block:: text

      {source="apigw"} | json | status >= 500

The workflow downloads the pinned lambda-promtail release zip
(``LAMBDA_PROMTAIL_VERSION`` and ``LAMBDA_PROMTAIL_SHA256`` in
``.github/workflows/ranchhand-api.yml``) into ``.build/lambda-promtail.zip``. To
plan locally, fetch it and the API release yourself:

.. code-block:: bash

   cd apps/ranchhand-api
   ./fetch-api.sh .build
   curl -fsSL -o .build/lambda-promtail.zip \
     https://github.com/grafana/lambda-promtail/releases/download/v1.0.3/lambda-promtail-v1.0.3.zip

To ship another log group (for example the application's), add a subscription
filter in ``promtail.tf`` and a matching rule in ``RELABEL_CONFIGS``. Never
subscribe lambda-promtail's own log group to itself.

Cognito
=======

Create a user with the pool ID from the ``cognito_user_pool_id`` output:

.. code-block:: bash

   aws cognito-idp admin-create-user \
     --user-pool-id <cognito_user_pool_id> \
     --username user@example.com \
     --user-attributes Name=email,Value=user@example.com Name=email_verified,Value=true

Cognito's emailed temporary password must be changed at first sign-in.
