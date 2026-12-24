=============
ranchhand-api
=============

The ranchhand API in the ranchhand AWS account: Lambda, API Gateway, Cognito,
DynamoDB and the Grafana log shipping. The resources come from the
`terraform-aws-ranchhand-api <https://github.com/ranchhand-dev/terraform-aws-ranchhand-api>`_
module (``api.tf``, pinned by tag); the rest of the ``.tf`` files here are the
inputs, the log-shipping Lambda and the provider setup.

The module takes the Lambda package from ``.build/api.zip``, and
``promtail.tf`` takes lambda-promtail from ``.build/lambda-promtail.zip``.
Neither is committed. Nothing downloads them yet, so a plan needs them put there
by hand.

Not done yet
============

- A workflow for this directory.
- Plan and apply roles in the ranchhand account: the ``ranchhand_role_arn``
  validation accepts only the roles of ``apps/ranchhand-web``.
- The state: it still lives at ``ranchhand/terraform.tfstate`` and has to move
  to ``apps/ranchhand-api/terraform.tfstate`` before the first plan, along with
  the ``random_password`` and SSM token values it holds.

Variables
=========

``frontend_origin`` and the ``grafana_*`` variables are set from repository
variables, and ``ranchhand_role_arn`` from the secrets, as for ``ranchhand-web``.
