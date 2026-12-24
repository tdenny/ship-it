========
Deployer
========

The identity and permissions of CI, which deploys everything under ``apps/``:

- the GitHub OIDC provider;
- the roles ``gha-ship-it-plan`` and ``gha-ship-it-apply``;
- for each app, in ``<app>.tf``, what the apply role may change and the
  permissions boundary its roles must carry;
- in ``ranchhand-web.tf``, the roles in the ranchhand AWS account: the one that
  deploys the frontend, and the plan and apply roles for ``apps/ranchhand-web/``
  that the ship-it CI roles assume;
- in ``ranchhand-api.tf``, the same pair of roles for ``apps/ranchhand-api/``,
  and the permissions boundary the API's service roles must carry.

Apply it by hand with admin credentials, never from CI, so a pipeline run
cannot change its own permissions. Adding an app takes two pull requests: one
here, applied by hand, then one under ``apps/`` that CI applies.

.. code-block:: bash

   cd deployer
   export TF_VAR_tf_state_bucket="<< bucket name >>"
   export TF_VAR_ranchhand_admin_role_arn="<< role in the ranchhand account >>"
   tofu init -backend-config="bucket=$TF_VAR_tf_state_bucket"
   tofu plan
   tofu apply

First-time setup
================

Create the state bucket
-----------------------

Set the two values used by every command below. The region must match the one
in ``backend.tf``.

.. code-block:: bash

   export AWS_REGION=us-east-2
   export STATE_BUCKET="<< bucket name >>"

Create the bucket. In ``us-east-1`` the location constraint must be left out;
in every other region it is required.

.. code-block:: bash

   if [ "$AWS_REGION" = "us-east-1" ]; then
     aws s3api create-bucket \
       --bucket "$STATE_BUCKET" \
       --region "$AWS_REGION"
   else
     aws s3api create-bucket \
       --bucket "$STATE_BUCKET" \
       --region "$AWS_REGION" \
       --create-bucket-configuration "LocationConstraint=$AWS_REGION"
   fi

Block all public access:

.. code-block:: bash

   aws s3api put-public-access-block \
     --bucket "$STATE_BUCKET" \
     --public-access-block-configuration \
       BlockPublicAcls=true,IgnorePublicAcls=true,BlockPublicPolicy=true,RestrictPublicBuckets=true

Turn on versioning, so an earlier state can be recovered:

.. code-block:: bash

   aws s3api put-bucket-versioning \
     --bucket "$STATE_BUCKET" \
     --versioning-configuration Status=Enabled

Turn on default encryption (SSE-S3):

.. code-block:: bash

   aws s3api put-bucket-encryption \
     --bucket "$STATE_BUCKET" \
     --server-side-encryption-configuration \
       '{"Rules":[{"ApplyServerSideEncryptionByDefault":{"SSEAlgorithm":"AES256"},"BucketKeyEnabled":true}]}'

Refuse unencrypted transport:

.. code-block:: bash

   aws s3api put-bucket-policy --bucket "$STATE_BUCKET" --policy "$(cat <<EOF
   {
     "Version": "2012-10-17",
     "Statement": [
       {
         "Sid": "DenyInsecureTransport",
         "Effect": "Deny",
         "Principal": "*",
         "Action": "s3:*",
         "Resource": [
           "arn:aws:s3:::$STATE_BUCKET",
           "arn:aws:s3:::$STATE_BUCKET/*"
         ],
         "Condition": {"Bool": {"aws:SecureTransport": "false"}}
       }
     ]
   }
   EOF
   )"

Versioning keeps every old copy of the state, which grows without limit.
Expire the old copies after 90 days:

.. code-block:: bash

   aws s3api put-bucket-lifecycle-configuration \
     --bucket "$STATE_BUCKET" \
     --lifecycle-configuration '{
       "Rules": [
         {
           "ID": "expire-old-state-versions",
           "Status": "Enabled",
           "Filter": {},
           "NoncurrentVersionExpiration": {"NoncurrentDays": 90},
           "AbortIncompleteMultipartUpload": {"DaysAfterInitiation": 7}
         }
       ]
     }'

Verify the result:

.. code-block:: bash

   aws s3api get-public-access-block --bucket "$STATE_BUCKET"
   aws s3api get-bucket-versioning   --bucket "$STATE_BUCKET"
   aws s3api get-bucket-encryption   --bucket "$STATE_BUCKET"

Connect OpenTofu to the bucket
------------------------------

``backend.tf`` sets the region but leaves the bucket name out, since the name is
kept secret. Pass it at init time:

.. code-block:: bash

   cd deployer
   tofu init -backend-config="bucket=$STATE_BUCKET"

Store the bucket name for CI
----------------------------

Save the bucket name as a GitHub Actions secret:

.. code-block:: bash

   gh secret set TF_STATE_BUCKET --body "$STATE_BUCKET"

Workflows pass it to ``tofu init`` the same way:

.. code-block:: bash

   tofu init -backend-config="bucket=${TF_STATE_BUCKET}"

GitHub masks the secret in workflow logs, and it is not passed to workflows
triggered from forks. Anything else in this repository that needs the bucket
name, such as the IAM policy that lets CI read the state, must take it as an
input variable instead of writing it in a ``.tf`` file.

Create the CI roles
-------------------

Both roles trust only workflows in ``tdenny/ship-it``. ``gha-ship-it-plan`` is
read-only and can be assumed from pull requests and ``main``.
``gha-ship-it-apply`` can be assumed only from ``main``. Apply this directory
as shown at the top, then save the role ARNs as GitHub Actions secrets:

.. code-block:: bash

   gh secret set AWS_PLAN_ROLE_ARN --body "$(tofu output -raw gha_plan_role_arn)"
   gh secret set AWS_APPLY_ROLE_ARN --body "$(tofu output -raw gha_apply_role_arn)"
